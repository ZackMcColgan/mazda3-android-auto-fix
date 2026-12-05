# Brief 001 — Updated Android Auto package

## Mission

Produce a USB install package that updates the car's Android Auto headunit to the newest sound build, configured to fix symptoms 1–3 and characterize symptom 4, without disturbing any other tweak on the car.

## Step 0 — Inventory (no package yet)

Clone and pin, outside this repo: gartnera/headunit, Trevelopment/MZD-AIO, yangwenbo99/Neo-MZD-AIO.

Write `docs/inventory-001.md` answering, from source (never from memory):

- What headunit version does MZD-AIO v2.8.6 ship, and what is the newest headunit build available for the Mazda CMU anywhere in these repos (version, commit, provenance)?
- What does Neo-MZD-AIO change versus MZD-AIO? A real diff summary, file by file for the AA payload and the installer scripts. Is its AA payload newer, and is it trustworthy enough to stage from?
- How does the AA install lay files on the CMU (paths, hooks, the headunit-wrapper), and what exactly does the wrapper kill and start today?
- Where do the install options live (Disable Car GPS, WiFi support, HUD), and how are they baked into the payload?

## Step 1 — Package

Assemble `package/` in this repo:

- Installer in the ID7 USB autorun shape the car already accepts.
- AA payload: the newest sound build from Step 0. If a binary is staged rather than built, pin its source URL and SHA256 in `package/MANIFEST.md`. Respect upstream licenses: the headunit is AGPL-3.0; do not commit third-party binaries whose license is unclear — stage those by pinned reference instead.
- Config: Disable Car GPS ON (phone GPS provides position), other options as the inventory recommends, each choice justified in the manifest.
- headunit-wrapper patched so a crashed AA fully exits (the kill list covers the AA service and its helpers) and can relaunch without a CMU restart.
- Swapfile as a separate, optional package — never bundled silently into the AA install.
- An uninstaller for everything the package installs.

## Hard rails

- AA only. Nothing else on the car changes; the preservation list in `docs/car-state.md` is a hard constraint.
- No firmware writes. No exceptions.
- Small per-file commits. Scripts must at least parse (`bash -n`) and be shellcheck-clean where shellcheck is available.
- Anti-loop: max 2 identical runs of anything, max 3 distinct strategies per subproblem, then stop and report BLOCKED with the exact error. No mid-run questions; decide from this brief, log the assumption in the commit or the inventory doc, and continue.
- When the code is complete: STOP. The package is not "ready" until the independent audit and the first-hand verification have both passed. Mark it AUDIT-PENDING and end the run.

## Deliverables

- `docs/inventory-001.md`
- `package/` (installer, payload or pinned manifest, patched wrapper, uninstaller)
- `docs/test-checklist.md` (the driveway acceptance test from `docs/symptoms.md`, expanded)
