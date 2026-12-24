# Round 4, reviewer 3: KoLmafia and ASH

**Score: 9.8/10.** I would run section 1 today and file follow-ups 2, 4 and 5 as written. Follow-ups 1 and 3 need one shared correction, and section 4 has one wrong number.

## Round 3 fixes

Both of mine are present and correct in follow-up 1:

- **Override timing.** The setting now chooses in advance and clears after the confirmed delivery. A switch typed after the night's run is said to need no setting.
- **Monthly check.** Follow-up 1 owns it, report-only.

The two optional points (recent events log, item counts saved at the end of each run) were also taken.

## Must fix

1. **An override switches away before the day's quest is done (-0.1).**
   - Section 6 says to finish today's New-You quest before switching away.
   - Follow-up 1 switches in phase 1. Follow-up 3 casts during the grinds and the completion phase, which are phases 3 and 4. On an override day the switch therefore comes first, every time.
   - *Fix:* in follow-up 1, when `smm.daily.eudoraOverride` is set and a New-You quest is still open, make the switch in a late task, after the completion phase. The default switch stays in phase 1.

2. **The "40 turns" figure does not follow from the rule (-0.1).**
   - Section 4 says sharing over the points left "would let the limit climb to 40 turns for the last quest".
   - The same sum that gives 17 and 13 gives about 112 for one point left: (500,000 + 7,000) ÷ 4,500. `smm.daily.completionTurns` (default 100) would then be the only limit.
   - The fixed limits themselves are right; only the reason is misstated.
   - *Fix:* replace "40 turns" with "over 100 turns".

## Optional

- **Refresh the quest log first.** KoLmafia fills the `_newYouQuest*` preferences only when it reads the quest log, and they reset each day. Follow-up 3 should load the quest log before reading them, and treat an empty skill or monster as "no quest".

## Checked and correct

- **Commands.** The six `eudora` keywords and the six correspondent names match r29557. The `dc` lines parse, `--dry-run` is the only accepted option, storage is included when pulls are free, and the keep rule holds one copy back.
- **ASH.** `eudora` and `eudora_item` exist in the runtime library.
- **Preferences.** `questEUNewYou` and the five `_newYouQuest*` preferences exist. The quest log and combat text set them.
- **Phases.** Phase 1 is breakfast; `completion.read` and `completion.locket` are in phase 4, and garbo in phase 5.
- **Limits.** Unlock value is clamped to 50,000–500,000. The 17, 13 and 3-turn limits recompute.
- **Follow-up 3.** `smmCZoneScore` takes a map of wanted monsters, so one monster works.
- **Follow-up 4.** The Pen Pal entry in `smmIotmItems.ash` is empty.
- **Existing code.** Two scripts already cast Incredible Self-Esteem when it is known. The diet code handles the Affirmation Cookie. Nothing here or in KoLUtils reads or sets the correspondent.
- **Follow-up 2.** `smmSpend` has no per-item exclusion setting.

## Not checked

Six wiki pages (403 errors; I used the source notes). The 500,000 unlock value depends on a stored place price I did not re-read. Nothing was run in the game.
