# Inventory 001 — Verified Upstream Binaries, Layouts, and Option Mechanics

Derived from [Architecture 001](architecture-001.md) Section A and independently hash-verified against `Trevelopment/MZD-AIO` commit `409c724ed860497b2a34f9367cb4a019287846ea`. Items that require reading the live CMU remain marked **UNVERIFIED**.

## 1. Upstream Repositories & Pinned Commits

| Repository | Pinned Commit / Tag | Role |
|---|---|---|
| `gartnera/headunit` | Tag `1.13` (`54b38d6d735b5d4824a18501fb674635825a895f`) | Official upstream Android Auto binary baseline (AGPL-3.0) |
| `gartnera/headunit` | `master` HEAD `1cfb398` | 1 HUD-specific commit after `1.13` (`#185`); no release asset, no fixes for Symptoms 1–4 |
| `Trevelopment/MZD-AIO` | v2.8.6, HEAD `409c724ed860497b2a34f9367cb4a019287846ea` (release commit `255fa84`) | Installer lineage, `headunit_libs/*`, `_androidauto` Opera GUI files, ID7 USB root trigger files (GPL-3.0) |
| `yangwenbo99/Neo-MZD-AIO` | `9db2bc2` (binary commit `5df6e15`, headunit fork `0914522` / `a36372b`) | Audited and **rejected** for binary staging; shell-level cleanup ideas adopted |
| `Trevelopment/mazdatweaks` | Reference | Documentation / tweak ecosystem reference |

## 2. `headunit` Binary Comparison & Verification

| Source | Version / Embedded String | Commit | Size & Type | SHA256 | Verdict |
|---|---|---|---|---|---|
| Official `gartnera/headunit` release `1.13` AND `MZD-AIO` v2.8.6 `app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit` | `1.13` (embedded string `v1.12-11-g9cadfdc`) | `54b38d6d735b5d4824a18501fb674635825a895f` | `5,908,207` B, stripped 32-bit ARM EABI5 ELF | `21e5fd08cd2585d7f2166760549a919b4e18c4c0be95e65a5028fe700e37403e` | **Selected baseline.** Byte-identical between GitHub release asset (`2020-03-04T02:51:13Z`) and MZD-AIO v2.8.6. |
| `MZD-AIO` legacy SD-autorun `app/files/tweaks/cmu-autorun/sdcard/headunit/headunit` | `v1.04-61-gf547e8f` | Obsolete | Legacy binary (unused by `25_androidauto-i.txt`) | `8a869a66e9f43bdd73dd2c92bbdd5eaeb4d522bc603c2777d9d0a119b0812272` | **Unused / obsolete.** |
| `yangwenbo99/Neo-MZD-AIO` `5df6e15` | `1.13-1-g1cfb398` + fork patches | `0914522` / `a36372b` | `23,975,293` B, unstripped ARM ELF with DWARF `debug_info` | `81e0d88d49d40ba8ebe4ee021dd092c2e9d8773322ae2d91e8844105f2e1e42d` | **Rejected.** 4x larger (~24 MB on scarce `data_persist` flash), local personal build (`/home/yang/Downloads/Softs/mazda/headunit/headunit/`), no CI provenance, zero fixes for Symptoms 1–4. |
| Radarwild AA Tru_go v1.14b | Closed binary | None | N/A | Unpublished | **PARKED** (see Brief 002). |
| Currently installed binary on target car | **UNVERIFIED** | **UNVERIFIED** | **UNVERIFIED** | **UNVERIFIED** | Must be captured via pre-install USB backup / `/tmp/mnt/data/headunit.log` and owner's laptop pull before install. |

**Build-string quirk:** Running `strings` on the official `1.13` release binary yields `v1.12-11-g9cadfdc` (a local build tag not in `gartnera/headunit` `master` history). This is expected for the official `1.13` binary and does not mean MZD-AIO v2.8.6 shipped `1.12`. MZD-AIO declares `AA_VER=1.13` in `app/files/tweaks/00_intro.txt:17` and `AA v1.13` in `app/opts/25options.htm:13`.

## 3. Verified Support Libraries, Trigger Files, and GUI Assets (`MZD-AIO` `409c724`)

All hashes below were verified directly against git blobs in `Trevelopment/MZD-AIO` at commit `409c724ed860497b2a34f9367cb4a019287846ea`:

| Upstream Path (`Trevelopment/MZD-AIO@409c724`) | Size (B) | SHA256 |
|---|---:|---|
| `app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit` | 5,908,207 | `21e5fd08cd2585d7f2166760549a919b4e18c4c0be95e65a5028fe700e37403e` |
| `app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit_libs/libgsth264parse.so` | 85,998 | `33bfe55542bdd502bb4b6d8717735028a481700c95ca5d56ff926423a4ee9219` |
| `app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit_libs/libmfw_gst_isink.so` | 75,592 | `a9e7ee4dfbb7316395e78b10904ad2e8daea943b60effe97fd0d40ac2ac5daea` |
| `app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit_libs/libunwind.so` | 379,138 | `8c3a21cfddac04232101e12bbf4cbedf1e42ba982337244afaf9af364129b122` |
| `app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit_libs/libunwind.so.8` | 379,138 | `8c3a21cfddac04232101e12bbf4cbedf1e42ba982337244afaf9af364129b122` |
| `app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit_libs/libunwind.so.8.0.1` | 379,138 | `8c3a21cfddac04232101e12bbf4cbedf1e42ba982337244afaf9af364129b122` |
| `app/files/tweaks/root/cmu_dataretrieval.up` | 32,405 | `258830169c16834f8e2b91c21c8f59870dabc977fa8149868fefe8acf39a223b` |
| `app/files/tweaks/root/jci-autoupdate` | 1 | `01ba4719c80b6fe911b091a7c05124b64eeece964e09c058ef8f9805daca546b` |
| `app/files/tweaks/config/androidauto/jci/gui/apps/_androidauto/aa.png` | 4,471 | `f801387ead967b1eb2ac36aba1fe9a801ec14a5f4e13036df7841b8a35ce2bcd` |
| `app/files/tweaks/config/androidauto/jci/gui/apps/_androidauto/css/_androidautoApp.css` | 0 | `e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855` |
| `app/files/tweaks/config/androidauto/jci/gui/apps/_androidauto/js/_androidautoApp.js` | 5,552 | `641f41da260d34add699e55f7b9e7a83d158c64fbb253268227bb834e84b2c29` |
| `app/files/tweaks/config/androidauto/jci/gui/apps/_androidauto/js/jquery.min.js` | 95,872 | `6f199b68d236c9e793a5609a8c5c3bdc0e3ed7381b9724c064e835cafb5b5f89` |
| `app/files/tweaks/config/androidauto/jci/gui/apps/_androidauto/js/preload.js` | 1,526 | `725dfe6963db7209c97b5f8bc7a0a1e6f1586f746522a0b1a3776bafcd84bf47` |
| `app/files/tweaks/config/androidauto/jci/gui/apps/_androidauto/templates/AndroidAuto/css/AndroidAutoTmplt.css` | 229 | `1ba8c933889c533027674eee31eec3a2e26957dce27eeee404aeb62f544020bb` |
| `app/files/tweaks/config/androidauto/jci/gui/apps/_androidauto/templates/AndroidAuto/js/AndroidAutoTmplt.js` | 3,429 | `9ed7d47ace4b9397fcdb747671d42e0b9db32dde4276bffc149c7710bb6f8d16` |

## 4. `Neo-MZD-AIO` vs `MZD-AIO` Diff Summary & Trust Verdict

`yangwenbo99/Neo-MZD-AIO` (`9db2bc2`) is 6 commits ahead of `Trevelopment/MZD-AIO` (`409c724`), touching 34 files total. Nearly all additions (`cli/`, `docs/`, `examples/`, `AGENT.md`) implement a replacement Node.js CLI/WebUI package builder. For the AA payload and installer scripts, the complete diff is:

1. `app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit`: Replaced 5.9 MB stripped `1.13` with 24 MB unstripped debug binary (`81e0d88d...`).
2. `app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit.json`: Added `"disableTouchscreen": false`.
3. `app/files/tweaks/config/androidautowifi/headunit-wrapper`: Replaced hardcoded `192.168.43.x` hotspot gateway grep with dynamic `wlan0` default-route lookup (`netstat -rn | awk '$1=="0.0.0.0" && $NF=="wlan0" && $2!="0.0.0.0" {print $2; exit}'`) to handle modern Android hotspot subnets (upstream `#190`).
4. `app/files/tweaks/config/aio-app/jci/gui/apps/_aiotweaks/js/mzd.js` & `AIOTweaksTmplt.js`: Updated Start/Stop AA buttons to run `killall -q -9 headunit-wrapper; killall -q -9 headunit; rm -f /tmp/root/headunit.json /tmp/root/headunit.status /tmp/root/headunit-wireless.status` before relaunching — independently corroborating Symptom 2's stale-process/stale-state root cause.

Unchanged (byte-identical to MZD-AIO v2.8.6): `25_androidauto-i.txt`, `25_androidauto-u.txt`, `25_androidautocargps.txt`, `25_androidautowifi-i.txt`, `25_androidautorevgps.txt`, USB-mode `headunit-wrapper`, all `headunit_libs/*`, and all `_androidauto` Opera GUI files.

**Trust verdict:** Do not stage binaries from Neo-MZD-AIO. Its plain-text shell ideas (clearing `/tmp/root/headunit*.status` and refreshing `/tmp/root/headunit.json` on restart) are sound and directly adopted into our redesigned `headunit-wrapper`.

## 5. CMU File Layout & Stock `headunit-wrapper` Behavior

Verified from `MZD-AIO` `00_intro.txt`, `00_start.txt`, `25_androidauto-i.txt`, and `25_androidauto-u.txt`:

### Files installed on the CMU

- `/tmp/mnt/data_persist/dev/bin/headunit` — main ARM binary.
- `/tmp/mnt/data_persist/dev/bin/headunit-wrapper` — boot watchdog shell script.
- `/tmp/mnt/data_persist/dev/bin/headunit.json` — persistent config template (copied to tmpfs `/tmp/root/headunit.json` at runtime).
- `/tmp/mnt/data_persist/dev/bin/headunit_libs/` — `libgsth264parse.so`, `libmfw_gst_isink.so`, `libunwind.so`, `libunwind.so.8`, `libunwind.so.8.0.1`.
- `${AIO_APP_DIR}/_androidauto/` — Opera GUI app (`aa.png`, `css/_androidautoApp.css`, `js/_androidautoApp.js`, `js/jquery.min.js`, `js/preload.js`, `templates/AndroidAuto/...`). Installed at `/jci/gui/apps/_androidauto` unless rootfs > 94% full (`space_check`), in which case it installs to `/tmp/mnt/resources/aio/apps/_androidauto` with symlink `/jci/gui/apps/_androidauto`.
- `/jci/scripts/stage_wifi.sh` — boot hook launching `headunit-wrapper &` (and `check-usb.sh &` only in WiFi mode).
- `/jci/opera/opera_dir/userjs/additionalApps.json` — registers `{ "name": "_androidauto", "label": "Android Auto", "preload": "preload.js" }`.

### Legacy cleanup performed by stock `25_androidauto-i.txt`

Removes obsolete `aaserver`, `check-usb.sh`, `usb-allow.list`, `input_filter`, `/tmp/mnt/data/enable_input_filter`, `/tmp/mnt/data/input_filter`, strips `input_filter` from `/jci/sm/sm.conf`, and reverts `/etc/asound.conf` symlink if `/etc/asound.conf.org` exists.

### Stock `headunit-wrapper` (USB mode) behavior & failure modes

- Sleeps 10 seconds on boot, sets `LD_LIBRARY_PATH` and `GST_PLUGIN_PATH`, runs `hwclock --hctosys`, copies `${SCRIPTPATH}/headunit.json` to `/tmp/root/` **only if** `/tmp/root/headunit.json` does not exist, and runs `killall -q -9 aap_service carplayd L_jciCARPLAY L_jciAAPA` once.
- Loops forever every 5–9 seconds (`$RANDOM % 5 + 5`): counts `ps ax | grep 'bin/headunit' | grep -v wrapper | grep -v grep | wc -l`. Only when count equals `0` does it run `start_headunit()` (which forces `"wifiTransport": false`, runs `killall -q -9 headunit`, drops page caches, and launches `taskset 0xFFFFFFFF ionice -c 1 -n 0 nice -n -20 "${SCRIPTPATH}/headunit"`).
- **Why Symptom 2 happens:** If `headunit` deadlocks (D-Bus, GStreamer, or libusb hang) or becomes a zombie (`Z`), `ps ax` still reports `>= 1` line, so the wrapper never kills or restarts it. If `headunit` crashes or is `SIGKILL`ed while holding video focus, `VideoManagerClient::~VideoManagerClient()` (`mazda/callbacks.cpp:192`) never runs to restore `JCI_OPERA_PRIMARY`, leaving `TV_TOUCH_SURFACE` stuck active (black screen). Meanwhile `preload.js` blocks Opera redraws whenever `http://localhost:9999/status` reports `videoFocus && connected` (or blocks synchronously on `XMLHttpRequest(..., false)` if port `9999` is wedged).
- **Stock `25_androidauto-u.txt` bug:** Kills `headunit` and runs `pkill websocketd` (breaking the AIO Tweaks app's port-9997 daemon), but forgets to kill `headunit-wrapper` (which immediately relaunches `headunit` if the binary is not yet deleted, or loops forever).

## 6. MZD-AIO Option Mechanics (`25options.htm` & `build-tweaks.js:520-540`)

- **Disable Car GPS (`user.aaCarGPS`):** Appends `25_androidautocargps.txt`, changing `"carGPS": true` to `"carGPS": false` in `/tmp/mnt/data_persist/dev/bin/headunit.json`. Read from `/tmp/root/headunit.json` by `common/config.cpp` and gated at `mazda/main.cpp:99` (`if (config::carGPS && mzd_gps2_get(newData) ...)`).
- **Reverse Compass (`user.aaBetaVer`):** Only when `aaCarGPS` is false, appends `25_androidautorevgps.txt` (`"reverseGPS": false` -> `true`).
- **WiFi Support (`user.aaWifi`):** Copies `config/androidautowifi/` (`headunit-wrapper`, `check-usb.sh`, `usb-allow.list`) and appends `25_androidautowifi-i.txt` (adds `check-usb.sh &` to `stage_wifi.sh`).
- **HUD (`user.aaHUD` — repurposed):** `25_androidautohud-i.txt` is dead code never invoked by `build-tweaks.js`. In MZD-AIO v2.8.6, `user.aaHUD` is repurposed as a Debug Logging toggle replacing `DEBUG=0` with `DEBUG=1` in `headunit-wrapper` (logging to `/data/headunit.log`, rotated at 10 MB). Actual HUD turn-by-turn navigation is compiled into `headunit` v1.13 (`mazda/hud/hud.cpp` auto-detects HUD hardware over D-Bus via `hud_installed()`).

## 7. Unverified Live-CMU Items

The following items cannot be confirmed from upstream repos alone and will be captured automatically by `package/tweaks.sh`'s pre-install USB backup (`${MYDIR}/bakups/pre-install/`):

1. Exact `headunit` binary version currently installed on the car.
2. Full tweak inventory beyond list loop, touchscreen while driving, AIO Tweaks app, and Android Auto (`/jci/gui/apps/`, `/jci/scripts/stage_wifi.sh`, `/jci/opera/opera_dir/userjs/additionalApps.json`).
3. Which HTTP client (`wget` or `curl`) BusyBox/rootfs ships on 59.00.502 for the wrapper's port-9999 hang probe (our wrapper auto-detects and safely skips if neither is present).
4. Exact `df -h` rootfs, `data_persist`, and `resources` utilization on the live car.
