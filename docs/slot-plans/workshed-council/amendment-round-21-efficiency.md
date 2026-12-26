# Amendment round 21: efficiency and valuation

**Score: 9.8 / 10.** I would approve after one minor fix. Every Meat figure I recomputed holds, and round 20's dispositions are applied. But the extra overdressed fights still count buffer copies at full value, though section 6.2 counts them at nothing.

## What I checked

I fetched pricegun again, sending item IDs only: the box, the 16 products, the case, the pocket wish and the golden pet rock. The prices match the plan's 12-25 snapshot. The case is now 36.9 million on average and last sold at 33 million. No decision changes. The six foods and drinks sold 11 copies from 12-22 to 12-24. Each equipment piece sold 3 to 11 a day, 5.6 to 6.7 on average, so the 15% share still gives about one of each a day. I read Tquilla's preferences, read only. The Choir settings are at their defaults, and no pause or `keepItem` for the Choir is set yet, as expected for a plan. The `10 Meat` bell is a flat bonus in `HellsBellsCommand`, as the plan values it. I checked round 20's seven dispositions against the text. All are applied, including 6.4's new "What it costs" (52.6M / 1.79M = 29; 52.6M / 0.38M = 138).

| Figure | Plan | Mine |
|---|---|---|
| Block goods (after 10%) | 111,000 (100,000) | 110,900 (99,810) |
| Block costs / net | 62,000 / +40,000 to +50,000 | 61,300 to 61,800 / +38,000 to +49,600 |
| Wishes and fax / advantage | 290,000 / 225,000 | 289,900 / 228,000 |
| Keeper day | 15,000 to 30,000 | 16,200 to 30,300 |
| Extra fight; +330% check | 15,200 for 4,900; clears | 15,228 for 4,845; 6,548 vs 6,533 |
| 20 extra fights | +110,000 to +175,000 | +108,700 to +177,200 (with buffer) |
| Later morning, 20 fights | +75,000 to +144,000 | +76,700 to +145,200 (with buffer) |
| Sword, buffer / sole first | +350,000 to +500,000 / +145,000 to +215,000 | +355,000 to +495,000 / +146,000 to +217,000 |
| Sunglasses at 38.6M, keeper / visit | 1 in 4,710–5,180 / 7,100–7,200 | 4,712–5,182 / 7,116–7,215 |
| Sunglasses at 15M, keeper / visit | 1 in 1,830–2,010 / 2,770–2,800 | 1,831–2,014 / 2,765–2,804 |
| Two of each product, latest / average | 222,000 / 340,000 | 221,800 / 336,000 |
| Option (c) | 0.3–0.6M, 8,000–17,000 a day | 0.51% to 1.03% of 58.5M; 8,100 to 16,200 a day over 37 days |

The ranking still serves the goals. Rule 0 goes ahead of the Asdon unless fewer than 2,200 turns remain. That holds, because a day's delay of the block costs 8,000 to 17,000, against about 55,000 for a Barf day without Observantly. The Sword is the default path, and it rightly stays out of the box decision.

## Findings

1. **Minor. Section 3.4 (*Extra overdressed fights* and *Later visits*), section 3's Choir row and 3.5: the extra fights still value buffer copies.** Round 20 put the Sword at "+150,000 (to sole first place) to +500,000 (with the scripts' buffer)". That paper also said the 20 extra fights were high for the same reason, and the disposition did not take that up. The stop rule counts a piece "whose gap (about 15 to 31 copies a piece, less what is held) is still open". That is the leader's count plus 11. Rule 3 of 6.2 says copies between milestones earn nothing, and rule 2 of 4.1 counts only copies that "fill a passing gap". Gaps to sole first place are about 5 to 21 copies. Twenty fights at +800% give 18 of each base piece, which is past most of those gaps, and 9 of each accessory. By my estimate, about 70% to 85% of the goods count, so the 20 fights are worth about +30,000 to +135,000 to sole first place. To sole first place, the stop comes after about 11 to 47 fights, not 30 to 59, so "fights 21 to 31 still about +3,000 to +6,000 each" is mostly buffer. Those fights pay turns. Nothing changes on the default Sword path, and the Sword's lead grows.
   *Fix:* in *Extra overdressed fights*, replace "whose gap (about 15 to 31 copies a piece, less what is held) is still open" with "whose gap to sole first place (about 5 to 21 copies a piece, less what is held) is still open, or to first place plus the buffer (about 15 to 31) only if Sacha chooses to value the buffer". Give the 20 fights as "about +30,000 to +135,000 to sole first place, up to +175,000 with the buffer" in 3, 3.4 and 3.5. In *Later visits*, apply the same basis to the about 20 fights and their +75,000 to +144,000.

2. **Nit. Section 6.3: the wish's price ceiling.** "The price ceiling, about 46,700" does not match the plan's own average. 42,946 plus 10% is about 47,200, and today's 42,307 average gives 46,500. The conclusion stands either way, because a wish at 49,000 is above both.
   *Fix:* "the price ceiling, about 47,200 (the 12-25 average of 42,946 plus 10%)".

## Not verified

- The leader count for each piece. My sole-first gaps are the plan's 15 to 31 less the buffer of 10, not fresh Museum pages.
- The basis of option (c)'s 0.3 to 0.6 million. For Display Case copies, falling prices lower the avoided cost and the cost of buying alike. So the real cost of delay is mostly lost days of market share for the foods and drinks. No recommendation rests on the figure.
- The MP or rests used to heal to full before each demon fight. They are not costed, and are probably small next to 62,000.
- Whether the Sword's kills at Barf keep garbo's full item drop.
