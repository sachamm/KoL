# Round 2, reviewer 3: KoLmafia and ASH

**Score: 9.7/10.** I would run section 1 today and file issues 2 and 4 as written. Issues 1 and 3 each need one correction.

## Round 1 fixes

All seven are present. Six are correct; the data-source fix is only partly supported (finding 2).

## Checked and correct

- **Commands.** `eudora newyou` matches, and KoLmafia re-reads the setting from the server after a switch.
- **Kits.** The three `dc` commands parse as written, include Hagnk's in aftercore, and keep one copy back.
- **Timing.** The 21:00 local start is 04:00 UTC, half an hour after rollover, so a switch in the run counts for the next night.
- **Phase.** Phase 1 comes before the free route, the grinds and the completion phase.
- **Deposits.** All seven affirmations have stored rankings, and `museum.deposit` runs before garbo.
- **Spending.** With a ranking stored, `smmSpend` targets first place for the kits and buys part of the gap only on sale.
- **autoscend and libram** behave as section 7 now says.

## Must fix

1. **Casts are treated as turns (-0.2).**
   - Section 4 prices 5 to 40 casts a quest as that many turns. Only fights against the *named* monster count. The source notes say the cast count depends on how many monsters share the zone, so other monsters will use up turns too.
   - The totals are therefore understated, and an implementer could admit a 15-cast quest under the 17-turn limit that takes far longer.
   - *Fix:* call the figures minimums. In policy rule 2 and issue 3, test expected turns: casts left divided by the chance of meeting the monster, which `smmCZoneScore` in `smmCompletion.ash` can compute. Apply that phase's zone exclusions too, such as zones with noncombats.

2. **The message may not name the item (-0.1).**
   - Section 8 says it does. The cached New-You template shows affirmation phrases, the quest and the VIP total, but no item line. The 30-day value check depends on this record.
   - *Fix:* take the item from the message's attachment if one is shown, otherwise from the change in inventory. Save the first raw message before writing the parser.

## Optional

- **Quest source.** KoLmafia fills the `_newYouQuest*` preferences from the quest log, so issue 1 needs the message only for the VIP total and location.
- **Combat hook.** Name `smmConsult.ash` in issue 3; Heartstone steals already work there.
- **Leaving `report`.** Say when issue 1 moves to `act`, for example after one correct report night.
- **Override setting.** Name one. Without it, `act` undoes an override typed between rollover and that night's run.
- **Where to look.** The wiki's Options page calls the section "Eudora", not "Correspondence".

## Not checked

Six wiki pages returned 403 errors; I relied on the quoted source notes. Nothing was run in the game.
