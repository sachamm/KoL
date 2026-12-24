# Round 12 dispositions

Scores: efficiency 9.9, KoL expert 9.95, KoLmafia/ASH expert 9.85, Museum 9.85, completionism 10.0. **Mean 9.91. The plan is approved (target 9.9).**

The findings below were applied after the round and not scored again. None changes the schedule or the mushroom rule.

| Finding | Disposition | Change |
|---|---|---|
| Efficiency 1, Mafia 1, Museum note: the portfolio can buy into a "sell" item we hold | Accepted | F7: skipped while loose copies are held; tests |
| Mafia 2, Museum 2: items without a starting answer | Accepted | F7: they start as "sell"; untradeable items are kept; key row |
| Museum 1: unsold gravel may no longer reach top ten | Accepted | F7 question 1 |
| KoL 1: loam trial on the mushroom level | Accepted | F3, section 6 |
| Mafia notes: reading the page, storing the test night's result | Accepted | 5.1, F1 |

## Pre-review of the plan (2026-12-24)

An independent pre-review (agy) of `6825cd2` found six P2s. All were checked against the plan.

| Finding | Disposition |
|---|---|
| The README lists reviewer papers that are not in the diff | No change. The papers are in three separate pull requests, because one would exceed the review size limit. They merge first |
| "Untradeable is always a keep" would deposit the immense mushrooms kept for breakdowns | Fixed: section 7, F7, test |
| Step 1 would harvest one patch of grass before the rose every morning | Fixed: 5.1 steps 1 and 5, F1 test |
| With breakdowns off, a crop on an open size was grown past it | Fixed: 5.2, F1 test |
| Bowlet missing from the pause table | Fixed |
| A colossal listed in our shop did not count as held | Fixed: 5.2, 5.2.1, F1 test |
| P3: the eight shop items, the six other rocks, mushroom filet | Fixed: pause table; the filet's keep is left alone |

A second pre-review (agy) of `1a55afa` found two P2s and four P3s. All are fixed, and the fixes were not reviewed again.

| Finding | Change |
|---|---|
| An approved shop item could be bought in the mall before the cheaper cornucopia purchases | Section 7: it keeps its full pause until they are done |
| *Slabs covered* added displayed, folded and loose slabs into one count | 5.2: the tattoo's and the top ten's needs are counted apart; F1 test |
| P3: step 1 and `smmGardenEnsureGrass()` name only rock and grass | 5.1: any crop, and the daily crop chosen by section 6 |
| P3: no count of yesterday's fertilizer after rollover | 5.1 step 5: `garden.close` saves it |
| P3: wording of the shop places | Section 7 |
| P3: hatchlings in the inventory before their lookup | F0 step 3 |
