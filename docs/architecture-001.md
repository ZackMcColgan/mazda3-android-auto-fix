# Architecture 001 — Surgical Android Auto Update Package (mazda3-android-auto-fix)

> Provenance: produced by the Neon Spark task "Mazda Connect Infotainment Architecture" (Gemini, Dec 5, 2026), which cloned and read all five referenced repositories. Project baseline at time of writing: commit c7babf9. Committed here as the architecture of record; Section C is the build plan.

Target vehicle: 2017 Mazda3 Grand Touring (North America), CMU150 (MAZ_CMU-150_59.00.502A, flavor cmu150_NA), OS & fail-safe 59.00.502 NA N, ID7 recovery installed.

Phone: Samsung Galaxy S24 Ultra (current Android / Android Auto).

Project baseline: ZackMcColgan/mazda3-android-auto-fix at commit c7babf9cca5e176bbe8e88d7cebbe2c6ad95a1f7.

Hard constraints: Firmware stays at 59.00.502 (zero firmware writes). Surgical Android Auto changes only; all existing MZD-AIO tweaks (including list loop, touchscreen while driving, and AIO Tweaks app) are provably untouched. Every change is reversible via a dedicated USB uninstaller. Nothing installs on the car until audited and first-hand verified.

## A. Verified Inventory

All claims below were verified directly against local clones of Trevelopment/MZD-AIO (409c724), yangwenbo99/Neo-MZD-AIO (9db2bc2), gartnera/headunit (1cfb398), Trevelopment/mazdatweaks, and the GitHub API for gartnera/headunit releases and yangwenbo99/headunit. Items that cannot be confirmed without reading the live CMU are labeled UNVERIFIED.

### 1. What headunit Version MZD-AIO v2.8.6 Ships

MZD-AIO v2.8.6 (package.json version 2.8.6, release commit 255fa84, HEAD 409c724) declares AA_VER=1.13 in app/files/tweaks/00_intro.txt:17 and labels the tweak AA v1.13 in app/opts/25options.htm:13.

The shipped binary at app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit is a 5,908,207-byte stripped 32-bit ARM EABI5 ELF (SHA256: 21e5fd08cd2585d7f2166760549a919b4e18c4c0be95e65a5028fe700e37403e).

Byte-for-byte verification against the official GitHub release asset https://github.com/gartnera/headunit/releases/download/1.13/headunit (published 2020-03-04T02:51:13Z) confirms an exact SHA256 match (21e5fd08cd2585d7f2166760549a919b4e18c4c0be95e65a5028fe700e37403e).

Build-string quirk: strings on this official 1.13 release binary returns v1.12-11-g9cadfdc (a local build tag/commit not present in gartnera/headunit master history). That is expected for the official 1.13 release binary and does not mean MZD-AIO shipped 1.12.

Legacy SD-autorun copy (unused): app/files/tweaks/cmu-autorun/sdcard/headunit/headunit is an obsolete v1.04-61-gf547e8f binary (SHA256 8a869a66e9f43bdd73dd2c92bbdd5eaeb4d522bc603c2777d9d0a119b0812272). It is not used by 25_androidauto-i.txt.

Currently installed car version: UNVERIFIED (must be read from /tmp/mnt/data/headunit.log or the pre-install USB backup before overwriting).

### 2. Newest headunit Build Available Across These Repos

| Source | Version / Tag | Commit | Binary Size / Type | SHA256 | Provenance & Assessment |
|---|---|---|---|---|---|
| gartnera/headunit release 1.13 (and MZD-AIO v2.8.6) | 1.13 (embedded v1.12-11-g9cadfdc) | 54b38d6d735b5d4824a18501fb674635825a895f | 5,908,207 B, stripped ARM ELF | 21e5fd08cd2585d7f2166760549a919b4e18c4c0be95e65a5028fe700e37403e | Official upstream release. Latest prebuilt release from gartnera/headunit. Recommended baseline for Package 001. |
| gartnera/headunit master HEAD | 1.13 + 1 commit | 1cfb398 ("fix hud display will be clear sometimes. (#185)") | Source only (no release asset) | N/A | Only 1 HUD-specific commit after 1.13; no fixes for Symptoms 1–4. |
| yangwenbo99/Neo-MZD-AIO (5df6e15) | Embedded 1.13-1-g1cfb398 + fork patch | yangwenbo99/headunit 0914522 / a36372b | 23,975,293 B, unstripped ARM ELF with DWARF debug_info | 81e0d88d49d40ba8ebe4ee021dd092c2e9d8773322ae2d91e8844105f2e1e42d | Built locally on author's machine (/home/yang/Downloads/Softs/mazda/headunit/headunit/). Adds config::disableTouchscreen (0914522) and a WiFi wrapper fix (a36372b). Do not stage. |

Decision: Stage official gartnera/headunit release 1.13 (21e5fd08...). Neo-MZD-AIO's binary is 4x larger (~24 MB unstripped debug binary on scarce /tmp/mnt/data_persist flash), has no reproducible CI provenance, and adds zero fixes for Symptoms 1–4 (its only C++ addition is disableTouchscreen, which is opposite to the owner's touchscreen-while-driving preference).

### 3. Neo-MZD-AIO vs MZD-AIO Diff Summary & Trust Verdict

yangwenbo99/Neo-MZD-AIO (9db2bc2) sits 6 commits ahead of Trevelopment/MZD-AIO (409c724), touching 34 files total. Nearly all additions (cli/, docs/, examples/, AGENT.md) implement a replacement Node.js CLI/WebUI package builder. For the Android Auto payload and installer scripts, the complete file-by-file diff is:

- app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit: Replaced 5.9 MB stripped 1.13 with 24 MB unstripped debug binary (81e0d88d...).
- app/files/tweaks/config/androidauto/data_persist/dev/bin/headunit.json: Added "disableTouchscreen": false.
- app/files/tweaks/config/androidautowifi/headunit-wrapper: Replaced hardcoded 192.168.43.x hotspot gateway grep with dynamic wlan0 default-route lookup (netstat -rn | awk '$1=="0.0.0.0" && $NF=="wlan0" && $2!="0.0.0.0" {print $2; exit}') to fix modern Android hotspot subnets (upstream issue #190).
- app/files/tweaks/config/aio-app/jci/gui/apps/_aiotweaks/js/mzd.js & AIOTweaksTmplt.js: Updated the AIO Tweaks app's Start/Stop AA buttons to run killall -q -9 headunit-wrapper; killall -q -9 headunit; rm -f /tmp/root/headunit.json /tmp/root/headunit.status /tmp/root/headunit-wireless.status before relaunching (independently corroborating Symptom 2's stale-process/stale-state behavior).

Unchanged (byte-identical to MZD-AIO v2.8.6): 25_androidauto-i.txt, 25_androidauto-u.txt, 25_androidautocargps.txt, 25_androidautowifi-i.txt, 25_androidautorevgps.txt, config/androidauto/data_persist/dev/bin/headunit-wrapper (USB mode), all files in headunit_libs/ (libgsth264parse.so, libmfw_gst_isink.so, libunwind.so*), and all _androidauto Opera GUI files.

Trust verdict: Do not stage binaries from Neo-MZD-AIO. Its shell-level ideas (clearing /tmp/root/headunit*.status and /tmp/root/headunit.json on restart, and dynamic wlan0 gateway detection if WiFi is ever enabled) are sound and directly inspectable in plain text, but the binary itself is an unstripped personal-machine build with no benefit for this car.

### 4. How the AA Install Lays Files on the CMU & Current headunit-wrapper Behavior

From MZD-AIO/app/files/tweaks/25_androidauto-i.txt, 00_intro.txt, and 00_start.txt:

Files laid on the CMU:

- /tmp/mnt/data_persist/dev/bin/headunit — main ARM binary.
- /tmp/mnt/data_persist/dev/bin/headunit-wrapper — boot watchdog shell script.
- /tmp/mnt/data_persist/dev/bin/headunit.json — persistent config template (copied to tmpfs /tmp/root/headunit.json at runtime).
- /tmp/mnt/data_persist/dev/bin/headunit_libs/ — libgsth264parse.so (33bfe555...), libmfw_gst_isink.so (a9e7ee4d...), libunwind.so / libunwind.so.8 / libunwind.so.8.0.1 (8c3a21cf...).
- ${AIO_APP_DIR}/_androidauto/ — Opera GUI app (aa.png, css/_androidautoApp.css, js/_androidautoApp.js, js/jquery.min.js, js/preload.js, templates/AndroidAuto/...). Installed to /jci/gui/apps/_androidauto unless rootfs > 94% full (space_check), in which case it installs to /tmp/mnt/resources/aio/apps/_androidauto with a symlink at /jci/gui/apps/_androidauto.
- /jci/scripts/stage_wifi.sh — inserts #### Android Auto start and headunit-wrapper & (and check-usb.sh & only if WiFi support is installed).
- /jci/opera/opera_dir/userjs/additionalApps.json — registers {"name": "_androidauto", "label": "Android Auto", "preload": "preload.js"} via add_app_json. Copies additionalApps.js only if CASDK_MODE == 0.

Legacy cleanup performed by 25_androidauto-i.txt: Removes aaserver, check-usb.sh, usb-allow.list, input_filter, removes any input_filter line from /jci/sm/sm.conf, and reverts /etc/asound.conf symlink if /etc/asound.conf.org exists.

What headunit-wrapper (USB mode) starts and kills today:

Sleeps 10 seconds on boot, sets LD_LIBRARY_PATH and GST_PLUGIN_PATH, runs hwclock --hctosys, copies ${SCRIPTPATH}/headunit.json to /tmp/root/ only if /tmp/root/headunit.json does not exist, and runs killall -q -9 aap_service carplayd L_jciCARPLAY L_jciAAPA once.

Loops forever every 5–9 seconds ($RANDOM % 5 + 5): counts ps ax|grep 'bin/headunit'|grep -v wrapper|grep -v grep|wc -l. Only when that count equals 0 does it run start_headunit(): forces "wifiTransport": false in /tmp/root/headunit.json, runs killall -q -9 headunit, drops page caches (sync; echo 3 > /proc/sys/vm/drop_caches), and launches taskset 0xFFFFFFFF ionice -c 1 -n 0 nice -n -20 "${SCRIPTPATH}/headunit" "$@" >> ${LOGPATH} 2>&1 &.

Why Symptom 2 happens:

If headunit deadlocks (D-Bus, GStreamer, or libusb hang) or becomes a zombie (Z), ps ax still reports >= 1 matching line, so the wrapper never kills or restarts it.

When headunit crashes or is SIGKILLed while holding video focus, VideoManagerClient::~VideoManagerClient() (mazda/callbacks.cpp:192) never runs to call SetRequiredSurfacesByEnum({JCI_OPERA_PRIMARY}, true), leaving TV_TOUCH_SURFACE stuck active (black screen). Meanwhile preload.js blocks Opera from redrawing whenever http://localhost:9999/status reports videoFocus && connected (or hangs synchronously on XMLHttpRequest(..., false) if port 9999 is wedged).

Bug in MZD-AIO's 25_androidauto-u.txt: The stock uninstaller kills headunit and runs pkill websocketd (which kills the AIO Tweaks app's port-9997 daemon), but forgets to kill headunit-wrapper.

### 5. Where Install Options Live & How They Are Baked In

Defined in MZD-AIO/app/opts/25options.htm and assembled in MZD-AIO/app/assets/js/build-tweaks.js:520-540:

- Disable Car GPS (user.aaCarGPS): Appends 25_androidautocargps.txt to tweaks.sh, which runs sed -i 's/"carGPS": true/"carGPS": false/g' /tmp/mnt/data_persist/dev/bin/headunit.json. Read at runtime from /tmp/root/headunit.json by common/config.cpp and gated at mazda/main.cpp:99 (if (config::carGPS && mzd_gps2_get(newData) ...)).
- Reverse Compass (user.aaBetaVer): Only when aaCarGPS is false, appends 25_androidautorevgps.txt ("reverseGPS": false -> true in headunit.json).
- WiFi Support (user.aaWifi): Copies config/androidautowifi/ (headunit-wrapper, check-usb.sh, usb-allow.list) into /tmp/mnt/data_persist/dev/bin/ and appends 25_androidautowifi-i.txt (adds check-usb.sh & to stage_wifi.sh).
- HUD (user.aaHUD — repurposed!): 25_androidautohud-i.txt is dead code never called by build-tweaks.js. In MZD-AIO v2.8.6, the user.aaHUD checkbox was repurposed as a hidden/low-opacity Debug Logging switch that replaces DEBUG=0 with DEBUG=1 in headunit-wrapper (logging to /data/headunit.log, rotated at 10 MB). Actual HUD turn-by-turn navigation is compiled directly into headunit v1.13 (mazda/hud/hud.cpp auto-detects HUD hardware over D-Bus via hud_installed()).

## B. Architecture for the Fix

### 1. USB Package Layout & ID7 Autorun Shape

On 59.00.502 with ID7 recovery, run-tweak-from-usb.sh reads CMD_LINE= from /tmp/mnt/<usb>/dataRetrieval_config.txt and executes sh /mnt/sd*/tweaks.sh. We ship three cleanly separated USB packages (never bundled together):

package/ (Main AA Update Package):

- Root ID7 trigger files (staged at USB build time, not committed if proprietary — see Section D): dataRetrieval_config.txt (CMD_LINE=sh /mnt/sd*/tweaks.sh), cmu_dataretrieval.up, jci-autoupdate.
- tweaks.sh — self-contained, POSIX /bin/sh (BusyBox ash-safe), surgical AA-only installer.
- config/androidauto/data_persist/dev/bin/ — staged headunit (v1.13), staged headunit_libs/*, redesigned headunit-wrapper, and headunit.json.
- config/androidauto/jci/gui/apps/_androidauto/ — verified _androidauto Opera GUI files from MZD-AIO v2.8.6.
- MANIFEST.md — exact upstream URLs, commit hashes, licenses, SHA256 checksums, and config justifications.

package-uninstall/ (Dedicated AA Uninstaller / Rollback Package):

Same ID7 USB root shape with a surgical AA-only tweaks.sh uninstaller (supports both restoring a pre-install backup snapshot or cleanly removing AA).

package-swapfile/ (Separate, Optional Swapfile Package):

Never installed automatically. Modeled cleanly on 18_swapfile-i.txt / 18_swapfile-u.txt with its own uninstaller, used only if the driveway test proves CMU OOM kills persist on v1.13 with carGPS: false.

### 2. Config Choices & Justification Per Symptom

headunit.json shipped in package/:

    {
        "launchOnDevice": true,
        "carGPS": false,
        "wifiTransport": false,
        "phoneIpAddress": "192.168.43.1",
        "reverseGPS": false
    }

Symptom 1 (Crash during active navigation / black screen):

"carGPS": false (Disable Car GPS ON): Stops gps_thread_func() (mazda/main.cpp:99) from polling mzd_gps2_get() over /tmp/dbus_service_socket (com.jci.lds.data) every tick during navigation, eliminating D-Bus contention with Mazda's native nav/LDS path and letting the Galaxy S24 Ultra supply phone GPS. (Note: mzd_gps2_start()/mzd_gps2_set_enabled(true) still executes once per connection in stock v1.13 main.cpp:91-94; if logs still show LDS issues, Phase 2 can gate those calls in source.)

Upgrade to verified 1.13: Guarantees inclusion of 8283515 (black-screen fix on reopen/reverse) and 0f916da (interleaved channel data).

DEBUG=1 enabled for initial test run: Captures /tmp/mnt/data/headunit.log (capped at 5 MB) so any remaining crash or OOM event has concrete stack/D-Bus evidence; once driveway tests pass, DEBUG can be toggled to 0.

swapfile kept separate: Avoids writing a swapfile to USB or /tmp/mnt/resources unless logs confirm memory pressure.

Symptom 2 (Cannot re-enter AA after crash without CMU reboot):

"wifiTransport": false (USB-only mode): Eliminates check-usb.sh polling, usb-allow.list dependencies, and WiFi/USB mode-flapping races.

Redesigned headunit-wrapper: Active liveness/zombie/HTTP-9999 health probe + graceful-then-forced teardown + /tmp/root/headunit.json refresh + crash-loop backoff (detailed in Section B.3).

Symptom 3 (Incoming calls auto-decline):

Code-grounded finding: headunit v1.13 advertises AA_CH_BT (A2DP + HFP) using the MAC address derived in mazda/bt/mzd_bluetooth.cpp (/sys/fsl_otp/HW_OCOTP_MAC1/MAC0 with +1 added to the final octet) and tracks inCall = phoneStatus.calls_size() > 0 (mazda/callbacks.cpp:176) to prevent AA from stealing audio focus during calls (callbacks.cpp:97).

Phase 1 action: Upgrading to verified 1.13 brings all upstream call/focus patches through 2020, and DEBUG=1 logs the computed "Bluetooth MAC: ..." line and PhoneStatus / AudioFocus events. If the S24 Ultra still auto-declines calls on 1.13, logs will immediately distinguish a BT MAC mismatch (that +1 assumption in mzd_bluetooth.cpp:69) from a modern Android 14/15 HFP protocol incompatibility, scoping a targeted Phase 2 fix without guessing.

Symptom 4 (Audio lag when switching songs):

Code-grounded root cause candidate: headunit/common/audio.cpp:11 hardcodes a 1.0-second (1,000,000 µs) ALSA playback buffer on aud_handle (48 kHz stereo media) and au1_handle (16 kHz mono nav/voice): snd_pcm_set_params(aud_handle, SND_PCM_FORMAT_S16_LE, SND_PCM_ACCESS_RW_INTERLEAVED, 2, 48000, 1, 1000000). Neither AudioOutput nor AudioFocusRequest (mazda/callbacks.cpp:90-109) calls snd_pcm_drop() to flush queued PCM frames on track skip or focus change. Any track switch therefore waits for queued ALSA buffer drain plus D-Bus AudioManager focus roundtrip.

Phase 1 action: Do not cross-compile headunit yet. Measure exact track-skip latency during the driveway test on stock 1.13 with DEBUG=1 to confirm whether AudioFocusRequest fires on skip and quantify the delay. If lag persists as expected, Phase 2 is a surgical cross-compile of gartnera/headunit reducing ALSA latency (e.g., 150000–250000 µs) and flushing on focus release.

### 3. headunit-wrapper Redesign (Clean Exit & Relaunch)

All wrapper code must be strict POSIX /bin/sh (BusyBox ash — no bashisms like [[ ]], arrays, or $RANDOM assumptions without fallback).

Single-instance guard: Use an atomic lock directory /tmp/root/headunit-wrapper.lock storing the wrapper PID; if an older wrapper PID is dead, reclaim the lock; if alive, exit cleanly so duplicate watchdogs never race.

Always sync config from persistent storage: On wrapper start and before every headunit relaunch, copy ${SCRIPTPATH}/headunit.json to /tmp/root/headunit.json (overwriting any stale tmpfs copy) and remove stale /tmp/root/headunit.status and /tmp/root/headunit-wireless.status.

Log rotation: When DEBUG=1, rotate/truncate /tmp/mnt/data/headunit.log when size exceeds 5 MB (keeping .prev up to 5 MB max or truncating) so /data never fills.

Boot conflict kill (once): killall -q -9 aap_service carplayd L_jciCARPLAY L_jciAAPA (prevents official AA/CarPlay daemons from conflicting if present).

Graceful-then-forced teardown (stop_headunit):

Send SIGTERM first (killall -q -TERM headunit), wait up to 2 seconds so VideoManagerClient::~VideoManagerClient() can restore JCI_OPERA_PRIMARY and AudioManagerClient::~AudioManagerClient() can close its D-Bus audio sessions cleanly.

If still running, send SIGKILL (killall -q -9 headunit), sleep 1 second, and clear /tmp/root/headunit.status and /tmp/root/headunit-wireless.status.

Active liveness + hang detection in the watchdog loop (every 6 seconds):

Find headunit PID(s) cleanly (matching ${SCRIPTPATH}/headunit or bin/headunit, excluding headunit-wrapper and grep).

Dead or Zombie check: If no PID exists, or /proc/$PID/stat reports state Z (zombie), trigger stop_headunit + start_headunit.

Hung command-server check: Probe http://127.0.0.1:9999/status with a short timeout (detecting wget -q -T 2 -O /dev/null or curl -sf --max-time 2 if present on CMU; UNVERIFIED which HTTP client BusyBox ships on 59.00.502, so gracefully skip HTTP probe if neither exists and log once). Require 2 consecutive probe failures (~12 seconds) before declaring headunit wedged, calling stop_headunit, dropping caches (sync; echo 3 > /proc/sys/vm/drop_caches), and relaunching.

Crash-loop backoff: Track restart timestamps in /tmp/root/headunit-restarts. If headunit restarts >= 5 times within 60 seconds, sleep 30 seconds before retrying so a broken USB cable or fatal error cannot peg the CMU CPU.

Clean launch: Run taskset 0xFFFFFFFF ionice -c 1 -n 0 nice -n -20 "${SCRIPTPATH}/headunit" >> "${LOGPATH}" 2>&1 &, record child PID, and wait 3 seconds before resuming health checks.

### 4. Surgical Install Shape & Uninstall/Recovery Design

Installer (package/tweaks.sh):

Disables CMU hardware watchdog (echo 1 > /sys/class/gpio/Watchdog\ Disable/value), remounts / and ${MYDIR} read-write, verifies USB writeability via copy-test, and verifies CMU_SW_VER matches 59.00.502 (aborts safely on mismatch; never writes firmware).

Runs space_check (rootfs > 94% switches AIO_APP_DIR to /tmp/mnt/resources/aio/apps with symlink; rootfs >= 100% aborts).

Pre-install backup to USB (${MYDIR}/bakups/pre-install/): Saves existing /jci/scripts/stage_wifi.sh, /jci/opera/opera_dir/userjs/additionalApps.json, /tmp/mnt/data_persist/dev/bin/headunit.json, /tmp/mnt/data_persist/dev/bin/headunit-wrapper, and /tmp/mnt/data/headunit.log (if present), plus df -h and ls -la /jci/gui/apps/ (helping capture the owner's full tweak inventory).

Stops only AA processes (killall -q -9 headunit-wrapper; killall -q -9 headunit; killall -q -9 check-usb.sh — never pkill websocketd).

Replaces only AA files (/tmp/mnt/data_persist/dev/bin/headunit*, ${AIO_APP_DIR}/_androidauto), sets executable permissions (chmod 755, not world-writable 777 except where Opera requires read/exec).

Updates /jci/scripts/stage_wifi.sh surgically using explicit marker lines (# BEGIN_MAZDA3_AA_FIX ... # END_MAZDA3_AA_FIX) after removing only legacy AA lines (#### Android Auto start, headunit-wrapper &, check-usb.sh &). Verifies sh -n /jci/scripts/stage_wifi.sh before continuing; if syntax check fails, immediately restores ${STAGE_WIFI} from the pre-install backup and aborts.

Updates /jci/opera/opera_dir/userjs/additionalApps.json only if _androidauto with preload.js is missing (preserving all other entries intact; never touches additionalApps.js if already present).

Displays completion dialog via /jci/tools/jci-dialog and reboots cleanly.

Uninstaller (package-uninstall/tweaks.sh):

Same safety preamble (watchdog disable, rw remount, backup current state to USB ${MYDIR}/bakups/pre-uninstall/).

Kills headunit-wrapper first, then headunit, then check-usb.sh (fixing MZD-AIO's uninstaller bug; never kills websocketd).

Removes /tmp/mnt/data_persist/dev/bin/headunit*, /tmp/mnt/data_persist/dev/androidauto, /jci/gui/apps/_androidauto, /tmp/mnt/resources/aio/apps/_androidauto, /tmp/root/headunit*.

Removes only the AA marker block and legacy AA lines from /jci/scripts/stage_wifi.sh and verifies sh -n /jci/scripts/stage_wifi.sh.

Removes only the _androidauto entry from /jci/opera/opera_dir/userjs/additionalApps.json, leaving _aiotweaks and all other app entries untouched, and never deletes additionalApps.js or app.js.

Reboots cleanly.

### 5. Proof That Other Tweaks Are Untouched

Every preserved tweak's touched paths were verified directly from MZD-AIO/app/files/tweaks/:

| Tweak | Files / Hooks Touched by Tweak | Touched by Our AA Package? | Isolation Guarantee |
|---|---|---|---|
| Touchscreen while driving (01_touchscreen-i.txt) | /jci/gui/common/js/Common.js, set_speed_restriction_config.sh, set_lvds_speed_restriction_config.sh | No | Disjoint paths; none referenced anywhere in our installer/uninstaller. |
| List loop / infinite scroll (06_listloop-i.txt) | /jci/gui/common/controls/List2/js/List2Ctrl.js | No | Disjoint path; never read or written. |
| AIO Tweaks app (27_aioapp-i.txt) | /jci/gui/apps/_aiotweaks, /jci/opera/opera_dir/userjs/aio.js, websocketd --port=9997 in stage_wifi.sh, _aiotweaks in additionalApps.json | Shared files only (stage_wifi.sh, additionalApps.json) | Never runs pkill websocketd; stage_wifi.sh edits delete only AA lines/markers and preserve all other lines; additionalApps.json modifies only _androidauto and never deletes additionalApps.js. |
| 59.x App List patch (00_59patch.txt) | /jci/gui/apps/system/js/systemApp.js | No | Already installed on car; our installer never modifies systemApp.js. |
| ID7 Recovery | /tmp/mnt/data_persist/dev/bin/autorun, 02-run-tweaks-from-usb/ | No | Disjoint paths; rm is strictly scoped to headunit* and legacy AA filenames. |

## C. Build Plan (Local Coding Agent Brief)

Execute steps in strict order. Make small, per-file commits with clear messages. Do not ask mid-run questions — follow the assumptions documented in this architecture, log any new assumption in the relevant doc/commit, and proceed.

### Anti-Loop Rails (Mandatory)

Max 2 identical retries of any command, download, or test.

Max 3 distinct strategies per subproblem.

If a subproblem is still unresolved after 3 strategies, STOP immediately and report BLOCKED with the exact command, error output, and strategies attempted.

### Ordered Execution Steps

Step 0 — Commit docs/inventory-001.md:

Capture the verified inventory from Section A into docs/inventory-001.md (pinning upstream repo commits, binary sizes, SHA256 hashes, Neo-MZD-AIO diff summary, CMU file layout, and option mechanics). Commit.

Step 1 — Create Staging Script & package/MANIFEST.md (No Proprietary/AGPL Binaries in Git):

Write package/MANIFEST.md pinning:

- gartnera/headunit v1.13 binary URL (https://github.com/gartnera/headunit/releases/download/1.13/headunit) and SHA256 21e5fd08cd2585d7f2166760549a919b4e18c4c0be95e65a5028fe700e37403e (AGPL-3.0).
- headunit_libs/* (libgsth264parse.so, libmfw_gst_isink.so, libunwind.so*) with their pinned Trevelopment/MZD-AIO 409c724 paths and SHA256s.
- ID7 USB root trigger files (cmu_dataretrieval.up, jci-autoupdate) with their pinned MZD-AIO 409c724 paths and SHA256s.
- Config choices (carGPS: false, wifiTransport: false, DEBUG=1 for test phase) with symptom justifications.

Write scripts/stage-usb.sh (POSIX/bash host helper) that downloads/copies the pinned binaries into a gitignored dist/ USB staging directory and aborts if any SHA256 mismatches. Add dist/ to .gitignore. Commit each file separately.

Step 2 — Build package/ Source Files:

Commit package/dataRetrieval_config.txt (CMD_LINE=sh /mnt/sd*/tweaks.sh, Unix LF endings).

Commit package/config/androidauto/data_persist/dev/bin/headunit.json (carGPS: false, wifiTransport: false, launchOnDevice: true, reverseGPS: false).

Commit package/config/androidauto/data_persist/dev/bin/headunit-wrapper implementing Section B.3 (strict POSIX /bin/sh, single-instance lock, /tmp/root/headunit.json refresh, SIGTERM -> 2s -> SIGKILL, zombie + port-9999 liveness probe with tool auto-detection, crash-loop backoff, 5 MB log rotation).

Stage/verify _androidauto Opera GUI files (text/CSS/JS/PNG) either in package/config/androidauto/jci/gui/apps/_androidauto/ (with upstream GPL/copyright headers intact) or via scripts/stage-usb.sh with pinned SHA256s.

Commit package/tweaks.sh implementing Section B.4 (strict POSIX /bin/sh, 59.00.502 guard, space_check, USB pre-install backup, AA-only kill list without pkill websocketd, marker-scoped stage_wifi.sh update + sh -n rollback guard, safe additionalApps.json update, clean reboot).

Step 3 — Build package-uninstall/:

Commit package-uninstall/dataRetrieval_config.txt and package-uninstall/tweaks.sh implementing Section B.4's surgical uninstaller (kills headunit-wrapper before headunit, never kills websocketd, restores or cleans AA files/entries only, verifies sh -n /jci/scripts/stage_wifi.sh, never removes additionalApps.js).

Step 4 — Build Separate Optional package-swapfile/:

Commit package-swapfile/README.md, package-swapfile/install/tweaks.sh, and package-swapfile/uninstall/tweaks.sh (USB-only swapfile, never bundled into package/, clean marker-scoped stage_wifi.sh lines with sh -n validation).

Step 5 — Write docs/test-checklist.md:

Expand docs/symptoms.md's acceptance tests into a step-by-step driveway test protocol: pre-install inventory capture, install verification, 20-minute navigation run (Symptom 1), forced AA kill + relaunch without CMU reboot (Symptom 2), incoming phone call ring/answer test (Symptom 3), timed track-skip audio lag measurement (Symptom 4), preserved-tweak regression check (list loop, touchscreen while driving, AIO Tweaks app), log collection (/data/headunit.log), and uninstall verification. Commit.

Step 6 — Static Validation & Stop at AUDIT-PENDING:

Run sh -n and shellcheck -s sh (if available) on every .sh and headunit-wrapper script; fix all errors and warnings.

Validate headunit.json with python3 -m json.tool.

Verify LF line endings on all shell scripts and dataRetrieval_config.txt.

Run git status to confirm zero untracked binaries or dist/ artifacts.

Mark the package AUDIT-PENDING in the final commit/status note and STOP. Do not declare it ready for the car.

## D. Risk Register

| Category | Risk | Severity | Mitigation |
|---|---|---|---|
| Brick / Bootloop | rootfs hits 100% full during copy, preventing CMU boot or Opera startup. | Critical | Enforce space_check before any copy; redirect _androidauto to /tmp/mnt/resources/aio/apps if rootfs > 94%; abort immediately if >= 100%. Keep headunit at 5.9 MB stripped (reject 24 MB unstripped Neo binary). |
| Brick / Bootloop | Corrupted /jci/scripts/stage_wifi.sh breaks boot scripts or hangs init. | High | Always back up stage_wifi.sh to USB before editing; edit via explicit marker block; run sh -n /jci/scripts/stage_wifi.sh after editing and auto-restore backup on failure. |
| GUI Breakage | Malformed /jci/opera/opera_dir/userjs/additionalApps.json breaks the Applications menu (hiding AIO Tweaks and AA). | High | Back up additionalApps.json to USB before editing; skip rewrite if valid _androidauto + preload.js entry already exists; never delete additionalApps.js. |
| CMU Hang / Watchdog | Hardware watchdog reboots CMU mid-write, leaving partial files. | High | Disable watchdog GPIO (echo 1 > /sys/class/gpio/Watchdog\ Disable/value) at top of tweaks.sh, matching MZD-AIO 00_start.txt:535; run sync before reboot. |
| CPU Starvation / Flash Wear | Redesigned headunit-wrapper enters a tight crash/restart loop or fills /data with debug logs. | Medium | Crash-loop backoff (5 restarts/60s -> 30s cooldown); single-instance lock dir; 5 MB log rotation cap. |
| Preserved Tweaks | Uninstaller or installer disturbs list loop, touchscreen while driving, AIO Tweaks app, or ID7 recovery. | High | Provably disjoint paths (Section B.5); never call pkill websocketd; never touch Common.js, List2Ctrl.js, systemApp.js, or autorun. |
| Firmware Safety | Accidental firmware write erases tweaks and kills ID7 recovery. | Critical | Hard guard verifying CMU_SW_VER == 59.00.502; zero .up firmware images; zero flash/mtd/partition writes. |
| License Compliance | Redistributing AGPL-3.0 (gartnera/headunit), GPL-3.0 (MZD-AIO), or proprietary/unclear binaries (libmfw_gst_isink.so, libgsth264parse.so, cmu_dataretrieval.up) in a public git repo violates license terms. | High | Commit zero third-party binaries to git. Pin upstream URLs and SHA256 hashes in package/MANIFEST.md and stage binaries locally into gitignored dist/ via scripts/stage-usb.sh. Include upstream license notices for any adapted GPL/AGPL scripts. |
| Supply-Chain Trust | Staging unvetted binaries from Neo-MZD-AIO (built on a personal machine with debug symbols and unmerged patches). | Medium | Reject Neo-MZD-AIO's binary; stage only official gartnera/headunit 1.13 release (21e5fd08...) and MZD-AIO 409c724 libs verified by SHA256. |

## E. Audit Checklist

When the built package returns for audit, every item below must pass before first-hand verification:

- Zero Firmware Writes & Version Guard: tweaks.sh contains no dd, flash, mtd, or firmware update invocations, and explicitly verifies 59.00.502 before mutating the CMU.
- License & Binary Hygiene: git ls-files contains no third-party ELF binaries, .so libraries, or .up archives (headunit, libmfw_gst_isink.so, libgsth264parse.so, libunwind.so*, cmu_dataretrieval.up). All staged binaries are pinned by exact URL/commit and SHA256 in package/MANIFEST.md and verified by scripts/stage-usb.sh.
- POSIX /bin/sh Compatibility & Line Endings: Every .sh script and headunit-wrapper passes sh -n and shellcheck -s sh with zero errors, uses no bashisms ([[, function, local where unsupported, arrays, $RANDOM without POSIX fallback), and has Unix LF line endings (including dataRetrieval_config.txt).
- Surgical Isolation of Preserved Tweaks: grep across package/ and package-uninstall/ confirms zero references to Common.js, List2Ctrl.js, systemApp.js, set_speed_restriction, _aiotweaks deletion, additionalApps.js deletion, or pkill websocketd.
- Safe Mutation of Shared Files: Both installer and uninstaller back up stage_wifi.sh and additionalApps.json to USB before editing, use scoped AA-only edits, and validate sh -n /jci/scripts/stage_wifi.sh with automatic rollback on syntax failure.
- Wrapper Reliability: headunit-wrapper implements single-instance locking, refreshes /tmp/root/headunit.json from persistent storage, uses SIGTERM -> grace period -> SIGKILL teardown, detects both dead/zombie PIDs and hung port-9999 states (with safe BusyBox tool detection), rotates logs at <= 10 MB, and enforces crash-loop backoff.
- Config & Symptom Alignment: headunit.json is valid JSON with "carGPS": false and "wifiTransport": false; package-swapfile/ is completely separate from package/.
- Complete Reversibility: package-uninstall/tweaks.sh kills headunit-wrapper before headunit, removes all installed AA files and hooks cleanly, and leaves other tweaks and ID7 intact.
- Process & Traceability: Per-file git commit history is clean, docs/inventory-001.md and docs/test-checklist.md are complete, and the repo is explicitly marked AUDIT-PENDING.

## F. Open Questions Only the Owner Can Answer

- Full tweak inventory: Beyond list loop, touchscreen while driving, AIO Tweaks app, and Android Auto, are any other MZD-AIO tweaks installed (e.g., speedometer, video player, background/theme, no-more-disclaimer, audio order)? (Assumption used: only the listed tweaks plus standard 59.x app-list patch; the installer's pre-install backup will also capture /jci/gui/apps/ and stage_wifi.sh to verify.)
- USB-only vs. WiFi AA & HUD hardware: Do you use Android Auto strictly over USB cable (assumption: yes, so wifiTransport: false), and does your 2017 Grand Touring have the Active Driving Display (HUD) pop-up screen (assumption: yes, auto-detected natively by headunit v1.13)?
- Bluetooth HFP state during calls: When the S24 Ultra is plugged into AA and an incoming call auto-declines, is the phone actively paired and connected to Mazda Connect's native Bluetooth (with "Calls" enabled in Android Bluetooth settings for Mazda)? (Needed to interpret Symptom 3 logs during the driveway test.)
