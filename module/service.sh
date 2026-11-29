#!/system/bin/sh
# Modern Root Hiding Suite (ANI) — First-Boot Service
# 1. Installs any APKs staged during Custom Recovery (BOOTMODE=0) flashing.
# 2. If user chose "Self-Remove After Boot", marks this meta-module for removal
#    once all staged APKs are installed.

MODDIR="${0%/*}"
STAGED_DIR="$MODDIR/staged_apks"
LOG="$MODDIR/boot_apk_install.log"

# Fast exit if nothing to do
if [ ! -d "$STAGED_DIR" ] && [ ! -f "$MODDIR/.self_clean" ]; then
  exit 0
fi

# Wait for Android boot completion & package manager readiness
tries=0
while [ "$(getprop sys.boot_completed 2>/dev/null)" != "1" ] && [ "$tries" -lt 120 ]; do
  sleep 2
  tries=$((tries + 1))
done
sleep 5

if [ -d "$STAGED_DIR" ]; then
  {
    printf '=== First-Boot APK Installer (%s) ===\n' "$(date 2>/dev/null || echo boot)"
  } >> "$LOG"

  all_ok=1
  for apk in "$STAGED_DIR"/*.apk; do
    [ -f "$apk" ] || continue
    name="$(basename "$apk")"
    size="$(wc -c < "$apk" 2>/dev/null | tr -d ' ')"
    if [ -n "$size" ] && pm install -r -S "$size" < "$apk" >> "$LOG" 2>&1; then
      printf '[OK] Installed %s\n' "$name" >> "$LOG"
      rm -f "$apk"
    else
      tmp_apk="/data/local/tmp/rhs_${name}"
      cp -f "$apk" "$tmp_apk" && chmod 0644 "$tmp_apk"
      if pm install -r "$tmp_apk" >> "$LOG" 2>&1; then
        printf '[OK] Installed %s (via /data/local/tmp)\n' "$name" >> "$LOG"
        rm -f "$apk" "$tmp_apk"
      else
        printf '[FAIL] Could not install %s (will retry next boot)\n' "$name" >> "$LOG"
        rm -f "$tmp_apk"
        all_ok=0
      fi
    fi
  done

  if [ "$all_ok" = "1" ]; then
    rmdir "$STAGED_DIR" 2>/dev/null || rm -rf "$STAGED_DIR"
  fi
fi

if [ -f "$MODDIR/.self_clean" ] && [ ! -d "$STAGED_DIR" ]; then
  touch "$MODDIR/remove"
fi

exit 0
