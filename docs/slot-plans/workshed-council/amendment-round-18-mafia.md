# Amendment round 18: KoLmafia and ASH

**Score: 9.8 / 10.** I would approve after one small fix. Every KoLmafia and script claim I rechecked holds, and round 17's dispositions are in. But the fix for round 17 finding 6 dropped the step that made the Sword's stopgap work, so the stopgap as written now fails.

## What I checked

In KoLmafia main I read `HellsBellsCommand`, `HellsBellChoirManager`, choice 1643 in `ChoiceControl` (bells written from the form sent, read from the page on visit, in the walk-away list), `items.txt` and `defaults.txt`. In this repository I read `smmIRGenerateSwordSeed`, `smmIRSwordSeedEligible`, `smmIRLocketRanked`, `smmIRGenerateLocket`, `smmIRFamiliarBonus`, `smmIRLoot`, `smmIRRewardValue`, `smmIRSurplusValue`, `smmIRResaleStock`, the task table in `smmDailyTasks.ash`, `smmDConfiguredMode`, `smmDRun` and its hook, `smmDLeaveKnownChoice`, `smmWorksheds.ash`, `smmSpendRestoreOwnedHP`, `feelEnvyGain`, `smmCMissing`, `smmCFaxCandidates`, `smmCFaxTarget`, `kSmmCPackages`, `saveAmount` and `data/smm-target-sources.txt`. I also read garbo's `worksheds.ts` and the installed `garbo.js`.

| Claim | Plan | Mine |
|---|---|---|
| Item numbers: box 12396, Choir 12397, products 12398 to 12413, case 12453, pet rock 11703 | yes | yes (`items.txt`) |
| `hellsBellChoirBells` defaults to `0000000` | "defaults" | yes |
| `hellsbells familiar vibrating` parses; one word keeps the other half | yes | yes |
| The route keeps three of any equipment and none of a hatchling | yes | yes (`saveAmount`: equipment 3, hatchling 0) |
| A locket fight never takes the Sword when the foe has conditional drops | implied | yes (`smmIRFamiliarBonus` returns 0 unless both monsters have only plain drops) |
| Route locket fights wait for the overdrunk pass | implied (follow-up 8) | yes, unless `smm.IR.locketWhenSober` |
| Under the default `plan` profile only `sword.seed` seeds in `smmdaily` | round 17 | yes: profile and the three task settings are unset on this machine |
| garbo knows the Choir only as a workshed | yes | yes (`GarboWorkshed` with no task); it never reads the bells |
| Feel Envy at `smm.envy.minGain` 1 needs a mall price | not stated | prices are cached for all ten pieces (12-24), so the gain is above 0 |
| Seed exclusion setting name, `locketMonstersKnown` after r29557 | yes | yes (KoLmafia #4079, 2026-12-24) |

## Findings

1. **Minor. Section 3.4 *The Sword of S Words* and section 7: the stopgap, re-seeding by hand, is undone before garbo's next kills.** Round 16 said to set `smm.daily.task.sword.seed` to `off` before re-seeding by hand. Round 17 finding 6 asked to also avoid the other seed paths. The edit replaced both with "no setting stops every seed ... so Sacha re-seeds by hand after any run that moves the Sword back". In the case this covers, the seed's own value still ranks the demon above every other monster. The `sword.seed` task runs in phase 5, before garbo, on every `smmdaily` run. So it seeds the demon again each morning, and every day's 100 Sword kills still go to it. That costs about 35,000 a day (the demon at about 200 a kill against urchin urchin's 550), plus a reminiscence and a turn for each hand re-seed. "Moves the Sword back" also means the opposite of "when it moves back" in the cost sentence above it, where it means off the demon. Under the default `plan` profile, which this machine uses, `sword.seed` is `smmdaily`'s only seeding path, so turning it off does work there. *Fix:* in 3.4, replace "Until that exists, no setting stops every seed (...), so Sacha re-seeds by hand after any run that moves the Sword back, or has follow-up 8 done first." with "Until that exists, Sacha sets `smm.daily.task.sword.seed` to `off` (under the `plan` profile this is the only seeding path in `smmdaily`) and re-seeds by hand on another monster. `iotmroute run`, the `route` task in `legacy` mode and the unrestricted script's main pass still seed, so after any of them Sacha checks `swordOfSWordsMonster` and re-seeds if the demon is back. `sword.seed` goes back on once follow-up 8 is merged." In section 7's row, replace "until it exists, every seed path can move it back, so Sacha re-seeds by hand after any run that does" with "until it exists, `sword.seed` is set to `off` and Sacha re-seeds by hand, rechecking after any other seed path (section 3.4)".

## Not verified

- That r29557, rather than main, has the Choir code I read. The amendment's sources checked the jar.
- Whether the locket accepts the demons, whether a one-monster zone gives only demons, whether the bells survive removal, and whether the evening steps work after the nightcap. These need the live tests the plan names.
- garbo's item drop at Barf and its Sword kills per day when the demon is the target. I took both from the plan's logs.
