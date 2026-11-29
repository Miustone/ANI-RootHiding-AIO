# Changelog

All notable changes to **Modern Root Hiding Suite (`RootHiding-ANI`)** are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Individual bundled module versions are generated dynamically on every automated GitHub Release inside `manifest.json` and the Release Notes table.

---

## [1.0.0] - 2026-11-29

### Added
- **Zero-Bloat AROMA-Next-Installer (`ANI`) Architecture:**
  - Declarative [`modules.json`](modules.json) manifest tracking all 18 official upstream releases (14 Root Modules + 4 Companion/Xposed APKs) of the Modern Root Hiding Stack.
  - Zero-dependency Python fetcher ([`scripts/fetch_modules.py`](scripts/fetch_modules.py)) resolving latest GitHub releases (with prerelease fallback for Canary-only projects like `JingMatrix/Vector`), validating archive integrity (`zipfile.testzip()`), computing SHA-256 digests, and generating live `manifest.prop`, `catalog.db`, `manifest.json`, and Release Notes.
  - Upstream update checker ([`scripts/check_updates.py`](scripts/check_updates.py)) hashing all upstream tags + `Miustone/AROMA-Next-Installer` so daily scheduled CI runs only publish a new build when an upstream component has actually updated.
  - Automated GitHub Actions pipeline ([`.github/workflows/build-and-release.yml`](.github/workflows/build-and-release.yml)) integrating **`Miustone/aroma-next-action@v1`** (`template: magisk`, `arm64,arm32`).
- **Single-Source Dual-Mode Installer UI (`aroma-config`):**
  - Works seamlessly in **Custom Recovery (`BOOTMODE=0` Touch GUI)** and **Magisk / KernelSU / KSU Next / APatch App (`BOOTMODE=1` Native Volume Key Selector)**.
  - Live environment probe ([`probe-env.sh`](module/META-INF/com/google/android/aroma/probe-env.sh)) detecting root manager, SUSFS GKI kernel support, Android version, architecture, and installed module count.
  - 3 curated 1-tap Presets (*Recommended Modern Stack*, *Paranoid Banking / Full*, *Minimal Play Integrity*), a 2-page scrollable **Custom Stack Builder** (`form()`), and an AROMA Filemanager shortcut in Recovery.
  - Dependency resolver & compatibility warning engine ([`review-stack.sh`](module/META-INF/com/google/android/aroma/review-stack.sh)) flagging missing prerequisites (e.g. Treat Wheel without ReZygisk, SUSFS without SUSFS kernel, Xposed APKs without Vector).
- **Full Post-Install Automation (`customize.sh` & `service.sh`):**
  - Automatic cleanup of conflicting legacy modules (`zygisksu`/`rezygisk`, `shamiko`/`zygisk-assistant`/`nohello`/`treat_wheel`, `zygisk_lsposed`/`riru_lsposed`, `oh_my_keymint`/`teesim`) plus Magisk SQLite toggle adjustments (`zygisk=0`, `denylist=0`).
  - Non-destructive TrickyStore base configuration (`/data/adb/tricky_store/target.txt` seeded with GMS/GSF/Play Store, `security_patch.txt`, and Tricky Addon `security_patch_auto_config`).
  - First-boot one-shot Play Integrity fingerprint fetch (`autopif4.sh -m` / `autopif.sh` / `MMRL=true action.sh`) once network connectivity is available.
  - Automatic Recovery-mode staging (`staged_modules/` and `staged_apks/`) so APKs and `BOOTMODE=true`-only modules install cleanly on first boot.
  - Root Manager **Action** status dashboard ([`action.sh`](module/action.sh)) + optional self-removal mode for zero residual meta-module footprint.
- **Verification & Documentation:**
  - Automated verification suite ([`tests/test_suite.py`](tests/test_suite.py)) covering manifest cross-checks, POSIX `sh -n` + LF auditing, `aroma-config` validation, live `review-stack.sh` preset/conflict simulations, and full packaged ZIP + nested archive audits.
  - Complete [`README.md`](README.md), [`CHANGELOG.md`](CHANGELOG.md), and ready-to-post [`XDA_THREAD.md`](XDA_THREAD.md) BBCode template with full developer credits.
