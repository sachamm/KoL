# Round 8: efficiency and valuation

**Score: 9.5 / 10.** The daily values, ranking, horizon and thresholds hold, and the default schedule stands. The new findings are in section 6.2, where round 7 added the ores and Polka Pop without running them through the plan's own rule. One leaves about 1.3 million Meat without an instruction.

## What I checked

I redid the arithmetic, recounted train steps in the 12-17 to 12-23 logs, simulated the evening schedule, and re-read the 12-05 holdings, saved Museum pages and pricegun.

| Figure | Plan | Recomputed |
|---|---|---|
| Train cash per fight | 245 | 242 |
| Asdon net per day | 35,000–60,000 | 35,300–60,400 |
| 3,000-turn load, net | 195,000–330,000 | 195,000–333,000 |
| Visits in ten days; cover | three to four; 98% | 3.5; 98.5% |
| Horizon | +45,000 a day, +1.4M in 30 days | +45,000, +1.35M |
| Crimbo test | 105,000–160,000 | 106,000–160,000 |
| Stored Breathitin | 5.5M, two to five weeks | 5.49M, 15 to 37 days |
| Choir visits; sunglasses rates | as printed | 2.4M; within 1% |

All five round 7 efficiency findings are done correctly. I found no double counting.

## Findings

1. **Minor: 791 Polka Pop, worth about 1.3 million, get no decision (6.2).** The table gives only the cost of the top ten (470,000 more), then speaks of the ores. Polka Pop averages 1,872, trades in volume (4,598) and sold at 1,771–1,800 on 12-24, so the 791 would bring 1.26 to 1.33 million after a 10% discount. That is the second-largest sum in the table and close to the plan's 30-day gain. The top ten really costs about 1.8 million, counting the sale given up. Sole #1 needs over 32,000 more.
   *Fix:* "Sell all 791 by hand, over two to three weeks at our usual share." Add it to section 1, step 2, and follow-up 1. In rule 1, count the sale value of copies held as part of a gap's cost.

2. **Minor: vinyl ore passes the 700,000 rule for sole #1 and is not listed (6.2).** Sole #1 needs 2,134 more at 150, or 320,000. With the 942 held (about 127,000 if sold), the total is about 450,000. The plan stops at "#10 for nothing", and "Which gaps pass today" omits it.
   *Fix:* add it to the *Pass* list, bought by hand in batches: the purchase is about a quarter of recent volume (8,402).

3. **Minor: the rule prices only sole #1, never a top-ten place (6.2).** The scripts treat "to the top ten" and "from there to first" as milestones of equal worth and buy top-ten gaps first (`smmMuseumPolicy.ash`, `smmSpend.ash`). Velcro (33,000), styrofoam (113,000) and cardboard (174,000) therefore have a cost but no verdict, and rule 2 read literally would sell them. Counting the copies held, they come to about 155,000, 210,000 and 270,000.
   *Fix:* "The same line applies to a top-ten gap, and those come first." Buy velcro and cardboard. Keep the styrofoam until supply appears, since its volume is 2. The same line supports the default for the anti-freeze creams.

4. **Nit: the cabinet-or-TakerSpace comparison can credit creams that will not sell (4.1, 9).** Neither valuation limits quantity. If cold damage works, a visit scores up to 270,000. But one or two anti-freeze creams sell in a usual week, so a 15% share is about one a month, while five visits would make ten.
   *Fix:* count only copies that would sell within about 30 days at that share, after stock held, plus copies that fill a passing gap.

## Not verified

- Wiki rules, taken from `sources.md`, and every mechanic labelled untested.
- Train income on a full Barf day, since none has been logged.
- The 710 fights, 544 turns, 450 tourist fights and 12 good evenings in 23, taken from earlier rounds.
- Three adventures (3 fuel) per bottle of base booze.
- Holdings after 12-05, mall supply for the ores, the Choir totals and the sunglasses rate.
- That pricegun's volume covers about two weeks. The Breathitin figures fit that, and the Polka Pop sale time rests on it.
