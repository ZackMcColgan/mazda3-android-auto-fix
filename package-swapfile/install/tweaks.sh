#!/bin/sh
# Optional USB-Only Swapfile Installer (Separate — never bundled into package/)
# Derived from Trevelopment/MZD-AIO (GPL-3.0) and Architecture 001 Section C Step 4.
# Target: 2017 Mazda3 CMU150 on firmware 59.00.502 NA with ID7 recovery.
# Strict POSIX /bin/sh (BusyBox ash-safe). USB-only swapfile; zero firmware writes.

STAGE_WIFI="/jci/scripts/stage_wifi.sh"
MIN_SWAP_BYTES=67108864

MYDIR=$(dirname -- "$(readlink -f "$0" 2>/dev/null || printf '%s\n' "$0")")
BACKUP_DIR="${MYDIR}/bakups/pre-swapfile-install"
LOGFILE="${MYDIR}/swapfile_install.log"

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
    /jci/tools/jci-dialog --info --title="USB Swapfile Install" --text="$*" --no-cancel &
  fi
}

abort_install() {
  _msg="$1"
  log_message "ABORT: ${_msg}"
  show_message "SWAPFILE INSTALL ABORTED:\n${_msg}\n\nNO REBOOT — UNPLUG USB."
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

# --- 1. Disable hardware watchdog and remount filesystems read-write ---
if [ -w "/sys/class/gpio/Watchdog Disable/value" ]; then
  echo 1 > "/sys/class/gpio/Watchdog Disable/value"
fi
mount -o rw,remount / || abort_install "Failed to remount / read-write"
mount -o rw,remount "${MYDIR}" 2>/dev/null || true

# --- 2. Verify USB writeability ---
if ! cp /jci/sm/sm.conf "${MYDIR}/.usb_write_test" 2>/dev/null || [ ! -s "${MYDIR}/.usb_write_test" ]; then
  rm -f "${MYDIR}/.usb_write_test" 2>/dev/null || true
  show_message "ERROR: USB drive is not writable. Aborting."
  sleep 6
  mount -o ro,remount / 2>/dev/null || true
  exit 1
fi
rm -f "${MYDIR}/.usb_write_test"

log_message "======================================================================"
log_message "START Optional USB Swapfile Install from ${MYDIR}"
show_message "USB Swapfile Install\nChecking firmware and USB swapfile..."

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

# --- 4. Verify pre-allocated USB swapfile exists on USB root ---
if [ ! -f "${MYDIR}/swapfile" ]; then
  abort_install "Missing ${MYDIR}/swapfile. Pre-create a 512 MB swapfile on USB per package-swapfile/README.md."
fi

SWAP_SIZE=$(wc -c < "${MYDIR}/swapfile" 2>/dev/null | tr -dc '0-9')
[ -n "${SWAP_SIZE}" ] || SWAP_SIZE=0
if [ "${SWAP_SIZE}" -lt "${MIN_SWAP_BYTES}" ]; then
  abort_install "USB swapfile is too small (${SWAP_SIZE} bytes; minimum ${MIN_SWAP_BYTES} bytes)."
fi
log_message "Verified USB swapfile present (${SWAP_SIZE} bytes)"

# --- 5. Back up stage_wifi.sh and meminfo to USB ---
mkdir -p "${BACKUP_DIR}" || abort_install "Failed to create ${BACKUP_DIR}"
if [ -f "${STAGE_WIFI}" ]; then
  cp -p "${STAGE_WIFI}" "${BACKUP_DIR}/stage_wifi.sh" || abort_install "Failed to back up stage_wifi.sh"
fi
cat /proc/meminfo > "${BACKUP_DIR}/meminfo_before.txt" 2>&1 || true
sync

# --- 6. Format and test USB-only swapfile ---
show_message "USB Swapfile Install\nInitializing USB swapfile..."
swapoff "${MYDIR}/swapfile" 2>/dev/null || true
mkswap "${MYDIR}/swapfile" >> "${LOGFILE}" 2>&1 || abort_install "mkswap failed on ${MYDIR}/swapfile"
swapon "${MYDIR}/swapfile" >> "${LOGFILE}" 2>&1 || abort_install "swapon test failed on ${MYDIR}/swapfile"
cat /proc/meminfo > "${BACKUP_DIR}/meminfo_during.txt" 2>&1 || true
swapoff "${MYDIR}/swapfile" 2>/dev/null || true
log_message "mkswap + swapon test succeeded on ${MYDIR}/swapfile"

# --- 7. Add marker-scoped USB swapfile boot block to stage_wifi.sh ---
if [ ! -f "${STAGE_WIFI}" ]; then
  printf '#!/bin/sh\n' > "${STAGE_WIFI}"
  chmod 755 "${STAGE_WIFI}"
fi

TMP_STAGE="${STAGE_WIFI}.tmp.$$"
awk '
  /^# BEGIN_MAZDA3_SWAPFILE$/ { in_block = 1; next }
  /^# END_MAZDA3_SWAPFILE$/   { in_block = 0; next }
  in_block                    { next }
  { print }
' "${STAGE_WIFI}" > "${TMP_STAGE}" || {
  rm -f "${TMP_STAGE}"
  abort_install "Failed to filter stage_wifi.sh"
}

cat >> "${TMP_STAGE}" <<'EOF'

# BEGIN_MAZDA3_SWAPFILE
(
  sleep 5
  for _usb_dir in /tmp/mnt/sd*; do
    if [ -f "${_usb_dir}/swapfile" ]; then
      mount -o rw,remount "${_usb_dir}" 2>/dev/null || true
      mkswap "${_usb_dir}/swapfile" >/dev/null 2>&1 || true
      swapon "${_usb_dir}/swapfile" >/dev/null 2>&1 && break
    fi
  done
) &
# END_MAZDA3_SWAPFILE
EOF

if ! sh -n "${TMP_STAGE}" 2>> "${LOGFILE}"; then
  rm -f "${TMP_STAGE}"
  if [ -s "${BACKUP_DIR}/stage_wifi.sh" ]; then
    cp -p "${BACKUP_DIR}/stage_wifi.sh" "${STAGE_WIFI}"
    chmod 755 "${STAGE_WIFI}"
  fi
  abort_install "stage_wifi.sh failed sh -n syntax check; backup restored"
fi

mv "${TMP_STAGE}" "${STAGE_WIFI}"
chmod 755 "${STAGE_WIFI}"

if ! sh -n "${STAGE_WIFI}" 2>> "${LOGFILE}"; then
  if [ -s "${BACKUP_DIR}/stage_wifi.sh" ]; then
    cp -p "${BACKUP_DIR}/stage_wifi.sh" "${STAGE_WIFI}"
    chmod 755 "${STAGE_WIFI}"
  fi
  abort_install "Installed stage_wifi.sh failed sh -n syntax check; backup restored"
fi

cp -p "${STAGE_WIFI}" "${BACKUP_DIR}/stage_wifi_after.sh" 2>/dev/null || true
log_message "Installed marker-scoped USB swapfile hook in stage_wifi.sh (sh -n OK)"

# --- 8. Sync and reboot cleanly ---
sync
show_message "USB SWAPFILE HOOK INSTALLED!\nKeep swapfile on USB when active.\nRebooting in 5 seconds..."
sleep 5
killall -q jci-dialog 2>/dev/null || true
sync
reboot &
exit 0
