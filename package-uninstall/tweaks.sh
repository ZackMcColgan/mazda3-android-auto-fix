#!/bin/sh
# Surgical Android Auto Uninstaller / Rollback Package (Phase 1)
# Derived from Trevelopment/MZD-AIO (GPL-3.0) and Architecture 001 Section B.4.
# Target: 2017 Mazda3 CMU150 on firmware 59.00.502 NA with ID7 recovery.
# Strict POSIX /bin/sh (BusyBox ash-safe). Surgical AA-only removal; zero firmware writes.
#
# Default mode: cleanly removes Android Auto files and hooks while preserving all
# other tweaks, apps, and userjs infrastructure.
# Optional restore mode: if the owner copies a prior pre-install snapshot containing
# stage_wifi.sh, headunit-wrapper, and headunit.json into ${MYDIR}/restore/, restores
# those saved files (with sh -n verification) instead of removing AA.

STAGE_WIFI="/jci/scripts/stage_wifi.sh"
ADDITIONAL_APPS_JSON="/jci/opera/opera_dir/userjs/additionalApps.json"
BIN_DIR="/tmp/mnt/data_persist/dev/bin"
AA_PKG_VER="1.13-phase1-uninstall"

MYDIR=$(dirname -- "$(readlink -f "$0" 2>/dev/null || printf '%s\n' "$0")")
BACKUP_DIR="${MYDIR}/bakups/pre-uninstall"
RESTORE_DIR="${MYDIR}/restore"
LOGFILE="${MYDIR}/AA_fix_uninstall.log"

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
    /jci/tools/jci-dialog --info --title="AA Uninstall" --text="$*" --no-cancel &
  fi
}

abort_uninstall() {
  _msg="$1"
  log_message "ABORT: ${_msg}"
  show_message "AA UNINSTALL ABORTED:\n${_msg}\n\nNO REBOOT — UNPLUG USB."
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

remove_aa_from_additional_apps_json() {
  [ -f "${ADDITIONAL_APPS_JSON}" ] || return 0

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
    abort_uninstall "Failed to filter additionalApps.json"
  }

  if [ ! -s "${_tmp_json}" ]; then
    rm -f "${_tmp_json}"
    abort_uninstall "Filtered additionalApps.json was empty; original preserved"
  fi

  mv "${_tmp_json}" "${ADDITIONAL_APPS_JSON}"
  chmod 644 "${ADDITIONAL_APPS_JSON}"
  log_message "Removed _androidauto entry from additionalApps.json (all other entries and userjs files preserved)"

  if [ -f /jci/opera/opera_dir/userjs/nativeApps.js ]; then
    printf 'additionalApps = %s\n' "$(cat "${ADDITIONAL_APPS_JSON}")" > /jci/opera/opera_dir/userjs/nativeApps.js
    log_message "Refreshed nativeApps.js from additionalApps.json"
  fi
}

clean_stage_wifi() {
  [ -f "${STAGE_WIFI}" ] || return 0

  _tmp_stage="${STAGE_WIFI}.tmp.$$"
  awk '
    /^# BEGIN_MAZDA3_AA_FIX$/ { in_block = 1; next }
    /^# END_MAZDA3_AA_FIX$/   { in_block = 0; next }
    in_block                  { next }
    /#### Android Auto start/ { next }
    /Android Auto start/      { next }
    /headunit-wrapper[ \t]*&/ { next }
    /check-usb\.sh[ \t]*&/    { next }
    /websocketd --port=9999/  { next }
    { print }
  ' "${STAGE_WIFI}" > "${_tmp_stage}" || {
    rm -f "${_tmp_stage}"
    abort_uninstall "Failed to clean stage_wifi.sh"
  }

  if ! sh -n "${_tmp_stage}" 2>> "${LOGFILE}"; then
    rm -f "${_tmp_stage}"
    if [ -s "${BACKUP_DIR}/stage_wifi.sh" ]; then
      cp -p "${BACKUP_DIR}/stage_wifi.sh" "${STAGE_WIFI}"
      chmod 755 "${STAGE_WIFI}"
    fi
    abort_uninstall "Cleaned stage_wifi.sh failed sh -n syntax check; backup restored"
  fi

  mv "${_tmp_stage}" "${STAGE_WIFI}"
  chmod 755 "${STAGE_WIFI}"

  if ! sh -n "${STAGE_WIFI}" 2>> "${LOGFILE}"; then
    if [ -s "${BACKUP_DIR}/stage_wifi.sh" ]; then
      cp -p "${BACKUP_DIR}/stage_wifi.sh" "${STAGE_WIFI}"
      chmod 755 "${STAGE_WIFI}"
    fi
    abort_uninstall "Installed stage_wifi.sh failed sh -n syntax check; backup restored"
  fi

  log_message "Cleaned AA entries from stage_wifi.sh (sh -n OK)"
}

# --- 1. Disable hardware watchdog and remount filesystems read-write ---
if [ -w "/sys/class/gpio/Watchdog Disable/value" ]; then
  echo 1 > "/sys/class/gpio/Watchdog Disable/value"
fi
mount -o rw,remount / || abort_uninstall "Failed to remount / read-write"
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
log_message "START Mazda3 AA Surgical Uninstall (${AA_PKG_VER}) from ${MYDIR}"
show_message "AA Uninstaller\nChecking firmware and backing up current state..."

# --- 3. Hard firmware guard: 59.00.502 ONLY ---
CMU_SW_VER=$(get_cmu_sw_version)
log_message "Detected CMU_SW_VER=${CMU_SW_VER}"
case "${CMU_SW_VER}" in
  59.00.502|59.00.502[!0-9]*)
    log_message "Firmware guard passed: ${CMU_SW_VER}"
    ;;
  *)
    abort_uninstall "Unsupported firmware '${CMU_SW_VER}'. Requires 59.00.502."
    ;;
esac

# --- 4. Pre-uninstall backup to USB ---
mkdir -p "${BACKUP_DIR}" || abort_uninstall "Failed to create ${BACKUP_DIR}"
if [ -f "${STAGE_WIFI}" ]; then
  cp -p "${STAGE_WIFI}" "${BACKUP_DIR}/stage_wifi.sh" || abort_uninstall "Failed to back up stage_wifi.sh"
fi
[ -f "${ADDITIONAL_APPS_JSON}" ] && cp -p "${ADDITIONAL_APPS_JSON}" "${BACKUP_DIR}/additionalApps.json"
[ -f "${BIN_DIR}/headunit.json" ] && cp -p "${BIN_DIR}/headunit.json" "${BACKUP_DIR}/headunit.json"
[ -f "${BIN_DIR}/headunit-wrapper" ] && cp -p "${BIN_DIR}/headunit-wrapper" "${BACKUP_DIR}/headunit-wrapper"
[ -f /tmp/mnt/data/headunit.log ] && cp -p /tmp/mnt/data/headunit.log "${BACKUP_DIR}/headunit.log"
[ -f /tmp/mnt/data/headunit.log.prev ] && cp -p /tmp/mnt/data/headunit.log.prev "${BACKUP_DIR}/headunit.log.prev"
df -h > "${BACKUP_DIR}/df.txt" 2>&1 || true
ls -la /jci/gui/apps/ > "${BACKUP_DIR}/gui_apps.txt" 2>&1 || true
sync
log_message "Pre-uninstall backup saved to ${BACKUP_DIR}"

# --- 5. Stop ONLY AA processes (headunit-wrapper BEFORE headunit) ---
show_message "AA Uninstaller\nStopping Android Auto processes..."
killall -q -9 headunit-wrapper 2>/dev/null || true
killall -q -TERM headunit 2>/dev/null || true
sleep 2
killall -q -9 headunit 2>/dev/null || true
killall -q -9 check-usb.sh 2>/dev/null || true
rm -rf /tmp/root/headunit-wrapper.lock /tmp/root/headunit.json /tmp/root/headunit.status /tmp/root/headunit-wireless.status /tmp/root/headunit-restarts 2>/dev/null || true
log_message "Stopped headunit-wrapper, headunit, and check-usb.sh"

# --- 6. Restore snapshot OR cleanly remove Android Auto ---
if [ -s "${RESTORE_DIR}/stage_wifi.sh" ] && \
   [ -s "${RESTORE_DIR}/headunit-wrapper" ] && \
   [ -s "${RESTORE_DIR}/headunit.json" ]; then
  log_message "Detected owner-provided restore snapshot in ${RESTORE_DIR}; validating before restore"
  if ! sh -n "${RESTORE_DIR}/stage_wifi.sh" 2>> "${LOGFILE}"; then
    abort_uninstall "Restore snapshot stage_wifi.sh failed sh -n; refusing to apply"
  fi
  if ! sh -n "${RESTORE_DIR}/headunit-wrapper" 2>> "${LOGFILE}"; then
    abort_uninstall "Restore snapshot headunit-wrapper failed sh -n; refusing to apply"
  fi
  show_message "AA Uninstaller\nRestoring pre-install AA snapshot..."
  cp -p "${RESTORE_DIR}/headunit-wrapper" "${BIN_DIR}/headunit-wrapper" || abort_uninstall "Failed to restore headunit-wrapper"
  chmod 755 "${BIN_DIR}/headunit-wrapper"
  cp -p "${RESTORE_DIR}/headunit.json" "${BIN_DIR}/headunit.json" || abort_uninstall "Failed to restore headunit.json"
  chmod 644 "${BIN_DIR}/headunit.json"
  if [ -s "${RESTORE_DIR}/headunit" ]; then
    cp -p "${RESTORE_DIR}/headunit" "${BIN_DIR}/headunit" || abort_uninstall "Failed to restore headunit binary"
    chmod 755 "${BIN_DIR}/headunit"
  fi
  cp -p "${RESTORE_DIR}/stage_wifi.sh" "${STAGE_WIFI}" || abort_uninstall "Failed to restore stage_wifi.sh"
  chmod 755 "${STAGE_WIFI}"
  if [ -s "${RESTORE_DIR}/additionalApps.json" ]; then
    cp -p "${RESTORE_DIR}/additionalApps.json" "${ADDITIONAL_APPS_JSON}"
    chmod 644 "${ADDITIONAL_APPS_JSON}"
  fi
  log_message "Restored AA snapshot from ${RESTORE_DIR}"
else
  show_message "AA Uninstaller\nRemoving Android Auto files and hooks..."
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

  clean_stage_wifi
  remove_aa_from_additional_apps_json
  log_message "Completed clean surgical removal of Android Auto"
fi

cp -p "${STAGE_WIFI}" "${BACKUP_DIR}/stage_wifi_after.sh" 2>/dev/null || true
if [ -f "${ADDITIONAL_APPS_JSON}" ]; then
  cp -p "${ADDITIONAL_APPS_JSON}" "${BACKUP_DIR}/additionalApps_after.json" 2>/dev/null || true
fi

# --- 7. Sync and reboot cleanly ---
sync
log_message "END Mazda3 AA Surgical Uninstall — SUCCESS. Rebooting."
show_message "AA UNINSTALL COMPLETE!\nRemove USB drive when screen blanks.\nRebooting in 5 seconds..."
sleep 5
killall -q jci-dialog 2>/dev/null || true
sync
reboot &
exit 0
