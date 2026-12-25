# Amendment round 16: KoL game rules

**Score: 9.7 / 10.** I would approve after one small fix. The Choir rules are still right. The new Sword of S Words paragraph is sound, but the way it plans to stop the surplus does not move the Sword. The game keeps the Sword's target across days.

## What I checked

- **KoLmafia `main`, still `02f3e33b92` (2026-12-24).** `monsters.txt` matches the plan's demon table: `Scale: 0`, `Init: -10000`, caps of 250 (10,000 for the knife-faced demon), no Meat, and only the vibrating demon `NOWISH`. The foods and drinks are c30. The mask, harness and chaps drop at 10 and the seven accessories at 5. Read-only state: bells `0000000`, `_workshedItemUsed` false, `_feelEnvyUsed` 0.
- **The Sword (new in round 15).** `FightRequest` sets `swordOfSWordsMonster` only when "%fn, kill a lot of these guys" (skill 7593) is cast in a fight. It clears the target to −1 when "%fn, stop killing those guys" (7594) is cast. `defaults.txt` lists `swordOfSWordsMonster` as a lasting setting that resets only on ascension. Only `_swordOfSWordsKills` (100) and `_swordOfSWordsMonsterChanged` (3, counting skill 7593) are daily. Tquilla's target is urchin urchin (733), seeded on 12-19.
- **The repo's seed code.** `smmIRGenerateSwordSeed` keeps the current target unless a candidate's loot beats it (`value<=old_value`). The overdressed demon passes `smmIRSimpleLoot`.
- **garbo's Sword model.** `swordOfSWords.ts` dresses the Sword's fights for item drop. The cap is set by the rate of the most valuable drop: +1,900% for a 5% drop, the same for urchin urchin's mermaid's purse and the demon's accessories. So moving the Sword adds no extra Meat loss from dressing.
- **Measured Sword kills.** On 12-19 Tquilla made 46 Sword kills and got 37 mermaid's purses (5% base). That points to about +1,500% item drop in those fights. On ordinary days from 12-11 to 12-15 the kills reached 100. On labyrinth days they did not (1 to 46).

| Figure | Plan | Mine |
|---|---|---|
| Sword loot a kill, base pieces / accessories | 0.9 / 0.45 (at +800%) | about 1.0 / 0.8 at garbo's measured dress |
| Gaps filled by the Sword | about a day | under a day on an ordinary day; labyrinth days much slower |
| Seed persists after the gaps fill | implied stopped by the exclusion | persists until re-seeded or stopped |

## Findings

1. **Minor. Section 3.4 (*The Sword of S Words*), section 7 and follow-up 8: the exclusion does not take the Sword off the demon.** Follow-up 8 adds `smm.IR.swordSeedExclude`, read by `smmIRGenerateSwordSeed`, to be set "once its equipment gaps are full". The seed stays on its target until someone changes it: `swordOfSWordsMonster` resets only on ascension. The seed function re-seeds only when a candidate beats the current target's loot. An exclusion that only filters candidates therefore leaves the Sword on the demon. garbo's 100 kills would then keep bringing about 100 base pieces and 80 of each accessory a day into a market of 5 to 7 a day, indefinitely. *Fix:* in follow-up 8, after the exclusion sentence, add: "An excluded current target counts as worth nothing, so the next `sword.seed` re-seeds on the best other candidate (one locket fight). If none qualifies, cast `%fn, stop killing those guys` (skill 7594) in any fight with the Sword out. That clears the target without a locket fight or a daily change. The exclusion alone would not move the Sword, because `swordOfSWordsMonster` lasts until it is changed." In 3.4, replace "the demon is then excluded from the seed" with "the demon is then excluded from the seed and the Sword moved off it".

2. **Nit. Section 3.4 *Where*: the round 15 parenthesis fix is incomplete.** "(it also covers phylum banishes such as Patriotic Screech)" now appears twice. The second copy, after the combat-settings sentence, should have been removed when the first was moved. *Fix:* delete the second copy, just before "; otherwise stop."

I found nothing else to correct. The block, the free vibrating test, the replacement rule, the 66 cap, item drop, the zone choice, the ice-house exclusion, the locket rules, the change rule and HP safety are all as in round 15. The round 15 dispositions are applied, apart from the nit above.

## Not verified

- Whether the game lets the Sword copy a demon's drops. The plan marks this as untested, and the seed fight would show it.
- Whether skill 7594 counts toward `_swordOfSWordsMonsterChanged`. KoLmafia counts only 7593 toward it.
- The already-labelled untested rules: whether the locket takes the demons, whether every encounter in a one-monster zone becomes a demon, whether locket repeats drop the conditional foods, whether the bells survive removal, and whether steps work after the nightcap.
- The KoL wiki, which refuses automated fetches, and OnlyFax's lists.
