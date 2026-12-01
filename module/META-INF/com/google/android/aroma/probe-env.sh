#!/sbin/sh
# ANI-RootHiding-AIO Environment Probe
# Detects root manager, SUSFS kernel capability, Android info, BOOTMODE,
# and existing modules. Writes results to $AROMA_TMP/env.prop.

T="${AROMA_TMP:-/tmp/aroma}"
mkdir -p "$T" 2>/dev/null || true

# 1. Detect Volume Key / Booted Android Mode
is_volkey=0
if [ "$AROMA_VOLKEY" = "1" ] || [ "$BOOTMODE" = "true" ] || [ "$BOOTMODE" = "1" ]; then
  is_volkey=1
fi

# 2. Detect Root Manager
is_ksu=0
is_apatch=0
is_magisk=0
root_mgr="Unknown (Recovery)"

if [ "$KSU" = "true" ] || [ -x /data/adb/ksud ] || [ -d /data/adb/ksu ]; then
  is_ksu=1
  root_mgr="KernelSU / KSU Next"
elif [ "$APATCH" = "true" ] || [ -x /data/adb/apd ] || [ -d /data/adb/ap ]; then
  is_apatch=1
  root_mgr="APatch"
elif [ -d /data/adb/magisk ] || command -v magisk >/dev/null 2>&1; then
  is_magisk=1
  root_mgr="Magisk"
fi

# 3. Detect SUSFS Kernel Support
has_susfs=0
susfs_label="Not detected"
kver="$(uname -r 2>/dev/null || echo unknown)"
if [ -d /sys/fs/susfs ] || [ -x /data/adb/ksu/bin/ksu_susfs ] || [ -d /data/adb/modules/susfs4ksu ]; then
  has_susfs=1
  susfs_label="Detected"
else
  case "$kver" in
    *susfs*|*SUSFS*)
      has_susfs=1
      susfs_label="Detected ($kver)"
      ;;
  esac
fi

# 4. Device / Android metadata
arch="$(uname -m 2>/dev/null || echo arm64)"
sdk="$(getprop ro.build.version.sdk 2>/dev/null || echo '?')"
android_rel="$(getprop ro.build.version.release 2>/dev/null || echo '?')"
model="$(getprop ro.product.model 2>/dev/null || echo 'Android Device')"
[ -z "$model" ] && model="Android Device"
[ -z "$android_rel" ] && android_rel="?"
[ -z "$sdk" ] && sdk="?"

# 5. Count existing installed modules
existing_count=0
if [ -d /data/adb/modules ]; then
  for d in /data/adb/modules/*; do
    [ -d "$d" ] && existing_count=$((existing_count + 1))
  done
fi

cat > "$T/env.prop" <<EOF
is_volkey=$is_volkey
is_ksu=$is_ksu
is_apatch=$is_apatch
is_magisk=$is_magisk
root_mgr=$root_mgr
has_susfs=$has_susfs
susfs_label=$susfs_label
kernel=$kver
arch=$arch
sdk=$sdk
android_rel=$android_rel
model=$model
existing_modules=$existing_count
EOF

exit 0
