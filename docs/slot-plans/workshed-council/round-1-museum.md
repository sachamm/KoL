# Round 1: Museum and Display Case

**Score: 7.2/10.** The train set as keeper serves the goal. The product side uses out-of-date ranks, ignores stock already owned, and misses the only untradeable workshed products.

## What I checked

I recomputed each product's standing from the stored ranks (mostly late November) and the 12-23 Display Case file. I also read the 12-05 holdings, December logs, saved prices, the Museum scripts and KoLmafia's cabinet code.

| Product | Plan or sources | Case on 12-23 | To sole #1 | Cost |
|---|---|---|---|---|
| Breathitin | #2 | 182, **#1** | 0 (buffer met) | 0 |
| anchor bomb | #5 | 51, #4 | 61 | 661,000 |
| profane parrot | #2 | 124, #2 | 17 | 73,000 |
| Fleshazole | #2 | 73, #2 | 221 | 1.96M |

These ranks assume rivals have not moved since the lookup.

## Findings

1. **Major: section 5 ignores 133 Breathitin already in Hagnk's** (12-05 capture; no later pull or sale found in the logs). All are surplus under the repository's rule. At the plan's five a day they take 27 days to sell and bring about 5.5M. New pills queue behind them, so 205,000 a day is not extra income during the test window.
   - *Fix:* recheck the stock and make selling it a separate first action, which needs no workshed change. Value test pills after that queue, then decide again whether the test is urgent. Correct "rank #2 now".

2. **Major: the untradeable products are missing.** The governor's daughter's collar, petticoats and hairpin cannot be bought. None is in the case or has a stored rank. Their outfit tattoo (`govtat`) was still reported missing on 12-23, so "tattoo and parrot done" is incomplete.
   - Each luxury garment (12,456) opens into one of the three. One garment and one hairpin were held on 12-05. If the piece is random, the other two need about 4.5 garments, or 56,000 Meat.
   - `smmTargets.ash` appears to class the pieces as `package-buy`, which would hide them from the target register.
   - *Fix:* add them to section 6 and follow-up 6: look up the ranks, complete the outfit, claim the tattoo, place the pieces, and add a line to `smm-target-sources.txt`.

3. **Major: the sale guard does not do what section 6 says.** `smmMuseumSaleQuantity` protects only the top-ten threshold, not the #1 target; `museumSafe*` covers spending. It would release every anchor bomb, Fleshazole and Extrovermectin.
   - *Fix:* say so, and require the visit and cabinet workers to place or hold copies up to the #1 target before listing any.

4. **Minor: kept products are counted like cash.** Anchor bombs need 61 to 71 more copies, or 31 to 36 visits. Until then a TakerSpace visit avoids a purchase and earns no Meat.
   - *Fix:* split section 3.2 into cash and avoided cost.

5. **Minor: a better cabinet offer may be overlooked.** Special Reserve Wine averages 23,367, against 8,968 for Extrovermectin. It is offered when the top stat buffs tie at 6 or more. Recent sales were lumpy, from 15,000 to 26,900.
   - *Fix:* add a cheap check, labelled untested: tie the buffs with flat all-stat gear and read the offer.

6. **Minor: "leaders hold 1 to 4 copies" rests on two lookups** out of six foods and drinks. The three outfit pieces and seven Hellish accessories are also tradeable.
   - *Fix:* look up all 16 before setting targets.

7. **Minor: cheap places are not listed.** The top ten needs 2 star pops (3,400), 2 cutlasses (2,900), 8 tamales (800) and 4 Medical-Grade Wines (no price). Bone broth (10,000) and spiced rum (25,000) are cheap first places.
   - *Fix:* pass these to the spending portfolio.

8. **Minor: the Asdon missile is unused.** This daily free kill takes all the monster's items, so a visit could aim it at an untradeable register target.
   - *Fix:* add it as an optional visit step.

9. **Nit: place train ores before autoselling.** Chrome is 856 short of the top ten.

## Not verified

- Holdings after 12-05 and rivals' current counts.
- Whether the garment's piece is random.
- Whether a buff tie is practical.
