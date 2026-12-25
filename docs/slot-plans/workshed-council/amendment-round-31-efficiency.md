# Amendment round 31: efficiency and valuation

**Score: 9.7 / 10.** I would approve after two minor fixes. Every Choir figure still checks out. But round 30's fixes left two sentences that now say the wrong thing: one in the wish comparison and one in the case's pause.

## What I checked

I fetched pricegun again, sending item IDs only: the box, the 16 products, the case, the pocket wish and the golden pet rock. The latest sales match the plan's snapshot. Daily history shows the wish's daily averages at 45,800 to 49,800 from 12-11 to 12-24, so "about 49,000" is right. I read Tquilla's preferences, read only. The bells and demon counts are at their defaults and `_feelEnvyUsed` is 0. I checked that all nine round 30 dispositions are in the text. I read `smmMuseumPolicy.ash` to see what `all` does.

| Figure | Plan | Mine |
|---|---|---|
| Block goods (after 10%) | 111,000 (100,000) | 110,900 (99,800) |
| Block costs / net | 62,000 / +40,000 to +50,000 | 61,300 / +38,500 to +49,600 |
| Own wishes and fax / advantage | 265,000 / 200,000 | 264,100 / 202,800 |
| Wishes at daily averages / advantage | about 230,000 better | 296,800 / 234,800 |
| Bought wishes: average, ceiling, latest | 290,000; 315,000 to 325,000 | 289,900; 315,400; 326,200 |
| Keeper day | 15,000 to 30,000 | 16,200 to 30,300 |
| Stop rule / goods | 4,900 / 6,500 | 4,845 / 6,460 |
| Later morning, sole first / buffer | +15,000 to +105,000 / +75,000 to +144,000 | +13,900 to +102,900 / +75,500 to +144,000 |
| Sunglasses at 33.2M, keeper / visit | 1 in 4,050 to 4,450 / 6,120 to 6,200 | 4,048 to 4,451 / 6,117 to 6,204 |
| Sunglasses at 13.5M | 1,650 to 1,810 / 2,490 to 2,520 | 1,647 to 1,811 / 2,489 to 2,524 |
| Two of each product, third Cenobite set | 228,000 / 350,000 | 227,700 / 346,900 |
| Delay to 2027-01-31 | 8,000 to 17,000 a day | 8,100 to 16,200 |

The valuation logic holds. Sales count less 10% and at the 15% share. Case copies count at recent sales, with the buffer shown apart. Opening spends no Meat. Rule 0 gives way only to a short Asdon load, which is right at 8,000 to 17,000 a day against 55,000. The Sword stays the cheapest way to fill the gaps, and the Choir is never the keeper.

## Findings

1. **Minor. 3.4 *Against the wishes*: round 30's insertion changed what "it" means.** The parenthesis now reads "...the block is about 230,000 better; bought wishes would make it about 290,000 at the average, or about 315,000 to 325,000...". Read after "the block is ... better", these look like the block's advantage. They are the cost of the wish route (6 × (42,946 + 4,600) + 4,600 = 289,900; 315,400 at 47,200; 326,200 at 49,000). As advantages they would be about 228,000, 253,000 and 264,000. The next sentence also puts "wishes last sold at about 49,000 to 49,950" after the 200,000, though that figure uses 42,946.
   *Fix:* "...at the daily averages, about 49,000, the block is about 230,000 better. Bought wishes would cost about 290,000 at the average, or about 315,000 to 325,000 at the 47,200 ceiling to the latest 49,000 (wishes last sold at about 49,000 to 49,950 on 12-25), so the block would be about 228,000 to 264,000 better). Counted the same way, with the block's 62,000 of costs, the block is about 200,000 better; the fax also uses that day's garbo Witchess fax."

2. **Minor. 6.2 *Set the pause now*: a sentence from the `buy` era contradicts the new `all`.** The text pauses the box and case at `all`, then says "Also set `smm.IR.keepItem.12453` to 99, so the route never places a case: the pause alone stops buying, not deposits." By `smmMuseumPolicy.ash` (lines 105 to 116) and 6.2's own #590 sentence, `all` stops deposits. The keep of 99 is also asked for twice in a row.
   *Fix:* replace "`keepItem.12453` 99 and `keepItem.12396` 1 stay as a second guard. Also set ... not deposits." with "Also set `smm.IR.keepItem.12453` to 99 and `smm.IR.keepItem.12396` to 1, as a second guard: they keep the route from placing either if the pause is ever cleared or mistyped."

3. **Nit. Section 1, item 5: the price covers the wish only.** "The vibrating demon's fax and the first demon wish (about 43,000 with Tquilla's own wish)". The fax adds a turn (4,600) and the day's garbo Witchess fax.
   *Fix:* "(about 48,000 together: the wish about 43,000 with Tquilla's own wish, the fax a turn and that day's garbo fax)".

4. **Nit. Follow-up 8: the sunglasses line says the same thing twice.** "Note that a case can be bought for about 33 to 36.9 million, which fails the 700,000 rule..." is followed by "source: ... which at about 33 to 36.9 million fails the 700,000 rule".
   *Fix:* drop the second "which at about 33 to 36.9 million fails the 700,000 rule".

## Not verified

- The leader counts behind the gaps, the 70% to 85% share and the Sword's 420,000 to 560,000. I took them from earlier papers.
- Urchin urchin's loot of about 550 a kill, and the Barf turn value of 4,600.
- The value of the locket fights that the repeats and the Sword's two reminiscences displace. The plan names them as costs but does not price them. At a few thousand each they change no decision.
- The basis of 6.4's 0.3 to 0.6 million.
