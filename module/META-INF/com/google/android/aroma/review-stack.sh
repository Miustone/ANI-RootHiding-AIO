#!/sbin/sh
# ANI-RootHiding-AIO Stack Resolver & Compatibility Checker
# Expands either a preset (preset.prop) or custom form selections
# (custom_core.prop + custom_extras.prop) into:
#   - $AROMA_TMP/install_queue.db  (order|id|type|filename|name|tag)
#   - $AROMA_TMP/review.prop       (summary counters & warning count)
#   - $AROMA_TMP/review.txt        (human-readable review screen)

T="${AROMA_TMP:-/tmp/aroma}"
CATALOG="$T/catalog.db"
ENV_PROP="$T/env.prop"
PRESET_PROP="$T/preset.prop"
CORE_PROP="$T/custom_core.prop"
EXTRAS_PROP="$T/custom_extras.prop"

read_kv() {
  [ -f "$1" ] || return 0
  grep -E "^${2}=" "$1" 2>/dev/null | head -n1 | cut -d'=' -f2- | tr -d '\r'
}

PRESET="$(read_kv "$PRESET_PROP" "selected")"
[ -z "$PRESET" ] && PRESET="1"

IS_KSU="$(read_kv "$ENV_PROP" "is_ksu")"
IS_MAGISK="$(read_kv "$ENV_PROP" "is_magisk")"
HAS_SUSFS="$(read_kv "$ENV_PROP" "has_susfs")"
IS_VOLKEY="$(read_kv "$ENV_PROP" "is_volkey")"
ROOT_MGR="$(read_kv "$ENV_PROP" "root_mgr")"

# Selection state flags (0 or 1)
sel_susfs4ksu=0
sel_rezygisk=0
sel_zygisknext=0
sel_treatwheel=0
sel_nohello=0
sel_trickystore_oss=0
sel_trickystore=0
sel_tricky_addon=0
sel_pif_fork=0
sel_pif_inject=0
sel_vbmeta_disguiser=0
sel_hma_oss=0
sel_vector=0
sel_vpnhide_zygisk=0
sel_isolpolicy=0
sel_settingsfirewall=0
sel_vpnhide_apk=0
sel_ksuwebui=0
auto_cleanup=1
auto_trickystore=1
auto_pif=1
meta_mode="keep_helper"

preset_name="Recommended Modern Stack"

case "$PRESET" in
  1)
    preset_name="Recommended Modern Stack"
    [ "$IS_KSU" = "1" ] && [ "$HAS_SUSFS" = "1" ] && sel_susfs4ksu=1
    sel_rezygisk=1
    sel_treatwheel=1
    sel_trickystore_oss=1
    sel_tricky_addon=1
    sel_pif_fork=1
    sel_vbmeta_disguiser=1
    sel_hma_oss=1
    [ "$IS_MAGISK" = "1" ] && sel_ksuwebui=1
    ;;
  2)
    preset_name="Paranoid Banking / Full Stack"
    [ "$IS_KSU" = "1" ] && [ "$HAS_SUSFS" = "1" ] && sel_susfs4ksu=1
    sel_rezygisk=1
    sel_treatwheel=1
    sel_trickystore_oss=1
    sel_tricky_addon=1
    sel_pif_fork=1
    sel_vbmeta_disguiser=1
    sel_hma_oss=1
    sel_vector=1
    sel_vpnhide_zygisk=1
    sel_isolpolicy=1
    sel_settingsfirewall=1
    sel_vpnhide_apk=1
    [ "$IS_MAGISK" = "1" ] && sel_ksuwebui=1
    ;;
  3)
    preset_name="Minimal Play Integrity Stack"
    sel_rezygisk=1
    sel_trickystore_oss=1
    sel_tricky_addon=1
    sel_pif_fork=1
    [ "$IS_MAGISK" = "1" ] && sel_ksuwebui=1
    ;;
  4)
    preset_name="Custom Stack Selection"
    [ "$(read_kv "$CORE_PROP" "susfs4ksu")" = "1" ] && sel_susfs4ksu=1

    case "$(read_kv "$CORE_PROP" "zygisk")" in
      rezygisk) sel_rezygisk=1 ;;
      zygisknext) sel_zygisknext=1 ;;
    esac

    case "$(read_kv "$CORE_PROP" "hider")" in
      treatwheel) sel_treatwheel=1 ;;
      nohello) sel_nohello=1 ;;
    esac

    case "$(read_kv "$CORE_PROP" "attestation")" in
      trickystore_oss) sel_trickystore_oss=1 ;;
      trickystore) sel_trickystore=1 ;;
    esac

    case "$(read_kv "$CORE_PROP" "integrity")" in
      pif_fork) sel_pif_fork=1 ;;
      pif_inject) sel_pif_inject=1 ;;
    esac

    [ "$(read_kv "$EXTRAS_PROP" "tricky_addon")" = "1" ] && sel_tricky_addon=1
    [ "$(read_kv "$EXTRAS_PROP" "vbmeta_disguiser")" = "1" ] && sel_vbmeta_disguiser=1
    [ "$(read_kv "$EXTRAS_PROP" "hma_oss")" = "1" ] && sel_hma_oss=1
    [ "$(read_kv "$EXTRAS_PROP" "vector")" = "1" ] && sel_vector=1
    [ "$(read_kv "$EXTRAS_PROP" "vpnhide_zygisk")" = "1" ] && sel_vpnhide_zygisk=1

    [ "$(read_kv "$EXTRAS_PROP" "isolpolicy")" = "1" ] && sel_isolpolicy=1
    [ "$(read_kv "$EXTRAS_PROP" "settingsfirewall")" = "1" ] && sel_settingsfirewall=1
    [ "$(read_kv "$EXTRAS_PROP" "vpnhide_apk")" = "1" ] && sel_vpnhide_apk=1
    [ "$(read_kv "$EXTRAS_PROP" "ksuwebui")" = "1" ] && sel_ksuwebui=1

    auto_cleanup=0
    auto_trickystore=0
    auto_pif=0
    [ "$(read_kv "$EXTRAS_PROP" "auto_cleanup")" = "1" ] && auto_cleanup=1
    [ "$(read_kv "$EXTRAS_PROP" "auto_trickystore")" = "1" ] && auto_trickystore=1
    [ "$(read_kv "$EXTRAS_PROP" "auto_pif")" = "1" ] && auto_pif=1

    mm="$(read_kv "$EXTRAS_PROP" "meta_mode")"
    [ -n "$mm" ] && meta_mode="$mm"
    ;;
esac

is_selected() {
  case "$1" in
    susfs4ksu) echo "$sel_susfs4ksu" ;;
    rezygisk) echo "$sel_rezygisk" ;;
    zygisknext) echo "$sel_zygisknext" ;;
    treatwheel) echo "$sel_treatwheel" ;;
    nohello) echo "$sel_nohello" ;;
    trickystore_oss) echo "$sel_trickystore_oss" ;;
    trickystore) echo "$sel_trickystore" ;;
    tricky_addon) echo "$sel_tricky_addon" ;;
    pif_fork) echo "$sel_pif_fork" ;;
    pif_inject) echo "$sel_pif_inject" ;;
    vbmeta_disguiser) echo "$sel_vbmeta_disguiser" ;;
    hma_oss) echo "$sel_hma_oss" ;;
    vector) echo "$sel_vector" ;;
    vpnhide_zygisk) echo "$sel_vpnhide_zygisk" ;;
    isolpolicy) echo "$sel_isolpolicy" ;;
    settingsfirewall) echo "$sel_settingsfirewall" ;;
    vpnhide_apk) echo "$sel_vpnhide_apk" ;;
    ksuwebui) echo "$sel_ksuwebui" ;;
    *) echo "0" ;;
  esac
}

QUEUE="$T/install_queue.db"
REVIEW="$T/review.txt"
WARN_FILE="$T/warnings.txt"

: > "$QUEUE"
: > "$WARN_FILE"

mod_count=0
apk_count=0

if [ -f "$CATALOG" ]; then
  while IFS='|' read -r c_order c_id c_type c_layer c_file c_name c_tag c_repo; do
    case "$c_order" in
      ''|'#'*) continue ;;
    esac
    if [ "$(is_selected "$c_id")" = "1" ]; then
      printf '%s|%s|%s|%s|%s|%s\n' "$c_order" "$c_id" "$c_type" "$c_file" "$c_name" "$c_tag" >> "$QUEUE"
      if [ "$c_type" = "module" ]; then
        mod_count=$((mod_count + 1))
      else
        apk_count=$((apk_count + 1))
      fi
    fi
  done < "$CATALOG"
fi

total_count=$((mod_count + apk_count))

# Compatibility & dependency checks
warn_count=0
add_warn() {
  warn_count=$((warn_count + 1))
  printf '[!] %s\n' "$1" >> "$WARN_FILE"
}

if [ "$sel_treatwheel" = "1" ] && [ "$sel_rezygisk" != "1" ]; then
  add_warn "Treat Wheel requires ReZygisk (if ReZygisk is not already installed, select ReZygisk or switch to NoHello)."
fi

if [ "$sel_susfs4ksu" = "1" ] && [ "$HAS_SUSFS" != "1" ]; then
  add_warn "SUSFS for KernelSU was selected, but no SUSFS-patched kernel was detected. Only flash SUSFS on a SUSFS GKI kernel!"
fi

if [ "$sel_tricky_addon" = "1" ] && [ "$sel_trickystore_oss" != "1" ] && [ "$sel_trickystore" != "1" ]; then
  add_warn "Tricky Addon WebUI requires TrickyStore or TrickyStore OSS (ignore if already installed)."
fi

if [ "$sel_vector" != "1" ]; then
  if [ "$sel_isolpolicy" = "1" ] || [ "$sel_settingsfirewall" = "1" ] || [ "$sel_vpnhide_apk" = "1" ]; then
    add_warn "Xposed APK(s) selected without Vector (LSPosed) (ignore if Vector/LSPosed is already installed)."
  fi
fi

if [ "$sel_vpnhide_zygisk" = "1" ] && [ "$sel_vpnhide_apk" != "1" ]; then
  add_warn "VPN Hide Zygisk Core selected without VPN Hide Manager APK."
fi

# Build human-readable review text
{
  printf 'Preset:       %s\n' "$preset_name"
  printf 'Root Manager: %s\n' "${ROOT_MGR:-Unknown}"
  printf 'Items Queued: %d Root Module(s) + %d APK(s)\n' "$mod_count" "$apk_count"
  printf 'Automation:   Cleanup=%s | TrickyStore=%s | Auto-PIF=%s\n' \
    "$([ "$auto_cleanup" = "1" ] && echo ON || echo OFF)" \
    "$([ "$auto_trickystore" = "1" ] && echo ON || echo OFF)" \
    "$([ "$auto_pif" = "1" ] && echo ON || echo OFF)"
  if [ "$meta_mode" = "self_clean" ]; then
    printf 'Meta-Module:  Self-remove after first boot (Zero extra module)\n'
  else
    printf 'Meta-Module:  Keep lightweight Status Helper (action.sh)\n'
  fi
  printf '\n=== Root Modules (installed in order) ===\n'
  if [ "$mod_count" -eq 0 ]; then
    printf '  (none selected)\n'
  else
    idx=0
    while IFS='|' read -r q_ord q_id q_type q_file q_name q_tag; do
      [ "$q_type" = "module" ] || continue
      idx=$((idx + 1))
      printf '  %d. %s [%s]\n' "$idx" "$q_name" "$q_tag"
    done < "$QUEUE"
  fi

  printf '\n=== Companion / Xposed APKs ===\n'
  if [ "$apk_count" -eq 0 ]; then
    printf '  (none selected)\n'
  else
    if [ "$IS_VOLKEY" = "1" ]; then
      printf '  (Installed directly via pm install during flash)\n'
    else
      printf '  (Recovery Mode: staged for automatic install on first boot)\n'
    fi
    idx=0
    while IFS='|' read -r q_ord q_id q_type q_file q_name q_tag; do
      [ "$q_type" = "apk" ] || continue
      idx=$((idx + 1))
      printf '  %d. %s [%s]\n' "$idx" "$q_name" "$q_tag"
    done < "$QUEUE"
  fi

  if [ "$warn_count" -gt 0 ]; then
    printf '\n=== Compatibility Warnings (%d) ===\n' "$warn_count"
    cat "$WARN_FILE"
  else
    printf '\n=== Compatibility Check ===\n'
    printf '  OK: No dependency or conflict issues detected.\n'
  fi
} > "$REVIEW"

cat > "$T/review.prop" <<EOF
preset_name=$preset_name
mod_count=$mod_count
apk_count=$apk_count
total_count=$total_count
warn_count=$warn_count
auto_cleanup=$auto_cleanup
auto_trickystore=$auto_trickystore
auto_pif=$auto_pif
meta_mode=$meta_mode
EOF

exit 0
