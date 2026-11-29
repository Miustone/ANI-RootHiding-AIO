# ============================================================================
# Modern Root Hiding Suite (ANI) — customize.sh
# Orchestrates multi-module + APK installation and post-install automation
# from a single ANI flashable ZIP across Magisk, KernelSU / KSU Next,
# APatch (BOOTMODE=1) & Custom Recovery (BOOTMODE=0).
# ============================================================================

SKIPUNZIP=0

# 1. Load AROMA-Next helper library
MODLIB_PATH=""
for cand in \
  "$MODPATH/META-INF/com/google/android/aroma-mod-lib.sh" \
  "$TMPDIR/META-INF/com/google/android/aroma-mod-lib.sh"; do
  if [ -f "$cand" ]; then
    MODLIB_PATH="$cand"
    break
  fi
done
if [ -z "$MODLIB_PATH" ] && [ -n "$ZIPFILE" ]; then
  unzip -o "$ZIPFILE" "META-INF/com/google/android/aroma-mod-lib.sh" -d "$TMPDIR" >/dev/null 2>&1
  MODLIB_PATH="$TMPDIR/META-INF/com/google/android/aroma-mod-lib.sh"
fi
[ -f "$MODLIB_PATH" ] && . "$MODLIB_PATH"

# 2. In BOOTMODE=1 (Magisk / KernelSU / APatch App), launch the EXACT same
#    aroma-config via ANI's native Volume Key Selector!
aroma_run_config_if_needed
AROMA_PROP_DIR="${AROMA_TMP:-/tmp/aroma}"

read_kv() {
  [ -f "$1" ] || return 0
  grep -E "^${2}=" "$1" 2>/dev/null | head -n1 | cut -d'=' -f2- | tr -d '\r'
}

ui_print "********************************************"
ui_print "   Modern Root Hiding Suite (AROMA-Next)    "
ui_print "********************************************"

QUEUE="$AROMA_PROP_DIR/install_queue.db"
REVIEW_PROP="$AROMA_PROP_DIR/review.prop"

# Safety fallback: if flashed headlessly without AROMA UI, default to Preset 1
if [ ! -f "$QUEUE" ]; then
  ui_print "- No AROMA selection found; falling back to Recommended Modern Stack."
  mkdir -p "$AROMA_PROP_DIR"
  [ -f "$MODPATH/payload/manifest.prop" ] && cp -f "$MODPATH/payload/manifest.prop" "$AROMA_PROP_DIR/manifest.prop"
  [ -f "$MODPATH/payload/catalog.db" ] && cp -f "$MODPATH/payload/catalog.db" "$AROMA_PROP_DIR/catalog.db"
  printf 'selected=1\n' > "$AROMA_PROP_DIR/preset.prop"
  if [ -f "$MODPATH/META-INF/com/google/android/aroma/probe-env.sh" ]; then
    AROMA_TMP="$AROMA_PROP_DIR" sh "$MODPATH/META-INF/com/google/android/aroma/probe-env.sh"
  fi
  if [ -f "$MODPATH/META-INF/com/google/android/aroma/review-stack.sh" ]; then
    AROMA_TMP="$AROMA_PROP_DIR" sh "$MODPATH/META-INF/com/google/android/aroma/review-stack.sh"
  fi
fi

if [ ! -s "$QUEUE" ]; then
  ui_print "! No modules or APKs queued. Aborting cleanly."
  abort "Empty selection."
fi

TOTAL_ITEMS="$(read_kv "$REVIEW_PROP" "total_count")"
META_MODE="$(read_kv "$REVIEW_PROP" "meta_mode")"
PRESET_NAME="$(read_kv "$REVIEW_PROP" "preset_name")"
AUTO_CLEANUP="$(read_kv "$REVIEW_PROP" "auto_cleanup")"
AUTO_TRICKYSTORE="$(read_kv "$REVIEW_PROP" "auto_trickystore")"
AUTO_PIF="$(read_kv "$REVIEW_PROP" "auto_pif")"

[ -z "$TOTAL_ITEMS" ] && TOTAL_ITEMS=1
[ -z "$META_MODE" ] && META_MODE="keep_helper"
[ -z "$AUTO_CLEANUP" ] && AUTO_CLEANUP=1
[ -z "$AUTO_TRICKYSTORE" ] && AUTO_TRICKYSTORE=1
[ -z "$AUTO_PIF" ] && AUTO_PIF=1

queue_has() {
  grep -qE "^[0-9]+\|${1}\|" "$QUEUE" 2>/dev/null
}

# Detect active root manager CLI & modules parent directory
ROOT_IMPL="standalone"
if [ "$KSU" = "true" ] || [ -x /data/adb/ksud ]; then
  ROOT_IMPL="ksu"
elif [ "$APATCH" = "true" ] || [ -x /data/adb/apd ]; then
  ROOT_IMPL="apatch"
elif command -v magisk >/dev/null 2>&1 || [ -d /data/adb/magisk ]; then
  ROOT_IMPL="magisk"
fi

MODULES_BASE="$(dirname "$MODPATH")"
[ -z "$MODULES_BASE" ] && MODULES_BASE="/data/adb/modules"
IS_UPDATE_DIR=0
case "$MODULES_BASE" in
  */modules_update) IS_UPDATE_DIR=1 ;;
esac

ui_print "- Preset: ${PRESET_NAME:-Custom}"
ui_print "- Root environment: $ROOT_IMPL (BOOTMODE=${BOOTMODE:-false})"
ui_print "- Target modules dir: $MODULES_BASE"

# ----------------------------------------------------------------------------
# Automation 1: Pre-Install Conflict Cleanup & Magisk Safe Toggles
# ----------------------------------------------------------------------------
mark_conflict_remove() {
  cid="$1"
  creason="$2"
  for base in /data/adb/modules /data/adb/modules_update; do
    if [ -d "$base/$cid" ]; then
      touch "$base/$cid/remove" 2>/dev/null || true
      touch "$base/$cid/disable" 2>/dev/null || true
      ui_print "  [Cleanup] Marked conflicting module '$cid' for removal ($creason)"
    fi
  done
}

if [ "$AUTO_CLEANUP" = "1" ]; then
  aroma_progress 0.06 "Checking for conflicting modules..."
  ui_print "- Running pre-install conflict cleanup..."

  if queue_has "rezygisk"; then
    mark_conflict_remove "zygisksu" "replaced by ReZygisk"
  fi
  if queue_has "zygisknext"; then
    mark_conflict_remove "rezygisk" "replaced by Zygisk Next"
  fi
  if queue_has "treatwheel"; then
    mark_conflict_remove "zygisk_shamiko" "replaced by Treat Wheel"
    mark_conflict_remove "shamiko" "replaced by Treat Wheel"
    mark_conflict_remove "zygisk_nohello" "replaced by Treat Wheel"
    mark_conflict_remove "zygisk-assistant" "replaced by Treat Wheel"
  fi
  if queue_has "nohello"; then
    mark_conflict_remove "zygisk_shamiko" "replaced by NoHello"
    mark_conflict_remove "shamiko" "replaced by NoHello"
    mark_conflict_remove "treat_wheel" "replaced by NoHello"
  fi
  if queue_has "trickystore_oss" || queue_has "trickystore"; then
    mark_conflict_remove "oh_my_keymint" "conflicts with TrickyStore"
    mark_conflict_remove "teesim" "conflicts with TrickyStore"
  fi
  if queue_has "vector"; then
    mark_conflict_remove "zygisk_lsposed" "replaced by Vector (LSPosed)"
    mark_conflict_remove "riru_lsposed" "replaced by Vector (LSPosed)"
  fi

  # Configure Magisk toggles automatically (live in BOOTMODE=true, or defer to service.sh in Recovery)
  if [ "$ROOT_IMPL" = "magisk" ]; then
    if queue_has "rezygisk" || queue_has "zygisknext"; then
      if [ "$BOOTMODE" = "true" ] && command -v magisk >/dev/null 2>&1 && \
         magisk --sqlite "REPLACE INTO settings VALUES('zygisk',0);" >/dev/null 2>&1; then
        ui_print "  [Magisk] Disabled built-in Zygisk (handled by standalone Zygisk module)"
      else
        touch "$MODPATH/.magisk_disable_zygisk"
        ui_print "  [Magisk] Scheduled built-in Zygisk=OFF on first boot"
      fi
    fi
    if queue_has "treatwheel" || queue_has "nohello"; then
      if [ "$BOOTMODE" = "true" ] && command -v magisk >/dev/null 2>&1 && \
         magisk --sqlite "REPLACE INTO settings VALUES('denylist',0);" >/dev/null 2>&1; then
        ui_print "  [Magisk] Set Enforce DenyList=OFF (required by Treat Wheel / NoHello)"
      else
        touch "$MODPATH/.magisk_disable_denylist"
        ui_print "  [Magisk] Scheduled Enforce DenyList=OFF on first boot"
      fi
    fi
  fi
fi

# ----------------------------------------------------------------------------
# Helper: Install a single nested Magisk / KernelSU / APatch module ZIP
#   - In BOOTMODE=true (Magisk / KSU / APatch App): installs live via the
#     official root manager CLI (with isolated fallback if CLI is busy).
#   - In Recovery (BOOTMODE=false): modern Zygisk/Attestation modules
#     (ReZygisk, Treat Wheel, TrickyStoreOSS, HMA-OSS, Vector, etc.) require
#     a live Android environment & native root manager CLI to extract ABIs
#     and verify sepolicy cleanly. We therefore stage them in strict
#     dependency order into $MODPATH/staged_modules/ so service.sh flashes
#     every single one natively via magisk/ksud/apd on first boot!
# ----------------------------------------------------------------------------
STAGED_MOD_DIR="$MODPATH/staged_modules"
STAGED_MOD_COUNT=0

stage_module_for_boot() {
  src_zip="$1"
  mod_name="$2"
  mkdir -p "$STAGED_MOD_DIR"
  cp -f "$src_zip" "$STAGED_MOD_DIR/$(basename "$src_zip")"
  STAGED_MOD_COUNT=$((STAGED_MOD_COUNT + 1))
  ui_print "  [STAGED] $mod_name -> will install natively on first boot"
}

install_submodule_fallback() {
  sub_zip="$1"
  sub_name="$2"
  sub_work="${TMPDIR:-/tmp}/rhs-sub-$$"
  rm -rf "$sub_work"
  mkdir -p "$sub_work"

  unzip -o "$sub_zip" "module.prop" -d "$sub_work" >/dev/null 2>&1 || {
    ui_print "  ! Failed to read module.prop from $sub_name"
    rm -rf "$sub_work"
    return 1
  }

  sub_id="$(grep -E '^id=' "$sub_work/module.prop" | head -n1 | cut -d'=' -f2- | tr -d '\r')"
  if [ -z "$sub_id" ]; then
    ui_print "  ! Invalid module.prop (missing id) in $sub_name"
    rm -rf "$sub_work"
    return 1
  fi

  # Extract customize.sh first to inspect BOOTMODE requirements & SKIPUNZIP
  unzip -o "$sub_zip" "customize.sh" -d "$sub_work" >/dev/null 2>&1 || true
  if [ "$BOOTMODE" != "true" ] && [ -f "$sub_work/customize.sh" ]; then
    if grep -qE 'BOOTMODE.*!=.*true' "$sub_work/customize.sh" 2>/dev/null; then
      rm -rf "$sub_work"
      stage_module_for_boot "$sub_zip" "$sub_name"
      return 0
    fi
  fi

  sub_dst="$MODULES_BASE/$sub_id"
  rm -rf "$sub_dst"
  mkdir -p "$sub_dst"

  # Prepare /data/adb/modules/<id>/update marker when staging into modules_update
  if [ "$IS_UPDATE_DIR" = "1" ]; then
    mkdir -p "/data/adb/modules/$sub_id"
    cp -f "$sub_work/module.prop" "/data/adb/modules/$sub_id/module.prop" 2>/dev/null || true
    touch "/data/adb/modules/$sub_id/update"
    rm -f "/data/adb/modules/$sub_id/remove" 2>/dev/null || true
  fi

  sub_skip=0
  if [ -f "$sub_work/customize.sh" ] && grep -qE '^[[:space:]]*SKIPUNZIP=1' "$sub_work/customize.sh"; then
    sub_skip=1
  fi

  if [ "$sub_skip" = "0" ]; then
    unzip -o "$sub_zip" -x 'META-INF/*' -d "$sub_dst" >/dev/null 2>&1 || {
      ui_print "  ! Failed to unpack $sub_name into $sub_dst"
      rm -rf "$sub_work"
      return 1
    }
  else
    cp -f "$sub_work/module.prop" "$sub_dst/module.prop"
  fi

  # Execute sub-module's customize.sh in an isolated subshell with standard helpers
  if [ -f "$sub_work/customize.sh" ]; then
    (
      export MODPATH="$sub_dst"
      export TMPDIR="$sub_work"
      export ZIPFILE="$sub_zip"
      export ARCH="${ARCH:-arm64}"
      export IS64BIT="${IS64BIT:-true}"
      export API="${API:-$(getprop ro.build.version.sdk 2>/dev/null || echo 34)}"
      export BOOTMODE="${BOOTMODE:-false}"
      unset AROMA_DONE AROMA_TMP AROMA_VOLKEY
      SKIPUNZIP="$sub_skip"

      ui_print() { echo "    | $*"; }
      abort() { echo "    ! $*"; exit 1; }
      grep_prop() {
        _regex="s/^${1}=//p"
        shift
        _files="$*"
        [ -z "$_files" ] && _files="/system/build.prop"
        cat $_files 2>/dev/null | dos2unix 2>/dev/null | sed -n "$_regex" | head -n 1 || \
          grep -E "^${1}=" $_files 2>/dev/null | head -n 1 | cut -d'=' -f2- | tr -d '\r'
      }
      set_perm() {
        chown "$2:$3" "$1" 2>/dev/null || true
        chmod "$4" "$1" 2>/dev/null || true
        [ -n "$5" ] && chcon "$5" "$1" 2>/dev/null || true
      }
      set_perm_recursive() {
        find "$1" -type d 2>/dev/null | while read -r _d; do
          set_perm "$_d" "$2" "$3" "$4" "$6"
        done
        find "$1" -type f 2>/dev/null | while read -r _f; do
          set_perm "$_f" "$2" "$3" "$5" "$6"
        done
      }

      . "$sub_work/customize.sh"

      if [ -n "$REPLACE" ]; then
        for _rep in $REPLACE; do
          _target="$MODPATH${_rep}"
          mkdir -p "$_target"
          touch "$_target/.replace"
        done
      fi
    )
    sub_rc=$?
    if [ "$sub_rc" -ne 0 ]; then
      rm -rf "$sub_dst" "$sub_work"
      if [ "$BOOTMODE" != "true" ]; then
        ui_print "  - Recovery install failed (rc=$sub_rc); staging $sub_name for first-boot install..."
        stage_module_for_boot "$sub_zip" "$sub_name"
        return 0
      fi
      ui_print "  ! customize.sh exited with status $sub_rc for $sub_name"
      return "$sub_rc"
    fi
  fi

  rm -f "$sub_dst/customize.sh" 2>/dev/null || true
  chmod 0755 "$sub_dst" 2>/dev/null || true
  for _sh in "$sub_dst"/*.sh; do
    [ -f "$_sh" ] && chmod 0755 "$_sh" 2>/dev/null || true
  done
  rm -rf "$sub_work"
  return 0
}

install_submodule() {
  sub_zip="$1"
  sub_name="$2"

  if [ ! -f "$sub_zip" ]; then
    ui_print "  ! Missing bundled archive: $sub_zip"
    return 1
  fi

  # In Custom Recovery (BOOTMODE != true), stage every module cleanly for
  # native magisk/ksud/apd installation on first boot so ABI/BOOTMODE checks
  # in ReZygisk, Treat Wheel, TrickyStoreOSS, HMA-OSS, etc. never silently fail.
  if [ "$BOOTMODE" != "true" ]; then
    stage_module_for_boot "$sub_zip" "$sub_name"
    return 0
  fi

  cli_rc=127
  if [ "$ROOT_IMPL" = "ksu" ] && [ -x /data/adb/ksud ]; then
    (
      unset MODPATH ZIPFILE AROMA_DONE AROMA_TMP AROMA_VOLKEY
      TMPDIR="${TMPDIR:-/dev/tmp}/rhs-cli-$$"
      mkdir -p "$TMPDIR"
      /data/adb/ksud module install "$sub_zip"
      rc=$?
      rm -rf "$TMPDIR"
      exit "$rc"
    ) >/dev/null 2>&1
    cli_rc=$?
  elif [ "$ROOT_IMPL" = "apatch" ] && [ -x /data/adb/apd ]; then
    (
      unset MODPATH ZIPFILE AROMA_DONE AROMA_TMP AROMA_VOLKEY
      TMPDIR="${TMPDIR:-/dev/tmp}/rhs-cli-$$"
      mkdir -p "$TMPDIR"
      /data/adb/apd module install "$sub_zip"
      rc=$?
      rm -rf "$TMPDIR"
      exit "$rc"
    ) >/dev/null 2>&1
    cli_rc=$?
  elif [ "$ROOT_IMPL" = "magisk" ] && command -v magisk >/dev/null 2>&1; then
    (
      unset MODPATH ZIPFILE AROMA_DONE AROMA_TMP AROMA_VOLKEY
      TMPDIR="${TMPDIR:-/dev/tmp}/rhs-cli-$$"
      mkdir -p "$TMPDIR"
      magisk --install-module "$sub_zip"
      rc=$?
      rm -rf "$TMPDIR"
      exit "$rc"
    ) >/dev/null 2>&1
    cli_rc=$?
  fi

  if [ "$cli_rc" -eq 0 ]; then
    return 0
  fi
  ui_print "  - Native CLI unavailable/busy (rc=$cli_rc); using direct module installer..."
  install_submodule_fallback "$sub_zip" "$sub_name"
}

# ----------------------------------------------------------------------------
# Helper: Install an APK live (BOOTMODE=true) or stage for first boot (Recovery)
# ----------------------------------------------------------------------------
STAGED_APK_DIR="$MODPATH/staged_apks"
STAGED_APK_COUNT=0

install_or_stage_apk() {
  apk_src="$1"
  apk_name="$2"
  apk_file="$(basename "$apk_src")"

  if [ ! -f "$apk_src" ]; then
    ui_print "  ! Missing bundled APK: $apk_src"
    return 1
  fi

  if [ "$BOOTMODE" = "true" ] && command -v pm >/dev/null 2>&1; then
    apk_size="$(wc -c < "$apk_src" 2>/dev/null | tr -d ' ')"
    if [ -n "$apk_size" ] && cat "$apk_src" | pm install -r -S "$apk_size" >/dev/null 2>&1; then
      ui_print "  [OK] Installed APK: $apk_name"
      return 0
    fi
    tmp_apk="/data/local/tmp/rhs_${apk_file}"
    cp -f "$apk_src" "$tmp_apk" && chmod 0644 "$tmp_apk"
    if pm install -r "$tmp_apk" >/dev/null 2>&1; then
      rm -f "$tmp_apk"
      ui_print "  [OK] Installed APK: $apk_name"
      return 0
    fi
    rm -f "$tmp_apk"
    ui_print "  ! Live pm install failed for $apk_name; staging for first-boot install..."
  fi

  mkdir -p "$STAGED_APK_DIR"
  cp -f "$apk_src" "$STAGED_APK_DIR/$apk_file"
  STAGED_APK_COUNT=$((STAGED_APK_COUNT + 1))
  ui_print "  [STAGED] $apk_name -> will auto-install on next boot"
  return 0
}

# ----------------------------------------------------------------------------
# Execute Installation Queue in Strict Dependency Order
# ----------------------------------------------------------------------------
INSTALL_LOG="$MODPATH/installed_stack.log"
{
  printf 'Modern Root Hiding Suite (ANI) — Install Log\n'
  printf '============================================\n'
  printf 'Preset:     %s\n' "${PRESET_NAME:-Custom}"
  printf 'Root:       %s (BOOTMODE=%s)\n' "$ROOT_IMPL" "${BOOTMODE:-false}"
  printf 'Automation: cleanup=%s tricky=%s pif=%s\n\n' "$AUTO_CLEANUP" "$AUTO_TRICKYSTORE" "$AUTO_PIF"
} > "$INSTALL_LOG"

ok_mods=0
fail_mods=0
ok_apks=0
fail_apks=0
step=0

while IFS='|' read -r q_ord q_id q_type q_file q_name q_tag; do
  [ -n "$q_id" ] || continue
  step=$((step + 1))

  pct=$((10 + (step * 74) / TOTAL_ITEMS))
  [ "$pct" -gt 84 ] && pct=84
  aroma_progress "0.$pct" "[$step/$TOTAL_ITEMS] Installing $q_name ($q_tag)..."

  if [ "$q_type" = "module" ]; then
    ui_print "[$step/$TOTAL_ITEMS] Flashing module: $q_name ($q_tag)"
    if install_submodule "$MODPATH/payload/modules/$q_file" "$q_name"; then
      ok_mods=$((ok_mods + 1))
      ui_print "  [OK] $q_name processed"
      printf '[OK]   module | %-18s | %s (%s)\n' "$q_id" "$q_name" "$q_tag" >> "$INSTALL_LOG"
    else
      fail_mods=$((fail_mods + 1))
      ui_print "  [FAIL] $q_name failed to install"
      printf '[FAIL] module | %-18s | %s (%s)\n' "$q_id" "$q_name" "$q_tag" >> "$INSTALL_LOG"
    fi
  else
    ui_print "[$step/$TOTAL_ITEMS] Installing APK: $q_name ($q_tag)"
    if install_or_stage_apk "$MODPATH/payload/apks/$q_file" "$q_name"; then
      ok_apks=$((ok_apks + 1))
      printf '[OK]   apk    | %-18s | %s (%s)\n' "$q_id" "$q_name" "$q_tag" >> "$INSTALL_LOG"
    else
      fail_apks=$((fail_apks + 1))
      printf '[FAIL] apk    | %-18s | %s (%s)\n' "$q_id" "$q_name" "$q_tag" >> "$INSTALL_LOG"
    fi
  fi
done < "$QUEUE"

# ----------------------------------------------------------------------------
# Automation 2: TrickyStore Base Config (Non-Destructive Seed)
# ----------------------------------------------------------------------------
if [ "$AUTO_TRICKYSTORE" = "1" ] && { queue_has "trickystore_oss" || queue_has "trickystore" || queue_has "tricky_addon"; }; then
  aroma_progress 0.88 "Seeding TrickyStore base configuration..."
  TS_DIR="/data/adb/tricky_store"
  mkdir -p "$TS_DIR" 2>/dev/null || true
  chmod 0755 "$TS_DIR" 2>/dev/null || true

  TARGET_FILE="$TS_DIR/target.txt"
  touch "$TARGET_FILE" 2>/dev/null || true
  added_targets=0
  for pkg in com.google.android.gms com.google.android.gsf com.android.vending; do
    if ! grep -qE "^${pkg}([!?])?$" "$TARGET_FILE" 2>/dev/null; then
      printf '%s\n' "$pkg" >> "$TARGET_FILE"
      added_targets=$((added_targets + 1))
    fi
  done
  ui_print "- [TrickyStore] Ensured core Google packages in target.txt (+$added_targets added)"

  # Seed security_patch.txt if absent
  SP_FILE="$TS_DIR/security_patch.txt"
  if [ ! -f "$SP_FILE" ]; then
    sys_patch="$(getprop ro.build.version.security_patch 2>/dev/null | tr -d '\r')"
    if [ -n "$sys_patch" ]; then
      printf 'all=%s\n' "$sys_patch" > "$SP_FILE"
      ui_print "- [TrickyStore] Created security_patch.txt (all=$sys_patch)"
    else
      printf 'system=prop\n' > "$SP_FILE"
      ui_print "- [TrickyStore] Created security_patch.txt (system=prop)"
    fi
  fi

  # Enable Tricky Addon's built-in security_patch auto-config if Tricky Addon is installed
  if queue_has "tricky_addon"; then
    touch "$TS_DIR/security_patch_auto_config" 2>/dev/null || true
    ui_print "- [TrickyStore] Enabled Tricky Addon auto security-patch sync"
  fi

  touch "$MODPATH/.seed_tricky_once"
fi

# ----------------------------------------------------------------------------
# Automation 3: Schedule First-Boot Play Integrity Fingerprint Fetch
# ----------------------------------------------------------------------------
PENDING_BOOT_TASKS=0
[ "$STAGED_MOD_COUNT" -gt 0 ] && PENDING_BOOT_TASKS=1
[ "$STAGED_APK_COUNT" -gt 0 ] && PENDING_BOOT_TASKS=1

if [ "$AUTO_PIF" = "1" ] && { queue_has "pif_fork" || queue_has "pif_inject"; }; then
  touch "$MODPATH/.run_pif_once"
  PENDING_BOOT_TASKS=1
  ui_print "- [Auto-PIF] Scheduled one-shot fingerprint fetch on first boot"
fi

# ----------------------------------------------------------------------------
# Preserve Lightweight Manifest & Strip Heavy Payload / Installer Bloat
# ----------------------------------------------------------------------------
aroma_progress 0.94 "Cleaning up temporary payloads..."
[ -f "$MODPATH/payload/manifest.prop" ] && cp -f "$MODPATH/payload/manifest.prop" "$MODPATH/manifest.prop"
[ -f "$MODPATH/payload/catalog.db" ] && cp -f "$MODPATH/payload/catalog.db" "$MODPATH/catalog.db"

rm -rf "$MODPATH/payload" "$MODPATH/META-INF" 2>/dev/null || true

# Configure self-cleanup mode if requested by user
if [ "$META_MODE" = "self_clean" ]; then
  touch "$MODPATH/.self_clean"
  if [ "$PENDING_BOOT_TASKS" = "0" ] && [ "$BOOTMODE" = "true" ]; then
    touch "$MODPATH/remove"
    ui_print "- Self-cleanup enabled: meta-module will remove itself on reboot."
  else
    ui_print "- Self-cleanup enabled: meta-module will auto-remove after first-boot automation."
  fi
fi

set_perm_recursive "$MODPATH" 0 0 0755 0644
[ -f "$MODPATH/service.sh" ] && set_perm "$MODPATH/service.sh" 0 0 0755
[ -f "$MODPATH/action.sh" ] && set_perm "$MODPATH/action.sh" 0 0 0755

aroma_progress 1.00 "Stack installation complete!"
ui_print "********************************************"
ui_print "  Done! Modules: $ok_mods OK / $fail_mods failed"
ui_print "        APKs:    $ok_apks OK / $fail_apks failed"
[ "$STAGED_MOD_COUNT" -gt 0 ] && ui_print "  ($STAGED_MOD_COUNT module(s) staged for first-boot flash)"
[ "$STAGED_APK_COUNT" -gt 0 ] && ui_print "  ($STAGED_APK_COUNT APK(s) staged for first-boot install)"
ui_print "  Please reboot to activate all modules."
ui_print "********************************************"

if [ "$ok_mods" -eq 0 ] && [ "$ok_apks" -eq 0 ]; then
  abort "All selected components failed to install."
fi
