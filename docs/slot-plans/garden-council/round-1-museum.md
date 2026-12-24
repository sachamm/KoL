# Round 1: Museum and collection review

Score: 5.4/10

Method: I read the plan, its evidence pages and the policy docs. I then followed the deposit, valuation, target-register and store-stocking code (`smmMuseumPolicy.ash`, `smmIotmRoute*.ash`, `smmGardenPlanner.ash`, `dc.ash`, `smmTargets.ash`, `smmSpend.ash`, KoLUtils `smmUtils.ash`). I compared the thresholds with the local ranking store and with the public Museum pages (museum.loathers.net), read on 2026-12-24. No game request was made. Holdings are left out; where one matters, I say so without the number.

Deductions: F1 1.2, F2 1.0, F3 1.0, F4 0.4, F5 0.3, F6 0.3, F7 0.2, F8 0.1, F9 0.1 (total 4.6).

## Findings

### F1 (P1). The rock and fertilizer Meat will not arrive: the route deposits those items

**Sections:** 1, 4 ("What the plan adds"), 7, 9 (last acceptance line), 10 (F7).

**Evidence**

- `smmIRGenerateMuseumDeposits` offers every displayable inventory item with a stored ranking for deposit. `smmMuseumDepositAmount` keeps going until the case holds the strongest rival's count plus 11, however far away or costly #1 is.
- The session logs show it. Every Poké-Gro fertilizer gained in December was put in the Display Case, and none was sold. Its top-ten place was already held, and its #1 gap is thousands of copies.
- So "44,580 a day, already earned" is not Meat. Each copy adds a few hundred Meat of rank progress in place of a 14,860 sale.
- Groveling gravel, milestone and whet stone all have stored rankings, so harvested rocks take the same path. Their #1 targets are about 2,270, 100,000 and 310 copies.
- No script sells these outputs. `grep` finds no stocking rule for the rocks, the fertilizer or the colossal, and `smmIRDisposition` says the route "never sells them".
- Section 7 calls the rocks "worth their price and no more", with Meat of 26.6k a day. The first 60 to 80 copies of each are in fact worth depositing. At mall price the whole top-ten gaps cost about 1.14M (gravel, 66), 0.56M (whet stone, 63) and 0.04M (milestone, 78), all under the plan's 1.79M per milestone.

**Fix**

1. Split the rock value into two phases. Phase A, until each rock's top-ten place is held: the value is avoided purchase cost, and no Meat arrives. Phase B, after that: sale value, which needs the policy change and a selling step.
2. Widen plan item F7 from "the colossal as the example" to every garden output, with fertilizer first because it is losing the most today. Proposed rule: once top ten is held, stop depositing a tradeable item when the rest of its #1 gap costs more than one milestone (*M*), and send further copies to sale.
3. Add the missing selling step (a stock rule per item) to F7 or a new issue.
4. Move F7 to the front of the order. Until Sacha accepts it, sections 1, 4 and 7 should say "Display Case stock valued at mall price", not "Meat".
5. Measure Meat received and copies deposited separately in F3. "Rock value of at least 20k a day" would pass today with no Meat earned.

### F2 (P1). The pick rule rests on one day's c\*, which moves by more than 100 times

**Sections:** 4, 5.2 (values, break-even table, order of work), 6.

**Evidence**

- *M* is half of `smm.museum.placePrice`. `smmSpend.ash` resets that each day to twice the cost of the dearest whole gap bought that day. It measures what was bought, not a stable price for a Museum point.
- End-of-day c\* in the session logs: about 28k (12-12), 87k (12-15), 142k (12-16, unchanged until 12-21), 2.76M (12-21), 3.58M (12-23). The plan uses the highest value in that series.
- At c\* = 142k, *M* is 71k. Every break-even *n* in the table is then below 1, so the rule would never pick a small mushroom. At 3.58M it picks for weeks. The rule would flip with the previous day's shopping.
- Section 6 has no trigger for a c\* change.
- [target-register.md](../../target-register.md) says reaching top ten for unbuyable items "is the first claim on each day's resources". A cash break-even can overrule that: from zero, free-range needs 33 copies against a break-even of 18, so the table says never to do it.

**Fix**

1. For the top-ten milestones of the unbuyable sizes, use a fixed *M*: an explicit `smm.IR.museumRankValue` chosen by Sacha, or a garden setting such as the highest c\* of the last 30 days. Do not read the live c\*.
2. State the fallback if the recount leaves a top-ten gap outside the break-even. I suggest closing every small-size top-ten gap anyway, shortest total crop-days first (*k* × *n*), because of the register rule. The most it can cost from zero is 76 crop-days (33 + 12 + 15 + 16).
3. Use the break-even only for the #1 gaps.
4. Add "c\* or the chosen *M* changes" to section 6, and publish the table for at least two *M* values.

### F3 (P1). The four Black Thorn pieces are unbuyable Display Case targets, and the plan counts only their tattoo

**Sections:** 5.4, 6, 7 ("Unbuyable targets"), 10 (F5).

**Evidence**

- KoLmafia's `items.txt` gives black thorn crown, necklace, whip and sarong no trade flag, and the Museum lists collections of all four. They come only from locked chests.
- The item is under three months old, so the thresholds are very low:

| Piece | Tenth-largest collection | Copies for strict top ten | Copies to tie tenth | Largest |
|---|---|---|---|---|
| Crown | 2 | 3 | 2 | 29 |
| Necklace | 1 | 2 | 1 | 33 |
| Whip | 2 | 3 | 2 | 40 |
| Sarong | 1 | 2 | 1 | 25 |

- That is 4 top-ten milestones for 6 to 10 pieces, worth about 7.2M at the plan's own *M*. No other garden option gives as much per item.
- Section 5.4 judges the campaign only on `smm.IR.thornOutfitValue` and the tattoo. The code has the same gap: `smmIRGenerateMoreGarden` skips a chest when `thornOutfitValue` is 0 and never adds `smmMuseumProgress` for the pieces.
- Thresholds on a new item tend to rise, so waiting makes this dearer. The chest's reward split (piece or pressed rose) is still unknown.

**Fix**

1. List the four pieces in section 7 as unbuyable targets, with these thresholds.
2. In 5.4, set the go/no-go as expected cost per piece (passes, keys at about 40k, chance of a pressed rose) against *M* divided by the copies needed. At 10 pieces the campaign can spend up to about 700k a piece before it loses to the plan's own milestone value.
3. Add Museum progress to the chest's value in F5.
4. Move the census and the two-pass trial up beside F2 in the issue order. Wear one full set for the tattoo before depositing.

### F4 (P2). The house-sized mushroom is a missed unbuyable target

**Sections:** 4 (breakdown row), 5.2, 7.

**Evidence**

- `sources.md` section 1 says a colossal breaks down into 9 filets, 2 slabs **and a house-sized mushroom**. The plan's breakdown row leaves the house out and prices the colossal at 16k a day.
- The house has no trade flag and the Museum lists it: 50 collectors, largest 17, tenth-largest 3. Strict top ten needs 4 copies (3 to tie). It has no entry in the local ranking store.
- Four houses cost four colossals less the slabs they return: about 3.3M at a 1.0M colossal, which is more than *M*. The option wins when a colossal sells for less than about 630k (strict) or 780k (tie). The plan's own low-price cases (0.8M, 600k) are at or near that line.

**Fix:** add the house to sections 4, 5.2 and 7 as a fourth use of a colossal (sell, deposit, hold, break down). Run `dc refresh house-sized mushroom`, and have F4 compare the breakdown with the sale at the current price.

### F5 (P2). The target register does not track any of these unbuyable items

**Sections:** 7, 8, 10.

**Evidence**

- `smmTGAcquire` classes an untradeable IoTM product as `package-buy` when its package is tradeable, and `package-buy` items leave the register. The Better Shrooms catalog and the black rosebud are tradeable.
- The five small mushrooms, the house and the four thorn pieces are therefore all treated as obtainable with Meat. None of the ten appears in the register's daily holdings file, and `data/smm-target-sources.txt` has no line for them.
- So the acceptance check "top-ten gaps shrinking" gets no help from `targets item`, and no measured rate is recorded.

**Fix:** add ten `repeatable` lines to `data/smm-target-sources.txt` (attempts per day: 1 for the mushroom sizes) as part of F4 and F5, and add the register to section 8.

### F6 (P2). The colossal's sale value ignores the repo's own liquidity rules

**Sections:** 4 (colossal row), 5.2 (values), 9.

**Evidence**

- The route's capacity rule (`smmDailyLiquidCapacity`: 7 days at 10% of the 14-day volume) gives zero sellable colossals at a volume of 2. The logs show it: "marginal surplus sale estimate of 0 Meat".
- `smmLiquidUnitValue` gives 0.9 × average, about 82k to 86k a crop-day, not 91k to 95k.
- One colossal every 11 days is about a third of the sales the plan counted. The repo never plans on more than 25% of a market.
- F4 says "realizable colossal value" without naming a rule. With the route's rule the colossal is worth nothing, and small picks always win.

**Fix:** name `smmLiquidUnitValue` as the rule, cap sales at 25% of the observed rate (about one every 15 days), and treat the rest as held stock. Restate the row and the break-even table with that figure.

### F7 (P2). The storage claim is right for the route, but the fix already exists

**Sections:** 1, 5.2 step 2, 10 (F4).

**Evidence**

- True as far as it goes: `smmMuseumStock` counts inventory, closet and storage, while `smmMuseumDepositAmount` and the deposit generator look only at inventory. Closet copies are stranded the same way, which the plan does not say.
- "They never reach the Display Case" is too strong. `dcTransferDelta` pulls from storage, then the closet, then deposits, and `dc addall`, `dc top1` and `dc top10` all use it.
- The mismatch also distorts the pick rule. `smmMuseumProgress` counts stranded copies, so once they cover the top ten it moves on to the #1 gap while the case still shows no place.

**Fix:** make the first deposit an operator step with no code: `dc --dry-run addall <item>`, then `dc addall <item>`, for each size. Keep F4 for the route, cover closet as well as storage, and have it call the `dc` transfer helper instead of a second copy of that logic.

### F8 (P3). The copy counts leave out the one copy held back, and mix two top-ten rules

**Section:** 5.2 table.

**Evidence**

- `saveAmount` keeps one copy of an ordinary item out of the case by default, for both the route and `dc`. Reaching 33/6/5/4 in the case therefore takes 34/7/6/5 owned. For the giant that is a quarter more work.
- Equipment keeps three copies by default. The Black Thorn pieces are equipment, so the route would deposit none until more than three of a piece are owned.
- The table uses the route's strict rule (tenth + 1). The register accepts a tie at tenth, which needs one copy fewer: 32/5/4/3.
- The hold is not simply 1.5 × first place. The code uses the larger of that and first place plus the buffer. For bulky the buffer wins (27 against 26).

**Fix:** set `smm.IR.keepItem.<id>=0` for the five sizes and the four thorn pieces, say which top-ten rule the plan uses, and correct the hold sentence.

### F9 (P3). Seed packets are Display Case items too

**Sections:** 3.2, 5.1.

**Evidence:** the packets of rock, tall grass, mushroom and Thanksgarden seeds and the black garden rose are displayable. On each Museum page I checked, every listed collector has exactly one copy, so a single displayed copy ties for first.

**Fix:** note that the Thanksgarden packet, unused in the default schedule, can sit in the case and be taken out before a planned absence. Add a guard in F1 that the route never deposits the four working seeds, since the new schedule passes each through inventory every day.

## What holds up

- **Thresholds.** The top-ten and #1 counts for all five small sizes match the code's strict rule, and today's Museum pages show the same leading counts as the November store.
- **Arithmetic.** The break-even table, the 17k per deposited colossal, the 0.28 points per sale and the 1.6k a crop-day all follow from the inputs given. The "pick now or keep growing" test is correct.
- **Which mushrooms are unbuyable.** Free-range to immense are untradeable and no recipe makes them, so the scarce-item hold applies. The colossal and slab are tradeable.
- **Pick order.** Ranking by value per crop-day is the right method, and the bulky #1 gap is the right next target: at 17 copies from zero it is by far the nearest #1.
- **Diagnosis of the current code.** `smmIRGardenFutureInner` does give Museum value only to the first pick, and does price a colossal at replacement cost for a far-off #1.
- **Selling the colossal.** The proposal fits the goals (Meat buys more places than the copy does) and correctly leaves the decision with Sacha as shared policy. It is too narrow, not wrong (F1).
- **Mushroom Masquerade pieces** are quest items, so they are not Display Case targets. Treating them as a tattoo only is right.
