# Round 3: efficiency and valuation

**Score: 9.4 / 10.** The ranking, schedule and horizon hold. No major finding.

## What I checked

I recomputed from the December session logs, the price table in `sources.md` and garbo's train code.

| Figure | Plan | Recomputed |
|---|---|---|
| Train cash per fight | 245 | 245 over 1,994 steps. Garbo's rotation gives 227 to 259 |
| Fights, turns, tourist fights a day (12-03 to 12-15) | 710, 544, 450 | 736, 553, 443 |
| Train cash a day | 174,000 | 161,000 to 191,000, so 174,000 is fair |
| Asdon net | 65–110 a turn, 35,000–60,000 a day | 65–111, 35,000–60,000 |
| Asdon break-even share | 20%–40% | 15%–36%, or 20%–39% on cash alone |
| TakerSpace visit | 22,000–24,000 | 21,700–23,200 |
| Cabinet offers | 18,000 / 27,000–48,000 / 270,000 / 50,000 | 17,600 / 27,000–48,400 / 269,000 / 48,800 |
| Horizon | +45,000 a day, +1.4M | +45,000, +1.35M |
| Crimbo test | 110,000–160,000 | 113,000–160,000 on the plan's inputs |
| Sunglasses break-even | 14,600; 5,300 with paid turns | 14,640; 5,340 |

- The risk floor, fuel, load and Choir visit totals also reproduce.
- **Double counting:** none found. Train booze used as fuel leaves the item column, keepers are not added together, and TakerSpace value is labelled as avoided cost.
- **Unclaimed gain:** the Asdon figure counts only tourists. Embezzlers, sandworms and others would add about 6,800 a day.
- **Stop rules:** one lost day in 14 costs more than that fortnight's other visits earn, and less than the Asdon earns.
- **Round 2 efficiency findings:** all done.

## Findings

1. **Minor: the payment check in section 9 cannot fail.** Tourists' Meat-drop lines average 4,480, about 18 times the base of 250. Fifty points more is therefore only a 2.8% change. If the game paid nothing for the effect, the ratio would fall from 250 to about 243, well inside the 10% tolerance, and the load would pass.
   *Fix:* compare the mean ratio with and without the effect over about 2,000 tourist fights each (four to five days). Revalue section 3.1 if the ratio with the effect is more than 1.4% lower, which is half the expected gap. Record the Meat bonus whenever it changes, because daily mean Meat moves by about 9%.

2. **Minor: the sunglasses rate in section 6.4 is not the rate that pays for the box.** One case in 14,600 fights only matches the train set's cash. At that rate the 58.4 million is never recovered. Recovering it in a year needs another 160,000 a day: about one case in 7,600 fights, or one in 4,000 if each demon costs a paid turn.
   *Fix:* give both rates, and say that the second one decides whether opening pays in Meat.

3. **Minor: the 1,200-turn reload trigger can leave uncovered days.** It assumes a chance every second evening, but only 12 of 23 evenings qualified. If qualifying evenings fall at random, a simulation gives 94% cover and 3.4 visits in ten days, so about +42,600 a day. A trigger of 2,200 turns gives 98% cover and +44,400. The actual December dates leave no gap, so the loss is small.
   *Fix:* reload below about 2,200 turns, or state the expected cover beside the horizon.

4. **Nit: step 3 of the Crimbo test is priced at a Barf turn.** The turns it displaces are labyrinth turns, which the scripts only take when worth at least 5,175. Eleven cost about 57,000, so the range is about 106,000 to 153,000. The decision does not change.

5. **Nit: the Breathitin row in section 3.2 is not on the column's basis.** The column says recent sales less 10%, which gives 82,500 for two. The row uses the discounted 35,000 each.
   *Fix:* say so in the row.

## Not verified

- Wiki rules, taken from the quotations in `sources.md`.
- The mechanics labelled untested; each is gated by a cheap check.
- Train income on a full Barf day; none has been logged.
- The sunglasses drop rate, and holdings after 12-05.
- Current prices; I used the saved table.
