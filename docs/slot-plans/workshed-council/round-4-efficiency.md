# Round 4: efficiency and valuation

**Score: 9.7 / 10.** The ranking, schedule, horizon and thresholds hold. One minor finding and three nits; none changes a decision.

## What I checked

I recounted fights, tourists, train steps and Meat Mine payments from the logs of 2026-11-30 to 12-23, redid the arithmetic from the price table in `sources.md`, and simulated the evening schedule.

| Figure | Plan | Recomputed |
|---|---|---|
| Train cash per fight | 245 | 240–244 (268 doubled passes, all paid double) |
| Fights and tourist fights a day, 12-03 to 12-15 | 710, 450 | 736, 443 |
| Train a day | 174,000 cash, 14,000–72,000 items | the same at 710 fights; about 178,000 cash at 736 |
| Asdon gain and fuel, per effect turn | 103 cash, 11–32 items; 25–49 | 103, 11–32; 25–49 (booze 15) |
| Asdon net a day | 35,000–60,000 | 35,300–60,400 |
| Break-even share of tourist fights | 20%–40% | 15%–36% |
| Cabinet offers, two copies | 18,000 / 27,000–48,000 / 270,000 / 50,000 / 30,000 | 17,600 / 27,000–48,400 / 269,000 / 48,800 / 30,200 |
| Cover with a 2,200-turn trigger | 98% | 98.2% |
| Horizon | +45,000 a day | +44,400 |
| Crimbo test | 105,000–160,000 | 106,000–159,500 |
| Sunglasses, all eight rates | as printed | all reproduce within 1% |

- The fuel load, anchor bomb gap, Choir visit total and wish cost also reproduce.
- **Risk floor:** 10,000 a visit matches one lost day in about 20 visits.
- **Stop rules:** a fortnight holds about five visits. One lost day costs more than that fortnight's other visits earn, so stopping those is right. Two lost days cost about 440,000 against about 620,000 from the Asdon, so stopping everything is cautious, not forced.
- **Double counting and opportunity costs:** no error found. Keepers are not added together, avoided cost is labelled, and staging turns and late returns are charged.
- **Round 3 efficiency findings:** all five are done correctly.

## Findings

1. **Minor: the test that picks the second visitor cannot value goods that are kept.** Sections 4.1 and 9 compare the cabinet and the TakerSpace by "completed sales". Section 6.2 keeps every anchor bomb, which is nearly all of a TakerSpace visit's 22,000–24,000. Read literally, the TakerSpace scores about zero and the cabinet always wins, although section 3 says a bomb that fills a gap is worth its price.
   *Fix:* value both by recent completed market sales, whether the copy is sold or kept, and count kept copies in the visit ledger at that price.

2. **Nit: the payment check has no planned baseline.** It needs about 2,000 tourist fights without the effect, or four to five Barf days. The scheduler would load on the first qualifying evening and then keep about 98% cover, so those fights would never be collected.
   *Fix:* start logging the Meat bonus on the first ordinary day, while the scheduler is still being built. Do not delay a load for it, since each uncovered day costs about 45,000.

3. **Nit: two horizon notes are slightly generous.** An evening that qualifies on 12 of 23 days, with each visit blocking the next day, gives about 3.4 visits in ten days, not four. The total stays near +44,000 because the risk charge falls too. Also, cash is 71%–83% of the Asdon's *net*; 85% is close to its share of the gross gain.
   *Fix:* say "three to four visits" and "about 75–80% cash".

4. **Nit: the anchor bomb sits within 6% of the keep line.** At 61 short, a price above 11,475, or four more copies in the leader's case, turns "keep" into "sell" part-way through a long fill.
   *Fix:* once an item passes the line, keep it until its gap costs 20% more than the line.

## Not verified

- Wiki rules, taken from the quotations in `sources.md`.
- Mechanics labelled untested. Each has a cheap check.
- Turns a day. My quick count did not reproduce a total, so I relied on round 3's recount (553 against the plan's 544).
- Train income on a full Barf day, since none has been logged.
- The sunglasses drop rate, prices after the saved table, and holdings after 12-05.
