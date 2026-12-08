#!/bin/sh
# Stage verified USB packages into gitignored dist/ directories.
# Pins all third-party binaries, libraries, ID7 triggers, and _androidauto GUI
# assets by exact URL and SHA256 from package/MANIFEST.md.
# Aborts immediately on any SHA256 mismatch.

set -eu

SCRIPT_DIR=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
REPO_ROOT=$(CDPATH='' cd -- "${SCRIPT_DIR}/.." && pwd)

OUT_DIR="${REPO_ROOT}/dist"
MZD_AIO_DIR=""
TARGETS="package,uninstall"

MZD_AIO_COMMIT="409c724ed860497b2a34f9367cb4a019287846ea"
MZD_AIO_RAW_BASE="https://raw.githubusercontent.com/Trevelopment/MZD-AIO/${MZD_AIO_COMMIT}"
HEADUNIT_URL="https://github.com/gartnera/headunit/releases/download/1.13/headunit"

# Pinned SHA256 digests (must match package/MANIFEST.md)
SHA_HEADUNIT="21e5fd08cd2585d7f2166760549a919b4e18c4c0be95e65a5028fe700e37403e"
SHA_LIBGSTH264PARSE="33bfe55542bdd502bb4b6d8717735028a481700c95ca5d56ff926423a4ee9219"
SHA_LIBMFW_GST_ISINK="a9e7ee4dfbb7316395e78b10904ad2e8daea943b60effe97fd0d40ac2ac5daea"
SHA_LIBUNWIND="8c3a21cfddac04232101e12bbf4cbedf1e42ba982337244afaf9af364129b122"
SHA_CMU_DATARETRIEVAL="258830169c16834f8e2b91c21c8f59870dabc977fa8149868fefe8acf39a223b"
SHA_JCI_AUTOUPDATE="01ba4719c80b6fe911b091a7c05124b64eeece964e09c058ef8f9805daca546b"

SHA_AA_PNG="f801387ead967b1eb2ac36aba1fe9a801ec14a5f4e13036df7841b8a35ce2bcd"
SHA_AA_APP_CSS="e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855"
SHA_AA_APP_JS="641f41da260d34add699e55f7b9e7a83d158c64fbb253268227bb834e84b2c29"
SHA_AA_JQUERY="6f199b68d236c9e793a5609a8c5c3bdc0e3ed7381b9724c064e835cafb5b5f89"
SHA_AA_PRELOAD="725dfe6963db7209c97b5f8bc7a0a1e6f1586f746522a0b1a3776bafcd84bf47"
SHA_AA_TMPLT_CSS="1ba8c933889c533027674eee31eec3a2e26957dce27eeee404aeb62f544020bb"
SHA_AA_TMPLT_JS="9ed7d47ace4b9397fcdb747671d42e0b9db32dde4276bffc149c7710bb6f8d16"

usage() {
  cat <<'EOF'
Usage: scripts/stage-usb.sh [OPTIONS]

Stage verified USB package directories into gitignored dist/.

Options:
  --target <list>      Comma-separated targets: package, uninstall, swapfile, all
                       (default: package,uninstall; swapfile is never bundled into package)
  --mzd-aio-dir <dir>  Optional local Trevelopment/MZD-AIO checkout to copy from
                       instead of downloading from GitHub (SHA256 still enforced)
  --out <dir>          Output directory (default: <repo>/dist)
  -h, --help           Show this help message
EOF
}

die() {
  printf 'ERROR: %s\n' "$*" >&2
  exit 1
}

info() {
  printf '[stage-usb] %s\n' "$*"
}

while [ $# -gt 0 ]; do
  case "$1" in
    --target)
      [ $# -ge 2 ] || die "--target requires a value"
      TARGETS="$2"
      shift 2
      ;;
    --mzd-aio-dir)
      [ $# -ge 2 ] || die "--mzd-aio-dir requires a value"
      MZD_AIO_DIR="$2"
      shift 2
      ;;
    --out)
      [ $# -ge 2 ] || die "--out requires a value"
      OUT_DIR="$2"
      shift 2
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "Unknown argument: $1"
      ;;
  esac
done

compute_sha256() {
  _file="$1"
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$_file" | awk '{print tolower($1)}'
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$_file" | awk '{print tolower($1)}'
  elif command -v openssl >/dev/null 2>&1; then
    openssl dgst -sha256 "$_file" | awk '{print tolower($NF)}'
  elif command -v python3 >/dev/null 2>&1; then
    python3 -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest().lower())' "$_file"
  elif command -v python >/dev/null 2>&1; then
    python -c 'import hashlib,sys; print(hashlib.sha256(open(sys.argv[1],"rb").read()).hexdigest().lower())' "$_file"
  else
    die "No SHA256 tool available (need sha256sum, shasum, openssl, or python)"
  fi
}

download_url() {
  _url="$1"
  _dest="$2"
  if command -v curl >/dev/null 2>&1; then
    curl -fsSL --retry 2 --connect-timeout 15 -o "$_dest" "$_url"
  elif command -v wget >/dev/null 2>&1; then
    wget -q -T 15 -t 2 -O "$_dest" "$_url"
  else
    die "No download tool available (need curl or wget, or pass --mzd-aio-dir)"
  fi
}

verify_sha256() {
  _file="$1"
  _expected="$2"
  _label="$3"
  [ -f "$_file" ] || die "Missing file for hash verification: $_label ($_file)"
  _actual=$(compute_sha256 "$_file")
  if [ "$_actual" != "$_expected" ]; then
    rm -f "$_file"
    die "SHA256 MISMATCH for ${_label}! Expected ${_expected}, got ${_actual}. Aborting."
  fi
  info "OK  ${_actual}  ${_label}"
}

CACHE_DIR="${OUT_DIR}/.cache"

# Fetch a pinned file into CACHE_DIR, verify SHA256, then install to _dest.
stage_pinned_file() {
  _url="$1"
  _local_rel="$2"
  _expected_sha="$3"
  _dest="$4"
  _mode="$5"

  mkdir -p "${CACHE_DIR}"
  mkdir -p "$(dirname -- "$_dest")"
  _cache_file="${CACHE_DIR}/${_expected_sha}"
  _tmp_file="${CACHE_DIR}/${_expected_sha}.tmp.$$"

  if [ -f "$_cache_file" ]; then
    _cached_sha=$(compute_sha256 "$_cache_file")
    if [ "$_cached_sha" != "$_expected_sha" ]; then
      rm -f "$_cache_file"
    fi
  fi

  if [ ! -f "$_cache_file" ]; then
    rm -f "$_tmp_file"
    if [ -n "$MZD_AIO_DIR" ] && [ -n "$_local_rel" ] && [ -f "${MZD_AIO_DIR}/${_local_rel}" ]; then
      info "Copying local ${MZD_AIO_DIR}/${_local_rel}"
      cp "${MZD_AIO_DIR}/${_local_rel}" "$_tmp_file"
    else
      info "Downloading ${_url}"
      download_url "$_url" "$_tmp_file" || {
        rm -f "$_tmp_file"
        die "Download failed: ${_url}"
      }
    fi
    verify_sha256 "$_tmp_file" "$_expected_sha" "$_dest"
    mv "$_tmp_file" "$_cache_file"
  else
    verify_sha256 "$_cache_file" "$_expected_sha" "$_dest (cached)"
  fi

  cp "$_cache_file" "$_dest"
  chmod "$_mode" "$_dest"
}

stage_id7_triggers() {
  _root="$1"
  stage_pinned_file \
    "${MZD_AIO_RAW_BASE}/app/files/tweaks/root/cmu_dataretrieval.up" \
    "app/files/tweaks/root/cmu_dataretrieval.up" \
    "${SHA_CMU_DATARETRIEVAL}" \
    "${_root}/cmu_dataretrieval.up" \
    0644

  stage_pinned_file \
    "${MZD_AIO_RAW_BASE}/app/files/tweaks/root/jci-autoupdate" \
    "app/files/tweaks/root/jci-autoupdate" \
    "${SHA_JCI_AUTOUPDATE}" \
    "${_root}/jci-autoupdate" \
    0644
}

check_no_crlf() {
  _file="$1"
  [ -f "$_file" ] || return 0
  if LC_ALL=C grep -q "$(printf '\r')" "$_file"; then
    die "CRLF line endings detected in staged file: ${_file}"
  fi
}

stage_package() {
  _src="${REPO_ROOT}/package"
  _dst="${OUT_DIR}/package"
  [ -f "${_src}/tweaks.sh" ] || die "Missing ${_src}/tweaks.sh (complete Step 2 first)"
  [ -f "${_src}/dataRetrieval_config.txt" ] || die "Missing ${_src}/dataRetrieval_config.txt"

  info "Staging main AA update package -> ${_dst}"
  rm -rf "$_dst"
  mkdir -p "$_dst"

  cp "${_src}/dataRetrieval_config.txt" "${_dst}/dataRetrieval_config.txt"
  cp "${_src}/tweaks.sh" "${_dst}/tweaks.sh"
  chmod 0755 "${_dst}/tweaks.sh"

  _bin_dst="${_dst}/config/androidauto/data_persist/dev/bin"
  mkdir -p "${_bin_dst}/headunit_libs"
  cp "${_src}/config/androidauto/data_persist/dev/bin/headunit.json" "${_bin_dst}/headunit.json"
  cp "${_src}/config/androidauto/data_persist/dev/bin/headunit-wrapper" "${_bin_dst}/headunit-wrapper"
  chmod 0755 "${_bin_dst}/headunit-wrapper"

  check_no_crlf "${_dst}/dataRetrieval_config.txt"
  check_no_crlf "${_dst}/tweaks.sh"
  check_no_crlf "${_bin_dst}/headunit.json"
  check_no_crlf "${_bin_dst}/headunit-wrapper"

  stage_id7_triggers "${_dst}"

  # Official gartnera/headunit v1.13 binary
  stage_pinned_file \
    "${HEADUNIT_URL}" \
    "app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit" \
    "${SHA_HEADUNIT}" \
    "${_bin_dst}/headunit" \
    0755

  # headunit_libs/*
  stage_pinned_file \
    "${MZD_AIO_RAW_BASE}/app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit_libs/libgsth264parse.so" \
    "app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit_libs/libgsth264parse.so" \
    "${SHA_LIBGSTH264PARSE}" \
    "${_bin_dst}/headunit_libs/libgsth264parse.so" \
    0755

  stage_pinned_file \
    "${MZD_AIO_RAW_BASE}/app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit_libs/libmfw_gst_isink.so" \
    "app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit_libs/libmfw_gst_isink.so" \
    "${SHA_LIBMFW_GST_ISINK}" \
    "${_bin_dst}/headunit_libs/libmfw_gst_isink.so" \
    0755

  for _u in libunwind.so libunwind.so.8 libunwind.so.8.0.1; do
    stage_pinned_file \
      "${MZD_AIO_RAW_BASE}/app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit_libs/${_u}" \
      "app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit_libs/${_u}" \
      "${SHA_LIBUNWIND}" \
      "${_bin_dst}/headunit_libs/${_u}" \
      0755
  done

  # _androidauto Opera GUI files
  _gui_dst="${_dst}/config/androidauto/jci/gui/apps/_androidauto"
  _gui_rel="app/files/tweaks/config/androidauto/jci/gui/apps/_androidauto"

  stage_pinned_file "${MZD_AIO_RAW_BASE}/${_gui_rel}/aa.png" \
    "${_gui_rel}/aa.png" "${SHA_AA_PNG}" "${_gui_dst}/aa.png" 0644
  stage_pinned_file "${MZD_AIO_RAW_BASE}/${_gui_rel}/css/_androidautoApp.css" \
    "${_gui_rel}/css/_androidautoApp.css" "${SHA_AA_APP_CSS}" "${_gui_dst}/css/_androidautoApp.css" 0644
  stage_pinned_file "${MZD_AIO_RAW_BASE}/${_gui_rel}/js/_androidautoApp.js" \
    "${_gui_rel}/js/_androidautoApp.js" "${SHA_AA_APP_JS}" "${_gui_dst}/js/_androidautoApp.js" 0644
  stage_pinned_file "${MZD_AIO_RAW_BASE}/${_gui_rel}/js/jquery.min.js" \
    "${_gui_rel}/js/jquery.min.js" "${SHA_AA_JQUERY}" "${_gui_dst}/js/jquery.min.js" 0644
  stage_pinned_file "${MZD_AIO_RAW_BASE}/${_gui_rel}/js/preload.js" \
    "${_gui_rel}/js/preload.js" "${SHA_AA_PRELOAD}" "${_gui_dst}/js/preload.js" 0644
  stage_pinned_file "${MZD_AIO_RAW_BASE}/${_gui_rel}/templates/AndroidAuto/css/AndroidAutoTmplt.css" \
    "${_gui_rel}/templates/AndroidAuto/css/AndroidAutoTmplt.css" "${SHA_AA_TMPLT_CSS}" "${_gui_dst}/templates/AndroidAuto/css/AndroidAutoTmplt.css" 0644
  stage_pinned_file "${MZD_AIO_RAW_BASE}/${_gui_rel}/templates/AndroidAuto/js/AndroidAutoTmplt.js" \
    "${_gui_rel}/templates/AndroidAuto/js/AndroidAutoTmplt.js" "${SHA_AA_TMPLT_JS}" "${_gui_dst}/templates/AndroidAuto/js/AndroidAutoTmplt.js" 0644

  info "Main package staged cleanly at ${_dst}"
}

stage_uninstall() {
  _src="${REPO_ROOT}/package-uninstall"
  _dst="${OUT_DIR}/package-uninstall"
  [ -f "${_src}/tweaks.sh" ] || die "Missing ${_src}/tweaks.sh (complete Step 3 first)"
  [ -f "${_src}/dataRetrieval_config.txt" ] || die "Missing ${_src}/dataRetrieval_config.txt"

  info "Staging surgical AA uninstaller package -> ${_dst}"
  rm -rf "$_dst"
  mkdir -p "$_dst"

  cp "${_src}/dataRetrieval_config.txt" "${_dst}/dataRetrieval_config.txt"
  cp "${_src}/tweaks.sh" "${_dst}/tweaks.sh"
  chmod 0755 "${_dst}/tweaks.sh"

  check_no_crlf "${_dst}/dataRetrieval_config.txt"
  check_no_crlf "${_dst}/tweaks.sh"

  stage_id7_triggers "${_dst}"
  info "Uninstall package staged cleanly at ${_dst}"
}

stage_swapfile() {
  _src="${REPO_ROOT}/package-swapfile"
  [ -f "${_src}/install/tweaks.sh" ] || die "Missing ${_src}/install/tweaks.sh (complete Step 4 first)"
  [ -f "${_src}/uninstall/tweaks.sh" ] || die "Missing ${_src}/uninstall/tweaks.sh (complete Step 4 first)"

  for _mode in install uninstall; do
    _dst="${OUT_DIR}/package-swapfile-${_mode}"
    info "Staging optional swapfile (${_mode}) package -> ${_dst}"
    rm -rf "$_dst"
    mkdir -p "$_dst"
    cp "${_src}/${_mode}/dataRetrieval_config.txt" "${_dst}/dataRetrieval_config.txt"
    cp "${_src}/${_mode}/tweaks.sh" "${_dst}/tweaks.sh"
    chmod 0755 "${_dst}/tweaks.sh"
    check_no_crlf "${_dst}/dataRetrieval_config.txt"
    check_no_crlf "${_dst}/tweaks.sh"
    stage_id7_triggers "${_dst}"
    info "Swapfile (${_mode}) package staged cleanly at ${_dst}"
  done
}

OLD_IFS="${IFS}"
IFS=','
for _t in $TARGETS; do
  IFS="${OLD_IFS}"
  case "$_t" in
    all)
      stage_package
      stage_uninstall
      stage_swapfile
      ;;
    package)
      stage_package
      ;;
    uninstall)
      stage_uninstall
      ;;
    swapfile)
      stage_swapfile
      ;;
    *)
      die "Unknown target: ${_t} (expected package, uninstall, swapfile, or all)"
      ;;
  esac
done
IFS="${OLD_IFS}"

info "All requested targets staged successfully."
