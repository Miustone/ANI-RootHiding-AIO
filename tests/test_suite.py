#!/usr/bin/env python3
"""
Automated Verification Suite for ANI-RootHiding-AIO.
Zero external dependencies (Python 3 stdlib only).

Checks:
  1. modules.json schema & cross-references against aroma-config & review-stack.sh
  2. POSIX sh syntax check (sh -n) & LF checks on all shell scripts
  3. aroma-config structural integrity (balanced if/endif, valid prop/ziptotmp refs)
  4. Live shell simulation of review-stack.sh presets & conflict warnings
  5. Optional full audit of the packaged ANI flashable ZIP (--zip)
"""

from __future__ import annotations

import argparse
import io
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def find_posix_sh() -> str | None:
    for cand in ("sh", "/bin/sh", r"C:\Program Files\Git\bin\sh.exe", r"C:\Program Files\Git\usr\bin\sh.exe"):
        found = shutil.which(cand) or (cand if Path(cand).is_file() else None)
        if found:
            return found
    return None


def test_modules_manifest() -> dict:
    manifest_path = ROOT / "modules.json"
    data = json.loads(manifest_path.read_text(encoding="utf-8"))
    modules = data.get("modules", [])
    assert len(modules) >= 10, f"Expected at least 10 modules, got {len(modules)}"

    ids = set()
    filenames = set()
    orders = []
    for m in modules:
        for req_key in ("id", "name", "layer", "type", "order", "repo", "asset_pattern", "filename", "description"):
            assert req_key in m and m[req_key] != "", f"Missing '{req_key}' in {m}"
        assert m["id"] not in ids, f"Duplicate id: {m['id']}"
        assert m["filename"] not in filenames, f"Duplicate filename: {m['filename']}"
        assert m["type"] in ("module", "apk"), f"Invalid type: {m['type']}"
        assert "/" in m["repo"], f"Invalid GitHub repo: {m['repo']}"
        ids.add(m["id"])
        filenames.add(m["filename"])
        orders.append(int(m["order"]))

    assert orders == sorted(orders), "modules.json entries should be ordered ascending by 'order'"

    # Cross-check against aroma-config and review-stack.sh
    aroma_cfg = (ROOT / "module/META-INF/com/google/android/aroma-config").read_text(encoding="utf-8")
    review_sh = (ROOT / "module/META-INF/com/google/android/aroma/review-stack.sh").read_text(encoding="utf-8")

    for mid in ids:
        assert f'ver_{mid}' in aroma_cfg, f"aroma-config missing version reference ver_{mid}"
        assert f"sel_{mid}=" in review_sh, f"review-stack.sh missing sel_{mid}"

    print(f"[PASS] modules.json schema & cross-references ({len(modules)} components)")
    return data


def test_shell_scripts() -> None:
    sh_bin = find_posix_sh()
    sh_files = sorted((ROOT / "module").rglob("*.sh"))
    assert len(sh_files) >= 5, f"Expected >=5 shell scripts under module/, got {len(sh_files)}"

    for sf in sh_files:
        raw = sf.read_bytes()
        assert b"\r\n" not in raw, f"CRLF detected in {sf}"
        text = raw.decode("utf-8")
        assert not re.search(r"(^|[ \t;|&])\[\[[ \t]", text, re.MULTILINE), f"Bashism '[[' found in POSIX script {sf}"
        if sh_bin:
            res = subprocess.run([sh_bin, "-n", str(sf)], capture_output=True, text=True)
            assert res.returncode == 0, f"POSIX sh -n failed for {sf}:\n{res.stderr}"

    print(f"[PASS] Shell scripts POSIX & LF audit ({len(sh_files)} scripts, sh={sh_bin or 'skipped'})")


def test_aroma_config() -> None:
    cfg_path = ROOT / "module/META-INF/com/google/android/aroma-config"
    raw = cfg_path.read_bytes()
    assert b"\r\n" not in raw, "CRLF detected in aroma-config"
    text = raw.decode("utf-8")

    if_count = len(re.findall(r"(?m)^\s*if\b", text))
    endif_count = len(re.findall(r"(?m)^\s*endif\s*;", text))
    assert if_count == endif_count and if_count > 0, f"Unbalanced if/endif: if={if_count}, endif={endif_count}"

    # Ensure all ziptotmp META-INF files exist in module/
    for src, _dst in re.findall(r'ziptotmp\("([^"]+)",\s*"([^"]+)"\)', text):
        if src.startswith("payload/"):
            continue
        assert (ROOT / "module" / src).is_file(), f"ziptotmp source missing: module/{src}"

    print(f"[PASS] aroma-config structure ({if_count} balanced if/endif blocks)")


def test_review_simulation(manifest: dict) -> None:
    sh_bin = find_posix_sh()
    if not sh_bin:
        print("[SKIP] review-stack.sh simulation (no POSIX sh found)")
        return

    review_sh = ROOT / "module/META-INF/com/google/android/aroma/review-stack.sh"

    with tempfile.TemporaryDirectory() as tmp:
        tdir = Path(tmp)
        # Synthesize catalog.db from modules.json
        lines = ["# order|id|type|layer|filename|name|tag|repo"]
        for m in manifest["modules"]:
            lines.append(f"{m['order']}|{m['id']}|{m['type']}|{m['layer']}|{m['filename']}|{m['name']}|v1.0|{m['repo']}")
        (tdir / "catalog.db").write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")
        (tdir / "env.prop").write_text(
            "is_volkey=1\nis_ksu=0\nis_magisk=1\nhas_susfs=0\nroot_mgr=Magisk\n",
            encoding="utf-8",
            newline="\n",
        )

        env = os.environ.copy()
        env["AROMA_TMP"] = str(tdir).replace("\\", "/")

        # 1. Preset 1 (Recommended on Magisk -> should include KsuWebUI, exclude SUSFS)
        (tdir / "preset.prop").write_text("selected=1\n", encoding="utf-8", newline="\n")
        res = subprocess.run([sh_bin, str(review_sh)], env=env, capture_output=True, text=True)
        assert res.returncode == 0, f"Preset 1 failed: {res.stderr}"
        queue = (tdir / "install_queue.db").read_text(encoding="utf-8")
        assert "|rezygisk|" in queue and "|treatwheel|" in queue and "|ksuwebui|" in queue
        assert "|susfs4ksu|" not in queue
        rprop = (tdir / "review.prop").read_text(encoding="utf-8")
        assert "warn_count=0" in rprop, f"Expected 0 warnings for Preset 1:\n{rprop}"
        assert "auto_cleanup=1" in rprop and "auto_trickystore=1" in rprop and "auto_pif=1" in rprop

        # 2. Preset 2 (Paranoid Banking -> includes Vector + IsolPolicy + SettingsFirewall + VPN Hide)
        (tdir / "preset.prop").write_text("selected=2\n", encoding="utf-8", newline="\n")
        res = subprocess.run([sh_bin, str(review_sh)], env=env, capture_output=True, text=True)
        assert res.returncode == 0, f"Preset 2 failed: {res.stderr}"
        queue2 = (tdir / "install_queue.db").read_text(encoding="utf-8")
        for expected in ("|vector|", "|isolpolicy|", "|settingsfirewall|", "|vpnhide_zygisk|", "|vpnhide_apk|"):
            assert expected in queue2, f"Preset 2 missing {expected}"

        # 3. Preset 4 (Custom with intentional conflict + selective automation toggles)
        (tdir / "preset.prop").write_text("selected=4\n", encoding="utf-8", newline="\n")
        (tdir / "custom_core.prop").write_text(
            "susfs4ksu=1\nzygisk=zygisknext\nhider=treatwheel\nattestation=none\nintegrity=pif_fork\n",
            encoding="utf-8",
            newline="\n",
        )
        (tdir / "custom_extras.prop").write_text(
            "tricky_addon=1\nvbmeta_disguiser=0\nhma_oss=0\nvector=0\nvpnhide_zygisk=0\n"
            "isolpolicy=1\nsettingsfirewall=0\nvpnhide_apk=0\nksuwebui=0\n"
            "auto_cleanup=1\nauto_trickystore=0\nauto_pif=1\nmeta_mode=self_clean\n",
            encoding="utf-8",
            newline="\n",
        )
        res = subprocess.run([sh_bin, str(review_sh)], env=env, capture_output=True, text=True)
        assert res.returncode == 0, f"Preset 4 conflict test failed: {res.stderr}"
        rprop4 = (tdir / "review.prop").read_text(encoding="utf-8")
        m_warn = re.search(r"warn_count=(\d+)", rprop4)
        assert m_warn and int(m_warn.group(1)) >= 4, f"Expected >=4 warnings for intentional conflict:\n{rprop4}"
        assert "meta_mode=self_clean" in rprop4
        assert "auto_cleanup=1" in rprop4 and "auto_trickystore=0" in rprop4 and "auto_pif=1" in rprop4

    print("[PASS] review-stack.sh live simulation (Presets 1, 2, and Custom conflict detection)")


def test_packaged_zip(zip_path: Path, manifest: dict) -> None:
    assert zip_path.is_file(), f"ZIP not found: {zip_path}"
    with zipfile.ZipFile(zip_path, "r") as zf:
        bad = zf.testzip()
        assert bad is None, f"Corrupt entry in {zip_path.name}: {bad}"
        names = set(zf.namelist())

        required_entries = [
            "module.prop",
            "customize.sh",
            "service.sh",
            "action.sh",
            "META-INF/com/google/android/update-binary",
            "META-INF/com/google/android/magisk-installer",
            "META-INF/com/google/android/aroma-mod-lib.sh",
            "META-INF/com/google/android/aroma-config",
            "META-INF/com/google/android/aroma/probe-env.sh",
            "META-INF/com/google/android/aroma/review-stack.sh",
            "META-INF/com/google/android/bin/aroma_installer-arm64",
            "META-INF/com/google/android/bin/aroma_installer-arm32",
            "payload/manifest.prop",
            "payload/catalog.db",
            "payload/manifest.json",
        ]
        for req in required_entries:
            assert req in names, f"Missing required entry in ZIP: {req}"

        # Check Unix LF & executable permissions on key files
        for exec_entry in (
            "META-INF/com/google/android/update-binary",
            "META-INF/com/google/android/magisk-installer",
            "META-INF/com/google/android/bin/aroma_installer-arm64",
            "META-INF/com/google/android/bin/aroma_installer-arm32",
            "customize.sh",
            "service.sh",
            "action.sh",
        ):
            info = zf.getinfo(exec_entry)
            mode = (info.external_attr >> 16) & 0o777
            assert mode & 0o111, f"Missing +x permission on {exec_entry} (mode={oct(mode)})"

        for lf_entry in (
            "module.prop",
            "customize.sh",
            "service.sh",
            "action.sh",
            "META-INF/com/google/android/aroma-config",
            "payload/manifest.prop",
            "payload/catalog.db",
        ):
            assert b"\r\n" not in zf.read(lf_entry), f"CRLF found in packaged {lf_entry}"

        # Verify every single bundled upstream module ZIP & APK inside payload/
        nested_ok = 0
        for m in manifest["modules"]:
            subdir = "modules" if m["type"] == "module" else "apks"
            arc = f"payload/{subdir}/{m['filename']}"
            assert arc in names, f"Missing bundled payload entry: {arc}"
            raw_nested = zf.read(arc)
            with zipfile.ZipFile(io.BytesIO(raw_nested), "r") as nzf:
                nbad = nzf.testzip()
                assert nbad is None, f"Corrupt nested archive {arc}: {nbad}"
            nested_ok += 1

    size_mb = zip_path.stat().st_size / (1024 * 1024)
    print(f"[PASS] Packaged ANI ZIP audit ({zip_path.name}, {size_mb:.2f} MB, {nested_ok} valid nested ZIPs/APKs)")


def main() -> None:
    ap = argparse.ArgumentParser(description="Verify ANI-RootHiding-AIO source & packaged ZIP")
    ap.add_argument("--zip", default="", help="Optional path to packaged flashable ZIP to audit")
    args = ap.parse_args()

    manifest = test_modules_manifest()
    test_shell_scripts()
    test_aroma_config()
    test_review_simulation(manifest)
    if args.zip:
        test_packaged_zip(Path(args.zip).resolve(), manifest)

    print("\nALL CHECKS PASSED.")


if __name__ == "__main__":
    main()
