# Phase 1 Build Progress (`feature/brief-002-phase1-package`)

Tracking execution of Brief 002 Phase 1 = Architecture 001 Section C, Steps 0–6, in strict order.

- **Branch:** `feature/brief-002-phase1-package` (branched from `main` @ `b2b1958`)
- **Status:** IN PROGRESS
- **Environment notes:** Windows host; Git Bash `sh` (`C:\Program Files\Git\bin\sh.exe`) available for `sh -n` and `--posix -n`; `python` (Python 3.13) available for `json.tool`, SHA256 hashing, and LF verification; `shellcheck` is not installed locally on this host (recorded per assignment rule "shellcheck -s sh clean where shellcheck is available"; manual POSIX/shellcheck audit applied to every script).

## Assumptions Logged

1. `Trevelopment/MZD-AIO` commit `409c724` resolves to full SHA `409c724ed860497b2a34f9367cb4a019287846ea`; all pinned library, trigger, and `_androidauto` GUI file SHA256s were computed directly from git blobs at that commit.
2. `_androidauto` Opera GUI files (including `aa.png` and `jquery.min.js`) will be staged via `scripts/stage-usb.sh` with pinned SHA256s (Option 2 in Architecture 001 §C Step 2) so zero third-party assets or binaries are committed to git.
3. Firmware guard accepts `59.00.502` with optional CMU patch/flavor suffixes (e.g. `59.00.502`, `59.00.502A`, `59.00.502A-NA`, matching `/jci/version.ini` on `MAZ_CMU-150_59.00.502A` / `cmu150_NA`) and aborts on any other version.

## Step Log

| Step | Name | Status | Commits | Validation |
|---|---|---|---|---|
| Step 0 | `docs/inventory-001.md` | DONE | `f8cafa0` | Independently verified all 15 upstream blob SHA256s against `Trevelopment/MZD-AIO@409c724ed860497b2a34f9367cb4a019287846ea`; matches Architecture 001 §A. |
| Step 1 | `package/MANIFEST.md`, `scripts/stage-usb.sh`, `.gitignore` | DONE | `ae07921`, `7484263`, `146e531`, `72a8a5b` | `sh -n` and `sh --posix -n` pass on `scripts/stage-usb.sh`; `--help` verified; LF verified; `.gitignore` ignores `dist/` and third-party binaries; `.gitattributes` locks LF. |
| Step 2 | `package/` source files | DONE | `4d73445`, `4e7df5e`, `a9ae8d6`, `58e05de` | `sh -n` and `sh --posix -n` pass on `headunit-wrapper` and `package/tweaks.sh`; `headunit.json` valid JSON; LF verified on all 4 files; `awk` `stage_wifi.sh` and `additionalApps.json` transforms unit-tested cleanly; `_androidauto` GUI assets pinned in `MANIFEST.md` and staged via `scripts/stage-usb.sh`. |
| Step 3 | `package-uninstall/` | DONE | `d29d3e0`, `0710a93` | `sh -n` and `sh --posix -n` pass on `package-uninstall/tweaks.sh`; LF verified on both files; kills `headunit-wrapper` before `headunit`, never kills `websocketd`, preserves other apps and `additionalApps.js`, supports clean removal or owner-placed snapshot restore with `sh -n` rollback guard. |
| Step 4 | `package-swapfile/` | DONE | `6eec25e`, `d0bc6f3`, `2c4ba0f`, `11d82ce`, `ea467f8` | `sh -n` and `sh --posix -n` pass on both swapfile scripts; LF verified on all 5 files; strictly separate from `package/`, USB-only swapfile, marker-scoped `stage_wifi.sh` edit with `sh -n` rollback guard. |
| Step 5 | `docs/test-checklist.md` | DONE | `46b3372` | Covers pre-install gates & inventory capture, install verification, preserved-tweak regression check, Symptoms 1–4 (including timed 5-trial track-skip baseline for Phase 2), `/tmp/mnt/data/headunit.log` collection, and rollback verification. |
| Step 6 | Static validation & `AUDIT-PENDING` | PENDING | — | — |
