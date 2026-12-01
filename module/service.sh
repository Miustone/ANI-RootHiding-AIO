#!/system/bin/sh
# Modern Root Hiding Suite (ANI) — First-Boot Automation Service
# Runs once after boot completion to handle:
#   1. Deferred Magisk SQLite toggles (built-in Zygisk=OFF, Enforce DenyList=OFF)
#   2. Any Recovery-staged modules in $MODDIR/staged_modules/*.zip (installed in
#      strict dependency order via native magisk / ksud / apd CLI)
#   3. Any Recovery-staged APKs in $MODDIR/staged_apks/*.apk
#   4. TrickyStore security_patch post-boot refinement
#   5. One-shot Play Integrity Fork / Fix fingerprint fetch (.run_pif_once)
#   6. Optional meta-module self-cleanup (.self_clean)

MODDIR="${0%/*}"
STAGED_MOD_DIR="$MODDIR/staged_modules"
STAGED_APK_DIR="$MODDIR/staged_apks"
LOG="$MODDIR/boot_automation.log"

# Ensure Magisk / KSU / APatch binaries are reachable
PATH="/debug_ramdisk:/sbin:/data/adb/magisk:/data/adb/ksu/bin:/data/adb/ap/bin:$PATH"
export PATH

# Fast exit if nothing is scheduled
if [ ! -d "$STAGED_MOD_DIR" ] && [ ! -d "$STAGED_APK_DIR" ] && \
   [ ! -f "$MODDIR/.magisk_disable_zygisk" ] && [ ! -f "$MODDIR/.magisk_disable_denylist" ] && \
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

find_magisk_bin() {
  for cand in /debug_ramdisk/magisk /sbin/magisk /system/bin/magisk /data/adb/magisk/magisk; do
    [ -x "$cand" ] && { echo "$cand"; return 0; }
  done
  command -v magisk 2>/dev/null || true
}

MAGISK_BIN="$(find_magisk_bin)"
log_msg "=== First-Boot Automation Started (magisk=${MAGISK_BIN:-none}) ==="

# ----------------------------------------------------------------------------
# 1. Deferred Magisk SQLite toggles (when flashed from Custom Recovery)
# ----------------------------------------------------------------------------
if [ -f "$MODDIR/.magisk_disable_zygisk" ] && [ -n "$MAGISK_BIN" ]; then
  if "$MAGISK_BIN" --sqlite "REPLACE INTO settings VALUES('zygisk',0);" >> "$LOG" 2>&1; then
    log_msg "[OK] Magisk built-in Zygisk set to OFF"
    rm -f "$MODDIR/.magisk_disable_zygisk"
  else
    log_msg "[WARN] Failed to disable Magisk built-in Zygisk via sqlite"
  fi
fi

if [ -f "$MODDIR/.magisk_disable_denylist" ] && [ -n "$MAGISK_BIN" ]; then
  if "$MAGISK_BIN" --sqlite "REPLACE INTO settings VALUES('denylist',0);" >> "$LOG" 2>&1; then
    log_msg "[OK] Magisk Enforce DenyList set to OFF"
    rm -f "$MODDIR/.magisk_disable_denylist"
  else
    log_msg "[WARN] Failed to disable Magisk Enforce DenyList via sqlite"
  fi
fi

# ----------------------------------------------------------------------------
# 2. Install any Recovery-staged modules via native root manager CLI
#    Capture stdout/stderr via $(...) pipe (never redirect directly to $LOG!)
#    so sub-modules that invoke `pm install` (e.g. HMA-OSS manager.apk) never
#    pass a /data/adb/* file descriptor over Binder to system_server.
# ----------------------------------------------------------------------------
JUST_INSTALLED_MODS=0
if [ -d "$STAGED_MOD_DIR" ]; then
  all_mods_ok=1
  for mzip in "$STAGED_MOD_DIR"/*.zip; do
    [ -f "$mzip" ] || continue
    mname="$(basename "$mzip")"
    mod_out=""
    rc=127
    if [ -x /data/adb/ksud ]; then
      mod_out="$(/data/adb/ksud module install "$mzip" 2>&1)"
      rc=$?
    elif [ -x /data/adb/apd ]; then
      mod_out="$(/data/adb/apd module install "$mzip" 2>&1)"
      rc=$?
    elif [ -n "$MAGISK_BIN" ]; then
      mod_out="$("$MAGISK_BIN" --install-module "$mzip" 2>&1)"
      rc=$?
    fi
    [ -n "$mod_out" ] && printf '%s\n' "$mod_out" >> "$LOG"

    if [ "$rc" -eq 0 ]; then
      log_msg "[OK] Installed staged module: $mname"
      rm -f "$mzip"
      JUST_INSTALLED_MODS=$((JUST_INSTALLED_MODS + 1))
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
# 3. Install any Recovery-staged APKs via pm install (SELinux-safe pipes!)
#    Note: Android's `pm` (`cmd package`) passes stdin/stdout/stderr FDs over
#    Binder to `system_server`, which is denied direct read/append on files in
#    /data/adb/modules/*. Piping stdin via `cat` and capturing output via $(...)
#    passes anonymous pipes instead of file FDs, avoiding SELinux AVC denials!
# ----------------------------------------------------------------------------
JUST_INSTALLED_APKS=0
if [ -d "$STAGED_APK_DIR" ]; then
  all_apks_ok=1
  for apk in "$STAGED_APK_DIR"/*.apk; do
    [ -f "$apk" ] || continue
    name="$(basename "$apk")"
    size="$(wc -c < "$apk" 2>/dev/null | tr -d ' ')"
    pm_out=""
    pm_rc=1
    if [ -n "$size" ]; then
      pm_out="$(cat "$apk" | pm install -r -S "$size" 2>&1)"
      pm_rc=$?
    fi
    if [ "$pm_rc" -eq 0 ]; then
      log_msg "[OK] Installed APK: $name ($pm_out)"
      rm -f "$apk"
      JUST_INSTALLED_APKS=$((JUST_INSTALLED_APKS + 1))
    else
      tmp_apk="/data/local/tmp/rhs_${name}"
      cp -f "$apk" "$tmp_apk" && chmod 0644 "$tmp_apk"
      pm_out2="$(pm install -r "$tmp_apk" 2>&1)"
      pm_rc2=$?
      rm -f "$tmp_apk"
      if [ "$pm_rc2" -eq 0 ]; then
        log_msg "[OK] Installed APK: $name (via /data/local/tmp: $pm_out2)"
        rm -f "$apk"
        JUST_INSTALLED_APKS=$((JUST_INSTALLED_APKS + 1))
      else
        log_msg "[FAIL] Could not install APK: $name (pipe: $pm_out | tmp: $pm_out2)"
        all_apks_ok=0
      fi
    fi
  done

  if [ "$all_apks_ok" = "1" ]; then
    rmdir "$STAGED_APK_DIR" 2>/dev/null || rm -rf "$STAGED_APK_DIR"
  fi
fi

# ----------------------------------------------------------------------------
# 4. Post-boot TrickyStore seed refinement (resolves live security_patch prop)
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
# 5. One-shot Play Integrity Fork / Fix initial fingerprint fetch
#    Note: Only run once playintegrityfix is actually active in /data/adb/modules
#          (not merely staged in modules_update on the same boot).
# ----------------------------------------------------------------------------
if [ -f "$MODDIR/.run_pif_once" ]; then
  PIF_DIR="/data/adb/modules/playintegrityfix"
  if [ -d "$PIF_DIR" ] && [ ! -f "$PIF_DIR/disable" ] && [ ! -f "$PIF_DIR/update" ]; then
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
  elif [ -d "/data/adb/modules_update/playintegrityfix" ] || [ -f "$PIF_DIR/update" ]; then
    log_msg "[INFO] PIF staged for next reboot; deferring Auto-PIF until active"
  else
    rm -f "$MODDIR/.run_pif_once"
  fi
fi

# Notify user when Recovery-staged modules finished installing natively
if [ "$JUST_INSTALLED_MODS" -gt 0 ]; then
  log_msg "[INFO] Installed $JUST_INSTALLED_MODS staged module(s) & $JUST_INSTALLED_APKS APK(s) — reboot once to activate all modules."
  cmd notification post -S bigtext -t "ANI-RootHiding-AIO" "rhs_staged" \
    "Installed $JUST_INSTALLED_MODS module(s) & $JUST_INSTALLED_APKS APK(s). Reboot once to activate your Root Hiding Stack!" >/dev/null 2>&1 || true
fi

# ----------------------------------------------------------------------------
# 6. Optional self-cleanup once all first-boot tasks finished
# ----------------------------------------------------------------------------
if [ -f "$MODDIR/.self_clean" ] && [ ! -d "$STAGED_MOD_DIR" ] && [ ! -d "$STAGED_APK_DIR" ] && \
   [ ! -f "$MODDIR/.run_pif_once" ] && [ ! -f "$MODDIR/.magisk_disable_zygisk" ] && [ ! -f "$MODDIR/.magisk_disable_denylist" ]; then
  log_msg "[OK] All first-boot tasks complete; marking meta-module for removal"
  touch "$MODDIR/remove"
fi

log_msg "=== First-Boot Automation Finished ==="
exit 0
