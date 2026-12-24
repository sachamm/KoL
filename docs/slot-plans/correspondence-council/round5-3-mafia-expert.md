# Round 5, reviewer 3: KoLmafia and ASH

**Score: 9.9/10.** I would run section 1 today and file all five follow-up issues as written. One warning needs one more clause.

## Round 4 fixes

Both of mine are present and correct:

- **Override timing.** Follow-up 1 now switches away from New-You in a late task, after the completion phase, when a quest is open. The default switch stays in phase 1.
- **The "40 turns" figure.** Sharing over one point left gives about 112 turns, which is over the 100-turn cap. The daily budget (180,000 Meat at 4,500 a turn) then holds it to 40. The new sentence is right.

The optional point (load the quest log first, treat an empty skill or monster as no quest) was taken in follow-up 3.

The Museum reviewer's finding also checks out in the code. `addall` ends with `break`, and the code after the `switch` looks up the ranking for every command except `top10`, `auto`, `list` and `info`, which look it up themselves. The lookup stores any item not yet in the ranking store. The dry run does the same.

## Must fix

1. **Two `dc` commands store the kit ranking without naming the kits (-0.1).**
   - Section 1 and the last row of section 8 guard only against commands that name the kits.
   - `scripts/smmIotmItems.ash` lists the meal kit as the product of the Black and White Apron Enrollment Form. `dc iotm <form>` and `dc iotmtop10 <form>` look up every product of the named item, so both store the kit ranking. `iotmtop10` would also deposit kits.
   - Nothing nightly does this: the kit ranking is still absent from today's store.
   - *Fix:* in both places, say "names the kits or the Apron enrollment form".

## Optional

- **Follow-up 2, third step.** Storing a ranking for each newly found item switches on buying for it, the hazard the plan guards against for the kits. Finding them needs no lookup: compare owned items with the store and print the list first. Sacha then chooses which to look up or exclude.
- **Follow-up 1, late switch.** If a run stops before the late task, the override is not applied. Have the next run say so.

## Checked and correct

- **Which `dc` commands store a ranking.** Every command that takes the kits as its item reaches a lookup, or is covered by the warning anyway. A plain `dc refresh` rotates only items in the case or already stored, so it is safe while no kit is in the case.
- **`eudora` command.** The usage string is `penpal|game|xi|newyou|candle|apron`, and the six names match r29557. `--dry-run` is the only `dc` option.
- **ASH.** `eudora` and `eudora_item` are in the runtime library.
- **Preferences.** `questEUNewYou` and the five `_newYouQuest*` preferences exist, and the quest log code sets them.
- **Phases.** `completion.read` and `completion.locket` are in phase 4; garbo is in phase 5; `close.spend` is in phase 7.
- **Limits.** `smm.daily.completionTurns` defaults to 100 and the daily budget to 180,000. The 17, 14 and 3-turn limits recompute.
- **`smmSpend`.** It considers only tradeable, displayable items with a stored ranking, fills top-ten gaps before first-place gaps, and has no per-item exclusion. Follow-up 2's order (exclude, deposit, then widen `dc refresh`) is buildable.
- **Follow-up 3.** `smmCZoneScore` takes appearance rates and a monster map, so one monster gives the meeting chance.
- **Follow-up 4.** The Pen Pal entry in `smmIotmItems.ash` is empty; the ascension checklist exists.
- **Existing code.** `smmUnrestricted.ash` casts Incredible Self-Esteem when known. `c2t_apron` is installed and nothing calls it.

## Not checked

Six wiki pages (403 errors; I used the source notes). Whether `dc target` and `dc top1` store a ranking: the warning covers them either way. Nothing was run in the game.
