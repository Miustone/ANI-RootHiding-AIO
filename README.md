# Modern Root Hiding Suite (`ANI-RootHiding-AIO`)

> [!IMPORTANT]
> **🚀 FULL TOUCH GUI EVERYWHERE — Bye-bye Volume-Key menus! (`ANI V26.12-RC4`)**
> Flash **ANY** ANI ZIP (Modules, AnyKernel3 Kernels, `ANI-RootHiding-AIO.zip`, Demo, ANF Filemanager, DFE+RO2RW) directly inside **Magisk, KernelSU & APatch Manager** or **Custom Recovery** — opens the **exact same 60–120Hz Material 3 Touch GUI + Stereo Speaker Audio**, with **1-Tap Recovery Handover** (`openrecoveryscript` + preset replay) for live partition writes! *(Automatic Volume-Key fallback on Android <10 / headless)*

> **One Single Flashable ZIP** for the entire **Modern Root Hiding Stack** — powered by **[AROMA-Next-Installer (`ANI`)](https://github.com/Miustone/AROMA-Next-Installer)** and **[`Miustone/aroma-next-action@v1`](https://github.com/Miustone/aroma-next-action)**.
>
> **[Download Latest Release (`ANI-RootHiding-AIO.zip`)](https://github.com/Miustone/ANI-RootHiding-AIO/releases/latest)**
>
> **Zero third-party ZIPs, zero APKs, and zero ANI binaries are committed to Git.**
> GitHub Actions automatically checks every upstream repository daily, fetches fresh official releases on the fly, verifies every archive, packages one universal flashable ZIP, and publishes updated Releases with SHA-256 checksums.

Inspired by the XDA Forums guide:
**[GUIDE] Modern root hiding: when the app plays dirty, you play dirtier** (`xdaforums.com/t/4788494`).

---

## Screenshots (Pixel 7 Pro — AROMA-Next AMOLED Touch GUI)

<p align="center">
  <img src="docs/screenshots/01-welcome.png" width="30%" alt="Welcome & Live Device Probe" />
  <img src="docs/screenshots/02-presets.png" width="30%" alt="Preset Selection Menu" />
  <img src="docs/screenshots/03-review-recommended.png" width="30%" alt="Recommended Stack Review" />
</p>
<p align="center">
  <img src="docs/screenshots/04-review-paranoid.png" width="30%" alt="Paranoid Banking Stack Review" />
  <img src="docs/screenshots/05-custom-builder.png" width="30%" alt="Custom Stack Builder" />
  <img src="docs/screenshots/06-complete.png" width="30%" alt="Installation Complete & Checklist" />
</p>

---

## Key Features

- **Single Universal Flashable ZIP — Full Touch GUI Everywhere (`BOOTMODE=0` & `BOOTMODE=1`):**
  - **Magisk / KernelSU / KSU Next / APatch Manager (`BOOTMODE=1` — Android 10–17+):** Launches the **full 60–120Hz Material 3 You Touch GUI + Stereo Speaker Audio** directly over your Android screen via **`ANI V26.12-RC4`** (bye-bye mandatory Volume-Key menus — with automatic native C Volume Key Selector fallback on Android <10 / headless)!
  - **Custom Recovery (TWRP / OrangeFox / AERA — `BOOTMODE=0`):** Identical 60–120Hz Material 3 You Touch GUI + built-in **AROMA-Next-Filemanager (`ANF`)** shortcut for `/data/adb/modules`.
- **Zero-Bloat Auto-Updating CI Pipeline:**
  - Only pure source scripts & [`modules.json`](modules.json) live in Git.
  - Scheduled daily GitHub Actions (`04:00 UTC`) compare every upstream release tag + `AROMA-Next-Installer` tag and rebuild **only when something upstream actually changed**.
  - Live version tags are written into `payload/manifest.prop` at build time so the installer UI always displays the exact bundled version of every module.
- **1-Tap Presets + Full Custom Stack Builder:**
  1. **Recommended Modern Stack** — `ReZygisk` + `Treat Wheel` + `TrickyStore OSS` + `Tricky Addon` + `Play Integrity Fork` + `VBMeta Disguiser` + `HMA-OSS` *(+ auto `SUSFS` if a SUSFS GKI kernel is detected, + auto `KsuWebUI` on Magisk)*
  2. **Paranoid Banking / Full Stack** — Recommended + `Vector (LSPosed)` + `IsolPolicy` + `SettingsFirewall` + `VPN Hide (Zygisk + Manager APK)`
  3. **Minimal Play Integrity** — `ReZygisk` + `TrickyStore OSS` + `Tricky Addon` + `Play Integrity Fork`
  4. **Custom Stack Builder** — Hand-pick every single layer and mutually exclusive alternative (`ReZygisk` vs `Zygisk Next`, `Treat Wheel` vs `NoHello`, `TrickyStore OSS` vs `TrickyStore`, `PIF Fork` vs `PIF Inject`) with real-time compatibility warnings.
- **Built-In Post-Install Automation (all toggleable in Custom Mode, ON by default in Presets):**
  - **Auto-Cleanup of Conflicting Modules & Magisk Toggles:** Marks superseded/conflicting modules (`zygisksu` vs `rezygisk`, `shamiko`/`zygisk-assistant`/`nohello` vs `treat_wheel`, `zygisk_lsposed`/`riru_lsposed` vs `zygisk_vector`, `oh_my_keymint`/`teesim` vs `tricky_store`) for clean removal and automatically sets Magisk `zygisk=0` and `denylist=0` (Enforce DenyList OFF) when appropriate.
  - **TrickyStore Base Seeding (Non-Destructive):** Creates `/data/adb/tricky_store/`, ensures core Google packages (`com.google.android.gms`, `com.google.android.gsf`, `com.android.vending`) are present in `target.txt` without touching existing user entries, writes `security_patch.txt`, and enables Tricky Addon's `security_patch_auto_config`.
  - **First-Boot Auto-PIF Fingerprint Fetch:** Runs `autopif4.sh -m` / `autopif.sh` / `action.sh` once after the first online boot so Play Integrity has a fresh fingerprint automatically.
  - **Recovery-Safe Module & APK Staging:** If flashed in Recovery (`BOOTMODE=0`), any APK or `BOOTMODE=true`-only module (such as `TrickyStoreOSS`) is automatically staged and installed cleanly on first boot via [`service.sh`](module/service.sh).
  - **Zero Residual Bloat:** Strips `payload/` and `META-INF/` after installation. Includes a lightweight [`action.sh`](module/action.sh) stack status checker — or choose **Self-Remove After Boot** for zero extra module footprint.

---

## Bundled Stack & Credits

All upstream modules and APKs are downloaded unmodified from their official GitHub Releases during CI and remain the work of their respective authors:

| Layer | Component | Type | Upstream Repository | Author / Maintainer |
| :--- | :--- | :---: | :--- | :--- |
| **1. Kernel Stealth** | SUSFS for KernelSU *(GKI SUSFS only)* | Module | [`sidex15/susfs4ksu-module`](https://github.com/sidex15/susfs4ksu-module) | **sidex15** & **simonpunk** |
| **2. Zygisk** | ReZygisk *(Recommended)* | Module | [`PerformanC/ReZygisk`](https://github.com/PerformanC/ReZygisk) | **The PerformanC Organization** |
| **2. Zygisk (Alt)** | Zygisk Next | Module | [`Dr-TSNG/ZygiskNext`](https://github.com/Dr-TSNG/ZygiskNext) | **Dr-TSNG / LSPosed Developers** |
| **3. Root Hider** | Treat Wheel *(for ReZygisk)* | Module | [`PerformanC/Treat-Wheel-Zygisk`](https://github.com/PerformanC/Treat-Wheel-Zygisk) | **ThePedroo** & **PerformanC** |
| **3. Root Hider (Alt)** | NoHello | Module | [`MhmRdd/NoHello`](https://github.com/MhmRdd/NoHello) | **MhmRdd** |
| **4a. Attestation** | TrickyStore OSS *(Recommended)* | Module | [`beakthoven/TrickyStoreOSS`](https://github.com/beakthoven/TrickyStoreOSS) | **beakthoven** |
| **4a. Attestation (Alt)** | TrickyStore Official | Module | [`5ec1cff/TrickyStore`](https://github.com/5ec1cff/TrickyStore) | **5ec1cff**, **aviraxp** & **Cyberenchanter** |
| **4b. Attestation UI** | Tricky Addon (WebUI) | Module | [`KOWX712/Tricky-Addon-Update-Target-List`](https://github.com/KOWX712/Tricky-Addon-Update-Target-List) | **KOWX712** |
| **4c. Play Integrity** | Play Integrity Fork | Module | [`osm0sis/PlayIntegrityFork`](https://github.com/osm0sis/PlayIntegrityFork) | **osm0sis** & **chiteroman** |
| **4c. Play Integrity (Alt)** | Play Integrity Fix (`inject_s`) | Module | [`KOWX712/PlayIntegrityFix`](https://github.com/KOWX712/PlayIntegrityFix) | **KOWX712** & **chiteroman** |
| **4d. Boot State** | VBMeta Disguiser | Module | [`Astoritin/VBMetaDisguiser`](https://github.com/Astoritin/VBMetaDisguiser) | **Astoritin** |
| **5. App Visibility** | HideMyApplist-OSS (Zygisk) | Module | [`frknkrc44/HMA-OSS`](https://github.com/frknkrc44/HMA-OSS) | **frknkrc44** *(fork of Dr-TSNG's HMA)* |
| **5. Hooking** | Vector (LSPosed Successor) | Module | [`JingMatrix/Vector`](https://github.com/JingMatrix/Vector) | **JingMatrix** & **LSPosed Developers** |
| **5. Network** | VPN Hide (Zygisk Core) | Module | [`okhsunrog/vpnhide`](https://github.com/okhsunrog/vpnhide) | **okhsunrog** |
| **6. Xposed APK** | IsolPolicy | APK | [`MhmRdd/Isolation-Policy`](https://github.com/MhmRdd/Isolation-Policy) | **MhmRdd** |
| **6. Xposed APK** | SettingsFirewall | APK | [`canyie/SettingsFirewall`](https://github.com/canyie/SettingsFirewall) | **canyie** |
| **6. Xposed APK** | VPN Hide Manager | APK | [`okhsunrog/vpnhide`](https://github.com/okhsunrog/vpnhide) | **okhsunrog** |
| **6. Utility APK** | KsuWebUI Standalone *(for Magisk)* | APK | [`5ec1cff/KsuWebUIStandalone`](https://github.com/5ec1cff/KsuWebUIStandalone) | **5ec1cff** |

### Installer Engine & Ecosystem Credits

- **[Miustone](https://github.com/Miustone)** — Creator of **[AROMA-Next-Installer (`ANI`)](https://github.com/Miustone/AROMA-Next-Installer)**, **AROMA-Next-Filemanager (`ANF`)**, and **[`aroma-next-action`](https://github.com/Miustone/aroma-next-action)**.
- **Ahmad Amarullah (`amarullz`)** — Original creator of AROMA Installer.
- **XDA Forums Community & Author of Thread `4788494`** — For compiling and maintaining *[GUIDE] Modern root hiding: when the app plays dirty, you play dirtier*.

---

## Automated vs. Manual Steps

### Handled Automatically by `ANI-RootHiding-AIO`
- Fetching the latest upstream releases & building one verified flashable ZIP
- Probing root manager (Magisk / KernelSU / APatch) and SUSFS kernel support
- Cleaning up conflicting legacy modules (`Shamiko`, `ZygiskNext`/`ReZygisk`, `LSPosed`, `oh_my_keymint`, `teesim`)
- Adjusting Magisk built-in Zygisk (`OFF`) & Enforce DenyList (`OFF` for Treat Wheel / NoHello)
- Installing all selected modules in strict dependency order + live/first-boot APK installation
- Seeding `/data/adb/tricky_store/target.txt` (GMS, GSF, Play Store) & `security_patch.txt` + Tricky Addon auto-config
- Running the initial Play Integrity fingerprint fetch (`autopif4.sh` / `autopif.sh`) on first online boot

### Remaining User-Specific Steps (After Reboot)
1. **Add your sensitive/banking apps** to your Root Manager DenyList (Magisk) or keep *Unmount by default* enabled (KernelSU / APatch), and select them in **Tricky Addon WebUI** *(or KsuWebUI on Magisk)*.
2. **Import a valid `keybox.xml`** in **Tricky Addon WebUI** if you need **Strong Integrity** *(valid keyboxes cannot be bundled in a public ZIP as Google revokes public keyboxes quickly)*.
3. **Configure HMA-OSS** with a Blacklist template hiding your root/mod apps from your chosen banking apps.
4. **If you chose the Paranoid / Full preset:** enable **IsolPolicy**, **SettingsFirewall**, and **VPN Hide** inside **Vector (LSPosed)** and assign their scopes (*System Framework* + target apps).
5. **Clear app data / cache** of any banking app that previously cached a root detection before re-testing.

---

## How the Zero-Bloat CI Pipeline Works

```text
  Tiny Git Repo (~16 pure text files)     Official Upstream GitHub Releases (18 items)
  ├─ modules.json                         ├─ PerformanC (ReZygisk, Treat Wheel)
  ├─ module/META-INF/.../aroma-config     ├─ beakthoven (TrickyStoreOSS), osm0sis (PIF)
  ├─ module/customize.sh & service.sh     ├─ frknkrc44 (HMA-OSS), JingMatrix (Vector), ...
  └─ scripts/fetch_modules.py             └─ + Miustone/AROMA-Next-Installer (ANI)
                   │                                         │
                   └────────────► GitHub Actions ◄───────────┘
                                   1. check_updates.py (skip cron if nothing changed)
                                   2. fetch_modules.py -> build/module/payload/
                                   3. Miustone/aroma-next-action@v1
                                   4. tests/test_suite.py (POSIX + ZIP + nested audit)
                                   5. Publish dist/ANI-RootHiding-AIO.zip + SHA256SUMS
```

---

## Building Locally

Requires **Python 3.10+** (standard library only — zero `pip` dependencies):

```bash
# 1. Fetch all upstream modules & APKs into build/module/
python3 scripts/fetch_modules.py --cache-dir build/cache

# 2. Fetch Miustone/aroma-next-action packager and build the final ZIP
curl -sL https://raw.githubusercontent.com/Miustone/aroma-next-action/main/scripts/package.py -o build/ani_package.py
python3 build/ani_package.py \
  --source-dir build/module \
  --template magisk \
  --aroma-version latest \
  --architectures arm64,arm32 \
  --output-zip dist/ANI-RootHiding-AIO.zip

# 3. Run full automated test & ZIP audit suite
python3 tests/test_suite.py --zip dist/ANI-RootHiding-AIO.zip
```

*(Set `GITHUB_TOKEN` in your shell to avoid GitHub's 60 req/hr unauthenticated API limit.)*

---

## Documentation & Templates

- [`CHANGELOG.md`](CHANGELOG.md) — Project changelog & release history
- [`XDA_THREAD.md`](XDA_THREAD.md) — Ready-to-post XDA Forums BBCode OP template with full credits
- [`modules.json`](modules.json) — Declarative upstream module manifest

## License

Licensed under the **Apache License 2.0** — see [`LICENSE`](LICENSE).
All third-party modules and APKs dynamically bundled at build time remain subject to their respective upstream open-source or distribution licenses.
