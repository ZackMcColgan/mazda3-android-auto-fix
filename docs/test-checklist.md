# Driveway Test Checklist — Phase 1 (Verified 1.13 + Redesigned Wrapper)

> **Install Gate:** Do **NOT** plug any USB drive into the car until:
> 1. Independent audit against [Architecture 001 §E](architecture-001.md) has passed.
> 2. First-hand review of every script and staged checksum has passed.
> 3. The owner has given explicit go-ahead to install on the car.

Target vehicle: 2017 Mazda3 Grand Touring (NA), CMU150, firmware `59.00.502 NA N`, ID7 recovery installed.
Phone & connection: Samsung Galaxy S24 Ultra connecting wirelessly via an AAWireless (original) dongle plugged into the car's USB port. The wireless hop is phone-to-dongle only; the CMU still sees a wired USB device, so `wifiTransport: false` remains correct.

---

## 0. Pre-Install Preparation & Inventory Capture (Before Going to the Car)

- [ ] **Owner laptop pull (open item from Brief 002):** Copy `tweaks.sh` and `headunit` from the laptop AIO build folder that originally built the car's tweaks, and record SHA256 of the previously installed `headunit` binary.
- [ ] **Owner config checks (Architecture 001 §F):**
  - Confirm CMU-side transport is USB-only (`wifiTransport: false` — the AAWireless (original) dongle bridges the phone wirelessly on the phone-to-dongle hop and presents as a wired USB device to the CMU, so CMU WiFi transport stays disabled): `[ ] Yes / [ ] No`
  - Confirm Active Driving Display (HUD) pop-up screen is present: `[ ] Yes / [ ] No`
  - Record S24 Ultra Bluetooth pairing state with Mazda Connect ("Calls" toggle enabled in Android Bluetooth settings for Mazda): `[ ] Paired+Calls ON / [ ] Paired+Calls OFF / [ ] Not paired`
- [ ] **Stage USB packages with hash verification:**
  ```sh
  scripts/stage-usb.sh --target package,uninstall
  ```
  Verify every pinned SHA256 printed `OK` and zero errors occurred.
- [ ] **Prepare TWO FAT32 USB drives (MBR, FAT32, empty before copying):**
  - **USB A (Install):** Copy the contents of `dist/package/` directly to USB A's root (`tweaks.sh`, `dataRetrieval_config.txt`, `cmu_dataretrieval.up`, `jci-autoupdate`, `config/`).
  - **USB B (Rollback / Uninstall):** Copy the contents of `dist/package-uninstall/` directly to USB B's root BEFORE going to the car, so rollback is immediately on hand.
  - Confirm `package-swapfile/` is **NOT** on either USB drive.

---

## 1. Installation & Pre-Install Backup Verification

1. Start car in ACC or engine running (do not let battery drop mid-install; keep doors/ignition stable). Wait ~60 seconds until Mazda Connect finishes booting.
2. Unplug the AAWireless dongle and remove all other USB drives before inserting the install USB.
3. Insert **USB A (Install)** into a CMU USB port.
4. Watch for `AA Fix 1.13-phase1` status dialogs:
   - [ ] Firmware guard passed (`59.00.502`).
   - [ ] Backup dialog appeared (`Backing up current AA state to USB...`).
   - [ ] Install dialog appeared (`Installing verified 1.13 + wrapper + GUI...`).
   - [ ] Completion dialog appeared (`AA Fix 1.13-phase1 INSTALLED!`).
5. Remove **USB A** as the screen blanks for reboot. Wait for Mazda Connect to boot back up cleanly.
6. **Inspect USB A on a computer before driving:**
   - [ ] `AA_fix_install.log` ends with `END Mazda3 AA Fix Install — SUCCESS. Rebooting.`
   - [ ] `bakups/pre-install/df.txt` — record `rootfs %`, `data_persist %`, `resources %`:
     - `rootfs`: `____%` | `data_persist`: `____%` | `resources`: `____%`
   - [ ] `bakups/pre-install/gui_apps.txt` — record full installed app list (closes the open tweak inventory item).
   - [ ] `bakups/pre-install/existing_headunit_info.txt` — record prior `headunit` byte size / SHA256.
   - [ ] `bakups/pre-install/stage_wifi.sh` and `stage_wifi_after.sh` — confirm all non-AA lines (including AIO Tweaks `websocketd --port=9997`) are intact and `# BEGIN_MAZDA3_AA_FIX` .. `# END_MAZDA3_AA_FIX` is present.
   - [ ] `bakups/pre-install/additionalApps.json` and `additionalApps_after.json` — confirm `_aiotweaks` and all other apps remain intact alongside `_androidauto` with `"preload": "preload.js"`.
   - [ ] Settings > System > About still reads **OS 59.00.502 NA N** / **Fail-safe 59.00.502**.

---

## 2. Preserved-Tweak Regression Check (Before Plugging In AAWireless Dongle)

- [ ] **List loop (infinite scroll):** Scroll past the bottom/top of a settings or audio list; verify wrap-around still works.
- [ ] **Touchscreen while driving:** Verify touchscreen remains unlocked (confirm in AIO Tweaks / safe low-speed check in driveway).
- [ ] **AIO Tweaks app:** Open Applications > AIO Tweaks; verify the app loads and responds (proves `websocketd --port=9997` and `_aiotweaks` are untouched).
- [ ] **Applications menu:** Verify both `Android Auto` and `AIO Tweaks` (plus any other pre-existing apps) appear normally.

---

## 3. Symptom 1 — 20-Minute Active Navigation Run

1. Plug the AAWireless (original) dongle into the CMU USB port and let the Samsung Galaxy S24 Ultra connect to it wirelessly (keep this wireless dongle connection active for Sections 3–6).
2. Confirm Android Auto launches automatically (`launchOnDevice: true`).
3. Start active turn-by-turn navigation (Google Maps or Waze) to a destination >= 20 minutes away (or drive an active 20-minute route).
4. **Check:**
   - [ ] Navigation runs continuously for **>= 20 minutes** with zero AA crashes and zero black screens.
   - [ ] Phone GPS position tracks smoothly (confirming `carGPS: false` avoids Mazda LDS D-Bus contention).
   - [ ] If HUD is installed, note whether turn-by-turn directions display normally: `[ ] Yes / [ ] No / [ ] N/A`
   - [ ] Record any anomaly (time, app open, screen state): `__________________________`

---

## 4. Symptom 2 — Forced AA Kill & Relaunch Without CMU Reboot

1. While Android Auto is active and displaying on screen via the AAWireless dongle:
   - **Method A (preferred, via AIO Tweaks app):** Switch to Mazda Connect > Applications > AIO Tweaks > tap **Stop Android Auto** (or kill `headunit` via SSH if available).
   - **Method B (if testing session/dongle drop):** Trigger an AA termination without rebooting Mazda Connect.
2. Wait **15–20 seconds** (giving `headunit-wrapper` up to two 6-second watchdog cycles + 3-second relaunch stabilization, and allowing the AAWireless dongle to detect the `headunit` restart and renegotiate its USB/wireless session).
3. First attempt to re-enter Android Auto via **Applications > Android Auto** alone (without unplugging the dongle). If the dongle does not renegotiate on its own, unplug and replug the AAWireless dongle — still **without restarting Mazda Connect**.
4. **Check:**
   - [ ] Mazda Connect UI remains responsive (no permanent black screen / frozen Opera surface).
   - [ ] Android Auto relaunches cleanly **without a CMU reboot**.
   - [ ] Recovery method required: `[ ] Applications > Android Auto alone / [ ] Required AAWireless dongle replug`
   - [ ] Record `headunit` restart time (seconds from kill until `headunit-wrapper` restarts `headunit`): `____ s`
   - [ ] Record dongle reconnect time (seconds from `headunit` restart / replug until AA UI is back on screen): `____ s`

---

## 5. Symptom 3 — Incoming Phone Call Test (and Diagnostics)

1. Confirm and record current wireless dongle session and Bluetooth HFP state on the S24 Ultra:
   - Active AAWireless dongle session (phone wirelessly connected to dongle): `[ ] Yes / [ ] No`
   - Paired to Mazda Connect Bluetooth (HFP): `[ ] Yes / [ ] No`
   - "Calls" (HFP) enabled for Mazda Connect Bluetooth profile: `[ ] Yes / [ ] No`
2. While Android Auto is active via the AAWireless dongle (navigation or media running, alongside the S24 Ultra-to-Mazda Connect Bluetooth HFP pairing state recorded above), have a second phone call the S24 Ultra.
3. **Check:**
   - [ ] Incoming call rings audibly.
   - [ ] Call screen is presented (not silently auto-declined).
   - [ ] Call can be answered and audio works in both directions.
   - [ ] After hanging up, Android Auto media/nav audio resumes cleanly.
4. **Record exact behavior:** `[ ] PASS (rings & answers) / [ ] FAIL (auto-declined) / [ ] PARTIAL`
   Notes: `___________________________________________________________________`
   *(Whether PASS or FAIL, collect `/tmp/mnt/data/headunit.log` below so Phase 2 P2-3 has the exact `Bluetooth MAC:` and `PhoneStatus` / `AudioFocus` log lines.)*

---

## 6. Symptom 4 — Timed Track-Skip Audio Lag Baseline (Required for Phase 2)

This timed measurement on stock verified `1.13` establishes the **before** baseline for Phase 2 (`P2-1` ALSA latency + `snd_pcm_drop()` flush).

> **Note on wireless hop:** The 5-trial baseline below is recorded over the normal AAWireless dongle setup, so it includes both CMU ALSA buffer lag and the phone-to-dongle wireless hop. Complete the optional direct-USB control table afterward so Phase 2 can separate ALSA buffer lag from wireless-hop lag.

1. With the S24 Ultra connected wirelessly through the **AAWireless dongle**, start playing music inside Android Auto (Spotify, YouTube Music, or local player; note which app: `_______________`).
2. Perform **5 consecutive track skips** using the steering-wheel next-track button (or AA on-screen Next button). Wait 5–10 seconds between skips so playback stabilizes.
3. Time each skip with a stopwatch or phone video (from button press / track-title change on screen until the **new track's audio** actually starts playing out of the speakers):

### Primary Baseline (AAWireless Dongle — Includes Phone-to-Dongle Wireless Hop)

| Trial | Source Action (Wheel / Screen) | Measured Audio Delay (seconds) | Notes |
|---|---|---|---|
| 1 | | `____._ s` | |
| 2 | | `____._ s` | |
| 3 | | `____._ s` | |
| 4 | | `____._ s` | |
| 5 | | `____._ s` | |
| **Median / Avg** | | **`____._ s`** | Stock verified `1.13` baseline (AAWireless) |

### Optional Direct-USB Wired Control (Separates ALSA Buffer Lag from Wireless-Hop Lag)

4. *(Optional)* Unplug the AAWireless dongle, connect the S24 Ultra directly to the CMU USB port with a known-good USB data cable, play the same music app, and time **3–5 consecutive track skips** under the same procedure:

| Control Trial | Source Action (Wheel / Screen) | Measured Audio Delay (seconds) | Notes |
|---|---|---|---|
| 1 | | `____._ s` | |
| 2 | | `____._ s` | |
| 3 | | `____._ s` | |
| 4 *(opt)* | | `____._ s` | |
| 5 *(opt)* | | `____._ s` | |
| **Median / Avg** | | **`____._ s`** | Stock verified `1.13` wired control |

---

## 7. Log Collection (`/tmp/mnt/data/headunit.log`)

Collect `/tmp/mnt/data/headunit.log` (and `/tmp/mnt/data/headunit.log.prev` if present) immediately after Sections 3–6 while `DEBUG=1` is active:

- **Option A (AIO Tweaks app / USB dump / SSH):** Copy `/tmp/mnt/data/headunit.log` (and `.prev`) to a USB drive or over WiFi/SSH.
- **Option B (USB snapshot):** Note that both `package/tweaks.sh` and `package-uninstall/tweaks.sh` copy `/tmp/mnt/data/headunit.log` to USB `bakups/` automatically when run.

Verify the collected log contains the diagnostic lines needed to scope Phase 2:

- [ ] `headunit-wrapper` startup, PID, HTTP-probe mode (`curl` / `wget -T` / `none`), and restart/recovery lines.
- [ ] `headunit` version banner and any LDS / D-Bus errors during the 20-minute nav run (scopes **P2-2**).
- [ ] `Bluetooth MAC: ...`, `PhoneStatus`, and `AudioFocus` lines during the incoming call test (scopes **P2-3**).
- [ ] `AudioFocusRequest` events during the track-skip baseline test (confirms **P2-1**).
- [ ] Any memory / OOM symptoms (determines whether optional `package-swapfile/` is ever needed — leave uninstalled unless logs show OOM kills).

---

## 8. Uninstall / Rollback Verification (Using USB B)

Run this when verifying full reversibility (or immediately if any regression occurs):

1. Insert **USB B (`dist/package-uninstall/`)** into the CMU USB port.
2. Wait for `AA UNINSTALL COMPLETE!` dialog, remove USB B as screen blanks, and let the CMU reboot cleanly.
3. **Verify:**
   - [ ] `AA_fix_uninstall.log` on USB B ends with `SUCCESS. Rebooting.`
   - [ ] Android Auto is removed from Applications menu (and `headunit-wrapper` / `headunit` are not running).
   - [ ] **Preserved tweaks remain 100% intact:** list loop works, touchscreen while driving works, AIO Tweaks app opens and works, firmware still `59.00.502 NA N`, ID7 USB execution still works.
   - [ ] *(Optional snapshot restore)*: If restoring the exact pre-install AA config instead of removing AA, copy `stage_wifi.sh`, `headunit-wrapper`, `headunit.json` (and optionally `headunit`) from USB A's `bakups/pre-install/` into `restore/` on USB B before inserting USB B.

---

## 9. Post-Pass Cleanup (After Driveway Tests Succeed)

Once Phase 1 passes all checks and logs have been archived:
- `DEBUG=1` in `headunit-wrapper` can be toggled to `DEBUG=0` for normal daily driving (optional; while `DEBUG=1` is active, log rotation caps `/tmp/mnt/data/headunit.log` at 5 MB + at most one 5 MB `.prev`).
