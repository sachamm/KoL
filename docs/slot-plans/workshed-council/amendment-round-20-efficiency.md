# Amendment round 20: efficiency and valuation

**Score: 9.8 / 10.** I would approve after one minor fix. Every Meat figure I recomputed holds, the round 19 dispositions are in the text, and the schedule and visitor ranking still serve the goals. The one problem is that the Sword's headline gap value counts the scripts' buffer of ten copies past first place at full price. Section 6.2's own milestone rule does not count those copies.

## What I checked

I fetched pricegun again, sending item IDs only: the box, the 16 products, the case, the pocket wish and the golden pet rock. The Choir prices match the plan's 12-25 snapshot. A new case sale at 33 million on 12-25 brings the case average to 36.9 million. No decision changes. The food and drink sales from 12-22 to 12-24 total 11. Each equipment piece sold 3 to 11 a day, 5.7 to 7.3 on average, so *Markets* and the 15% share still hold. I checked round 19's six dispositions against the text, and all six are applied. I read `smmMuseumBounds`: the target is the leader's count plus 11 (`goal.first`), sole first place is the leader plus 1 (`first_minimum`), and `smmIRRewardValue` values copies up to `goal.first`. Feel Envy was cast 0 to 2 times a day on 12-15 to 12-24, so the block's casts have almost no opportunity cost.

| Figure | Plan | Mine |
|---|---|---|
| Block goods (after 10%) | 111,000 (100,000) | 110,900 (99,810) |
| Block costs / net | about 62,000 / +40,000 to +50,000 | 61,300 to 61,600 / +38,200 to +49,600 |
| Uncautious net | +49,000 to +59,000 | +48,200 to +59,300 |
| Wishes and fax / advantage | 290,000 / 225,000 | 289,900 / 228,300 |
| Keeper day | 15,000 to 30,000 | 16,200 to 30,300 |
| Extra fight / +330% stop | 15,200 for 4,900 / clears | 15,228 for 4,845 / 6,548 against 6,533 |
| 20 extra fights | +110,000 / +175,000 | +108,700 / +177,200 |
| Feel Envy on an extra fight | +10,600 to +14,000 | +10,600 to +14,100 |
| Later morning, 20 fights | +75,000 to +144,000 | +76,700 to +145,200 |
| Sunglasses at 38.6M, keeper / visit | 4,710–5,180 / 7,100–7,200 | 4,712–5,182 / 7,124–7,215 |
| Sunglasses at 15M, keeper / visit | 1,830–2,010 / 2,770–2,800 | 1,831–2,014 / 2,768–2,804 |
| Two of each product, latest / average | 222,000 / 340,000 | 221,800 / 336,000 |
| Box milestones / on the day / delay | 29–33 / 15 / 8,000–17,000 a day | 29.4–32.7 / 14.7 / 8,100–16,700 |
| Pet rock and set / pet rock | 40,000 / 31,000 | 36,500–41,600 / 30,650 |

Rule 0 is still right to yield to the Asdon only below 2,200 turns. A day's delay of the block costs about 8,000 to 17,000, and a Barf day without Observantly about 55,000.

## Findings

1. **Minor. Sections 1 (item 7), 3 (Choir row), 3.4 (*The Sword of S Words*) and 3.5: about half of the Sword's gap value is buffer.** The 622,000 of gaps behind "+350,000 to +500,000" fill each piece to the leader's count plus 11, the scripts' target (`goal.first` in `smmMuseumPolicy.ash`). Sole first place is the leader plus one. So each piece's gap includes ten copies past sole #1: 10 × 30,934 = about 310,000 at the latest sales. Section 6.2 rule 3 says "copies between two milestones earn nothing", and sole #1 is the last milestone. Rule 2 of 4.1 counts only copies that "fill a passing gap (section 6.2)". By the plan's own rule, the gap to sole first place is about 313,000. That is about 211,000 after the discount and the easing allowance, or about **+145,000 to +215,000 net** of the Sword's 65,000. The buffer still has some value, because it protects #1 while the leaders are still adding copies. It also saves purchases once a pause is lifted, since the step buys to the same target. The Sword is still the cheapest route, and 6.4 rightly keeps it out of the box decision, so no decision changes. But Sacha reads the larger figure in section 1. The 20 extra fights' +70,000 to +175,000 is a little high for the same reason: for pieces whose leader holds fewer than about 9 to 18 copies, some of those fights' copies fall into the buffer.
   *Fix:* in 3.4, after "about 420,000 to 560,000 after the discount and the easing allowance", add: "of which about half is the ten copies a piece past sole first place that the scripts' buffer (`smm.IR.museumBuffer`) adds; to sole first place alone, about +145,000 to +215,000 net". In sections 1, 3 and 3.5, write "about +150,000 (to sole first place) to +500,000 (with the scripts' buffer) net (estimate)".

## Not verified

- The per-piece leader counts. I derived the split from the round 17 and 18 Museum papers' 622,000 and from the 15 to 31 targets, not from fresh Museum pages.
- The basis of 6.4's 0.3 to 0.6 million for option (c). If finding 1 is accepted, its Sword share shrinks too. No recommendation rests on it.
- The item drop garbo wears for Sword kills, and whether the mermaid's purse has an open case gap, which would raise the urchin loot above 550 a kill.
- The value of a turn on labyrinth days, if the block falls before ordinary days resume. The plan's 4,600 is cautious there.
