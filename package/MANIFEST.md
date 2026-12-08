# Package Manifest — Mazda3 Android Auto Fix (Phase 1, Stock Verified 1.13)

Zero third-party binaries or upstream assets are committed to git. Every external artifact required to assemble a bootable ID7 USB package is pinned below by exact upstream URL, commit/tag, license, byte size, and SHA256 digest. Run `scripts/stage-usb.sh` to assemble gitignored `dist/` USB trees; the staging script aborts immediately on any SHA256 mismatch.

## 1. Pinned Third-Party Binaries & Libraries

### Primary Headunit Binary

| Destination in `dist/package/` | Upstream Source | Version / Commit | License | Size (B) | SHA256 |
|---|---|---|---|---:|---|
| `config/androidauto/data_persist/dev/bin/headunit` | `https://github.com/gartnera/headunit/releases/download/1.13/headunit` | Release `1.13` (`54b38d6d735b5d4824a18501fb674635825a895f`, embedded string `v1.12-11-g9cadfdc`) | AGPL-3.0 | 5,908,207 | `21e5fd08cd2585d7f2166760549a919b4e18c4c0be95e65a5028fe700e37403e` |

Byte-verified identical to `Trevelopment/MZD-AIO@409c724ed860497b2a34f9367cb4a019287846ea` (`app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit`).

### Support Shared Libraries (`headunit_libs/*`)

Pinned to `Trevelopment/MZD-AIO` commit `409c724ed860497b2a34f9367cb4a019287846ea` (`https://raw.githubusercontent.com/Trevelopment/MZD-AIO/409c724ed860497b2a34f9367cb4a019287846ea/...`):

| Destination in `dist/package/` | Upstream Path in `MZD-AIO@409c724` | License / Origin | Size (B) | SHA256 |
|---|---|---|---:|---|
| `config/androidauto/data_persist/dev/bin/headunit_libs/libgsth264parse.so` | `app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit_libs/libgsth264parse.so` | GStreamer / Freescale i.MX6 plugin (LGPL / vendor) | 85,998 | `33bfe55542bdd502bb4b6d8717735028a481700c95ca5d56ff926423a4ee9219` |
| `config/androidauto/data_persist/dev/bin/headunit_libs/libmfw_gst_isink.so` | `app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit_libs/libmfw_gst_isink.so` | Freescale i.MX6 GStreamer sink (vendor / LGPL) | 75,592 | `a9e7ee4dfbb7316395e78b10904ad2e8daea943b60effe97fd0d40ac2ac5daea` |
| `config/androidauto/data_persist/dev/bin/headunit_libs/libunwind.so` | `app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit_libs/libunwind.so` | MIT (`libunwind`) | 379,138 | `8c3a21cfddac04232101e12bbf4cbedf1e42ba982337244afaf9af364129b122` |
| `config/androidauto/data_persist/dev/bin/headunit_libs/libunwind.so.8` | `app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit_libs/libunwind.so.8` | MIT (`libunwind`) | 379,138 | `8c3a21cfddac04232101e12bbf4cbedf1e42ba982337244afaf9af364129b122` |
| `config/androidauto/data_persist/dev/bin/headunit_libs/libunwind.so.8.0.1` | `app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit_libs/libunwind.so.8.0.1` | MIT (`libunwind`) | 379,138 | `8c3a21cfddac04232101e12bbf4cbedf1e42ba982337244afaf9af364129b122` |

### ID7 USB Root Trigger Files

Required on the FAT32 USB root of `dist/package/`, `dist/package-uninstall/`, and optional `dist/package-swapfile-*/` so ID7 recovery (`run-tweak-from-usb.sh`) triggers `dataRetrieval_config.txt`:

| USB Root Filename | Upstream Path in `MZD-AIO@409c724` | License / Origin | Size (B) | SHA256 |
|---|---|---|---:|---|
| `cmu_dataretrieval.up` | `app/files/tweaks/root/cmu_dataretrieval.up` | Mazda / JCI data-retrieval trigger (not committed to git) | 32,405 | `258830169c16834f8e2b91c21c8f59870dabc977fa8149868fefe8acf39a223b` |
| `jci-autoupdate` | `app/files/tweaks/root/jci-autoupdate` | Trigger marker file (1-byte LF, not committed to git) | 1 | `01ba4719c80b6fe911b091a7c05124b64eeece964e09c058ef8f9805daca546b` |

### `_androidauto` Opera GUI Files

Pinned to `Trevelopment/MZD-AIO@409c724ed860497b2a34f9367cb4a019287846ea` (GPL-3.0 / MIT for jQuery) and staged by `scripts/stage-usb.sh` into `dist/package/config/androidauto/jci/gui/apps/_androidauto/`:

| Relative Path under `_androidauto/` | Upstream Path in `MZD-AIO@409c724` | Size (B) | SHA256 |
|---|---|---:|---|
| `aa.png` | `app/files/tweaks/config/androidauto/jci/gui/apps/_androidauto/aa.png` | 4,471 | `f801387ead967b1eb2ac36aba1fe9a801ec14a5f4e13036df7841b8a35ce2bcd` |
| `css/_androidautoApp.css` | `app/files/tweaks/config/androidauto/jci/gui/apps/_androidauto/css/_androidautoApp.css` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `js/_androidautoApp.js` | `app/files/tweaks/config/androidauto/jci/gui/apps/_androidauto/js/_androidautoApp.js` | 5,552 | `641f41da260d34add699e55f7b9e7a83d158c64fbb253268227bb834e84b2c29` |
| `js/jquery.min.js` | `app/files/tweaks/config/androidauto/jci/gui/apps/_androidauto/js/jquery.min.js` | 95,872 | `6f199b68d236c9e793a5609a8c5c3bdc0e3ed7381b9724c064e835cafb5b5f89` |
| `js/preload.js` | `app/files/tweaks/config/androidauto/jci/gui/apps/_androidauto/js/preload.js` | 1,526 | `725dfe6963db7209c97b5f8bc7a0a1e6f1586f746522a0b1a3776bafcd84bf47` |
| `templates/AndroidAuto/css/AndroidAutoTmplt.css` | `app/files/tweaks/config/androidauto/jci/gui/apps/_androidauto/templates/AndroidAuto/css/AndroidAutoTmplt.css` | 229 | `1ba8c933889c533027674eee31eec3a2e26957dce27eeee404aeb62f544020bb` |
| `templates/AndroidAuto/js/AndroidAutoTmplt.js` | `app/files/tweaks/config/androidauto/jci/gui/apps/_androidauto/templates/AndroidAuto/js/AndroidAutoTmplt.js` | 3,429 | `9ed7d47ace4b9397fcdb747671d42e0b9db32dde4276bffc149c7710bb6f8d16` |

## 2. Configuration Choices & Symptom Justifications

Shipped in `package/config/androidauto/data_persist/dev/bin/headunit.json` and `headunit-wrapper`:

| Setting | Value | Symptom / Architectural Justification |
|---|---|---|
| `"carGPS"` | `false` | **Symptom 1 (Crash during navigation / black screen):** Disables `gps_thread_func()` (`mazda/main.cpp:99`) from polling `mzd_gps2_get()` over `/tmp/dbus_service_socket` (`com.jci.lds.data`) on every tick during active navigation, eliminating D-Bus contention with Mazda's native nav/LDS path and letting the Galaxy S24 Ultra provide phone GPS. |
| `"wifiTransport"` | `false` | **Symptom 2 (Cannot re-enter AA after crash):** Enforces USB transport on the headunit, eliminating `check-usb.sh` polling, `usb-allow.list` dependencies, and WiFi/USB mode-flapping races. The owner's AAWireless (original) dongle bridges the phone wirelessly and presents as a USB device to the CMU, so `wifiTransport: false` remains correct. |
| `"launchOnDevice"` | `true` | Standard auto-launch when the USB device (the AAWireless dongle) attaches. |
| `"reverseGPS"` | `false` | Not needed when `carGPS` is disabled; leaves compass polarity unmodified. |
| `"phoneIpAddress"` | `"192.168.43.1"` | Unused while `wifiTransport` is `false`; kept for schema compatibility with `common/config.cpp`. |
| `DEBUG` (in `headunit-wrapper`) | `1` (test phase) | Captures `/tmp/mnt/data/headunit.log` (rotated at 5 MB cap) to gather concrete D-Bus/OOM evidence (Symptom 1), `Bluetooth MAC:` / `PhoneStatus` / `AudioFocus` events (Symptom 3), and `AudioFocusRequest` timing (Symptom 4). Can be switched to `0` after driveway tests pass. |
| Swapfile | Separate (`package-swapfile/`) | Never bundled into `package/`. Avoids writing a swapfile unless driveway logs confirm CMU OOM kills persist on verified `1.13` with `carGPS: false`. |

## 3. Rejected / Parked Sources (Do Not Stage)

- **`yangwenbo99/Neo-MZD-AIO` `headunit` binary (`81e0d88d...`)**: Rejected (24 MB unstripped personal-machine debug ELF, zero fixes for Symptoms 1–4).
- **Radarwild AA Tru_go v1.14b**: Parked per Brief 002 (closed binary, no source, no published hash).
