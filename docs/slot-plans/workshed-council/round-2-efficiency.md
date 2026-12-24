# Round 2: efficiency and valuation

**Score: 9.1 / 10.** The ranking, schedule and default decisions hold on recomputed numbers. No major finding.

## What I checked

I recomputed from the December session logs, the saved price snapshot, and garbo's train code.

| Figure | Plan | Recomputed |
|---|---|---|
| Train per step | 245 | 244.6. Steps equal fights on four of seven days, within 19 on the rest |
| Fights, ordinary day | 710 | 736 (12-03 to 12-15): 180,000 a day, so 174,000 is slightly low |
| Asdon net per turn | 65–110 | 65–111 |
| Asdon break-even share | 20%–40% | 15%–36%, so the 40% threshold is safe |
| TakerSpace visit | 22,000–24,000 | 21,700–23,200 |
| Risk floor | 1 failure in 20 | 1 in 19 to 25 |

Turns, tourist fights, days without `goodnight`, the Breathitin stock and the section 6.1 costs also reproduce.

- **Double counting:** none found. Keepers are not added together, and an evening-to-morning visit costs no train fights if the return works.
- **Stop rule:** one lost day in 14 costs 27,000–35,000 per visit, more than a non-Asdon visit earns and far less than an Asdon load.
- **Round 1 efficiency findings:** all addressed. One horizon row was missed (finding 1).

## Findings

1. **Minor: the Crimbo pair has two different values.** The horizon table (3.2) says +100,000 to +300,000. Section 5 derives 140,000–190,000. Section 5's range is also too narrow:
   - Fights after the first long mining block were 23, 2, 191 and 90 on 12-20 to 12-23, so the lost train income is about 0 to 47,000, not a flat 22,000.
   - Eleven rooms at the 5,175 stop value are 57,000 at worst, not 50,000.

   *Fix:* use one range in both places, about 105,000 to 210,000 with all six pills.

2. **Minor: the horizon gain leaves out losses the plan already knows.** The +52,000 a day assumes a visit every second day and no failures. Simulated:
   - With no `goodnight` on 5 of 23 days, other visits earn about 5,700 a day, not 7,000. Asdon cover stays near 99%.
   - The plan's own risk charge (one failure in 20 visits) costs about 5,000 a day.

   That gives about +45,000 a day, or 1.35M over 30 days. Part of the Asdon's 45,000 is listed items; the train column is cash only. *Fix:* show the gain after both losses, and say it includes items.

3. **Minor: "load up to 3,000 turns" can be read two ways.** Adding 3,000 turns gives 1.8 loads and 3.2 other visits in ten days, which matches the table. Topping up to a total of 3,000 gives 2.5 and 2.5, and other visits fall to 5,500 a day. *Fix:* say "add 3,000 turns".

4. **Minor: a return caught by the backstop is not charged to its visit.** The 40 to 106 fights before the backstop are worth 10,000–26,000 of train cash, which can cancel a whole TakerSpace or cabinet visit. The visit's net does not include this. *Fix:* subtract train fights lost × 245 from each visit's net in the ledger.

5. **Minor: the cabinet and TakerSpace comparison could be won on a price nobody pays.** The wine sells rarely, mostly in two bulk purchases, and the cost of tying the stat buffs is not counted. Two Extrovermectins (18,000) lose to the TakerSpace, so the wine decides the result. *Fix:* value wine at completed sales, subtract the buff cost, and choose the default only after the wines have sold.

6. **Nit: two Choir figures.**
   - The latest sales add up to 78,000–80,000, not 73,000.
   - 126,000 is one day's cap. A visit spans two days, so its ceiling is 252,000. That gives about 3.9M over all visits, far below 58.4M, so the recommendation stands. State the basis of the 100,000.

## Not verified

- Wiki rules, taken from the quotations in `sources.md`.
- The mechanics labelled untested. The plan gates each with a cheap check.
- Train income on a full Barf day. None has been logged. garbo's layout gives 225 to 259 a step, so 160,000 to 190,000 a day is the likely span.
- Holdings after 12-05.
