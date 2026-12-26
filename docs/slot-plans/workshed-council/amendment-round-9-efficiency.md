# Amendment round 9: efficiency and valuation

**Score: 9.6 / 10.** I would approve after minor fixes. Every figure still matches the price snapshot, and round 8's findings are applied. But the new extra overdressed fights have no stop rule that matches their value, they leave idle Feel Envy casts unused, and the "falling market" evidence is a misread one-day spike.

## What I checked

I fetched pricegun again, sending only item IDs (box, 16 products, case, pocket wish). It still serves the 12-25 snapshot. I read its daily `history` and searched the 12-10 to 12-24 session logs for Feel Envy casts.

| Figure | Plan | Mine |
|---|---|---|
| Block goods / costs / net | 111,000 / 62,000 / +40,000 to +50,000 | 110,900 / 61,700 / +38,300 to +49,200 |
| Against the wishes | at least 225,000 | 289,900 − 62,000 = 227,900 |
| Extra fight: goods, cost | 15,200 (13,700 after discount); 4,900 | 15,228 (13,705); 4,600 + 245 + 20 to 89 |
| 20 extra fights | about +175,000 | 20 × (13,705 − 4,900) = +176,100 |
| Sunglasses 38.6M: keeper / visit | 1 in 4,710–5,180 / 7,100–7,200 | 4,709–5,178 / 7,116–7,207 |
| Sale pace 12-22 to 12-24 | 11–12 consumables; 5–7 a piece a day | 11; 5.7–7.3 |

The 15% share is applied correctly: block and extra-fight copies go into the case, and each frees one later repeat copy, which sells at about one a day.

## Findings

1. **Minor. 3.4 *Extra overdressed fights*: the stop rule does not follow the value.** "Size this to the open equipment gaps" can be read as stopping when the base pieces fill. At 0.9 a fight they fill after 16 to 33 fights, long before the accessories at 0.45. Fights still pay while about three gaps stay open. At +800% each open accessory gap adds about 1,600 after the discount, and the harness about 1,600. So the best size is about 30 to 60 extra fights, not 20, and fights 21 to 31 each still net about +6,000. The +250% gate is also too low. Once only accessory gaps are open, a fight breaks even at about +290% item drop (1,400 × (1 + drop) × 0.9 = 4,900). *Fix:* "Fight on while the next fight's goods exceed about 4,900, counting only pieces whose gap is still open, at the item drop worn and the latest sales less 10%. At +800% that means stopping when fewer than about three accessory or harness gaps are open, or at the 66 cap. Below +300% item drop, skip the extra fights." Add to *Later visits*: "only for gaps the block's extra fights left open".

2. **Minor. 3.4 *Then* and *Extra overdressed fights*: idle Feel Envy casts.** After the block's cast, "this leaves two casts for the day". The logs show no Feel Envy cast in combat from 12-10 to 12-24, only planner lines, and `_feelEnvyUsed` reads 0. A cast on an extra fight adds 0.9 × (30,934 − 15,228) ≈ 14,100 while the gaps are open. *Fix:* "Cast any Feel Envy not kept for that day's overdressed locket repeat on the first extra fights (`smm.envy.minGain` 1, with the same checks): about +14,000 each."

3. **Minor. 3.4 *Extra overdressed fights* and *Markets limit every product*: the price-fall evidence is a spike.** On 12-20 the daily averages spiked: harness 12,635 (2,423 on 12-19, 2,262 on 12-21), chaps 10,838 (494, 368), gimp mask 3,180, belt 16,754. "Fell from 12,635 to 1,994" and "42% and 78% under their averages" measure that spike, not a trend. The real fall from 12-17 to 12-24/25 is gentler: harness about −20%, gimp mask −5%, chaps −10%, the accessories −6% to −40% (lip coil 5,946 to 3,500). The drinks and Discuit did fall steeply. No figure changes, because the plan values at latest sales. *Fix:* "Equipment prices are easing: the harness's daily average went from about 2,500 (12-17 to 12-19) to 1,994 on 12-25, and the lip coil's from about 5,950 to 3,500. The pricegun averages of the base pieces are inflated by a one-day spike on 12-20, so the averages for them overstate."

4. **Nit. 3.4 *Later visits*.** "About 300,000 ... for about 130,000" is before the discount, while the extra fights are after it. *Fix:* "about 274,000 after the discount for about 130,000 (+144,000)".

5. **Nit. Section 3 table, section 1 item 7.** Neither mentions the extra fights, which are now the block's biggest gain. *Fix:* add "plus about +175,000 or more from extra overdressed fights the same morning (section 3.4)".

6. **Nit. 6.4 *Keeping it boxed*.** The 0.2 to 0.5 million for option (c) leaves out the extra fights' exposure to five weeks of falling prices. *Fix:* "about 0.3 to 0.6 million".

## Not verified

- The per-piece leader counts behind "15 to 31". They set the exact size in finding 1.
- Whether a yellow ray (also full drops) is free on the block day.
- The cost of restoring full HP before 30 to 60 fights. The demons' attack is capped near 250 plus ML, so it is probably small.
- Untested mechanics and carried figures (train set, 4,600 a turn, 22,000 visit).
