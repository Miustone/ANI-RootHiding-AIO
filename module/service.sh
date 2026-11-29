#!/system/bin/sh
# Modern Root Hiding Suite (ANI) — First-Boot Automation Service
# Runs once after boot completion to handle:
#   1. Any Recovery-staged modules in $MODDIR/staged_modules/*.zip
#   2. Any Recovery-staged APKs in $MODDIR/staged_apks/*.apk
#   3. TrickyStore security_patch / target.txt post-boot verification
#   4. One-shot Play Integrity Fork / Fix fingerprint fetch (.run_pif_once)
#   5. Optional meta-module self-cleanup (.self_clean)

MODDIR="${0%/*}"
STAGED_MOD_DIR="$MODDIR/staged_modules"
STAGED_APK_DIR="$MODDIR/staged_apks"
LOG="$MODDIR/boot_automation.log"

# Fast exit if nothing is scheduled
if [ ! -d "$STAGED_MOD_DIR" ] && [ ! -d "$STAGED_APK_DIR" ] && \
   [ ! -f "$MODDIR/.run_pif_once" ] && [ ! -f "$MODDIR/.seed_tricky_once" ] && \
   [ ! -f "$MODDIR/.self_clean" ]; then
  exit 0
fi

# Wait for Android boot completion
tries=0
while [ "$(getprop sys.boot_completed 2>/dev/null)" != "1" ] && [ "$tries" -lt 120 ]; do
  sleep 2
  tries=$((tries + 1))
done
sleep 5

log_msg() {
  printf '[%s] %s\n' "$(date '+%Y-%m-%d %H:%M:%S' 2>/dev/null || echo boot)" "$1" >> "$LOG"
}

log_msg "=== First-Boot Automation Started ==="

# ----------------------------------------------------------------------------
# 1. Install any Recovery-staged modules via native root manager CLI
# ----------------------------------------------------------------------------
if [ -d "$STAGED_MOD_DIR" ]; then
  all_mods_ok=1
  for mzip in "$STAGED_MOD_DIR"/*.zip; do
    [ -f "$mzip" ] || continue
    mname="$(basename "$mzip")"
    rc=127
    if [ -x /data/adb/ksud ]; then
      /data/adb/ksud module install "$mzip" >> "$LOG" 2>&1
      rc=$?
    elif [ -x /data/adb/apd ]; then
      /data/adb/apd module install "$mzip" >> "$LOG" 2>&1
      rc=$?
    elif command -v magisk >/dev/null 2>&1; then
      magisk --install-module "$mzip" >> "$LOG" 2>&1
      rc=$?
    fi

    if [ "$rc" -eq 0 ]; then
      log_msg "[OK] Installed staged module: $mname (takes effect on next reboot)"
      rm -f "$mzip"
    else
      log_msg "[FAIL] Could not install staged module $mname (rc=$rc)"
      all_mods_ok=0
    fi
  done

  if [ "$all_mods_ok" = "1" ]; then
    rmdir "$STAGED_MOD_DIR" 2>/dev/null || rm -rf "$STAGED_MOD_DIR"
  fi
fi

# ----------------------------------------------------------------------------
# 2. Install any Recovery-staged APKs via pm install
# ----------------------------------------------------------------------------
if [ -d "$STAGED_APK_DIR" ]; then
  all_apks_ok=1
  for apk in "$STAGED_APK_DIR"/*.apk; do
    [ -f "$apk" ] || continue
    name="$(basename "$apk")"
    size="$(wc -c < "$apk" 2>/dev/null | tr -d ' ')"
    if [ -n "$size" ] && pm install -r -S "$size" < "$apk" >> "$LOG" 2>&1; then
      log_msg "[OK] Installed APK: $name"
      rm -f "$apk"
    else
      tmp_apk="/data/local/tmp/rhs_${name}"
      cp -f "$apk" "$tmp_apk" && chmod 0644 "$tmp_apk"
      if pm install -r "$tmp_apk" >> "$LOG" 2>&1; then
        log_msg "[OK] Installed APK: $name (via /data/local/tmp)"
        rm -f "$apk" "$tmp_apk"
      else
        log_msg "[FAIL] Could not install APK: $name (will retry next boot)"
        rm -f "$tmp_apk"
        all_apks_ok=0
      fi
    fi
  done

  if [ "$all_apks_ok" = "1" ]; then
    rmdir "$STAGED_APK_DIR" 2>/dev/null || rm -rf "$STAGED_APK_DIR"
  fi
fi

# ----------------------------------------------------------------------------
# 3. Post-boot TrickyStore seed refinement (resolves live security_patch prop)
# ----------------------------------------------------------------------------
if [ -f "$MODDIR/.seed_tricky_once" ]; then
  TS_DIR="/data/adb/tricky_store"
  if [ -d "$TS_DIR" ]; then
    SP_FILE="$TS_DIR/security_patch.txt"
    sys_patch="$(getprop ro.build.version.security_patch 2>/dev/null | tr -d '\r')"
    if [ -n "$sys_patch" ] && { [ ! -f "$SP_FILE" ] || grep -qx 'system=prop' "$SP_FILE" 2>/dev/null; }; then
      printf 'all=%s\n' "$sys_patch" > "$SP_FILE"
      log_msg "[OK] Updated TrickyStore security_patch.txt -> all=$sys_patch"
    fi
  fi
  rm -f "$MODDIR/.seed_tricky_once"
fi

# ----------------------------------------------------------------------------
# 4. One-shot Play Integrity Fork / Fix initial fingerprint fetch
# ----------------------------------------------------------------------------
if [ -f "$MODDIR/.run_pif_once" ]; then
  PIF_DIR="/data/adb/modules/playintegrityfix"
  if [ -d "$PIF_DIR" ] && [ ! -f "$PIF_DIR/disable" ]; then
    # Wait up to 45s for network connectivity
    net_ok=0
    ntry=0
    while [ "$ntry" -lt 15 ]; do
      if ping -c 1 -W 2 1.1.1.1 >/dev/null 2>&1 || ping -c 1 -W 2 8.8.8.8 >/dev/null 2>&1; then
        net_ok=1
        break
      fi
      sleep 3
      ntry=$((ntry + 1))
    done

    if [ "$net_ok" = "1" ]; then
      pif_rc=127
      if [ -f "$PIF_DIR/autopif4.sh" ]; then
        log_msg "Running Play Integrity Fork autopif4.sh -m..."
        sh "$PIF_DIR/autopif4.sh" -m >> "$LOG" 2>&1
        pif_rc=$?
      elif [ -f "$PIF_DIR/autopif.sh" ]; then
        log_msg "Running Play Integrity Fix autopif.sh..."
        sh "$PIF_DIR/autopif.sh" >> "$LOG" 2>&1
        pif_rc=$?
      elif [ -f "$PIF_DIR/action.sh" ]; then
        log_msg "Running Play Integrity action.sh..."
        MMRL=true sh "$PIF_DIR/action.sh" >> "$LOG" 2>&1
        pif_rc=$?
      fi

      if [ "$pif_rc" -eq 0 ]; then
        log_msg "[OK] Initial Play Integrity fingerprint fetched successfully"
        rm -f "$MODDIR/.run_pif_once"
      else
        log_msg "[WARN] Auto-PIF exited with rc=$pif_rc (will retry next boot or run PIF Action manually)"
      fi
    else
      log_msg "[INFO] Device offline during boot; keeping .run_pif_once for next online boot"
    fi
  else
    # PIF module not present; clear marker
    rm -f "$MODDIR/.run_pif_once"
  fi
fi

# ----------------------------------------------------------------------------
# 5. Optional self-cleanup once all first-boot tasks finished
# ----------------------------------------------------------------------------
if [ -f "$MODDIR/.self_clean" ] && [ ! -d "$STAGED_MOD_DIR" ] && [ ! -d "$STAGED_APK_DIR" ] && [ ! -f "$MODDIR/.run_pif_once" ]; then
  log_msg "[OK] All first-boot tasks complete; marking meta-module for removal"
  touch "$MODDIR/remove"
fi

log_msg "=== First-Boot Automation Finished ==="
exit 0
