# Brief 002 — AA Fix Package on Verified 1.13 (Phases 1 + 2)

Supersedes Brief 001. Derived from Architecture 001 (the architecture of record, Section C is the Phase 1 build plan) and Binary Evaluation 001 (the binary decision).

## Decisions already made (do not re-litigate)

- **Baseline binary: official gartnera/headunit release 1.13**, SHA256 `21e5fd08cd2585d7f2166760549a919b4e18c4c0be95e65a5028fe700e37403e`, byte-matched to the GitHub release asset and to the binary MZD-AIO v2.8.6 ships. Pinned by URL + SHA256 in `package/MANIFEST.md`. Zero third-party binaries in git.
- **Radarwild AA Tru_go v1.14b is PARKED.** Closed binary, no source, no published hash, banned author, take-over install model, and as of Dec 5, 2026 its release thread (239375) is inaccessible even to the owner's signed-in forum account (deleted or restricted). It is a separately gated experiment only: if a zip ever surfaces, it gets a line-by-line script audit and a hash/strings comparison against 1.13 before anything else happens, and it would only ever deploy as a bare binary inside this project's own package. Do not chase it in this brief.
- **Neo-MZD-AIO's binary is rejected** (Architecture 001 §A.2/A.3). Its shell-level ideas are already adopted in the wrapper design.
- **Firmware stays 59.00.502.** Zero firmware writes. The installer hard-guards on `CMU_SW_VER == 59.00.502` and aborts on mismatch.
- **Tweak preservation is sacred.** Surgical AA-only changes per Architecture 001 §B.5. Never `pkill websocketd`. The full tweak inventory beyond the named list is still an open owner item (laptop pull, below); the installer's pre-install backup captures `/jci/gui/apps/` and `stage_wifi.sh` as the verification net.

## Mission

Ship a USB package that fixes Symptoms 1–3 and characterizes then fixes Symptom 4, in two phases. Each phase ends at its own AUDIT-PENDING stop. Nothing installs on the car until independent audit + first-hand verification + the owner's install go-ahead have all passed.

## Phase 1 — Wrapper + config package on stock verified 1.13

Execute Architecture 001 Section C, Steps 0–6, in strict order, exactly as written there:

- **Step 0:** `docs/inventory-001.md` from Architecture 001 Section A.
- **Step 1:** `package/MANIFEST.md` (pinned URLs, commits, SHA256s, config justifications) + `scripts/stage-usb.sh` (stages pinned binaries into gitignored `dist/`, aborts on any hash mismatch) + `dist/` in `.gitignore`.
- **Step 2:** `package/` source files: `dataRetrieval_config.txt` (LF endings), `headunit.json` (`carGPS: false`, `wifiTransport: false`, `launchOnDevice: true`, `reverseGPS: false`), the redesigned `headunit-wrapper` per §B.3 (POSIX `/bin/sh`, single-instance lock, config refresh from persistent storage, SIGTERM → 2 s → SIGKILL teardown, dead/zombie PID detection, port-9999 hang probe with BusyBox tool auto-detection and safe skip, crash-loop backoff, 5 MB log rotation, DEBUG=1 for the test phase), `_androidauto` GUI files staged or pinned per §C Step 2, and `package/tweaks.sh` per §B.4 (firmware guard, space_check, USB pre-install backup, AA-only kill list, marker-scoped `stage_wifi.sh` edit with `sh -n` rollback guard, safe `additionalApps.json` update, clean reboot).
- **Step 3:** `package-uninstall/` per §B.4 (kills `headunit-wrapper` before `headunit`, never `websocketd`, restores or cleanly removes AA only).
- **Step 4:** `package-swapfile/` — separate, optional, never bundled into `package/`.
- **Step 5:** `docs/test-checklist.md` — the driveway protocol from §C Step 5, including the timed track-skip latency measurement on stock 1.13 (Phase 2's before/after baseline) and collection of `/tmp/mnt/data/headunit.log`.
- **Step 6:** Static validation per §C Step 6 (`sh -n`, `shellcheck -s sh`, `json.tool`, LF check, `git status` clean of binaries). Mark AUDIT-PENDING and STOP.

## Phase 2 — Source-built "2.0" on the 1.13 source line

Starts only after Phase 1 is built. P2-2 and P2-3 are scoped by the Phase 1 driveway-test logs; P2-0 and P2-1 are not.

- **P2-0 — Toolchain reproduction gate (the make-or-break).** Cross-compile UNMODIFIED gartnera/headunit at the 1.13 release source (tag 1.13, commit `54b38d6d735b5d4824a18501fb674635825a895f`) for the CMU150 ARM target. Success bar is **functional parity**, not byte identity (the official binary's build string `v1.12-11-g9cadfdc` already shows it was a local build): the rebuilt binary launches under the Phase 1 wrapper, opens an AA session with the S24 Ultra, and produces equivalent log behavior. Record the full toolchain recipe (compiler, sysroot, library versions) in `docs/toolchain-002.md` so the build is reproducible. If this gate fails inside the anti-loop budget, report Phase 2 BLOCKED with the exact errors; Phase 1 is unaffected and still ships.
- **P2-1 — Symptom 4 fix (audio lag).** In `common/audio.cpp`: reduce the hardcoded ALSA latency from 1,000,000 µs to the 150,000–250,000 µs range. Add an `snd_pcm_drop()` flush of queued frames on track skip / audio-focus release in the `AudioFocusRequest` path (`mazda/callbacks.cpp`). Acceptance is the driveway measurement: track-skip latency on the P2 build vs. the stock-1.13 baseline timed in Phase 1 Step 5.
- **P2-2 — Symptom 1 hardening (conditional).** Only if Phase 1 driveway logs still show LDS/D-Bus trouble with `carGPS: false`: gate the once-per-connection `mzd_gps2_start()` / `mzd_gps2_set_enabled(true)` calls (`mazda/main.cpp:91-94`) behind `config::carGPS`. If the logs are clean, skip this patch and say so in the Phase 2 report.
- **P2-3 — Symptom 3 fix (diagnostics first, no guessing).** Read the Phase 1 DEBUG=1 logs first: the `Bluetooth MAC: ...` line and the PhoneStatus / AudioFocus events during the driveway call test. Distinguish the two code-grounded suspects — the +1 final-octet MAC derivation (`mazda/bt/mzd_bluetooth.cpp`) vs. a modern-Android HFP incompatibility — and patch only the proven cause. No speculative Bluetooth changes.
- **Versioning & license.** The patched build is this project's "2.0", but the binary must not impersonate an upstream release: use a distinct build tag (e.g. `1.13-fix.1`). AGPL-3.0 applies: the full corresponding source (upstream tree + our patches, as patch files against the pinned commit) is published in this repo. Zero built binaries in git — the built binary is staged via the manifest flow with its SHA256 recorded in `docs/toolchain-002.md` after the build.
- **Stop.** Phase 2 ends at its own AUDIT-PENDING. Audit scope: Architecture 001 Section E plus a diff review limited to the P2 patches (audio.cpp, callbacks.cpp, and main.cpp / mzd_bluetooth.cpp only if P2-2 / P2-3 fired).

## Hard rails (both phases)

- AA only. Nothing else on the car changes; `docs/car-state.md` preservation list and Architecture 001 §B.5 isolation table are hard constraints.
- No firmware writes. No exceptions.
- All shell is strict POSIX `/bin/sh` (BusyBox ash-safe), LF endings, `sh -n` + `shellcheck -s sh` clean.
- Small per-file commits with clear messages, under the owner's name.
- Anti-loop: max 2 identical runs of anything, max 3 distinct strategies per subproblem, then stop and report BLOCKED with the exact command and error. No mid-run questions; decide from this brief and Architecture 001, log any new assumption in the relevant doc or commit, and continue.
- Risk register (Architecture 001 §D) and audit checklist (§E) govern both phases.

## Open owner items (not build blockers; required before any install)

- **Laptop pull:** `tweaks.sh` + the `headunit` file from the AIO build folder that produced the car's current install. Pins the car's full tweak inventory and which AA binary the car actually runs today (if the car already runs 1.14b, the four symptoms are what 1.14b does not fix, and Phase 2's scope is confirmed by evidence).
- **Architecture 001 §F Q2:** AA strictly over USB (assumption baked in: yes, `wifiTransport: false`); Active Driving Display present (assumption: yes, auto-detected by headunit).
- **Architecture 001 §F Q3:** during an auto-declined call, is the phone paired to Mazda Connect Bluetooth with "Calls" enabled? Needed to interpret the Phase 1 Symptom 3 logs at the driveway test.

## Deliverables

Phase 1: `docs/inventory-001.md`, `package/MANIFEST.md`, `scripts/stage-usb.sh`, `package/`, `package-uninstall/`, `package-swapfile/`, `docs/test-checklist.md`, AUDIT-PENDING status.

Phase 2: `docs/toolchain-002.md`, published patch set against gartnera/headunit `54b38d6`, staged 2.0 binary (manifest-pinned, hash recorded), AUDIT-PENDING status.
