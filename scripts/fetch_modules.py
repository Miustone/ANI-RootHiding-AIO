#!/usr/bin/env python3
"""
ANI-RootHiding-AIO Upstream Module Fetcher & Staging Builder.
Zero external dependencies (Python 3 stdlib only).

Reads modules.json, resolves the latest upstream GitHub Releases for every
module/APK in the Modern Root Hiding Stack, verifies ZIP/APK integrity,
copies module/ source files into a staging directory (default: build/module),
and generates:
  - build/module/payload/modules/*.zip
  - build/module/payload/apks/*.apk
  - build/module/payload/manifest.prop   (consumed by ANI probe-env.sh)
  - build/module/payload/catalog.db      (pipe-delimited table for POSIX sh)
  - build/module/payload/manifest.json   (machine-readable build lock)
  - build/release-notes.md               (auto-generated GitHub Release notes)
"""

from __future__ import annotations

import argparse
import datetime as dt
import fnmatch
import hashlib
import json
import os
import shutil
import subprocess
import sys
import urllib.error
import urllib.request
import zipfile
from pathlib import Path
from typing import Any

USER_AGENT = "ANI-RootHiding-AIO-Fetcher/1.0"


def gh_headers() -> dict[str, str]:
    headers = {
        "User-Agent": USER_AGENT,
        "Accept": "application/vnd.github+json",
    }
    token = os.environ.get("GITHUB_TOKEN", "").strip()
    if token:
        headers["Authorization"] = f"Bearer {token}"
    return headers


def gh_get_json(url: str) -> Any:
    req = urllib.request.Request(url, headers=gh_headers())
    with urllib.request.urlopen(req, timeout=45) as resp:
        return json.loads(resp.read().decode("utf-8"))


def gh_download(url: str, dest: Path) -> int:
    req = urllib.request.Request(url, headers=gh_headers())
    dest.parent.mkdir(parents=True, exist_ok=True)
    with urllib.request.urlopen(req, timeout=120) as resp, dest.open("wb") as out:
        shutil.copyfileobj(resp, out)
    return dest.stat().st_size


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(65536), b""):
            h.update(chunk)
    return h.hexdigest()


def verify_archive(path: Path, expected_type: str) -> None:
    if path.stat().st_size == 0:
        raise RuntimeError(f"Downloaded file is empty: {path}")
    try:
        with zipfile.ZipFile(path, "r") as zf:
            bad = zf.testzip()
            if bad is not None:
                raise RuntimeError(f"Corrupt entry '{bad}' inside {path.name}")
            names = set(zf.namelist())
            if expected_type == "module" and "module.prop" not in names:
                # Some modules nest or generate module.prop, warn only if customize.sh also absent
                if "customize.sh" not in names and "META-INF/com/google/android/update-binary" not in names:
                    raise RuntimeError(f"{path.name} does not look like a valid Magisk/KSU module archive")
            if expected_type == "apk" and "AndroidManifest.xml" not in names:
                raise RuntimeError(f"{path.name} does not contain AndroidManifest.xml")
    except zipfile.BadZipFile as exc:
        raise RuntimeError(f"Invalid ZIP/APK archive {path.name}: {exc}") from exc


def find_matching_asset(release: dict[str, Any], pattern: str) -> dict[str, Any] | None:
    for asset in release.get("assets", []):
        name = asset.get("name", "")
        if fnmatch.fnmatch(name, pattern):
            return asset
    return None


class ReleaseResolver:
    def __init__(self) -> None:
        self._latest_cache: dict[str, dict[str, Any] | None] = {}
        self._list_cache: dict[str, list[dict[str, Any]]] = {}

    def _get_latest(self, repo: str) -> dict[str, Any] | None:
        if repo not in self._latest_cache:
            try:
                self._latest_cache[repo] = gh_get_json(f"https://api.github.com/repos/{repo}/releases/latest")
            except urllib.error.HTTPError as e:
                if e.code == 404:
                    self._latest_cache[repo] = None
                else:
                    raise
        return self._latest_cache[repo]

    def _get_list(self, repo: str) -> list[dict[str, Any]]:
        if repo not in self._list_cache:
            self._list_cache[repo] = gh_get_json(f"https://api.github.com/repos/{repo}/releases?per_page=15")
        return self._list_cache[repo]

    def resolve(self, repo: str, pattern: str, include_prereleases: bool) -> tuple[dict[str, Any], dict[str, Any]]:
        if not include_prereleases:
            latest = self._get_latest(repo)
            if latest and not latest.get("draft"):
                asset = find_matching_asset(latest, pattern)
                if asset:
                    return latest, asset

        releases = self._get_list(repo)
        # First pass: prefer matching prerelease setting
        for rel in releases:
            if rel.get("draft"):
                continue
            if not include_prereleases and rel.get("prerelease"):
                continue
            asset = find_matching_asset(rel, pattern)
            if asset:
                return rel, asset

        # Second pass fallback: allow prereleases if no stable release matched
        for rel in releases:
            if rel.get("draft"):
                continue
            asset = find_matching_asset(rel, pattern)
            if asset:
                return rel, asset

        raise RuntimeError(f"No release asset matching '{pattern}' found in {repo}")


def human_size(num_bytes: int) -> str:
    if num_bytes >= 1024 * 1024:
        return f"{num_bytes / (1024 * 1024):.2f} MB"
    if num_bytes >= 1024:
        return f"{num_bytes / 1024:.1f} KB"
    return f"{num_bytes} B"


def sanitize_prop_val(val: str) -> str:
    return val.replace("\r", " ").replace("\n", " ").replace("|", "/").strip()


def build_staging(
    manifest_path: Path,
    source_module_dir: Path,
    stage_dir: Path,
    cache_dir: Path | None,
    release_notes_path: Path,
) -> dict[str, Any]:
    config = json.loads(manifest_path.read_text(encoding="utf-8"))
    modules = sorted(config["modules"], key=lambda m: (int(m["order"]), m["id"]))

    if stage_dir.exists():
        shutil.rmtree(stage_dir)
    shutil.copytree(source_module_dir, stage_dir)

    payload_dir = stage_dir / "payload"
    mod_out_dir = payload_dir / "modules"
    apk_out_dir = payload_dir / "apks"
    mod_out_dir.mkdir(parents=True, exist_ok=True)
    apk_out_dir.mkdir(parents=True, exist_ok=True)

    if cache_dir:
        cache_dir.mkdir(parents=True, exist_ok=True)

    resolver = ReleaseResolver()
    resolved_items: list[dict[str, Any]] = []
    fp_hasher = hashlib.sha256()

    for entry in modules:
        mod_id = entry["id"]
        repo = entry["repo"]
        pattern = entry["asset_pattern"]
        include_pre = bool(entry.get("include_prereleases", False))
        mod_type = entry["type"]
        out_name = entry["filename"]

        rel, asset = resolver.resolve(repo, pattern, include_pre)
        tag = rel.get("tag_name", "unknown")
        asset_name = asset["name"]
        dl_url = asset["browser_download_url"]
        asset_id = str(asset.get("id", ""))

        dest_dir = mod_out_dir if mod_type == "module" else apk_out_dir
        dest_file = dest_dir / out_name

        cached_file = (cache_dir / f"{mod_id}-{asset_id}-{asset_name}") if cache_dir else None
        if cached_file and cached_file.is_file():
            shutil.copy2(cached_file, dest_file)
            src_label = "cache"
        else:
            gh_download(dl_url, dest_file)
            if cached_file:
                shutil.copy2(dest_file, cached_file)
            src_label = "download"

        verify_archive(dest_file, mod_type)
        digest = sha256_file(dest_file)
        size = dest_file.stat().st_size

        print(f"[fetch] {mod_id:<18} {tag:<16} ({human_size(size):>8}, {src_label}) <- {repo}/{asset_name}")

        fp_hasher.update(f"{mod_id}|{repo}|{tag}|{asset_name}|{digest}\n".encode("utf-8"))

        resolved_items.append(
            {
                "order": int(entry["order"]),
                "id": mod_id,
                "name": entry["name"],
                "layer": entry["layer"],
                "type": mod_type,
                "repo": repo,
                "tag": tag,
                "prerelease": bool(rel.get("prerelease", False)),
                "release_url": rel.get("html_url", f"https://github.com/{repo}/releases"),
                "asset_name": asset_name,
                "filename": out_name,
                "download_url": dl_url,
                "size_bytes": size,
                "sha256": digest,
                "description": entry["description"],
            }
        )

    now = dt.datetime.now(dt.timezone.utc)
    build_date = now.strftime("%Y-%m-%d")
    version_code = now.strftime("%Y%m%d")
    fingerprint = fp_hasher.hexdigest()[:12]
    total_bytes = sum(x["size_bytes"] for x in resolved_items)
    total_modules = sum(1 for x in resolved_items if x["type"] == "module")
    total_apks = sum(1 for x in resolved_items if x["type"] == "apk")

    # 1. Write payload/manifest.prop (consumed by ANI probe-env.sh & aroma-config)
    prop_lines = [
        f"build_date={build_date}",
        f"bundle_fingerprint={fingerprint}",
        f"total_modules={total_modules}",
        f"total_apks={total_apks}",
        f"total_size_human={human_size(total_bytes)}",
    ]
    for item in resolved_items:
        mid = item["id"]
        prop_lines.append(f"ver_{mid}={sanitize_prop_val(item['tag'])}")
        prop_lines.append(f"file_{mid}={sanitize_prop_val(item['filename'])}")
        prop_lines.append(f"repo_{mid}={sanitize_prop_val(item['repo'])}")
        prop_lines.append(f"sha_{mid}={item['sha256'][:12]}")
    (payload_dir / "manifest.prop").write_text("\n".join(prop_lines) + "\n", encoding="utf-8", newline="\n")

    # 2. Write payload/catalog.db (pipe-delimited, POSIX sh friendly)
    cat_lines = ["# order|id|type|layer|filename|name|tag|repo"]
    for item in resolved_items:
        cat_lines.append(
            "|".join(
                [
                    str(item["order"]),
                    item["id"],
                    item["type"],
                    item["layer"],
                    item["filename"],
                    sanitize_prop_val(item["name"]),
                    sanitize_prop_val(item["tag"]),
                    item["repo"],
                ]
            )
        )
    (payload_dir / "catalog.db").write_text("\n".join(cat_lines) + "\n", encoding="utf-8", newline="\n")

    # 3. Write payload/manifest.json
    manifest_out = {
        "suite_name": config["suite_name"],
        "suite_id": config["suite_id"],
        "source_guide": config["source_guide"],
        "build_date_utc": now.strftime("%Y-%m-%dT%H:%M:%SZ"),
        "bundle_fingerprint": fingerprint,
        "total_modules": total_modules,
        "total_apks": total_apks,
        "total_payload_bytes": total_bytes,
        "items": resolved_items,
    }
    (payload_dir / "manifest.json").write_text(json.dumps(manifest_out, indent=2) + "\n", encoding="utf-8", newline="\n")

    # 4. Stamp dynamic version into staged module.prop
    mod_prop_path = stage_dir / "module.prop"
    if mod_prop_path.is_file():
        lines = mod_prop_path.read_text(encoding="utf-8").splitlines()
        new_lines = []
        for line in lines:
            if line.startswith("version="):
                new_lines.append(f"version=v{build_date.replace('-', '.')}-{fingerprint[:7]}")
            elif line.startswith("versionCode="):
                new_lines.append(f"versionCode={version_code}")
            else:
                new_lines.append(line)
        mod_prop_path.write_text("\n".join(new_lines) + "\n", encoding="utf-8", newline="\n")

    # 5. Write auto-generated Release Notes Markdown (with Recent Changes + Upstream Table)
    ani_tag = os.environ.get("ANI_RELEASE_TAG", "latest")
    recent_commits: list[str] = []
    try:
        git_out = subprocess.check_output(
            ["git", "log", "-n", "10", "--pretty=format:- %s (`%h`)"],
            cwd=str(manifest_path.parent),
            stderr=subprocess.DEVNULL,
            text=True,
        ).strip()
        if git_out:
            recent_commits = [line for line in git_out.splitlines() if line.strip()]
    except Exception:
        pass

    rn_lines = [
        f"## {config['suite_name']} — Automated Build (`{build_date}`)",
        "",
        "Single flashable **AROMA-Next-Installer (`ANI`)** ZIP bundling the latest upstream releases of the Modern Root Hiding Stack.",
        "Works in **Custom Recovery (Touch GUI)** and **Magisk / KernelSU / APatch App (Native Volume Key UI)**.",
        "",
        f"- **Build Date (UTC):** `{now.strftime('%Y-%m-%d %H:%M UTC')}`",
        f"- **AROMA-Next-Installer (`ANI`):** `{ani_tag}`",
        f"- **Bundled Items:** `{total_modules}` Root Modules + `{total_apks}` APKs (`{human_size(total_bytes)}` payload)",
        f"- **Bundle Fingerprint:** `{fingerprint}`",
        f"- **Reference Guide:** {config['source_guide']}",
        "",
    ]
    if recent_commits:
        rn_lines.extend(["### Recent Changes", ""] + recent_commits + ["", "See [`CHANGELOG.md`](CHANGELOG.md) for full details.", ""])

    rn_lines.extend(
        [
            "### Bundled Upstream Releases",
            "",
            "| # | Component | Type | Upstream Repo | Version | Asset | Size | SHA-256 (prefix) |",
            "| :---: | :--- | :---: | :--- | :---: | :--- | ---: | :--- |",
        ]
    )
    for idx, item in enumerate(resolved_items, start=1):
        kind = "Module ZIP" if item["type"] == "module" else "APK"
        rn_lines.append(
            f"| {idx} | **{item['name']}** | {kind} | [`{item['repo']}`](https://github.com/{item['repo']}) "
            f"| [`{item['tag']}`]({item['release_url']}) | `{item['asset_name']}` | {human_size(item['size_bytes'])} | `{item['sha256'][:12]}` |"
        )
    rn_lines.extend(
        [
            "",
            "### Flashing",
            "1. Flash `ANI-RootHiding-AIO.zip` in **Magisk / KernelSU / APatch Manager** (Volume Keys UI) **or** in **TWRP / OrangeFox Recovery** (Touch GUI).",
            "2. Choose a Preset (*Recommended Stack*, *Paranoid Banking / Full*, *Minimal Play Integrity*) or pick every layer manually in *Custom Stack Builder*.",
            "3. Reboot once after flashing, then complete post-install steps (TrickyStore keybox/target list, HMA-OSS template, Vector Xposed scopes).",
            "",
            f"<!-- stack-fingerprint: {fingerprint} -->",
            f"<!-- ani-release: {ani_tag} -->",
            f"<!-- upstream-lock: {os.environ.get('UPSTREAM_LOCK', fingerprint)} -->",
        ]
    )
    release_notes_path.parent.mkdir(parents=True, exist_ok=True)
    release_notes_path.write_text("\n".join(rn_lines) + "\n", encoding="utf-8", newline="\n")

    print(
        f"\n[fetch] Staged {len(resolved_items)} items ({total_modules} modules, {total_apks} APKs, "
        f"{human_size(total_bytes)}) into {stage_dir} [fingerprint={fingerprint}]"
    )
    return manifest_out


def main() -> None:
    ap = argparse.ArgumentParser(description="Fetch latest upstream root-hiding modules and stage ANI build dir.")
    ap.add_argument("--manifest", default="modules.json", help="Path to modules.json")
    ap.add_argument("--source-dir", default="module", help="Path to pure ANI module source directory")
    ap.add_argument("--stage-dir", default="build/module", help="Output staging directory for aroma-next-action")
    ap.add_argument("--cache-dir", default="", help="Optional download cache directory")
    ap.add_argument("--release-notes", default="build/release-notes.md", help="Output Markdown release notes path")
    args = ap.parse_args()

    cache_dir = Path(args.cache_dir).resolve() if args.cache_dir else None
    result = build_staging(
        manifest_path=Path(args.manifest).resolve(),
        source_module_dir=Path(args.source_dir).resolve(),
        stage_dir=Path(args.stage_dir).resolve(),
        cache_dir=cache_dir,
        release_notes_path=Path(args.release_notes).resolve(),
    )

    gh_out = os.environ.get("GITHUB_OUTPUT")
    if gh_out:
        with open(gh_out, "a", encoding="utf-8") as f:
            f.write(f"fingerprint={result['bundle_fingerprint']}\n")
            f.write(f"build_date={result['build_date_utc'][:10]}\n")
            f.write(f"total_modules={result['total_modules']}\n")
            f.write(f"total_apks={result['total_apks']}\n")


if __name__ == "__main__":
    main()
