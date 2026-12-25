# Amendment round 16: efficiency and valuation

**Score: 9.7 / 10.** I approve after minor fixes. Every Meat figure I recomputed holds. Round 15's Sword of S Words change is applied in every section asked, but the Sword's own costs and the seed's own valuation are described a little wrong.

## What I checked

I fetched pricegun again (item IDs only). The latest sales match the plan. One new case sale: 33 million on 12-25. I read `smmIRGenerateSwordSeed`, `smmIRLoot`, `smmIRRewardValue`, `smmIRSurplusValue`, `smmDailyLiquidCapacity` and `smmDailyLiquidValue`. I took the demons' autosell prices from the r29557 `items.txt`: 66 for each base piece, 6 for each accessory.

| Figure | Plan | Mine |
|---|---|---|
| Block goods (after 10%) | 111,000 (100,000) | 110,900 (99,800) |
| Block costs / net | 62,000 / +40,000 to +50,000 | 61,600 / +38,200 to +49,300 |
| Wishes and fax / against the block | 290,000 / 225,000 | 289,900 / 228,000 |
| Extra fight / cost / +330% stop | 15,200 / 4,900 / clears | 15,228 / 4,865 to 4,934 / 6,548 against 6,533 |
| 20 extra fights | up to +175,000 | +176,100 |
| Keeper day | 15,000 to 30,000 | 16,200 to 30,300 |
| Later morning; halved; two casts | +75,000 to +144,000; +7,000; +21,000 | +75,600 to +144,100; +7,050; +21,200 |
| Sunglasses 38.6M keeper / visit | 4,710–5,180 / 7,100–7,200 | 4,709–5,178 / 7,116–7,217 |
| Sunglasses 15M keeper / visit | 1,830–2,010 / 2,770–2,800 | 1,830–2,012 / 2,765–2,805 |
| Two of each product | 222,000 / 340,000 | 221,800 / 336,400 |
| Box as milestones / on the day | 29 to 33 / about 15 | 29.4 to 32.7 / 14.7 |
| 6.3 repeats | 42,000 / 28,000 / 9,000 / 23,000 | 42,366 / 28,400 / 9,105 / 23,241 |

## Findings

1. **Minor. 3.4 *The Sword of S Words*, section 7 and follow-up 8: the seed already counts surplus, so "the surplus would keep coming" is wrong.** The seed values each drop through `smmIRRewardValue`. Past any Display Case gap, that values a copy at its sale price only while the stock held is under a week of our 15% share. That is `volume14 / 14 × 7 × 0.15`, which is 6 to 10 copies a piece at the 14-day volumes of 78 to 133. Above that, a copy is worth its autosell. One Sword day leaves about 60 to 75 spare base pieces and 14 to 30 spare accessories each. The demon's loot then reads about 200 a fight (0.9 × 66 × 3 + 0.45 × 6 × 7), under urchin urchin's 550. So by my reading of the code, the next `sword.seed` moves the Sword off by itself, with one paid locket fight. It comes back only when the accessories have sold down, after roughly three to five weeks. That cycle feeds our market share for one locket fight a month, so an exclusion would give it up. The surplus also makes the locket's overdressed repeat worth about autosell for weeks. That affects 3.4 *Later visits* ("already fills the base pieces' market share") and 6.3's "about 9,000 … 23,000".
   *Fix:* in 3.4 and section 7, replace "Once the gaps are full, the surplus would keep coming … excluded from the seed" with: "The seed values loot at autosell once the stock held passes a week of our share, about 6 to 10 copies a piece. So after the first Sword day, the next `sword.seed` should move the Sword off by itself, and it returns only when the surplus has sold down. Check this the day after. `smm.IR.swordSeedExclude` (follow-up 8) is needed only if that check fails, or if Sacha wants no repeat seeding." In 3.4 *Later visits* and 6.3, add: "while the Sword's surplus lasts, the overdressed repeat's equipment is worth about autosell."

2. **Minor. Sections 1, 3, 3.5, 6.4 and 3.4: the Sword's cost and the gap figure.** "+70,000 to +175,000" is what 20 *paid* extra fights net, after about 98,000 of turns. The Sword pays no turns. It does give up a day of its current loot (100 kills × about 550, about 55,000) and a second locket fight to move off. So "for nothing" and "for one reminiscence and one turn" leave out about 60,000. Also, 6.4's "What opening gives" counts the gap fill as a reason to open. But under (b) or (d), 6.3's first wish puts the overdressed demon in the locket too, and the same seed follows. Neither point changes a decision.
   *Fix:* in sections 1 and 3.4, say "for two locket fights and about 55,000 of the Sword's current loot". In 6.4, move the gaps out of "What opening gives" and write: "the equipment gaps fill by the Sword either way, once the overdressed demon is in the locket".

3. **Nit. 3.4 *Where*: round 15's finding 3 was copied, not moved.** "(it also covers phylum banishes such as Patriotic Screech)" now appears twice in the bullet. The second copy follows the combat-settings parenthesis, where it makes no sense.
   *Fix:* delete the second copy.

## Not verified

- urchin urchin's 550 a fight. I carried it from round 15.
- Whether the route looks ranks up for the Sword's copies and places them toward the gaps. This depends on `smmMuseumCacheOnly`, and 3.4 *Finish* stores ranks only in the extra-fights branch. The KoLmafia lead should check it.
- That the game applies the Sword's loot to a demon target at garbo's item drop, and the train income and 4,600 turn value carried from the original plan.
