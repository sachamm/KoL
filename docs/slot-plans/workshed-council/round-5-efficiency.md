# Round 5: efficiency and valuation

**Score: 9.7 / 10.** Every figure I recomputed holds, and so do the thresholds. One minor finding on the order of work and two nits. None changes the default schedule.

## What I checked

I redid the arithmetic from the prices in `sources.md`, recounted fights on eight full Barf days, recomputed the Museum gaps from the stored rank file, and simulated the evening schedule again.

| Figure | Plan | Recomputed |
|---|---|---|
| Train cash per fight, per day | 245, 174,000 | 245, 174,000 (at 710 fights) |
| Fights, tourist fights a day | 710, 450 | 690–812, 390–487 on the eight days |
| Asdon net a day | 35,000–60,000 | 35,300–60,400 |
| Break-even share of tourist fights | 20%–40% | 15%–36%; the plan is slightly cautious |
| Visits in ten days | three to four | 3.4: 1.8 Asdon, 1.6 others |
| Cover with a 2,200-turn trigger | 98% | 98.1% |
| Crimbo test | 105,000–160,000 | 106,000–159,500 |
| Sunglasses, all eight rates | as printed | all within 1% |
| Stored Breathitin, less 10% | 5.5 million | 5.49 million |
| Anchor bomb and tofu pop gaps | 661,000 and 300,000 | the same |

- **Risk floor:** a lost day costs 188,000–246,000, so 10,000 a visit covers one failure in 19 to 25 visits. The stop rule fits that.
- **Double counting and opportunity costs:** no error found. The change, staging turns, missed train fights and the sale queue are all charged.
- **Payment check:** the 1.4% threshold is about four standard errors at 2,000 fights each way, so it can now fail and rarely misfires. This assumes drops vary by ±20%.
- **Round 4 efficiency findings:** all four are done correctly (sections 3.4, 4.1, 6.2 and 9). The sale pace matches the shared setting `smm.econ.marketShare` (0.15).
- The horizon, load cost, Choir visit total and completion purchases also reproduce.

## Findings

1. **Minor: the most valuable visit waits for two follow-up issues, while a small one is offered by hand now.** Section 1 suggests a TakerSpace visit by hand, worth about 22,000. An Asdon load of 3,000 turns is worth 195,000–333,000 net and also needs only an evening install and a morning return. It waits for follow-ups 3 and 4. The plan itself puts each uncovered ordinary day at about 45,000, so two weeks of building costs about 600,000.
   *Fix:* add a bullet to "What Sacha can do now" and to follow-up 3. Once the hand-made TakerSpace visit shows that an evening install works, and the labyrinth is about to close, load the Asdon by hand: install, fuel, drive Observantly for up to 3,000 turns, and put the train set back before the first fight. Repeat until the scheduler exists. State the cost (74,000–147,000) and that the payment baseline then comes from days before the load, or is collected later.

2. **Nit: the "kept today" list omits star pop.** The leader has 318 and the case 7, so with the four stored ones 308 are missing. At 1,690 that is about 520,000, under the 700,000 line. A star pop from a cabinet visit would therefore be kept, not sold.
   *Fix:* add "star pop (520,000)", or say that the list gives examples.

3. **Nit: the storage table mixes two price bases.** Breathitin's 5.5 million is after a 10% discount. Extrovermectin's 430,000 is at the full average; on the same basis it is about 390,000.
   *Fix:* use 390,000, or name the basis.

## Not verified

- Wiki rules, taken from the quotations in `sources.md`, and every mechanic labelled untested. Each of those has a cheap check.
- The 98% cover assumes that good evenings fall at random. If they come in runs (a 75% chance that a good evening follows a good one), cover is about 90% and the Asdon gives about 4,000 a day less.
- Turns a day (544) and the paid-turn count, taken from earlier rounds.
- The sunglasses drop rate, the 116,000 Choir total, prices after the saved table, and holdings after 12-05. Ranks are mostly from late November.
