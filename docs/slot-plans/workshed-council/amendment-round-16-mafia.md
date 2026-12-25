# Amendment round 16: KoLmafia and ASH

**Score: 9.5 / 10.** I would approve after one fix. The Sword of S Words paragraph that answers round 15 is right about the seed. But the control it relies on, an exclusion from the seed, cannot move the Sword off the demon once it has been seeded there. The stopgap it gives, re-seeding by hand, would be undone the next day.

## What I checked

In KoLmafia main I read `HellsBellsCommand`, `HellsBellChoirManager` and `monsters.txt`. In this repository I read `smmIRGenerateSwordSeed`, `smmIRSimpleLoot`, `smmIRLocketRanked`, `smmIRFamiliarBonus`, `smmDTSwordSeed` and its readiness check, `smmDLRoutePaid` and `smmDLRouteAll`, `smmDPrepareMonster`, `smmSpendRestoreOwnedHP`, `smmWorkshedDefaultFallback`, `kSmmWorkshedAllowed`, `smmCMissing`, `smmCFaxCandidates` and `smmCFaxTarget`. I also read garbo's `resources/swordOfSWords.ts`.

| Claim | Plan | Mine |
|---|---|---|
| Round 15 fixes 1, 2, 4 and 7 | applied | applied |
| Round 15 fix 3 (move the phylum-banish parenthesis) | moved | copied: it appears twice in 3.4 *Where* |
| The overdressed demon passes `smmIRSimpleLoot`; the other six do not | yes | yes (plain 10 and 5 drops; c30 and c0 for the others) |
| garbo seeds the Sword itself | not stated | no: it reads `swordOfSWordsMonster` and spends kills on whatever is seeded |
| `hellsbells familiar vibrating`, single-word demon names, `none` | parse | parse; "unread" counts as `0000000` |
| Barf: 1000 replaces the angry tourist, 1001 the family | yes | yes (value mod 3) |
| `smmDPrepareMonster(<demon>)` with one argument | used | exists (overload with fight MP 0) |
| `smmWorkshedDefaultFallback` keeps a Choir when the target is "keep", "none" or empty | follow-up 9 fixes it | correct |

## Findings

1. **Minor. Section 3.4 *The Sword of S Words*, section 7 and follow-up 8: the exclusion cannot move the Sword off the demon.** `smmIRGenerateSwordSeed` compares each candidate with the current target's loot (`old_value`) and skips any candidate that is not better (`if (value<=old_value) continue`). It also skips the current target itself (`foe!=old`). Leaving the demon off the shortlist therefore changes nothing once the Sword is on it. Its loot (about 15,200) stays above every other candidate (urchin urchin is about 550), and `swordOfSWordsMonster` is persistent. garbo then keeps spending 100 kills a day on the demon, about 90 base pieces and 45 accessories a day, into a market of 5 to 7 a day. The stopgap fails the same way. After Sacha re-seeds by hand, the next day's `sword.seed` task finds the demon better than the new target and seeds it again, which costs a reminiscence and a turn each day. *Fix:* in follow-up 8, after "read by `smmIRGenerateSwordSeed`", add: "a monster on the list is left out of the shortlist, and when the current target is on it, `old_value` counts as 0, so the next seed moves the Sword to the best other monster; `smmIRFamiliarBonus` also gives no Sword value for an excluded target." In 3.4, replace "until it exists, Sacha re-seeds the Sword by hand on another monster, one locket fight" with "until it exists, Sacha sets `smm.daily.task.sword.seed` to `off` and does not run `iotmroute run` or the `route` task in `legacy` mode (both can seed), and then re-seeds the Sword by hand on another monster, one locket fight." Use the same wording in section 7's row. The same setting keeps the Sword off the demon before the block, when the extra fights are wanted.

2. **Nit. Section 3.4 *Where*: round 15's fix 3 was copied, not moved.** "(it also covers phylum banishes such as Patriotic Screech)" now follows both `is_banished($monster[crate])` and the combat-settings list. *Fix:* delete the second copy, after "only after an interrupted route)".

## Not verified

- Whether garbo uses the Sword on every one of its 100 kills when the demon is the target. That depends on garbo's familiar choice at Barf. The maximum item drop garbo sets for the Sword (from the most valuable drop's rate) could also change its outfit.
- Whether the seed task picks the demon on the block day itself. That depends on its MP check and the day's prices.
- Locket acceptance, replacement in a one-monster zone, bells after removal, and steps after the nightcap. These need a live test, as the plan says.
