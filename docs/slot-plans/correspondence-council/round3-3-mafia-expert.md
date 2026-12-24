# Round 3, reviewer 3: KoLmafia and ASH

**Score: 9.8/10.** I would run section 1 today and file all five issues, after two small corrections to follow-up 1.

## Round 2 fixes

Both must-fix items are present and correct:

- **Expected turns.** The example and the 17, 13 and 3-turn limits recompute. The stored place price does put the unlock value at its 500,000 maximum.
- **Item source.** The attachment comes first, then the inventory change, and the first raw message is saved before the parser is written.

## Must fix

1. **The override does not match the timing in section 6 (-0.1).**
   - Follow-up 1 says that without `smm.daily.eudoraOverride`, `act` would undo a switch typed by hand. For section 5's override that is harmless. A finished task does not run again that day, so a switch typed after the night's run lasts until rollover. The delivery arrives, then the next run switches back, as intended.
   - Using the typed switch and the setting together could give two days of Candles.
   - *Fix:* say that a switch typed after the night's run needs no setting. The setting is for choosing in advance: it applies at the next run, affects the delivery after that, and clears once that delivery is confirmed.

2. **Nothing runs the monthly price check (-0.1).**
   - Section 5 makes it the only price trigger, but no follow-up issue includes it. The 30-day check in section 8 has the same gap: follow-up 1 records the items but does not compare them.
   - *Fix:* add one report-only line to follow-up 1. Once a month, print the current New-You and Candles averages and the mean value of deliveries so far.

## Optional

- **Where the message is.** The cached message page says deliveries are announced in the recent events log. Name it in follow-up 1.
- **Inventory change.** The item arrives at login, before any task runs, so the comparison needs counts saved at the end of the previous run.

## Checked and correct

- **Commands.** The `eudora` keywords match, and a switch is confirmed from the game's own setting. The `dc` commands parse as written, include Hagnk's and keep one copy back.
- **Preferences.** The quest preferences come from the quest log and combat text, and the counters reset daily.
- **Phases.** Phase 1 precedes the route's deposits, the grinds, the completion phase and garbo.
- **Follow-up 2.** `dc refresh` covers only the case and stored rankings. The kits have none; all seven affirmations do. `smmSpend` has no setting that excludes an item.
- **Follow-up 3.** `smmCZoneScore` accepts a single monster, so it gives the meeting chance directly.
- **Follow-up 4.** The Pen Pal entry in `smmIotmItems.ash` is empty. #567 sizes only permable skills, so Self-Esteem does need adding.
- **Existing code.** Nothing here or in KoLUtils touches the correspondent, and the installed autoscend only reads it.

## Not checked

Six wiki pages (403 errors; I used the source notes). Nothing was run in the game.
