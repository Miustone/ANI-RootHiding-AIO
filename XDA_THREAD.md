[CENTER]
[SIZE=6][B]Modern Root Hiding Suite (AROMA-Next Edition)[/B][/SIZE]
[SIZE=4][I]One Single Auto-Updated Flashable ZIP for the Entire Modern Root Hiding Stack[/I][/SIZE]

[B]Magisk • KernelSU / KSU Next • APatch • Custom Recovery (TWRP / OrangeFox / AERA)[/B]
[B]Powered by [URL='https://github.com/Miustone/AROMA-Next-Installer']AROMA-Next-Installer (ANI)[/URL] & [URL='https://github.com/Miustone/aroma-next-action']aroma-next-action[/URL][/B]
[/CENTER]

[HR][/HR]

[CENTER][SIZE=4][B][COLOR=#E67E22]🚀 FULL TOUCH GUI EVERYWHERE — Bye-bye Volume-Key menus! (ANI V26.12-RC4)[/COLOR][/B][/SIZE][/CENTER]
Flash [B]ANY[/B] ANI ZIP (Modules, AnyKernel3 Kernels, [ICODE]ANI-RootHiding-AIO.zip[/ICODE], Demo, ANF Filemanager, DFE+RO2RW) directly inside [B]Magisk, KernelSU, KSU Next & APatch Manager[/B] or [B]Custom Recovery[/B] — opens the [B]exact same 60–120Hz Material 3 Touch GUI + Stereo Speaker Audio[/B], with [B]1-Tap Recovery Handover[/B] ([ICODE]openrecoveryscript[/ICODE] + preset replay) for live partition writes! [I](Automatic Volume-Key fallback on Android <10 / headless.)[/I]

[HR][/HR]

[SIZE=5][B]Introduction[/B][/SIZE]

Setting up modern root hiding on Android 12–16+ has turned into a painful chore: tracking down a dozen GitHub repos, grabbing the right ZIPs and APKs, keeping track of which modules conflict, flashing everything in the right order, cleaning up old modules, toggling Magisk settings, seeding TrickyStore, and repeating the whole dance every time an upstream module updates.

Inspired by the fantastic XDA guide [URL='https://xdaforums.com/t/guide-modern-root-hiding-when-the-app-plays-dirty-you-play-dirtier.4788494/'][B][GUIDE] Modern root hiding: when the app plays dirty, you play dirtier[/B][/URL], [B]Modern Root Hiding Suite (`ANI-RootHiding-AIO`)[/B] packages the entire modern root-hiding ecosystem into [B]one single interactive AROMA-Next flashable ZIP[/B].

[B]Zero-Bloat & Always Up To Date:[/B]
There are [B]zero[/B] third-party binaries, ZIPs, or APKs stored in the Git repository. A daily GitHub Actions workflow checks all 18 upstream repositories + AROMA-Next-Installer, fetches fresh official releases directly from their original developers, verifies every archive's integrity, bundles them with [ICODE]Miustone/aroma-next-action@v1[/ICODE], runs an automated audit suite, and publishes a new release whenever anything upstream changes!

[HR][/HR]

[SIZE=5][B]Screenshots[/B][/SIZE]

[SPOILER="Click to view AROMA-Next Touch GUI Screenshots (Pixel 7 Pro, Android 17)"]
[CENTER]
[IMG width="260px"]https://raw.githubusercontent.com/Miustone/ANI-RootHiding-AIO/main/docs/screenshots/01-welcome.png[/IMG] [IMG width="260px"]https://raw.githubusercontent.com/Miustone/ANI-RootHiding-AIO/main/docs/screenshots/02-presets.png[/IMG] [IMG width="260px"]https://raw.githubusercontent.com/Miustone/ANI-RootHiding-AIO/main/docs/screenshots/03-review-recommended.png[/IMG]

[IMG width="260px"]https://raw.githubusercontent.com/Miustone/ANI-RootHiding-AIO/main/docs/screenshots/04-review-paranoid.png[/IMG] [IMG width="260px"]https://raw.githubusercontent.com/Miustone/ANI-RootHiding-AIO/main/docs/screenshots/05-custom-builder.png[/IMG] [IMG width="260px"]https://raw.githubusercontent.com/Miustone/ANI-RootHiding-AIO/main/docs/screenshots/06-complete.png[/IMG]
[/CENTER]
[/SPOILER]

[HR][/HR]

[SIZE=5][B]Key Features[/B][/SIZE]

[LIST]
[*][B]Single Universal ZIP — Full Touch GUI Everywhere ([ICODE]BOOTMODE=0[/ICODE] & [ICODE]BOOTMODE=1[/ICODE]):[/B]
  [LIST]
  [*][B]Magisk / KernelSU / KSU Next / APatch Manager ([ICODE]BOOTMODE=1[/ICODE] — Android 10–17+):[/B] Launches the [B]full 60–120Hz Material 3 You Touch GUI + Stereo Speaker Audio[/B] right on top of Android via [B]ANI V26.12-RC4[/B] (bye-bye mandatory Volume Keys — with automatic Volume Key fallback on Android <10 / headless)!
  [*][B]Custom Recovery ([ICODE]BOOTMODE=0[/ICODE]):[/B] Identical 60–120Hz Material 3 You Touch GUI + built-in [B]AROMA-Next-Filemanager[/B] access to [ICODE]/data/adb/modules[/ICODE].
  [/LIST]
[*][B]Live Device & Kernel Probing:[/B] Automatically detects your Root Manager, SUSFS GKI kernel support, Android version, and displays the exact live upstream version tag of every bundled component right inside the installer UI.
[*][B]3 Curated 1-Tap Presets + Full Custom Stack Builder:[/B]
  [LIST]
  [*][B]Recommended Modern Stack:[/B] ReZygisk + Treat Wheel + TrickyStore OSS + Tricky Addon + Play Integrity Fork + VBMeta Disguiser + HMA-OSS [I](+ auto SUSFS on SUSFS GKI kernels, + auto KsuWebUI on Magisk)[/I].
  [*][B]Paranoid Banking / Full Stack:[/B] Everything in Recommended + Vector (LSPosed) + IsolPolicy + SettingsFirewall + VPN Hide (Zygisk + Manager APK).
  [*][B]Minimal Play Integrity:[/B] ReZygisk + TrickyStore OSS + Tricky Addon + Play Integrity Fork.
  [*][B]Custom Stack Builder:[/B] Pick every layer & mutually exclusive alternative individually ([ICODE]ReZygisk[/ICODE] vs [ICODE]Zygisk Next[/ICODE], [ICODE]Treat Wheel[/ICODE] vs [ICODE]NoHello[/ICODE], [ICODE]TrickyStore OSS[/ICODE] vs [ICODE]TrickyStore[/ICODE], [ICODE]PIF Fork[/ICODE] vs [ICODE]PIF Inject[/ICODE]) with real-time compatibility warnings.
  [/LIST]
[*][B]Built-In Post-Install Automation (Toggleable):[/B]
  [LIST]
  [*][B]Auto-Cleanup:[/B] Safely marks conflicting legacy modules ([ICODE]Shamiko[/ICODE], [ICODE]ZygiskNext[/ICODE]/[ICODE]ReZygisk[/ICODE], [ICODE]LSPosed[/ICODE], [ICODE]oh_my_keymint[/ICODE], [ICODE]teesim[/ICODE]) for removal and automatically sets Magisk built-in Zygisk = OFF and Enforce DenyList = OFF (required for Treat Wheel / NoHello).
  [*][B]TrickyStore Auto-Seed:[/B] Non-destructively ensures core Google packages ([ICODE]com.google.android.gms[/ICODE], [ICODE]com.google.android.gsf[/ICODE], [ICODE]com.android.vending[/ICODE]) exist in [ICODE]/data/adb/tricky_store/target.txt[/ICODE], seeds [ICODE]security_patch.txt[/ICODE], and enables Tricky Addon auto security-patch sync.
  [*][B]First-Boot Auto-PIF:[/B] Automatically fetches a fresh Play Integrity fingerprint ([ICODE]autopif4.sh -m[/ICODE] / [ICODE]autopif.sh[/ICODE]) once on the first online boot.
  [*][B]Recovery-Safe Staging:[/B] APKs and [ICODE]BOOTMODE=true[/ICODE]-only modules are automatically staged when flashing in Recovery and installed cleanly on first boot.
  [*][B]Zero Residual Bloat:[/B] Strips all temporary payloads after installation; includes a lightweight [ICODE]action.sh[/ICODE] stack status dashboard or optional [B]Self-Remove After Boot[/B] mode for zero extra module footprint.
  [/LIST]
[/LIST]

[HR][/HR]

[SIZE=5][B]Bundled Stack Components[/B][/SIZE]

[SPOILER="Click to view all 18 dynamically bundled upstream components"]
[B]Layer 1 — Kernel Stealth[/B]
[LIST]
[*][B]SUSFS for KernelSU[/B] ([I]GKI SUSFS kernels only[/I]) — [URL='https://github.com/sidex15/susfs4ksu-module']sidex15/susfs4ksu-module[/URL]
[/LIST]

[B]Layer 2 — Zygisk Implementation (Pick One)[/B]
[LIST]
[*][B]ReZygisk[/B] ([I]Recommended[/I]) — [URL='https://github.com/PerformanC/ReZygisk']PerformanC/ReZygisk[/URL]
[*][B]Zygisk Next[/B] — [URL='https://github.com/Dr-TSNG/ZygiskNext']Dr-TSNG/ZygiskNext[/URL]
[/LIST]

[B]Layer 3 — Zygisk Root Hider (Pick One)[/B]
[LIST]
[*][B]Treat Wheel[/B] ([I]Recommended for ReZygisk[/I]) — [URL='https://github.com/PerformanC/Treat-Wheel-Zygisk']PerformanC/Treat-Wheel-Zygisk[/URL]
[*][B]NoHello[/B] — [URL='https://github.com/MhmRdd/NoHello']MhmRdd/NoHello[/URL]
[/LIST]

[B]Layer 4 — Attestation, Play Integrity & Boot State[/B]
[LIST]
[*][B]TrickyStore OSS[/B] ([I]Recommended[/I]) — [URL='https://github.com/beakthoven/TrickyStoreOSS']beakthoven/TrickyStoreOSS[/URL]
[*][B]TrickyStore Official[/B] — [URL='https://github.com/5ec1cff/TrickyStore']5ec1cff/TrickyStore[/URL]
[*][B]Tricky Addon (WebUI)[/B] — [URL='https://github.com/KOWX712/Tricky-Addon-Update-Target-List']KOWX712/Tricky-Addon-Update-Target-List[/URL]
[*][B]Play Integrity Fork[/B] ([I]Recommended[/I]) — [URL='https://github.com/osm0sis/PlayIntegrityFork']osm0sis/PlayIntegrityFork[/URL]
[*][B]Play Integrity Fix (inject_s)[/B] — [URL='https://github.com/KOWX712/PlayIntegrityFix']KOWX712/PlayIntegrityFix[/URL]
[*][B]VBMeta Disguiser[/B] — [URL='https://github.com/Astoritin/VBMetaDisguiser']Astoritin/VBMetaDisguiser[/URL]
[/LIST]

[B]Layer 5 — App Visibility, Hooking & Network Stealth[/B]
[LIST]
[*][B]HideMyApplist-OSS (Zygisk)[/B] — [URL='https://github.com/frknkrc44/HMA-OSS']frknkrc44/HMA-OSS[/URL]
[*][B]Vector (LSPosed Successor)[/B] — [URL='https://github.com/JingMatrix/Vector']JingMatrix/Vector[/URL]
[*][B]VPN Hide (Zygisk Core)[/B] — [URL='https://github.com/okhsunrog/vpnhide']okhsunrog/vpnhide[/URL]
[/LIST]

[B]Layer 6 — Xposed & Utility APKs[/B]
[LIST]
[*][B]IsolPolicy[/B] — [URL='https://github.com/MhmRdd/Isolation-Policy']MhmRdd/Isolation-Policy[/URL]
[*][B]SettingsFirewall[/B] — [URL='https://github.com/canyie/SettingsFirewall']canyie/SettingsFirewall[/URL]
[*][B]VPN Hide Manager[/B] — [URL='https://github.com/okhsunrog/vpnhide']okhsunrog/vpnhide[/URL]
[*][B]KsuWebUI Standalone[/B] ([I]for Magisk users[/I]) — [URL='https://github.com/5ec1cff/KsuWebUIStandalone']5ec1cff/KsuWebUIStandalone[/URL]
[/LIST]
[/SPOILER]

[HR][/HR]

[SIZE=5][B]Installation & Post-Reboot Steps[/B][/SIZE]

[B]Flashing:[/B]
[LIST=1]
[*]Download the latest [ICODE]ANI-RootHiding-AIO.zip[/ICODE] from the GitHub Releases page below.
[*]Flash it directly inside [B]Magisk / KernelSU / KSU Next / APatch Manager[/B] [B]OR[/B] in [B]TWRP / OrangeFox / AERA Recovery[/B] — the exact same 60–120Hz Material 3 Touch GUI + Stereo Audio opens in both!
[*]Choose a Preset or customize your exact stack, review the summary, and flash.
[*]Reboot once when finished!
[/LIST]

[B]Remaining User-Specific Steps (After Reboot):[/B]
[LIST=1]
[*][B]Target Apps:[/B] Add your banking / sensitive apps to Magisk DenyList (keep [I]Enforce DenyList[/I] [B]OFF[/B] — already set automatically for Treat Wheel!) or keep [I]Unmount by default[/I] enabled in KernelSU / APatch. Also add them in [B]Tricky Addon WebUI[/B].
[*][B]Keybox (Strong Integrity):[/B] Import a valid [ICODE]keybox.xml[/ICODE] via [B]Tricky Addon WebUI[/B] (or [B]KsuWebUI[/B] on Magisk). [I](Public keyboxes are intentionally never bundled as Google revokes them immediately.)[/I]
[*][B]HMA-OSS & Vector:[/B] Set up your HMA-OSS Blacklist template hiding root/mod tools from sensitive apps. If you installed Vector + Xposed APKs, enable [ICODE]IsolPolicy[/ICODE], [ICODE]SettingsFirewall[/ICODE], and [ICODE]VPN Hide[/ICODE] in Vector and set their scopes ([I]System Framework[/I]).
[*][B]Clear App Data:[/B] Clear storage/cache (or reinstall) any banking app that previously cached a root detection before testing again.
[/LIST]

[HR][/HR]

[SIZE=5][B]Downloads & Source Code[/B][/SIZE]

[LIST]
[*][B]GitHub Repository (Pure Source + CI):[/B] [URL='https://github.com/Miustone/ANI-RootHiding-AIO']github.com/Miustone/ANI-RootHiding-AIO[/URL]
[*][B]Latest Automated Build + SHA-256 + Version Matrix:[/B] [URL='https://github.com/Miustone/ANI-RootHiding-AIO/releases/latest']GitHub Releases (Latest)[/URL]
[*][B]AROMA-Next-Installer Engine & Wiki:[/B] [URL='https://github.com/Miustone/AROMA-Next-Installer']Miustone/AROMA-Next-Installer[/URL]
[/LIST]

[HR][/HR]

[SIZE=5][B]Credits & Huge Thanks[/B][/SIZE]

This project is strictly a zero-bloat automated meta-packager. [B]100% of the hard reverse-engineering and module engineering credit belongs to the incredible developers behind each upstream project:[/B]

[QUOTE]
[B]Installer & CI Ecosystem[/B]
[LIST]
[*][B]Miustone[/B] — [URL='https://github.com/Miustone/AROMA-Next-Installer']AROMA-Next-Installer (ANI)[/URL], AROMA-Next-Filemanager (ANF) & [URL='https://github.com/Miustone/aroma-next-action']aroma-next-action[/URL]
[*][B]Ahmad Amarullah (amarullz)[/B] — Original AROMA Installer
[*][B]XDA Thread 4788494 Author & Community[/B] — [URL='https://xdaforums.com/t/guide-modern-root-hiding-when-the-app-plays-dirty-you-play-dirtier.4788494/']Modern Root Hiding Guide[/URL]
[/LIST]

[B]Upstream Root Hiding Module & APK Developers[/B]
[LIST]
[*][B]sidex15 & simonpunk[/B] — [URL='https://github.com/sidex15/susfs4ksu-module']SUSFS for KernelSU (susfs4ksu-module)[/URL]
[*][B]The PerformanC Organization[/B] — [URL='https://github.com/PerformanC/ReZygisk']ReZygisk[/URL]
[*][B]ThePedroo & PerformanC[/B] — [URL='https://github.com/PerformanC/Treat-Wheel-Zygisk']Treat Wheel (Treat-Wheel-Zygisk)[/URL]
[*][B]Dr-TSNG & LSPosed Developers[/B] — [URL='https://github.com/Dr-TSNG/ZygiskNext']Zygisk Next[/URL]
[*][B]MhmRdd[/B] — [URL='https://github.com/MhmRdd/NoHello']NoHello[/URL] & [URL='https://github.com/MhmRdd/Isolation-Policy']IsolPolicy (Isolation-Policy)[/URL]
[*][B]beakthoven[/B] — [URL='https://github.com/beakthoven/TrickyStoreOSS']TrickyStore OSS[/URL]
[*][B]5ec1cff, aviraxp & Cyberenchanter[/B] — [URL='https://github.com/5ec1cff/TrickyStore']TrickyStore[/URL] & [URL='https://github.com/5ec1cff/KsuWebUIStandalone']KsuWebUI Standalone[/URL]
[*][B]KOWX712[/B] — [URL='https://github.com/KOWX712/Tricky-Addon-Update-Target-List']Tricky Addon (Update Target List WebUI)[/URL] & [URL='https://github.com/KOWX712/PlayIntegrityFix']Play Integrity Fix (inject_s)[/URL]
[*][B]osm0sis & chiteroman[/B] — [URL='https://github.com/osm0sis/PlayIntegrityFork']Play Integrity Fork[/URL]
[*][B]Astoritin[/B] — [URL='https://github.com/Astoritin/VBMetaDisguiser']VBMeta Disguiser[/URL]
[*][B]frknkrc44[/B] — [URL='https://github.com/frknkrc44/HMA-OSS']HideMyApplist-OSS (Zygisk)[/URL] [I](based on Dr-TSNG's Hide My Applist)[/I]
[*][B]JingMatrix & LSPosed Developers[/B] — [URL='https://github.com/JingMatrix/Vector']Vector (LSPosed Successor)[/URL]
[*][B]canyie[/B] — [URL='https://github.com/canyie/SettingsFirewall']SettingsFirewall[/URL]
[*][B]okhsunrog[/B] — [URL='https://github.com/okhsunrog/vpnhide']VPN Hide (Zygisk Core & Manager App)[/URL]
[/LIST]
[/QUOTE]

[I]If you are an upstream author and have any questions or would prefer your release not to be dynamically fetched in this bundle, please reach out and it will be respected immediately.[/I]
