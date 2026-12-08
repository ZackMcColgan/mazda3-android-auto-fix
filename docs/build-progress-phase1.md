# Phase 1 Build Progress (`feature/brief-002-phase1-package`)

Tracking execution of Brief 002 Phase 1 = Architecture 001 Section C, Steps 0–6, in strict order.

- **Branch:** `feature/brief-002-phase1-package` (branched from `main` @ `b2b1958`)
- **Status:** **FIXES-PENDING** (Fix round 1 applied for Spark audit verdict `CLEARED WITH FIXES`; awaiting re-audit of the fix diff; **NOT** declared ready for the car — still requires re-audit sign-off and explicit owner install go-ahead. Phase 2 has not started.)
- **Environment notes:** Windows host; Git Bash `sh` (`C:\Program Files\Git\bin\sh.exe`) available for `sh -n` and `--posix -n`; `python` (Python 3.13) available for `json.tool`, SHA256 hashing, and LF verification; `shellcheck` is not installed locally on this host (recorded per assignment rule "shellcheck -s sh clean where shellcheck is available"; manual POSIX/shellcheck audit and bashism lint applied to all 6 scripts).

## Assumptions Logged

1. `Trevelopment/MZD-AIO` commit `409c724` resolves to full SHA `409c724ed860497b2a34f9367cb4a019287846ea`; all pinned library, trigger, and `_androidauto` GUI file SHA256s were computed directly from git blobs at that commit and independently re-verified end-to-end via live downloads in `scripts/stage-usb.sh`.
2. `_androidauto` Opera GUI files (including `aa.png` and `jquery.min.js`) are staged via `scripts/stage-usb.sh` with pinned SHA256s (Option 2 in Architecture 001 §C Step 2) so zero third-party assets or binaries are committed to git.
3. Firmware guard accepts `59.00.502` with optional CMU patch/flavor suffixes (e.g. `59.00.502`, `59.00.502A`, `59.00.502A-NA`, matching `/jci/version.ini` on `MAZ_CMU-150_59.00.502A` / `cmu150_NA`) and aborts on any other version.
4. `package-swapfile/install/tweaks.sh` expects a host-preallocated `swapfile` (>= 64 MB) on the USB root rather than running `dd` on the CMU (avoiding slow USB 2.0 zero-fill on the car and keeping zero `dd` invocations in any `tweaks.sh`).

## Step Log

| Step | Name | Status | Commits | Validation |
|---|---|---|---|---|
| Step 0 | `docs/inventory-001.md` | DONE | `f8cafa0` | Independently verified all 15 upstream blob SHA256s against `Trevelopment/MZD-AIO@409c724ed860497b2a34f9367cb4a019287846ea`; matches Architecture 001 §A. |
| Step 1 | `package/MANIFEST.md`, `scripts/stage-usb.sh`, `.gitignore` | DONE | `ae07921`, `7484263`, `146e531`, `72a8a5b`, `5114a4a` | `sh -n` and `sh --posix -n` pass on `scripts/stage-usb.sh`; live `--target all` test downloaded & verified all 15 pinned SHA256s; negative test confirmed immediate non-zero abort on SHA256 mismatch; `5114a4a` fixed POSIX function-variable shadowing caught during live test. |
| Step 2 | `package/` source files | DONE | `4d73445`, `4e7df5e`, `a9ae8d6`, `58e05de` | `sh -n` and `sh --posix -n` pass on `headunit-wrapper` and `package/tweaks.sh`; `headunit.json` valid JSON (`carGPS: false`, `wifiTransport: false`, `launchOnDevice: true`, `reverseGPS: false`); LF verified on all 4 files; `awk` `stage_wifi.sh` and `additionalApps.json` transforms unit-tested cleanly. |
| Step 3 | `package-uninstall/` | DONE | `d29d3e0`, `0710a93` | `sh -n` and `sh --posix -n` pass on `package-uninstall/tweaks.sh`; LF verified; kills `headunit-wrapper` before `headunit`, never kills `websocketd`, preserves other apps and `additionalApps.js`, supports clean removal or owner-placed snapshot restore with `sh -n` rollback guard. |
| Step 4 | `package-swapfile/` | DONE | `6eec25e`, `d0bc6f3`, `2c4ba0f`, `11d82ce`, `ea467f8` | `sh -n` and `sh --posix -n` pass on both swapfile scripts; LF verified on all 5 files; strictly separate from `package/`, USB-only swapfile, marker-scoped `stage_wifi.sh` edit with `sh -n` rollback guard. |
| Step 5 | `docs/test-checklist.md` | DONE | `46b3372` | Covers pre-install gates & inventory capture, install verification, preserved-tweak regression check, Symptoms 1–4 (including timed 5-trial track-skip baseline for Phase 2), `/tmp/mnt/data/headunit.log` collection, and rollback verification. |
| Step 6 | Static validation & `AUDIT-PENDING` | DONE | `38e3a78` | All 6 shell scripts pass `sh -n` + `sh --posix -n` + POSIX bashism lint (`shellcheck` not installed on this Windows host); `headunit.json` passes `python -m json.tool`; all 11 scripts/configs/JSON verified LF on disk and in git (`git ls-files --eol`); Audit §E isolation grep clean (zero references to `Common.js`, `List2Ctrl.js`, `systemApp.js`, `set_speed_restriction`, `_aiotweaks`, `additionalApps.js`, `pkill websocketd`, `dd`, `mtd`, `flash`); `git ls-files` clean of binaries and `dist/`; `git status` clean. Marked **AUDIT-PENDING**. |

## Fix round 1 (Spark audit)

Independent Spark audit returned **CLEARED WITH FIXES** (3 findings). All 3 findings applied on `feature/brief-002-phase1-package` (from tip `38e3a78`) in small per-file commits:

| Fix | Severity | File | Commit | Summary & Verification |
|---|---|---|---|---|
| Fix 1 | Medium | `docs/test-checklist.md` | `4a1c7dd` | Updated equipment/setup, pre-flight `wifiTransport: false` check, install USB prep, Section 2 heading, Section 3 connection step, and Symptoms 2–4 for the owner's AAWireless (original) wireless dongle bridged to the CMU USB port (including Symptom 2 recovery method + split `headunit` restart / dongle reconnect timings, Symptom 3 wireless dongle + Mazda Connect BT HFP state, and Symptom 4 wireless-hop note + optional 3–5 trial direct-USB wired control). |
| Fix 2 | Low | `package/MANIFEST.md` | `912dd6e` | Clarified `wifiTransport: false` and `launchOnDevice: true` justifications for USB transport on the CMU side with the AAWireless (original) dongle bridging the phone wirelessly and attaching as a USB device. |
| Fix 3a | Low | `package/tweaks.sh` | `0102295` | Replaced `&& ... || true` post-install `additionalApps_after.json` snapshot copy with SC2015-safe `if [ -f ... ]; then ... fi`. Verified with `sh -n` (exit 0), `sh --posix -n` (exit 0), and LF line endings (`CR=0`). |
| Fix 3b | Low | `package-uninstall/tweaks.sh` | `8d3d57f` | Replaced `&& ... || true` post-uninstall `additionalApps_after.json` snapshot copy with SC2015-safe `if [ -f ... ]; then ... fi`. Verified with `sh -n` (exit 0), `sh --posix -n` (exit 0), and LF line endings (`CR=0`). |

- **Assumption logged:** UTF-8 em dashes (`—`) were used in commit messages and markdown prose (decoding the prompt's CP1252-mangled `â€”` sequence) to match existing repository conventions.
- **State:** **FIXES-PENDING** — awaiting re-audit of the Fix round 1 diff (`38e3a78..HEAD`). Package is **NOT** declared ready for the car.
