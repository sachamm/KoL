# Round 19: efficiency and valuation

**Score: 9.8 / 10.** I would approve the plan. The slot decision, daily values, horizon, thresholds, Crimbo test and sale verdicts all hold.

## What I checked

I recomputed the headline figures from `sources.md`, fetched public pricegun data for seven items and read the portfolio and allowance code in `smmSpend.ash`.

| Figure | Plan | Recomputed |
|---|---|---|
| Train set, ordinary day | 174,000 cash, 14,000–63,000 items | 173,950; 14,200–63,190 |
| Asdon with rum, a day | 54,000–66,000 | 54,300–66,000 |
| Asdon with bought fuel, a day | 35,000–60,000 | 35,400–60,200 |
| Crimbo gain | 100,000–155,000 | 101,000–155,000 |
| Choir break-even table | section 6.4 | all eight match |
| Breathitin / Polka Pop, less 10% | 5.5M / 1.26M | 5.49M / 1.26M |

**Round 18 dispositions in my area: done and right.**

- *Row 6:* both wish values, the repricing step, the 40,000 test (a 50,000 wish less 10,000 for the locket entry) and the quest figures are in.
- *Row 1 (the block):* from the code, `99999` is never due, so the item is skipped before any quote, and the entry is written back. I found none of the listed goods in the step's other buyer, the buy map.

## Findings

1. **Minor: the purchases by hand have no total, and they use the allowance faster than the step does (6.2, snapshot, follow-up 1).**
   - The block also covers goods whose top ten passes with copies to buy, so those are "bought by hand": twelve candies (3.37 million), velcro ore (33,000) and cardboard ore (174,000): **about 3.57 million for 14 places**. This is the largest purchase in the plan. No section states the sum or asks Sacha for it.
   - `smmSpendNet()` adds the step's own purchases back, but not purchases by hand, and `smmSpendRefreshOperating()` also books those as operating spend. If made before the step runs, each Meat therefore lowers that day's allowance by 1.5. All 14 would take about 5.4 million, more than the whole allowance on at least 6 of the 16 days from 12-08 to 12-23.
   - The verdicts stand. Even at 1.5 times its cost, the dearest (sugar shard, 451,000) stays under 700,000, and the average place costs 255,000 against the 1.28 to 1.79 million that the step recently paid.

   *Fix:* add to 6.2: "The missing copies for top-ten places that are bought by hand come to about 3.6 million for 14 places. Ask Sacha once. Buy the cheapest first, on days with allowance to spare: a purchase by hand before the spending step lowers its allowance by one and a half times the price." Add the question to follow-up 1.

2. **Nit: section 1 still says to start selling Polka Pop now, and 6.2 gives no fallback for it (section 1 step 2, 6.2).**
   - 6.2 now says not to sell it before it is blocked and a run has kept the entry. If the entry is lost, "the rest waits for #579", which leaves Polka Pop itself unclear.
   - Waiting has a price: daily means fell from 2,000 on 12-20 to 1,771 on 12-24, or about 160,000 on 791 copies.

   *Fix:* in section 1, write "the surplus Breathitin, and the Polka Pop once it is blocked". In 6.2, add: "If the entry is lost, set `smm.spend.rankPass` to `false` while the Polka Pop sells. That also pauses other gaps bought at the average price."

3. **Nit: the block's check can pass without testing anything (6.2).** `smmSpendPortfolio` returns before touching the setting if the shop does not refresh, and a dry run does not write it. The entry is then still there, but nothing was tested.

   *Fix:* add "and that the run printed its 'portfolio selected' line".

## Not verified

- Wiki rules, and every mechanic labelled untested. I read the block's code but did not run it.
- Holdings after 12-05, today's Museum pages, and whether the mall lists enough copies for the 14 places.
- The single snapshot costs; I only added them up.

I had `dispositions.md` and the round 18 efficiency, KoLmafia and Museum papers open while checking the block. I read no round 19 paper.
