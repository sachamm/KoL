# Amendment round 10: efficiency and valuation

**Score: 9.7 / 10.** I would approve after minor fixes. Every headline figure checks, and round 9's six efficiency findings are applied. Two things remain. The *Later visits* paragraph has one wrong figure. It also still describes later mornings in a way that no longer fits round 9's stop rule.

## What I checked

I fetched pricegun again, sending only item IDs (the box, the 16 products, the case, the pocket wish, the pet rock). It is still the 12-25 snapshot, with small drifts: harness average 3,738, lip coil 5,141, wish 42,834. None changes a rounded figure. I also read loathers.net ("an extra 10 meat per fight", so the bonus is flat, as the plan assumes) and the route's keep rule (`smmMuseumKeep`, `smmMuseumStock`).

| Figure | Plan | Mine |
|---|---|---|
| Block goods / costs / net | 111,000 / 62,000 / +40,000 to +50,000 | 110,900 / 61,500 to 62,000 / +38,000 to +49,000 |
| Against the wishes | at least 225,000 | 289,900 − 62,000 = 227,900 |
| Extra fight at +800% | 15,200 (13,700); 4,900 | 15,228 (13,705); 4,865 to 4,934 |
| 20 extra fights; Feel Envy cast | +175,000; +14,000 | +176,000; +14,100 |
| Keeper day | 15,000 to 30,000 | 7,100 + 9,100 = 16,200; 7,100 + 23,200 = 30,300 |
| Sunglasses, 38.6M and 15M | 4,710–5,180 / 7,100–7,200; 1,830–2,010 / 2,770–2,800 | 4,712–5,182 / 7,123–7,215; 1,831–2,014 / 2,768–2,804 |
| Box in milestones; same-day | 29 to 33; about 15 | 29.4 to 32.7; 14.7 |
| Later morning, prices halved | about +20,000 | **about +7,000** |

The 15% share is applied soundly. The block's copies and the extra fights' copies fill case gaps. Each one frees one later locket-repeat copy for sale, and the repeat with Feel Envy gives about one of each piece a day, which is our share.

## Findings

1. **Minor. 3.4 *Later visits*: the halved-price figure is wrong.** The 274,000 is 20 × 15,228 × 0.9, with no Feel Envy cast. Halved, that is 137,000 against 130,000 of costs: about +7,000, not +20,000. +20,000 only appears if two casts are added (302,000 halved is 151,000), but the +144,000 next to it leaves the casts out. *Fix:* "(about +7,000 if they halve first, or about +21,000 with two Feel Envy casts)".

2. **Minor. 3.4 *Later visits*, section 3 table, 6.4 *What opening gives*: later mornings no longer fit the stop rule.** Since round 9, the block's extra fights go on until the next fight's goods fall under about 4,900. After that, the repeats place one more copy of each piece a day. So if the extra fights ran to their stop, every overdressed fight on a later morning yields under its cost before the visit's 32,000 is counted. A later equipment morning can then never pay. The +144,000 and "a morning may beat the other visitors" hold only if the extra fights were skipped or cut short. *Fix (3.4):* "If the block's extra fights ran to their stop, a later morning cannot pay for equipment. The figures below apply only when they were skipped or cut short (item drop under +300%, a surprise under section 2, two crates, an abort), and only for the gaps left open." In the section 3 table and 6.4, add "only if the block's extra fights were skipped or cut short".

3. **Minor. 6.2 Choir bullet: three copies of each accessory sit idle.** The route keeps three of any equipment out of the case, and `smmMuseumStock` does not count them toward the gap. The plan places only the block's single copies by hand. The six accessories other than the face-knife only change the avatar, so their held copies earn nothing. Counting them toward the gap frees three repeat copies of each for sale: about 3 × 25,000 × 0.9 ≈ 67,000, once. I did not trace whether the spending step would list them later. *Fix:* "Before the block, set `smm.IR.keepItem.<id>` to 0 for the pocketwatch, poppet, swizzle stick, bib, belt and lip coil. Keep the default for the four Cenobite pieces until the tattoo is claimed."

4. **Nit. 4.1 rule 0: the per-day delay cost is stale.** "About 5,000 to 14,000 a day (section 6.4)" matches the old 0.2 to 0.5 million over five weeks. The new 0.3 to 0.6 million is about 8,000 to 17,000 a day. 6.4's "under 1% of the box" is about 1% (0.6 / 58.5). *Fix:* "about 8,000 to 17,000 a day"; "about 1% of the box". Rule 0's conclusion still stands against the Asdon's 55,000.

5. **Nit. 3.4 *Extra overdressed fights*: "about 30 to 60 fights".** The 66 cap counts the block's seven demons, so at most 59 extra fights are possible. *Fix:* "about 30 fights, up to the 59 the cap leaves".

6. **Nit. 3.4 *Then*: the block day's overdressed locket repeat.** On the block day, a repeat of the overdressed demon is just one more extra fight, and it also uses a reminiscence. *Fix:* "On the block day, keep no cast for an overdressed repeat. Let the route spend that reminiscence on another monster."

## Not verified

- Leader counts behind "15 to 31 copies a piece", which set the extra fights' exact size.
- Whether the spending step lists the three held-back copies of each equipment piece.
- Carried figures (train income, 4,600 a turn, the 22,000 visit) and the HP restoration cost over 30 to 59 fights, probably small.
