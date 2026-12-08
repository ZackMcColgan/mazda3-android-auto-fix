# Car state (confirmed 2026-12-04)

Verified from the car's own screens (Settings > System > About, and the AIO Tweaks app readouts):

- OS version: 59.00.502 NA N
- Fail-safe version: 59.00.502
- CMU: MAZ_CMU-150_59.00.502A, flavor cmu150_NA
- Music database: 00.07.000
- Access: ID7 recovery present (installed via a serial connection to the back of the head unit at first setup); tweaks have installed from USB ever since
- Android Auto: gartnera/headunit port, installed via MZD-AIO; runs, with the symptoms in [symptoms.md](symptoms.md)
- Android Auto connection: wireless, via an AAWireless dongle (original model) plugged into the car's USB port (owner report, Dec 7, 2026). The dongle presents itself to the CMU as a wired USB phone, so the headunit runs in USB mode (`wifiTransport: false`) — the wireless hop is phone-to-dongle only. The dongle is part of the failure chain for Symptoms 1–4: wireless dropouts can mimic crashes, dongle renegotiation is part of re-entry, and the wireless hop adds to track-skip latency.
- AIO Tweaks app installed and functional

## Tweaks that must not be lost

Owner-selected in MZD-AIO and in daily use. Partial list — the full inventory is captured before any package is built:

- List loop (infinite scroll through lists)
- Touchscreen while driving
- (inventory continues)

Rule: AA work touches the AA tweak only. If a step would disturb anything on this list, stop and re-plan.

## Not planned

- No firmware upgrade. 59.00.502 + ID7 is the working combination; newer firmware erases the tweaks and removes ID7.
- No OEM retrofit hub for now. Evaluated and set aside in favor of fixing the current setup first.
