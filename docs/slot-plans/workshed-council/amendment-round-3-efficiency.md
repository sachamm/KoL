# Amendment round 3: efficiency and valuation

**Score: 9.7 / 10.** I would approve after one minor fix. Every Meat figure the amendment adds holds within rounding, and the round 2 efficiency dispositions (15 to 19) are all in the plan and correct. One valuation gap is left: the sunglasses break-even is priced for a keeper day, but a morning visit is the cheaper way to try attentive demons.

## What I checked

I fetched pricegun again on 12-25 (item IDs only) for the box, the 16 products, the case and the pocket wish. Every price in the amendment sources still matches. I counted daily sales from the same data and recomputed each figure.

| Figure | Plan | Mine |
|---|---|---|
| Block goods, Feel Envy, latest sales | ~111,000 | 46,966 + 33,000 + 30,934 = 110,900 |
| Block cost: 6 turns, 7 train fights, visit, risk | ~62,000 | 27,600 + 1,860–2,340 + 22,000 + 10,000 = 61,500–61,900 |
| Block net | +40,000 to +50,000 | +38,000 (discounted) to +49,400 |
| Six wishes and turns, plus the fax turn | ~290,000 | 285,276 + 4,600 = 289,876 |
| Block against wishes | at least 225,000 | 228,000; more at the 12-25 wish sales (48,999–49,999) |
| Keeper day | 15,000–30,000 | 16,200 (one fight) to 30,100 (Feel Envy) |
| Sunglasses, 38.6M / 15M, keeper | 1 in 4,710–5,180 / 1,830–2,010 | the same |
| Consumables sold 12-22 to 12-24; equipment a day | 11–12; 5–7 | 11; 5.7–6.7 per piece |
| Drinks under average; mask, chaps | 33–67%; 42%, 78% | the same |
| Box after discount; milestones; first day | 52.6M; 29–33; ~15 | 52.65M; 29.4–32.7; 14.7–16 |
| 16 singles at averages; Cenobite set | ~170,000; 5,900–7,600 | 168,199; 5,900–7,565 |
| Waiting cost, option (c) | 0.2–0.5M | plausible: 37 days at ~23,000 gross is 0.85M before the reminiscence's other use and falling prices |

The ranking is sound. Rule 0 yields to the Asdon, the block beats the visit it displaces by about 40,000, and it spends no Meat. The wish price is a fair opportunity cost even with the owned Genie bottle, since a daily wish can become a pocket wish. The block's goods are singles that 6.2 would buy, so the 15% share does not limit them. The keeper and repeat values respect the share.

## Findings

1. **Minor. Section 3.4, the sunglasses table, and the 4.2 trigger.** Both assume a keeper day: 66 attentive demons for the train set's whole day (188,000 to 237,000) plus 66 tourists (303,600). A morning visit gets the same 66 tries more cheaply. Install in the evening, then fight 66 attentive demons in a one-monster zone such as Noob Cave before the train set returns. That costs 66 paid turns (303,600), 66 fights without the train (17,500 to 22,000), the displaced visit (22,000) and the risk charge (10,000): about 353,000 to 358,000. The rate needed falls to 1 in 7,100 to 7,200 at 38.6 million, and 1 in 2,770 to 2,800 at 15 million, about 30% lower. A keeper day gives twice the tries per day, but at a higher cost per try. So the visit is the right first trial, and the keeper only makes sense when the rate also beats the keeper row. *Fix:* add a second column, "Rate needed, morning visit (66 in a one-monster zone)", with 1 in 7,100 to 7,200 and 1 in 2,770 to 2,800. Change the trigger action to: "If it beats the visit column, try one Choir morning of 66 attentive demons in a one-monster zone (section 3.4's checks). Try a keeper day only if it also beats the keeper column. Visits give at most 66 tries per two days and share the slot with the Asdon." Change the last sentence before the table to match.

2. **Nit. Section 3.4, opening line.** It says prices are "the latest completed sales on pricegun (2026-12-24 and 12-25)". Four of the six consumables last sold earlier: Sheolive bread, Hades Bee's Knees and Manhabbadon on 12-22, and Discuit on 12-23. That also shows how thin their market is. *Fix:* "the latest completed sales in pricegun's 12-25 snapshot (sales of 12-22 to 12-25)". The 4.2 trigger's "12-25 figure" then means that snapshot.

## Not verified

- Whether the 10-Meat bonus is flat. KoLmafia's `HellsBellChoirManager` has no Meat logic. The keeper verdict holds either way.
- Whether paid demon fights take a turn, whether every encounter in a one-monster zone becomes the demon, and whether the locket takes the demons. All three are untested, as the plan says.
- Carried-over figures: the 4,600 turn value, the train set's figures and the 22,000 TakerSpace visit.
- What a reminiscence or a Feel Envy cast is worth in its other use, and so how exact the waiting cost of option (c) is.
- The precedent boxes' 60 to 103 million.
