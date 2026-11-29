# Modern Root Hiding Suite (`RootHiding-ANI`)

> **All-in-One AROMA-Next-Installer (`ANI`)** repository that dynamically fetches the latest upstream releases of the **Modern Root Hiding Stack** and packages them — together with **[AROMA-Next-Installer (`ANI`)](https://github.com/Miustone/AROMA-Next-Installer)** via **[`Miustone/aroma-next-action@v1`](https://github.com/Miustone/aroma-next-action)** — into **one single flashable ZIP**.

**Zero third-party ZIPs, zero APKs, and zero ANI binaries are committed to Git.**
GitHub Actions automatically checks upstream repositories daily, downloads fresh releases on the fly, verifies every archive, packages a single universal flashable ZIP, and publishes an updated GitHub Release with full SHA-256 checksums and version matrix.

Inspired by the XDA guide:
*[GUIDE] Modern root hiding: when the app plays dirty, you play dirtier* (`xdaforums.com/t/4788494`).

---

## Highlights

- **One Single Flashable ZIP** — works identically in:
  - **Custom Recovery (`BOOTMODE=0`)**: 60–120Hz Material 3 You Touch GUI (TWRP / OrangeFox / AERA)
  - **Magisk / KernelSU / KSU Next / APatch App (`BOOTMODE=1`)**: ANI's native C Volume Key Selector
- **Zero-Bloat Git Repository**:
  - `scripts/fetch_modules.py` fetches every upstream module & APK from official GitHub Releases during CI
  - `Miustone/aroma-next-action@v1` injects the latest ANI binaries (`arm64` + `arm32`) & UI assets dynamically
  - Daily scheduled GitHub Action (`04:00 UTC`) only cuts a new build when an upstream release or ANI actually changed
- **1-Tap Presets + Full Custom Stack Builder**:
  1. **Recommended Modern Stack** — `ReZygisk` + `Treat Wheel` + `TrickyStore OSS` + `Tricky Addon` + `Play Integrity Fork` + `VBMeta Disguiser` + `HMA-OSS` *(+ auto `SUSFS` if SUSFS GKI kernel detected, + auto `KsuWebUI` on Magisk)*
  2. **Paranoid Banking / Full Stack** — Recommended + `Vector (LSPosed)` + `IsolPolicy` + `SettingsFirewall` + `VPN Hide (Zygisk + App)`
  3. **Minimal Play Integrity** — `ReZygisk` + `TrickyStore OSS` + `Tricky Addon` + `Play Integrity Fork`
  4. **Custom Stack Builder** — Hand-pick every single layer & mutually exclusive alternative (`ReZygisk` vs `Zygisk Next`, `Treat Wheel` vs `NoHello`, `TrickyStore OSS` vs `TrickyStore`, `PIF Fork` vs `PIF Inject`)
- **Strict Dependency Ordering & Live Compatibility Warnings** — prevents accidental conflicts and warns if e.g. `Treat Wheel` is chosen without `ReZygisk` or `SUSFS` without a SUSFS kernel.
- **Automatic APK Handling** — installs selected Xposed/WebUI APKs live via `pm install -r -S` when flashed in a Root Manager app, or stages them via a one-shot `service.sh` for automatic first-boot installation when flashed in Recovery.
- **Zero Residual Bloat** — strips all temporary payload ZIPs and `META-INF/` after flashing; optional self-removal mode if you want zero extra meta-module left behind.

---

## Bundled Upstream Stack (`modules.json`)

Every version number shown inside the ANI installer UI is populated dynamically at build time from `payload/manifest.prop`:

| Layer | Component | Type | Upstream Repository |
| :--- | :--- | :---: | :--- |
| **1. Kernel Stealth** | SUSFS for KernelSU *(GKI SUSFS only)* | Module | [`sidex15/susfs4ksu-module`](https://github.com/sidex15/susfs4ksu-module) |
| **2. Zygisk** | ReZygisk *(Recommended)* | Module | [`PerformanC/ReZygisk`](https://github.com/PerformanC/ReZygisk) |
| **2. Zygisk (Alt)** | Zygisk Next | Module | [`Dr-TSNG/ZygiskNext`](https://github.com/Dr-TSNG/ZygiskNext) |
| **3. Root Hider** | Treat Wheel *(for ReZygisk)* | Module | [`PerformanC/Treat-Wheel-Zygisk`](https://github.com/PerformanC/Treat-Wheel-Zygisk) |
| **3. Root Hider (Alt)** | NoHello | Module | [`MhmRdd/NoHello`](https://github.com/MhmRdd/NoHello) |
| **4a. Attestation** | TrickyStore OSS *(Recommended)* | Module | [`beakthoven/TrickyStoreOSS`](https://github.com/beakthoven/TrickyStoreOSS) |
| **4a. Attestation (Alt)** | TrickyStore Official | Module | [`5ec1cff/TrickyStore`](https://github.com/5ec1cff/TrickyStore) |
| **4b. Attestation UI** | Tricky Addon (WebUI) | Module | [`KOWX712/Tricky-Addon-Update-Target-List`](https://github.com/KOWX712/Tricky-Addon-Update-Target-List) |
| **4c. Play Integrity** | Play Integrity Fork *(osm0sis)* | Module | [`osm0sis/PlayIntegrityFork`](https://github.com/osm0sis/PlayIntegrityFork) |
| **4c. Play Integrity (Alt)** | Play Integrity Fix *(KOWX712)* | Module | [`KOWX712/PlayIntegrityFix`](https://github.com/KOWX712/PlayIntegrityFix) |
| **4d. Boot State** | VBMeta Disguiser | Module | [`Astoritin/VBMetaDisguiser`](https://github.com/Astoritin/VBMetaDisguiser) |
| **5. App Visibility** | HideMyApplist-OSS (Zygisk) | Module | [`frknkrc44/HMA-OSS`](https://github.com/frknkrc44/HMA-OSS) |
| **5. Hooking** | Vector (LSPosed Successor) | Module | [`JingMatrix/Vector`](https://github.com/JingMatrix/Vector) |
| **5. Network** | VPN Hide (Zygisk Core) | Module | [`okhsunrog/vpnhide`](https://github.com/okhsunrog/vpnhide) |
| **6. Xposed APK** | IsolPolicy | APK | [`MhmRdd/Isolation-Policy`](https://github.com/MhmRdd/Isolation-Policy) |
| **6. Xposed APK** | SettingsFirewall | APK | [`canyie/SettingsFirewall`](https://github.com/canyie/SettingsFirewall) |
| **6. Xposed APK** | VPN Hide Manager | APK | [`okhsunrog/vpnhide`](https://github.com/okhsunrog/vpnhide) |
| **6. Utility APK** | KsuWebUI Standalone *(for Magisk)* | APK | [`5ec1cff/KsuWebUIStandalone`](https://github.com/5ec1cff/KsuWebUIStandalone) |

Want to add, remove, or swap a module? Edit [`modules.json`](modules.json) (and add its checkbox/radio entry to `module/META-INF/com/google/android/aroma-config` + `review-stack.sh`), push to `main`, and GitHub Actions automatically builds a fresh ZIP!

---

## How the Zero-Bloat CI Pipeline Works

```text
  Git Repo (~12 pure text files)       Upstream GitHub Releases (18 items)
  ├─ modules.json                      ├─ PerformanC/ReZygisk, Treat-Wheel
  ├─ module/META-INF/.../aroma-config  ├─ beakthoven/TrickyStoreOSS, osm0sis/PIF
  ├─ module/customize.sh               ├─ frknkrc44/HMA-OSS, JingMatrix/Vector, ...
  └─ scripts/fetch_modules.py          └─ + Miustone/AROMA-Next-Installer (ANI)
                   │                                     │
                   └──────────► GitHub Actions ◄─────────┘
                                 1. check_updates.py (skip if unchanged on cron)
                                 2. fetch_modules.py -> build/module/payload/
                                 3. Miustone/aroma-next-action@v1
                                 4. tests/test_suite.py
                                 5. Publish dist/RootHiding-Suite-ANI.zip + SHA256SUMS.txt
```

---

## Building Locally

Requires **Python 3.10+** (standard library only, no `pip install` needed):

```bash
# 1. Fetch all upstream modules & APKs into build/module/
python3 scripts/fetch_modules.py --cache-dir build/cache

# 2. (Optional) Download Miustone/aroma-next-action packager locally and build the final ZIP
curl -sL https://raw.githubusercontent.com/Miustone/aroma-next-action/main/scripts/package.py -o build/ani_package.py
python3 build/ani_package.py \
  --source-dir build/module \
  --template magisk \
  --aroma-version latest \
  --architectures arm64,arm32 \
  --output-zip dist/RootHiding-Suite-ANI.zip

# 3. Verify everything
python3 tests/test_suite.py --zip dist/RootHiding-Suite-ANI.zip
```

*(Set `GITHUB_TOKEN` in your environment if you run local builds repeatedly to avoid GitHub's 60 req/hr unauthenticated API limit.)*

---

## Post-Flash Quick Checklist

Flashing the ZIP installs and orders all modules/APKs automatically. After rebooting once, complete these configuration steps (which are device/app-specific and cannot be hardcoded):

1. **Root Manager (Magisk / KSU / APatch):**
   - Disable Magisk's built-in Zygisk if you flashed `ReZygisk` or `Zygisk Next`.
   - With **Treat Wheel**, leave *Enforce DenyList* **OFF**, and add your target banking/sensitive apps to the DenyList (or rely on KernelSU unmount).
2. **TrickyStore & Play Integrity:**
   - Open **Tricky Addon WebUI** (directly in KernelSU/APatch, or via **KsuWebUI Standalone** on Magisk).
   - Select your target apps (`target.txt`), set Security Patch date, and import a valid `keybox.xml` if Strong Integrity is required.
   - Run Play Integrity Fork's Action button if you need a fresh fingerprint (`pif.json`).
3. **HMA-OSS & Vector (if installed):**
   - Create a Blacklist template in **HMA-OSS** hiding root managers/modding tools and apply it to sensitive apps.
   - In **Vector (LSPosed)**, enable scopes (typically *System Framework*) for `IsolPolicy`, `SettingsFirewall`, and `VPN Hide`.
4. **Clear Cache / App Data** of any banking app that previously detected root before testing again.

---

## License

Apache License 2.0 — see [`LICENSE`](LICENSE).
All third-party modules and APKs fetched dynamically during CI remain under their respective upstream authors' licenses.
