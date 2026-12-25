# Amendment round 8: Museum and Display Case

**Score: 9.7 / 10.** I would approve after minor fixes. All four round 7 Museum dispositions are applied correctly, and every collection figure I recomputed holds. But nothing schedules the first locket repeat of the food and drink demons, so their second Display Case copies may never come. The box's completion row also has no wording for option (d).

## What I checked

- Round 7 dispositions: the two-copy top ten (6.2, 3.4 *Return*, 6.4), the appliance ties and the cube out of "Place now" and section 1, "15 to 31 copies", and the `kSmmCPackages` row (follow-up 6). All are there.
- Pricegun for 12396 to 12413 and 12453, and museum.loathers.net for the box, the opened Choir, the case, the sunglasses and five products (12-25).
- Code: `smmMuseumKeep` and `smmMuseumStock` (keepItem 99 stops case deposits), `smmMuseumPause`, `smmMuseumSpareCopies` (the diet eats no unranked or reserved copy), `dc` `top10Item`/`calcHighestGoalAmount` (keep respected), `smmTGAcquire`/`smmTGKind` (the seed line makes the sunglasses a target; leaving them out of the package map keeps them from counting as buyable), `smmIRLoot` (skips `c` drops), and `kSmmCPackages`.

| Figure | Plan | Mine |
|---|---|---|
| 16 singles, latest / average | 111,000 / 170,000 | 110,895 / 168,079 |
| Two of each, latest / average | 222,000 / 340,000 | 221,790 / 336,158 |
| Box sales 12-22 to 12-24 | 13, 56M to 59M | 13, 56.0M to 59.0M |
| Box tenth holder | 5 | 5 (#9, four tied) |
| Opened Choir, sunglasses holders | sole #1; a tie for #1 | none; one holder with 1 |
| Feel Envy all ten / Cenobite set latest | 30,900 / 5,900 | 30,929 / 5,895 |
| Sunglasses rate, 38.6M, keeper / visit | 4,710–5,180 / 7,100–7,200 | 4,709–5,178 / 7,116–7,217 |
| Two copies' place | #3 to #8 | #3 (swizzle) to #7 (Sheolive) |

## Findings

1. **Minor, 6.2 Choir bullet, 3.4 *Later visits*, follow-up 8.** The second copy of each food and drink is left to "the first locket repeat". Nothing triggers that repeat. The route values a locket fight with `smmIRLoot`, which skips type `c` drops. Demons drop no Meat. With no model row, the abdominous and boozehound demons are worth about zero to it. Follow-up 8 uses the model rows "only after the first locket repeat has shown the drops". So the route never picks either demon, and the six second copies (about 80,000 at the latest sales) wait forever under "buy a second only where no repeat will supply one". A repeat on the block's own day would also see the three-a-day caps already used, and would wrongly drop the row. *Fix (6.2 and follow-up 8):* "On a later day than the block, fight one locket repeat each of the abdominous and boozehound demons by hand or with the worker, at +234% item drop or more. Record the drops for the model rows. Place the copies as second copies. If nothing drops, buy the six second copies by hand."
2. **Minor, follow-up 6.** The box's completion row is worded only for "while #615 is open" and for (b). Under (d) the box stays held for at least five weeks after the answer. If #615 closes, the row falls back to the generic "use it by hand; the run never opens a package" (`smmCompletion.ash`, line 1542). That tells Sacha to make an irreversible 58.5 million move he has refused. *Fix:* "The Choir row never uses the generic text. Under any answer but (a) it says 'do not open' and names the answer: (b) kept boxed, recorded exception; (c) decide on 2027-01-31; (d) to be sold after 2027-01-31."
3. **Nit, 3.4 *Return*.** "which the step would otherwise buy" conflicts with 6.2: the step is paused for all 16 products, so the other copies are bought by hand. *Fix:* "which would otherwise be bought by hand (the step is paused for them, section 6.2)".
4. **Nit, 6.2 Choir bullet and 3.4 *Later visits*.** "First places wait until the leaders' counts and the prices settle" reads as if nothing moves toward first place. In fact the route places repeat copies up to first place plus 11 once a rank is stored, since the pause stops only buying. The keepItem-and-list step for food and drink copies past first place is written only in 6.3 step 2, for the shut box, but the same repeats happen if the box is opened. *Fix:* "Buying toward first places waits...; the route still places repeat copies toward them. Once a food's or drink's first place is held, set `smm.IR.keepItem.<id>` above the count held and list later copies by hand (as in 6.3 step 2), whichever way the box goes."

## Not verified

- How the wiki shows ties: its pages refuse automated fetches.
- Holdings since 12-05. The 12-06 Manhabbadon and the 12-10 Sheolive bread came from a post-battle effect, and no later log line shows either used or sold.
- Whether garbo or KoLmafia itself ever autosells or uses a black sunglasses case. Nothing in this repository does.
- The pricegun volume window behind "21 sales in about three weeks". The listed sales run from 12-10 to 12-23, including four at 14 to 15 million on 12-20.
