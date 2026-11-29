# ============================================================================
# Modern Root Hiding Suite (ANI) — customize.sh
# Orchestrates multi-module + APK installation from a single ANI flashable ZIP
# across Magisk, KernelSU / KSU Next, APatch (BOOTMODE=1) & Recovery (BOOTMODE=0).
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

# Safety fallback: if somehow flashed headlessly without AROMA UI (e.g. automated CLI),
# run probe-env + review-stack with Preset 1 (Recommended Modern Stack).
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
[ -z "$TOTAL_ITEMS" ] && TOTAL_ITEMS=1
[ -z "$META_MODE" ] && META_MODE="keep_helper"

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
# Helper: Install a single nested Magisk / KernelSU / APatch module ZIP
#   1) In BOOTMODE=true, prefers the native root manager CLI in an isolated
#      subshell so module-specific hooks/API vars work natively.
#   2) In Recovery (BOOTMODE=false) or if native CLI fails (e.g. legacy KSU
#      modules.img mount lock), installs directly into $MODULES_BASE/<id>
#      following the standard Magisk/KSU/APatch module installer specification.
# ----------------------------------------------------------------------------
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

  # Extract customize.sh to check SKIPUNZIP before deciding whether to auto-unzip
  unzip -o "$sub_zip" "customize.sh" -d "$sub_work" >/dev/null 2>&1 || true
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

  # Execute sub-module's customize.sh in an isolated subshell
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

      # Honor REPLACE list if defined by sub-module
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
      ui_print "  ! customize.sh exited with status $sub_rc for $sub_name"
      rm -rf "$sub_work"
      return "$sub_rc"
    fi
  fi

  # Clean up customize.sh from installed module dir & ensure sane default perms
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

  if [ "$BOOTMODE" = "true" ]; then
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
  fi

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
    if [ -n "$apk_size" ] && pm install -r -S "$apk_size" < "$apk_src" >/dev/null 2>&1; then
      ui_print "  [OK] Installed APK: $apk_name"
      return 0
    fi
    # Fallback via /data/local/tmp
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
  printf 'Preset: %s\n' "${PRESET_NAME:-Custom}"
  printf 'Root:   %s (BOOTMODE=%s)\n\n' "$ROOT_IMPL" "${BOOTMODE:-false}"
} > "$INSTALL_LOG"

ok_mods=0
fail_mods=0
ok_apks=0
fail_apks=0
step=0

while IFS='|' read -r q_ord q_id q_type q_file q_name q_tag; do
  [ -n "$q_id" ] || continue
  step=$((step + 1))

  # Compute fractional progress (0.10 -> 0.90) using integer math
  pct=$((10 + (step * 80) / TOTAL_ITEMS))
  [ "$pct" -gt 90 ] && pct=90
  aroma_progress "0.$pct" "[$step/$TOTAL_ITEMS] Installing $q_name ($q_tag)..."

  if [ "$q_type" = "module" ]; then
    ui_print "[$step/$TOTAL_ITEMS] Flashing module: $q_name ($q_tag)"
    if install_submodule "$MODPATH/payload/modules/$q_file" "$q_name"; then
      ok_mods=$((ok_mods + 1))
      ui_print "  [OK] $q_name installed"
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
# Preserve Lightweight Manifest & Strip Heavy Payload / Installer Bloat
# ----------------------------------------------------------------------------
aroma_progress 0.93 "Cleaning up temporary payloads..."
[ -f "$MODPATH/payload/manifest.prop" ] && cp -f "$MODPATH/payload/manifest.prop" "$MODPATH/manifest.prop"
[ -f "$MODPATH/payload/catalog.db" ] && cp -f "$MODPATH/payload/catalog.db" "$MODPATH/catalog.db"

rm -rf "$MODPATH/payload" "$MODPATH/META-INF" 2>/dev/null || true

# Configure self-cleanup mode if requested by user
if [ "$META_MODE" = "self_clean" ]; then
  touch "$MODPATH/.self_clean"
  if [ "$STAGED_APK_COUNT" -eq 0 ] && [ "$BOOTMODE" = "true" ]; then
    # Nothing needs to run on boot; mark meta-module for clean removal on reboot
    touch "$MODPATH/remove"
    ui_print "- Self-cleanup enabled: meta-module will remove itself on reboot."
  else
    ui_print "- Self-cleanup enabled: meta-module will auto-remove after first-boot APK install."
  fi
fi

set_perm_recursive "$MODPATH" 0 0 0755 0644
[ -f "$MODPATH/service.sh" ] && set_perm "$MODPATH/service.sh" 0 0 0755
[ -f "$MODPATH/action.sh" ] && set_perm "$MODPATH/action.sh" 0 0 0755

aroma_progress 1.00 "Stack installation complete!"
ui_print "********************************************"
ui_print "  Done! Modules: $ok_mods OK / $fail_mods failed"
ui_print "        APKs:    $ok_apks OK / $fail_apks failed"
[ "$STAGED_APK_COUNT" -gt 0 ] && ui_print "  ($STAGED_APK_COUNT APK(s) will auto-install after reboot)"
ui_print "  Please reboot to activate all modules."
ui_print "********************************************"

if [ "$ok_mods" -eq 0 ] && [ "$ok_apks" -eq 0 ]; then
  abort "All selected components failed to install."
fi
