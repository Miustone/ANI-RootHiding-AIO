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
  mid="$(grep '^id=' "$d/module.prop" | head -n1 | cut -d'=' -f2- | tr -d '\r')"
  mname="$(grep '^name=' "$d/module.prop" | head -n1 | cut -d'=' -f2- | tr -d '\r')"
  mver="$(grep '^version=' "$d/module.prop" | head -n1 | cut -d'=' -f2- | tr -d '\r')"
  state="ACTIVE"
  [ -f "$d/disable" ] && state="DISABLED"
  [ -f "$d/remove" ] && state="REMOVING"
  printf '  [%-8s] %-24s (%s)\n' "$state" "$mname" "$mver"
done

echo ""
echo "--- TrickyStore Quick Check ---"
TS_DIR="/data/adb/tricky_store"
if [ -d "$TS_DIR" ]; then
  if [ -f "$TS_DIR/keybox.xml" ]; then
    echo "  keybox.xml: PRESENT ($(wc -c < "$TS_DIR/keybox.xml" | tr -d ' ') bytes)"
  else
    echo "  keybox.xml: MISSING (configure via Tricky Addon WebUI)"
  fi
  if [ -f "$TS_DIR/target.txt" ]; then
    tcnt="$(grep -cve '^[[:space:]]*$' -e '^[[:space:]]*#' "$TS_DIR/target.txt" 2>/dev/null || echo 0)"
    echo "  target.txt: $tcnt target package(s)"
  else
    echo "  target.txt: MISSING (configure via Tricky Addon WebUI)"
  fi
else
  echo "  /data/adb/tricky_store not found"
fi

echo ""
echo "--- Staged APKs ---"
if [ -d "$MODDIR/staged_apks" ]; then
  echo "  Pending first-boot APKs found in $MODDIR/staged_apks"
else
  echo "  None pending (all APKs installed or none selected)"
fi

echo ""
echo "============================================"
exit 0
