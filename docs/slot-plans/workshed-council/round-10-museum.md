# Round 10: Museum and Display Case

**Score: 9.5/10.** The rule, the verdicts and the costs in section 6.2 hold up. What remains is two gaps in the limits meant to stop unwanted purchases, and one stock without a verdict.

## What I checked

- I recomputed both milestones for the workshed products from the 12-23 case file, stored ranks, saved public Museum pages, the 12-05 capture and pricegun.
- I read `dc.ash`, `smmSpend.ash`, `smmMuseumPolicy.ash`, `smmDailyTasks.ash`, KoLUtils' sale guard and issue #579.
- I read earlier papers last.

**Confirmed**

- *Sell rows:* 133 surplus Breathitin (case 182, leader 171, so exactly the target of 182), 48 Extrovermectin, 47 anti-pain creams, 7 Medical-Grade Wines, and Polka Pop failing at both milestones.
- *Free places:* 5 wines (#9), 4 star pops (#6), 942 vinyl ore (#10), 3 cutlasses, 2 anti-freeze creams (#8).
- *Snapshot costs:* all nine top-ten rows, and the first-place rows I could price. The Finery range, the 13,460 garment limit and the 170,000 for one of each Choir product also follow.
- *Round 9 dispositions 1 to 4 and 8:* done.

## Findings

1. **Minor: "do not store new ranks" does not survive placing the items (6.2).** The plan tells Sacha to place velcro ore, cardboard ore and the Choir equipment by hand without storing their ranks. Three normal actions store them:
   - Any `dc` command that names an item. After most commands, `dcCommand` ends in `dcRankings`, which looks up an unknown item. That includes `dc addall`.
   - The next bare `dc refresh`. It covers everything in the case and takes items never looked up first (`dcMuseumRotationKey` returns 0). Follow-up 1 ("recheck stock and ranks") invites it.
   - The daily report. `smmDTMuseumReport` looks up as many as 10 items that gained copies that day, lowest item number first. In December it never got past item 1442, so this is unlikely.

   Once stored, cardboard and velcro are open to purchase toward first place, about 950,000 and 2.3 million, which the rule rejects. Both quotes equal their averages, so only mall supply might stop it.
   *Fix:* add these items to the #579 list too. Until it works, place them through the Display Case page or KoLmafia's `display put`, and run no `dc` or `museumroute` command on them and no bare `dc refresh`.

2. **Minor: the do-not-buy list is ambiguous and leaves out anti-freeze cream (6.2).**
   - It covers "every item in the two 'sold' rows above". The exception for Breathitin and Polka Pop points to the two *table* rows. So Special Reserve Wine, prescription candy, and anti-goosebump and anti-odor creams are missed. They appear only in the bullet "Sold above the top-ten count", and all four have stored ranks. Their first places cost 0.8 to 7.3 million.
   - *Anti-freeze cream* is in no list. Two copies are to be placed, and section 3.2 and follow-up 5 try to make more, but "What the slot makes" does not say what happens to those. First place needs 24 more, about 3.6 million, so the rule says sell. It has no stored rank yet, so finding 1 applies to it too.

   Current quotes for these five are above their averages, so only copies on sale would be bought today. The risk is small.
   *Fix:* name the items in the list. Add anti-freeze cream to the "sold" bullet and to both limits.

3. **Nit: three held candies have no verdict (6.2).** The 12-05 capture had 3,442 Senior Mints, 2,738 Daffy Taffy and 1,586 Mr. Mediocrebar in inventory. The snapshot says they fail at both milestones, so rule 3 says sell, but the "Goods already held" table leaves them out. At the 100-Meat floor less 10% they are worth at most about 700,000. Daffy Taffy barely sells, so expect less.
   *Fix:* add them to "Sell all" as low priority, after checking that nothing uses them.

I found no missed untradeable placement and no verdict that I would reverse.

## Not verified

- Holdings outside the case since 12-05, and rivals' counts since the lookups.
- Whether the mall holds enough ore to fill a whole gap, which the spending step requires.
- Whether a garment's piece is random or chosen.
