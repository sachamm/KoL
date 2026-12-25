# Amendment round 32: efficiency and valuation

**Score: 9.9 / 10.** I would approve with nits only. Every Choir figure I recomputed still holds, all ten round 31 dispositions are in the text, and the round 31 rewrite of *Against the wishes* now reads correctly.

## What I checked

I fetched pricegun again, sending item IDs only: the box, the 16 products, the case, the pocket wish and the golden pet rock. The latest sales match the plan's 12-25 snapshot. The wish average has moved again, from 42,946 to 42,093. At the new average the block is still about 198,000 better than Tquilla's own wishes, so nothing changes. I counted the sales by day. The six foods and drinks sold 11 copies from 12-22 to 12-24, and each equipment piece sold about 5.7 to 6.7 a day, so the 15% share is still about one copy every two days for the foods and drinks and one a day for each piece. I read Tquilla's preferences, read only. The bells and the demon counts are at their defaults, `_feelEnvyUsed` is 0 and the Sword's target is unchanged. I read the round 31 diff against the dispositions table.

| Figure | Plan | Mine |
|---|---|---|
| Block goods (after 10%) | 111,000 (100,000) | 110,900 (99,800) |
| Block costs / net | 62,000 / +40,000 to +50,000 | 61,300 / +38,500 to +49,600 |
| Own wishes and fax / advantage | 265,000 / 200,000 | 264,100 / 202,800 |
| Own wishes at 49,000 to 49,950 / advantage | about 230,000 | 296,800 to 301,900 / 234,800 to 239,900 |
| Bought wishes: average, ceiling, latest / advantage | 290,000; 315,000 to 325,000 / 228,000 to 264,000 | 289,900; 315,400; 326,200 / 227,900 to 264,200 |
| Keeper day | 15,000 to 30,000 | 16,200 to 30,300 |
| Stop rule at +330% | 4,900 (goods 6,500) | 4,900 (goods 6,530 after the discount; raw 7,270 at +330%) |
| 20 extra fights, sole first / buffer | +20,000 to +135,000 / +70,000 to +175,000 | +20,000 to +134,600 / +70,000 to +175,600 |
| Later morning, sole first / buffer | +15,000 to +105,000 / +75,000 to +144,000 | +13,600 to +102,900 / +75,200 to +143,600 |
| Halved prices, sole first, with two Envy casts | loss 1,500 to 24,000 | loss 1,600 to 24,400 |
| Sunglasses at 33.2M, keeper / visit | 1 in 4,050 to 4,450 / 6,120 to 6,200 | 4,048 to 4,451 / 6,117 to 6,204 |
| Sunglasses at 13.5M, keeper / visit | 1 in 1,650 to 1,810 / 2,490 to 2,520 | 1,647 to 1,811 / 2,489 to 2,524 |
| Two of each product, third Cenobite set | 228,000 / 350,000 | 227,700 / 346,900 |
| Section 1 item 5, fax and first wish | 48,000 | 47,850 |
| Locket-purchase threshold | 33,000 | 33,250 |
| Delay to 2027-01-31 | 8,000 to 17,000 a day | 8,100 to 16,200 |

The valuation logic holds. Goods for sale count less 10% and at the 15% share. Display Case copies count at recent sales, and the buffer is shown apart. Opening spends no Meat. A bought wish above the 47,200 ceiling needs Sacha's yes. Rule 0 gives way only to a short Asdon load, which is right at 8,000 to 17,000 a day against 55,000. The Sword stays the cheapest way to fill the gaps, and the Choir is never the keeper.

## Findings

1. **Nit. 3.4 *Against the wishes*: the daily-average figure is a little low.** The text pins the basis to "about 49,000 to 49,950 on 12-25". On that basis Tquilla's own wishes cost 6 × (0.9 × 49,000 + 4,600) + 4,600 = 296,800 to 301,900, so the block is 234,800 to 239,900 better, not "about 230,000". No decision changes.
   *Fix:* "...(about 49,000 to 49,950 on 12-25) the block is about 235,000 to 240,000 better."

2. **Nit. 3.4, opening paragraph: "five of the six foods and drinks last sold on 12-22 or 12-23" no longer fits the snapshot.** The snapshot includes 12-25 sales, such as the harness at 1,994 that the plan quotes. In it, steak Tartarus last sold on 12-24 (00:09 UTC) and Vesperebus on 12-25 (01:54 UTC). Only four last sold on 12-22 or 12-23. The point about a thin market still stands.
   *Fix:* "four of the six foods and drinks last sold on 12-22 or 12-23, and the other two once each on 12-24 and 12-25, which shows how thin their market is".

3. **Nit. amendment-sources.md, box row: the low price differs from the plan.** The row says "13 sold 12-22 to 12-24, 57M to 59M". 6.4 says 56 to 59 million, which is right: one sold at 56,000,000 on 12-22 and one at 56,666,666 on 12-24.
   *Fix:* "13 sold 12-22 to 12-24, 56M to 59M".

## Not verified

- The leader counts behind the gaps (5 to 21 copies, 15 to 31 with the buffer), the 70% to 85% share, and the Sword's 420,000 to 560,000. I took them from earlier papers.
- Urchin urchin's loot of about 550 a kill, the Barf turn value of 4,600, and the first day's Sword surplus of 765,000. It fits about 97 kills at +800%, but I could not check garbo's item drop on those kills.
- The value of the garbo Witchess fax and of the locket fights that the repeats and the Sword's two reminiscences displace. The plan names them as costs but does not price them.
- The equipment's weekly easing (5% to 40%) and the 12-17 to 12-19 daily averages. Pricegun returns only the latest 20 sales.
