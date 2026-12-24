# Round 11: Museum and Display Case

**Score: 9.7/10.** The rule in section 6.2 is sound and I would reverse none of its verdicts. The remaining points are two missing entries in the purchase limits, one supply warning and one inconsistent cost basis.

## What I checked

- I recomputed rank, stock and both milestones for the workshed products, from the 12-23 case file, stored ranks, saved public Museum pages, the 12-05 capture, pricegun averages and 12-24 mall quotes.
- I read the last three Museum papers after most of my recount, and `smmSpend.ash`, `smmMuseumPolicy.ash`, KoLUtils' sale guard and issue #579.

**Confirmed**

- *Sell:* 133 Breathitin are all surplus (182 in the case, exactly the scripts' target of 171 + 11) and worth 5.5 million after a 10% discount. Polka Pop fails at both milestones. The 48 Extrovermectin, 47 anti-pain creams and 7 wines are above their top-ten counts.
- *Place:* 5 wines (#9), 4 star pops (#6), 942 vinyl ore (#10), 3 cutlasses, 2 anti-freeze creams (tie for #8).
- *Costs:* anchor bombs 725,000. One of each Choir product 170,000 at the averages. The ten equipment pieces 490,000. Finery 548,000 to 648,000 a piece, with a 13,460 limit per hairpin garment. The snapshot rows I could price match, apart from finding 4 and small rounding.
- *Round 10 dispositions 1, 2, 3 and 9:* done.

## Findings

1. **Minor: anti-freeze cream is missing from "What waits for that list" (6.2).** The cream is on the do-not-buy list, but the plan places the two copies without waiting for #579. It has no stored rank today. Once placed, the next bare `dc refresh` stores one, as round 10 showed for the ores. The spending step may then buy toward first place, which costs about 3.6 million and fails the rule. Today's quote is just above the average, so it would buy nothing until the price dips.
   *Fix:* add "the two anti-freeze creams" to the bullet beside velcro ore, cardboard ore and Choir goods. Waiting costs nothing.

2. **Minor: the packaged luxury garment is not on the do-not-buy list (6.2).** Its first place costs 1.23 million, so the snapshot fails it. It has a stored rank, and its quote (12,000) is under its average (12,456), so the price limit does not stop the step.
   - A whole-gap purchase is unlikely, because that many garments are rarely listed. Copies on sale would still be bought.
   - The plan needs those same garments for the Finery pieces, up to 144 of them for three first places. Only about 17 sold in the last two weeks.

   *Fix:* add it to the #579 list.

3. **Nit: the vinyl ore row needs a supply and rival warning (snapshot).** Pricegun shows five sales of vinyl ore within one minute on 12-13, 8,389 copies in all. Velcro (7,281) and linoleum (at least 4,841) sold in bulk in the same minutes. Tquilla's log for that day shows no vinyl or velcro purchase. The vinyl leader still shows 3,075, so those copies are not in a leading case yet. If one collector places them, first place would cost about 1.1 million instead of 320,000, and the free #10 would be lost.
   *Fix:* note this in the row, and look at the Museum page again just before buying past #10.

4. **Nit: first-place costs use two bases (snapshot, 6.2).** The styrofoam (508,000) and cardboard (950,000) rows count only the copies after the top-ten purchase. The tattoo kit (620,000) counts all of them.
   - From today's stock, styrofoam costs 622,000. Adding the sale value of the 1,086 held, as step 1 of the rule says, gives about 730,000, which is over the line.
   - No action changes, because the row already says "no supply; wait".

   *Fix:* say in the rule that the second milestone is priced after the first is filled, or restate the row.

I found no missed untradeable placement.

## Not verified

- Holdings outside the case since 12-05, and rivals' counts since the lookups.
- Who bought the ores on 12-13, and whether they will be displayed.
- Current mall supply for any whole gap.
- Whether a garment's piece is random or chosen.
