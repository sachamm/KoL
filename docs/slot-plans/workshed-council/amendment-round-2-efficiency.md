# Amendment round 2: efficiency and valuation

**Score: 9.6 / 10.** I would approve after minor fixes. Every Meat figure the amendment adds holds within rounding, and all six round 1 efficiency fixes were applied correctly. One gap is left: section 6.4 does not say what waiting costs, and opening the box cannot be undone. The other findings are small inconsistencies.

## What I checked

I fetched pricegun again on 12-25 for the box, all 16 products, the case and the pocket wish, sending item IDs only. Every price in the amendment sources matched. I also counted daily sales from the same data and recomputed each figure.

| Figure | Plan | Mine |
|---|---|---|
| Block goods with Feel Envy (latest sales) | ~111,000 | 46,966 + 33,000 + 30,934 = 110,900 |
| Block cost: turns, train, visit, risk | ~62,000 | 27,600 + ~2,000 + 22,000 + 10,000 = 61,600 |
| Block net | +40,000 to +50,000 | +38,000 (discounted) to +49,000 |
| Six wishes plus turns, plus the fax turn | ~290,000 | 285,276 + 4,600 = 289,876 |
| Block against wishes | ~225,000 | 228,000 |
| Keeper day | 15,000 to 25,000 | 16,100 to 25,300 (no Feel Envy) |
| Sunglasses break-even, 38.6M / 15M | 1 in 4,710–5,180 / 1,830–2,010 | the same |
| Consumables sold 12-22 to 12-24; equipment a day | 11–12; 5–7 | 11; 5.7 to 6.7 per piece |
| 16 singles at the averages | ~170,000 | 168,199 |
| Box after discount; milestones at 1.79M | 52.6M; 29–33 | 52.65M; 29.4–32.7 |

The ranking is sound: rule 0 gives way to rule 1, the block beats the visit it displaces by about 40,000, and the block spends no Meat. The route caps sale value at our 15% share (`iotm-route.md`, line 41), so it values locket repeats correctly.

## Findings

1. **Minor. Section 6.4, "Keeping it boxed".** The plan says waiting "no longer has a reason of its own", but it never says what waiting costs. Option (c) costs little. Case places are lost only for a while, and the 16 singles would just be bought later, at falling prices. The real loss is about five weeks of the overdressed demon's locket repeats: about 23,000 a day before the reminiscence's other use, and the price is falling. In return, (c) keeps a 52.6 million sale open while the price trend becomes known. Section 6.4 itself expects boxes to rise from their release-month low. *Fix:* add "Waiting until 2027-01-31 costs roughly 0.2 to 0.5 million, mostly the locket repeats of the overdressed demon (estimate), under 1% of the box. Nothing is lost for good." Keep recommendation (a) as the call on the goals.

2. **Nit. Section 3.4, "Against the wishes", is a floor.** Pocket wishes last sold at 48,999 to 49,950 on 12-25. That is above the average of 42,937 and also above the price ceiling of about 47,200. Section 6.3 also says the fax uses up garbo's Witchess fax for that day. *Fix:* "at least 225,000 better".

3. **Nit. The block's net is understated in two ways.** The displaced TakerSpace visit is charged at its gross 22,000, although it would have carried its own 10,000 risk charge. The singles are placed, not sold, yet they get the 10% sale discount. Corrected, the net is about +49,000 to +59,000. *Fix:* keep the range, but add "the extra charge reflects a Choir failure, up to 304,000, which costs more than other visits' failures".

4. **Nit. Section 3.4, the sunglasses note on free-fight zones.** "No lower" holds for a day spent only in free zones. A mixed day is different: each free-zone demon saves a tourist's 4,600 and loses only that monster's drops. With 12 such demons at about 1,000 of drops each, the rate needed falls to 1 in 5,120 to 5,680, about a tenth lower. *Fix:* "A mixed day with some demons in free-fight zones, if they stay free, lowers the rate needed only a little."

5. **Nit. Figures that disagree.**
   - 6.3 step 1 still says "about 38,000" for the ten pieces; 3.4 gives 30,900.
   - 6.3 step 2 says "32,000 for the drinks"; 3.4 gives 33,000.
   - 6.3 says the locket repeats are worth "up to about 40,000 a day". At our share, the six consumables sell about 0.55 copies a day in all, so the abdominous and boozehound repeats lose money after their first copies. Only the overdressed repeat pays.
   - 6.4 says Choir visits are worth "about 20,000 a morning at best"; 3.4 says "usually under the 10,000 floor".
   - Section 1 item 5 and 6.1 say "pet rock and Cenobite set (about 40,000)". If the box is opened, that is the pet rock alone, about 31,000.
   - The section 8 zone row still names `hells_bells_demon_replacement()`. Disposition 22 replaced that check with the one-monster check.
   - The keeper value leaves out Feel Envy. One Envy fight nets about 23,000, so the top of the range is about 30,000. "Never" still holds.

   *Fix:* make them agree with 3.4.

## Not verified

- Whether the 10-Meat bonus is flat. Multiplied by Meat drop it would be about 128,000, still under the train set.
- Whether non-vibrating demon fights take a turn, and whether free-zone demons stay free.
- The precedent's three boxes (60 to 103 million).
- Figures carried over from the approved plan: the 4,600 turn value, the train figures and the 22,000 TakerSpace visit.
- What a reminiscence is worth in its other use. Finding 1's estimate depends on it.
