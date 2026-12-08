#!/bin/sh
# Surgical Android Auto Update Installer (Phase 1 — verified gartnera/headunit 1.13)
# Derived from Trevelopment/MZD-AIO (GPL-3.0) and Architecture 001 Section B.4.
# Target: 2017 Mazda3 CMU150 on firmware 59.00.502 NA with ID7 recovery.
# Strict POSIX /bin/sh (BusyBox ash-safe). Surgical AA-only changes; zero firmware writes.

STAGE_WIFI="/jci/scripts/stage_wifi.sh"
ADDITIONAL_APPS_JSON="/jci/opera/opera_dir/userjs/additionalApps.json"
BIN_DIR="/tmp/mnt/data_persist/dev/bin"
AIO_APP_DIR="/jci/gui/apps"
APPS2RESOURCES=0
AA_PKG_VER="1.13-phase1"

MYDIR=$(dirname -- "$(readlink -f "$0" 2>/dev/null || printf '%s\n' "$0")")
BACKUP_DIR="${MYDIR}/bakups/pre-install"
LOGFILE="${MYDIR}/AA_fix_install.log"

timestamp() {
  date +"%Y-%m-%d %H:%M:%S" 2>/dev/null || printf 'no-date'
}

log_message() {
  printf '[%s] %s\n' "$(timestamp)" "$*" >> "${LOGFILE}" 2>/dev/null
  if command -v /bin/fsync >/dev/null 2>&1; then
    /bin/fsync "${LOGFILE}" 2>/dev/null || true
  fi
}

show_message() {
  if [ -x /jci/tools/jci-dialog ]; then
    killall -q jci-dialog 2>/dev/null || true
    /jci/tools/jci-dialog --info --title="AA Fix ${AA_PKG_VER}" --text="$*" --no-cancel &
  fi
}

abort_install() {
  _msg="$1"
  log_message "ABORT: ${_msg}"
  show_message "AA FIX ABORTED:\n${_msg}\n\nNO REBOOT — UNPLUG USB."
  sync
  sleep 8
  killall -q jci-dialog 2>/dev/null || true
  mount -o ro,remount / 2>/dev/null || true
  exit 1
}

get_cmu_sw_version() {
  if [ ! -r /jci/version.ini ]; then
    printf 'UNKNOWN\n'
    return 1
  fi
  _ver=$(grep '^JCI_SW_VER=' /jci/version.ini | head -n 1 | sed 's/^JCI_SW_VER="//; s/"$//; s/^.*_//')
  _patch=$(grep '^JCI_SW_VER_PATCH=' /jci/version.ini | head -n 1 | sed 's/^JCI_SW_VER_PATCH="//; s/"$//')
  _flavor=$(grep '^JCI_SW_FLAVOR=' /jci/version.ini | head -n 1 | sed 's/^JCI_SW_FLAVOR="//; s/"$//; s/^.*_//')
  if [ -n "${_flavor}" ]; then
    printf '%s%s-%s\n' "${_ver}" "${_patch}" "${_flavor}"
  else
    printf '%s%s\n' "${_ver}" "${_patch}"
  fi
}

get_mount_used_pct() {
  _pattern="$1"
  _pct=$(df -P 2>/dev/null | awk -v pat="${_pattern}" '$0 ~ pat { gsub(/%/, "", $5); print $5; exit }')
  if [ -z "${_pct}" ]; then
    _pct=$(df -h 2>/dev/null | awk -v pat="${_pattern}" '$0 ~ pat { for (i=1; i<=NF; i++) if ($i ~ /^[0-9]+%$/) { gsub(/%/, "", $i); print $i; exit } }')
  fi
  case "${_pct}" in
    ''|*[!0-9]*)
      printf '0\n'
      ;;
    *)
      printf '%s\n' "${_pct}"
      ;;
  esac
}

space_check() {
  USED_ROOTFS=$(get_mount_used_pct 'rootfs| /$')
  USED_DATA_PERSIST=$(get_mount_used_pct 'data_persist')
  USED_RESOURCES=$(get_mount_used_pct 'resources')

  log_message "Disk usage: rootfs=${USED_ROOTFS}% data_persist=${USED_DATA_PERSIST}% resources=${USED_RESOURCES}%"

  if [ "${USED_ROOTFS}" -ge 100 ]; then
    abort_install "rootfs is ${USED_ROOTFS}% full. Free space before installing."
  fi

  if [ "${USED_ROOTFS}" -gt 94 ]; then
    APPS2RESOURCES=1
    AIO_APP_DIR="/tmp/mnt/resources/aio/apps"
    mkdir -p "${AIO_APP_DIR}" || abort_install "Failed to create ${AIO_APP_DIR}"
    log_message "rootfs > 94% (${USED_ROOTFS}%); redirecting _androidauto install to ${AIO_APP_DIR}"
  else
    APPS2RESOURCES=0
    AIO_APP_DIR="/jci/gui/apps"
  fi
}

has_valid_aa_json_entry() {
  [ -f "${ADDITIONAL_APPS_JSON}" ] || return 1
  awk '
    { buf = buf " " $0 }
    END {
      while (match(buf, /\{[^{}]*\}/)) {
        obj = substr(buf, RSTART, RLENGTH)
        if (obj ~ /"name"[ \t]*:[ \t]*"_androidauto"/ && obj ~ /"preload"[ \t]*:[ \t]*"preload\.js"/) {
          found = 1
          break
        }
        buf = substr(buf, RSTART + RLENGTH)
      }
      exit(found ? 0 : 1)
    }
  ' "${ADDITIONAL_APPS_JSON}"
}

update_additional_apps_json() {
  if has_valid_aa_json_entry; then
    log_message "additionalApps.json already has valid _androidauto entry with preload.js; leaving untouched"
    return 0
  fi

  if [ ! -f "${ADDITIONAL_APPS_JSON}" ]; then
    mkdir -p "$(dirname -- "${ADDITIONAL_APPS_JSON}")"
    cat > "${ADDITIONAL_APPS_JSON}" <<'EOF'
[
  { "name": "_androidauto", "label": "Android Auto", "preload": "preload.js" }
]
EOF
    chmod 644 "${ADDITIONAL_APPS_JSON}"
    log_message "Created additionalApps.json with _androidauto entry"
  else
    _tmp_json="${ADDITIONAL_APPS_JSON}.tmp.$$"
    awk '
      { buf = buf " " $0 }
      END {
        n = 0
        while (match(buf, /\{[^{}]*\}/)) {
          obj = substr(buf, RSTART, RLENGTH)
          gsub(/^[ \t]+|[ \t]+$/, "", obj)
          if (obj !~ /"name"[ \t]*:[ \t]*"_androidauto"/) {
            n++
            items[n] = obj
          }
          buf = substr(buf, RSTART + RLENGTH)
        }
        n++
        items[n] = "{ \"name\": \"_androidauto\", \"label\": \"Android Auto\", \"preload\": \"preload.js\" }"
        print "["
        for (i = 1; i <= n; i++) {
          if (i < n) {
            print "  " items[i] ","
          } else {
            print "  " items[i]
          }
        }
        print "]"
      }
    ' "${ADDITIONAL_APPS_JSON}" > "${_tmp_json}" || {
      rm -f "${_tmp_json}"
      abort_install "Failed to rebuild additionalApps.json"
    }
    if [ ! -s "${_tmp_json}" ]; then
      rm -f "${_tmp_json}"
      abort_install "Rebuilt additionalApps.json was empty; original preserved"
    fi
    mv "${_tmp_json}" "${ADDITIONAL_APPS_JSON}"
    chmod 644 "${ADDITIONAL_APPS_JSON}"
    log_message "Updated additionalApps.json with _androidauto entry (other entries preserved)"
  fi

  if [ -f /jci/opera/opera_dir/userjs/nativeApps.js ]; then
    printf 'additionalApps = %s\n' "$(cat "${ADDITIONAL_APPS_JSON}")" > /jci/opera/opera_dir/userjs/nativeApps.js
    log_message "Refreshed nativeApps.js from additionalApps.json"
  fi
}

update_stage_wifi() {
  _tmp_stage="${STAGE_WIFI}.tmp.$$"

  if [ ! -f "${STAGE_WIFI}" ]; then
    printf '#!/bin/sh\n' > "${STAGE_WIFI}"
    chmod 755 "${STAGE_WIFI}"
  fi

  awk '
    /^# BEGIN_MAZDA3_AA_FIX$/ { in_block = 1; next }
    /^# END_MAZDA3_AA_FIX$/   { in_block = 0; next }
    in_block                  { next }
    /#### Android Auto start/ { next }
    /headunit-wrapper[ \t]*&/ { next }
    /check-usb\.sh[ \t]*&/    { next }
    /websocketd --port=9999/  { next }
    { print }
  ' "${STAGE_WIFI}" > "${_tmp_stage}" || {
    rm -f "${_tmp_stage}"
    abort_install "Failed to filter stage_wifi.sh"
  }

  if ! head -n 1 "${_tmp_stage}" | grep -Fq '#!/bin/sh'; then
    _tmp_hdr="${STAGE_WIFI}.hdr.$$"
    printf '#!/bin/sh\n' > "${_tmp_hdr}"
    cat "${_tmp_stage}" >> "${_tmp_hdr}"
    mv "${_tmp_hdr}" "${_tmp_stage}"
  fi

  cat >> "${_tmp_stage}" <<'EOF'

# BEGIN_MAZDA3_AA_FIX
/tmp/mnt/data_persist/dev/bin/headunit-wrapper &
# END_MAZDA3_AA_FIX
EOF

  if ! sh -n "${_tmp_stage}" 2>> "${LOGFILE}"; then
    rm -f "${_tmp_stage}"
    if [ -s "${BACKUP_DIR}/stage_wifi.sh" ]; then
      cp -p "${BACKUP_DIR}/stage_wifi.sh" "${STAGE_WIFI}"
    fi
    abort_install "stage_wifi.sh failed sh -n syntax check; backup restored"
  fi

  mv "${_tmp_stage}" "${STAGE_WIFI}"
  chmod 755 "${STAGE_WIFI}"

  if ! sh -n "${STAGE_WIFI}" 2>> "${LOGFILE}"; then
    if [ -s "${BACKUP_DIR}/stage_wifi.sh" ]; then
      cp -p "${BACKUP_DIR}/stage_wifi.sh" "${STAGE_WIFI}"
      chmod 755 "${STAGE_WIFI}"
    fi
    abort_install "Installed stage_wifi.sh failed sh -n check; backup restored"
  fi

  log_message "Updated stage_wifi.sh with marker-scoped AA block (sh -n OK)"
}

# --- 1. Disable hardware watchdog and remount filesystems read-write ---
if [ -w "/sys/class/gpio/Watchdog Disable/value" ]; then
  echo 1 > "/sys/class/gpio/Watchdog Disable/value"
fi
mount -o rw,remount / || abort_install "Failed to remount / read-write"
mount -o rw,remount "${MYDIR}" 2>/dev/null || true
mount -o rw,remount /tmp/mnt/resources 2>/dev/null || true

# --- 2. Verify USB writeability via copy-test ---
if ! cp /jci/sm/sm.conf "${MYDIR}/.usb_write_test" 2>/dev/null || [ ! -s "${MYDIR}/.usb_write_test" ]; then
  rm -f "${MYDIR}/.usb_write_test" 2>/dev/null || true
  show_message "ERROR: USB drive is not writable. Aborting."
  sleep 6
  mount -o ro,remount / 2>/dev/null || true
  exit 1
fi
rm -f "${MYDIR}/.usb_write_test"

log_message "======================================================================"
log_message "START Mazda3 AA Fix Install (${AA_PKG_VER}) from ${MYDIR}"
show_message "AA Fix ${AA_PKG_VER}\nChecking firmware and disk space..."

# --- 3. Hard firmware guard: 59.00.502 ONLY ---
CMU_SW_VER=$(get_cmu_sw_version)
log_message "Detected CMU_SW_VER=${CMU_SW_VER}"
case "${CMU_SW_VER}" in
  59.00.502|59.00.502[!0-9]*)
    log_message "Firmware guard passed: ${CMU_SW_VER}"
    ;;
  *)
    abort_install "Unsupported firmware '${CMU_SW_VER}'. Requires 59.00.502."
    ;;
esac

# --- 4. Verify staged USB payload is complete before touching CMU ---
SRC_BIN="${MYDIR}/config/androidauto/data_persist/dev/bin"
SRC_GUI="${MYDIR}/config/androidauto/jci/gui/apps/_androidauto"
for _req in \
  "${SRC_BIN}/headunit" \
  "${SRC_BIN}/headunit-wrapper" \
  "${SRC_BIN}/headunit.json" \
  "${SRC_BIN}/headunit_libs/libgsth264parse.so" \
  "${SRC_BIN}/headunit_libs/libmfw_gst_isink.so" \
  "${SRC_BIN}/headunit_libs/libunwind.so" \
  "${SRC_BIN}/headunit_libs/libunwind.so.8" \
  "${SRC_BIN}/headunit_libs/libunwind.so.8.0.1" \
  "${SRC_GUI}/aa.png" \
  "${SRC_GUI}/js/_androidautoApp.js" \
  "${SRC_GUI}/js/jquery.min.js" \
  "${SRC_GUI}/js/preload.js" \
  "${SRC_GUI}/templates/AndroidAuto/js/AndroidAutoTmplt.js"
do
  if [ ! -f "${_req}" ]; then
    abort_install "Missing staged file: ${_req}. Run scripts/stage-usb.sh first."
  fi
done
log_message "Verified all required staged USB payload files are present"

# --- 5. Space check ---
space_check

# --- 6. Pre-install backup to USB ---
show_message "AA Fix ${AA_PKG_VER}\nBacking up current AA state to USB..."
mkdir -p "${BACKUP_DIR}" || abort_install "Failed to create ${BACKUP_DIR}"

if [ -f "${STAGE_WIFI}" ]; then
  cp -p "${STAGE_WIFI}" "${BACKUP_DIR}/stage_wifi.sh" || abort_install "Failed to back up stage_wifi.sh"
fi
[ -f "${ADDITIONAL_APPS_JSON}" ] && cp -p "${ADDITIONAL_APPS_JSON}" "${BACKUP_DIR}/additionalApps.json"
[ -f "${BIN_DIR}/headunit.json" ] && cp -p "${BIN_DIR}/headunit.json" "${BACKUP_DIR}/headunit.json"
[ -f "${BIN_DIR}/headunit-wrapper" ] && cp -p "${BIN_DIR}/headunit-wrapper" "${BACKUP_DIR}/headunit-wrapper"
[ -f /tmp/mnt/data/headunit.log ] && cp -p /tmp/mnt/data/headunit.log "${BACKUP_DIR}/headunit.log"
[ -f /jci/version.ini ] && cp -p /jci/version.ini "${BACKUP_DIR}/version.ini"

df -h > "${BACKUP_DIR}/df.txt" 2>&1 || true
ls -la /jci/gui/apps/ > "${BACKUP_DIR}/gui_apps.txt" 2>&1 || true
ls -la "${BIN_DIR}/" > "${BACKUP_DIR}/data_persist_bin.txt" 2>&1 || true
if [ -f "${BIN_DIR}/headunit" ]; then
  wc -c "${BIN_DIR}/headunit" > "${BACKUP_DIR}/existing_headunit_info.txt" 2>&1 || true
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "${BIN_DIR}/headunit" >> "${BACKUP_DIR}/existing_headunit_info.txt" 2>&1 || true
  fi
fi
sync
log_message "Pre-install backup saved to ${BACKUP_DIR}"

# --- 7. Stop ONLY Android Auto processes ---
show_message "AA Fix ${AA_PKG_VER}\nStopping existing Android Auto processes..."
killall -q -9 headunit-wrapper 2>/dev/null || true
killall -q -TERM headunit 2>/dev/null || true
sleep 2
killall -q -9 headunit 2>/dev/null || true
killall -q -9 check-usb.sh 2>/dev/null || true
rm -rf /tmp/root/headunit-wrapper.lock /tmp/root/headunit.json /tmp/root/headunit.status /tmp/root/headunit-wireless.status /tmp/root/headunit-restarts 2>/dev/null || true
log_message "Stopped AA processes and cleared stale /tmp/root/headunit* state"

# --- 8. Replace ONLY Android Auto files ---
show_message "AA Fix ${AA_PKG_VER}\nInstalling verified 1.13 + wrapper + GUI..."
rm -rf /jci/gui/apps/_androidauto
rm -rf /tmp/mnt/resources/aio/apps/_androidauto
rm -rf /tmp/mnt/data_persist/dev/androidauto
rm -rf "${BIN_DIR}"/headunit*
rm -f "${BIN_DIR}/aaserver"
rm -f "${BIN_DIR}/check-usb.sh"
rm -f "${BIN_DIR}/usb-allow.list"
rm -f "${BIN_DIR}/input_filter"
rm -f /tmp/mnt/data/enable_input_filter
rm -f /tmp/mnt/data/input_filter

mkdir -p "${BIN_DIR}/headunit_libs" || abort_install "Failed to create ${BIN_DIR}/headunit_libs"
cp "${SRC_BIN}/headunit" "${BIN_DIR}/headunit" || abort_install "Failed to copy headunit"
cp "${SRC_BIN}/headunit-wrapper" "${BIN_DIR}/headunit-wrapper" || abort_install "Failed to copy headunit-wrapper"
cp "${SRC_BIN}/headunit.json" "${BIN_DIR}/headunit.json" || abort_install "Failed to copy headunit.json"
cp "${SRC_BIN}/headunit_libs/"*.so* "${BIN_DIR}/headunit_libs/" || abort_install "Failed to copy headunit_libs"

chmod 755 "${BIN_DIR}/headunit" "${BIN_DIR}/headunit-wrapper" "${BIN_DIR}/headunit_libs"
chmod 755 "${BIN_DIR}/headunit_libs/"*.so*
chmod 644 "${BIN_DIR}/headunit.json"

cp -r "${SRC_GUI}" "${AIO_APP_DIR}/_androidauto" || abort_install "Failed to copy _androidauto GUI"
chmod -R a+rX "${AIO_APP_DIR}/_androidauto"
if [ "${APPS2RESOURCES}" -eq 1 ]; then
  ln -sf "${AIO_APP_DIR}/_androidauto" /jci/gui/apps/_androidauto || abort_install "Failed to symlink _androidauto"
fi
log_message "Installed AA binaries to ${BIN_DIR} and GUI to ${AIO_APP_DIR}/_androidauto (APPS2RESOURCES=${APPS2RESOURCES})"

# --- 9. Surgically update stage_wifi.sh and additionalApps.json ---
update_stage_wifi
update_additional_apps_json

# Save post-install snapshots to USB for auditability
cp -p "${STAGE_WIFI}" "${BACKUP_DIR}/stage_wifi_after.sh" 2>/dev/null || true
if [ -f "${ADDITIONAL_APPS_JSON}" ]; then
  cp -p "${ADDITIONAL_APPS_JSON}" "${BACKUP_DIR}/additionalApps_after.json" 2>/dev/null || true
fi

# --- 10. Sync and reboot cleanly ---
sync
log_message "END Mazda3 AA Fix Install — SUCCESS. Rebooting."
show_message "AA Fix ${AA_PKG_VER} INSTALLED!\nRemove USB drive when screen blanks.\nRebooting in 5 seconds..."
sleep 5
killall -q jci-dialog 2>/dev/null || true
sync
reboot &
exit 0
