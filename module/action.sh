#!/system/bin/sh
# Modern Root Hiding Suite (ANI) — Root Manager Action Button Script
# Displays live status of your installed Modern Root Hiding Stack inside
# Magisk, KernelSU / KSU Next, or APatch Manager.

MODDIR="${0%/*}"

echo "============================================"
echo "  Modern Root Hiding Suite — Stack Status   "
echo "============================================"

if [ -f "$MODDIR/manifest.prop" ]; then
  bdate="$(grep '^build_date=' "$MODDIR/manifest.prop" | cut -d'=' -f2-)"
  bfp="$(grep '^bundle_fingerprint=' "$MODDIR/manifest.prop" | cut -d'=' -f2-)"
  echo "Bundle Build: ${bdate:-unknown} (${bfp:-dev})"
fi

echo ""
echo "--- Active Modules in /data/adb/modules ---"
for d in /data/adb/modules/*; do
  [ -d "$d" ] || continue
  [ -f "$d/module.prop" ] || continue
  mname="$(grep '^name=' "$d/module.prop" | head -n1 | cut -d'=' -f2- | tr -d '\r')"
  mver="$(grep '^version=' "$d/module.prop" | head -n1 | cut -d'=' -f2- | tr -d '\r')"
  state="ACTIVE"
  [ -f "$d/disable" ] && state="DISABLED"
  [ -f "$d/remove" ] && state="REMOVING"
  printf '  [%-8s] %-26s (%s)\n' "$state" "$mname" "$mver"
done

echo ""
echo "--- TrickyStore Quick Check ---"
TS_DIR="/data/adb/tricky_store"
if [ -d "$TS_DIR" ]; then
  if [ -f "$TS_DIR/keybox.xml" ]; then
    echo "  keybox.xml:     PRESENT ($(wc -c < "$TS_DIR/keybox.xml" | tr -d ' ') bytes)"
  else
    echo "  keybox.xml:     MISSING (import via Tricky Addon WebUI for Strong Integrity)"
  fi
  if [ -f "$TS_DIR/target.txt" ]; then
    tcnt="$(grep -cve '^[[:space:]]*$' -e '^[[:space:]]*#' "$TS_DIR/target.txt" 2>/dev/null || echo 0)"
    echo "  target.txt:     $tcnt target package(s)"
  else
    echo "  target.txt:     MISSING"
  fi
  if [ -f "$TS_DIR/security_patch.txt" ]; then
    echo "  security_patch: $(head -n1 "$TS_DIR/security_patch.txt" | tr -d '\r')"
  else
    echo "  security_patch: MISSING"
  fi
else
  echo "  /data/adb/tricky_store not found"
fi

echo ""
echo "--- Play Integrity Fingerprint Check ---"
PIF_DIR="/data/adb/modules/playintegrityfix"
if [ -f "$PIF_DIR/custom.pif.prop" ]; then
  echo "  custom.pif.prop: PRESENT ($(wc -c < "$PIF_DIR/custom.pif.prop" | tr -d ' ') bytes)"
elif [ -f "$PIF_DIR/custom.pif.json" ]; then
  echo "  custom.pif.json: PRESENT"
elif [ -f "$PIF_DIR/pif.json" ]; then
  echo "  pif.json:        PRESENT"
elif [ -f /data/adb/pif.json ]; then
  echo "  /data/adb/pif.json: PRESENT"
else
  echo "  PIF Fingerprint: Not yet generated (run PIF Action or wait for first online boot)"
fi

echo ""
echo "--- Pending First-Boot Automation ---"
pending=0
if [ -d "$MODDIR/staged_modules" ]; then
  echo "  Staged modules pending in $MODDIR/staged_modules"
  pending=1
fi
if [ -d "$MODDIR/staged_apks" ]; then
  echo "  Staged APKs pending in $MODDIR/staged_apks"
  pending=1
fi
if [ -f "$MODDIR/.run_pif_once" ]; then
  echo "  Auto-PIF fetch pending (runs on next online boot)"
  pending=1
fi
[ "$pending" = "0" ] && echo "  None pending (all automated tasks complete)"

if [ -f "$MODDIR/boot_automation.log" ]; then
  echo ""
  echo "--- Last Boot Automation Log ---"
  tail -n 10 "$MODDIR/boot_automation.log"
fi

echo ""
echo "============================================"
exit 0
