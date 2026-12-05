# mazda3-android-auto-fix

Fixing and modernizing the unofficial Android Auto headunit on a 2017 Mazda3 Grand Touring that has run Mazda Connect tweaks for years.

## The car

- 2017 Mazda3 Grand Touring (North America)
- Mazda Connect CMU150, firmware 59.00.502 NA N (OS and fail-safe)
- ID7 recovery installed (serial at first setup); USB tweak installs work
- Android Auto provided by the gartnera/headunit port, installed via MZD-AIO
- Firmware stays at 59.00.502. Upgrading is out of scope: it would erase the tweaks and kill ID7.

## Symptoms being fixed

See [docs/symptoms.md](docs/symptoms.md). In short: Android Auto crashes while navigating, it cannot be re-entered after a crash without restarting the whole infotainment system, incoming calls are auto-declined while the phone is connected, and audio lags badly when switching songs.

## Hard constraints

- Existing owner-selected tweaks are preserved. Android Auto work is surgical: only the AA tweak changes. No full reinstalls. See [docs/car-state.md](docs/car-state.md).
- Every change ships with its uninstaller and is reversible from USB.
- No firmware changes, ever, in this repo.
- No code touches the car until it has passed independent audit and a first-hand review (see Process).

## Process

1. Build locally in this repo (per-file commits, full git trail).
2. Independent audit of the code before anything is packaged for the car.
3. First-hand verification of the audit findings and of the final package.
4. Owner installs from USB and runs the driveway test checklist.

## Layout

- `docs/car-state.md` — confirmed state of the car and the tweak preservation list
- `docs/symptoms.md` — the bug list with working notes
- `docs/architecture-001.md` — the architecture of record (verified inventory, fix design, build plan)
- `docs/binary-eval-001.md` — why the verified gartnera 1.13 stays the baseline and Radarwild 1.14b is parked
- `docs/brief-002-aa-fix-package.md` — the current build brief (Phase 1 wrapper/config package, Phase 2 source-built "2.0")
- `docs/brief-001-aa-update-package.md` — superseded by Brief 002
- `package/` — the USB install package (built per the brief)

## Upstream

- Headunit source: https://github.com/gartnera/headunit (AGPL-3.0)
- Installer lineage: https://github.com/Trevelopment/MZD-AIO (v2.8.6, 2020, unmaintained)
- Maintained fork under evaluation: https://github.com/yangwenbo99/Neo-MZD-AIO
