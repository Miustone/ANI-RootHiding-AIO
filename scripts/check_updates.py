#!/usr/bin/env python3
"""
Upstream Update Checker for Scheduled GitHub Actions.
Zero external dependencies (Python 3 stdlib only).

Checks current upstream tags for every entry in modules.json plus
Miustone/AROMA-Next-Installer, computes a deterministic version-lock hash,
and compares it against the latest GitHub Release body of this repository.
Emits changed=true|false into GITHUB_OUTPUT so scheduled CI builds only
publish a new release when at least one upstream component has updated.
"""

from __future__ import annotations

import argparse
import hashlib
import json
import os
import re
import urllib.error
from pathlib import Path

from fetch_modules import ReleaseResolver, gh_get_json

ANI_REPO = "Miustone/AROMA-Next-Installer"


def get_latest_published_lock(repo: str) -> str:
    if not repo:
        return ""
    try:
        rels = gh_get_json(f"https://api.github.com/repos/{repo}/releases?per_page=5")
    except urllib.error.HTTPError as e:
        if e.code == 404:
            return ""
        raise
    for rel in rels:
        body = rel.get("body") or ""
        m = re.search(r"<!--\s*upstream-lock:\s*([0-9a-f]+)\s*-->", body)
        if m:
            return m.group(1)
    return ""


def main() -> None:
    ap = argparse.ArgumentParser(description="Check if upstream root-hiding modules or ANI changed.")
    ap.add_argument("--manifest", default="modules.json")
    ap.add_argument("--repo", default=os.environ.get("GITHUB_REPOSITORY", ""))
    ap.add_argument("--force", default="false")
    args = ap.parse_args()

    config = json.loads(Path(args.manifest).read_text(encoding="utf-8"))
    modules = sorted(config["modules"], key=lambda m: (int(m["order"]), m["id"]))

    resolver = ReleaseResolver()
    h = hashlib.sha256()

    ani_rel = gh_get_json(f"https://api.github.com/repos/{ANI_REPO}/releases/latest")
    ani_tag = ani_rel.get("tag_name", "unknown")
    h.update(f"ANI|{ANI_REPO}|{ani_tag}\n".encode("utf-8"))
    print(f"[check] {'AROMA-Next-Installer':<22} {ani_tag}")

    for entry in modules:
        rel, asset = resolver.resolve(
            entry["repo"],
            entry["asset_pattern"],
            bool(entry.get("include_prereleases", False)),
        )
        tag = rel.get("tag_name", "unknown")
        asset_name = asset["name"]
        h.update(f"{entry['id']}|{entry['repo']}|{tag}|{asset_name}\n".encode("utf-8"))
        print(f"[check] {entry['id']:<22} {tag:<16} ({asset_name})")

    upstream_lock = h.hexdigest()[:16]
    published_lock = get_latest_published_lock(args.repo)
    force = args.force.strip().lower() in ("1", "true", "yes")
    changed = force or (upstream_lock != published_lock)

    print(f"\n[check] upstream_lock={upstream_lock} published_lock={published_lock or 'none'} changed={changed}")

    gh_out = os.environ.get("GITHUB_OUTPUT")
    if gh_out:
        with open(gh_out, "a", encoding="utf-8") as f:
            f.write(f"upstream_lock={upstream_lock}\n")
            f.write(f"ani_tag={ani_tag}\n")
            f.write(f"changed={'true' if changed else 'false'}\n")


if __name__ == "__main__":
    main()
