# Symptoms

All on the unofficial (gartnera/headunit) Android Auto, phone connected (Galaxy S24 Ultra), firmware 59.00.502 NA.

1. **Crash while navigating.** Android Auto dies during active navigation and the screen goes black. Suspected: conflict with the car's own GPS/nav path, plus CMU memory pressure (black screens on this headunit are a known memory symptom).
2. **Cannot re-enter AA after a crash.** Once it dies, AA will not start again until the whole infotainment system is restarted. Suspected: the crashed headunit service is never killed, so relaunch fails. The launcher wrapper's cleanup list is the fix surface.
3. **Incoming calls auto-decline.** With the phone connected, calls are declined automatically and never presented. The headunit's Bluetooth call handling has the longest bug history in this codebase; later builds patched it repeatedly.
4. **Audio lag when switching songs.** A noticeable delay before audio follows a track change inside AA. To be characterized during the inventory (audio focus renegotiation and buffering are the usual suspects on this headunit) and measured before/after in the car test.

## Acceptance (driveway test)

- 20-minute navigation run without a crash
- Kill AA mid-session; re-enter without restarting the infotainment
- Incoming call rings, is presented, and can be answered
- Track skip: audio follows without the old lag
