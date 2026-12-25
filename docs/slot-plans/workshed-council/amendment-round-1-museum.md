# Amendment round 1: Museum and Display Case

**Score: 9.2 / 10.** I would approve after a few real corrections. The collection logic is sound. But the plan still blocks purchases with a workaround that the merged #579 code has replaced, and it misstates what the box's sale would buy for the Museum.

## What I checked

- Item flags in KoLmafia `items.txt` (main): all 16 products are tradeable. The black sunglasses (12414) and the opened Choir (12397) are not, and the case (12453) is.
- Museum pages, 2026-12-25. One holder has 1 pair of sunglasses, so one pair ties for #1. One holder has 1 case. Nobody displays an opened Choir. Sheolive bread runs 13/12/10, with #8 at 1. Gimp mask runs 6/5/3, with #7 at 1. Top ten for the box is 5.
- Pricegun's last 20 sales for each Choir item. Code: `smmSpend.ash`, `smmMuseumPolicy.ash`, `smmIotmRoute.ash`, `dc.ash`, `smmTargets.ash` and KoLUtils `saveAmount`.

| Figure | Plan | Mine |
|---|---|---|
| 16 singles at the latest sales | 116,000 | 110,900 |
| 16 singles at the averages | 170,000 | 168,199 |
| Block goods at the latest sales | 95,000 | 95,194 |
| Foods and drinks sold in the last 3 days | 23 | 12 |
| Sales per day of each equipment piece | 8 to 12 | about 5 to 7 (20 sales in 3 to 4 days) |
| Box / case average | 58.5M / 38.6M | 58,499,845 / 38,593,235 |

## Findings

1. **Major, 6.2 and follow-up 1: the purchase block is stale.** Commit cc7c74e2 (12-24) added `smm.IR.museumPause.<id>=buy`. `smmSpendBuyBlock` checks it on every buying path, sale copies included, and the installed scripts already have it. The plan still says #579 "is adding" the setting. Its interim `portfolioMiss` command covers only two of the 16 Choir products. The block's goods will get their ranks stored (round 9, finding 8). The step could then buy the other 14 toward first place + 11, about 2 million, before the prices settle. *Fix:* "Block with `smm.IR.museumPause.<id>=buy` (#579, merged). Set it now for everything on the do-not-buy list, all 16 Choir products (12398 to 12413) included, and before any Choir block." Drop the `portfolioMiss` test and the `rankPass` and `minDiscount` fallbacks. Keep the `keepItem` steps, because paused copies are still deposited.
2. **Major, 6.4 "What it costs": the Museum figure is mislabelled.** 1.79 million is half of `smm.museum.placePrice` (3.58M): one milestone. That is a top-ten place *or* a #1. Section 6.2 itself calls the 12-23 gaps top-ten gaps. The daily allowance already buys the cheaper gaps, so extra Meat buys at the margin or above it. *Fix:* "about 33 milestones (a top-ten place or a #1) at the marginal price of 1.79 million on 12-24, and fewer as that price rises." Delete "or more of the cheaper ones".
3. **Minor, 6.1 sunglasses row: no rule for a dropped case.** A case is 38.6 million, 55 times the line. Opening one gives up about 21 milestones for one tied #1. *Fix:* "One pair ties for #1 (Museum, 12-25). A case fails the 700,000 rule. Sell any case the attentive demon drops, unless Sacha decides to open it."
4. **Minor, 6.2 and 7: "never look up the boxed Choir" cannot be enforced.** Round 10 found that ranks get stored by themselves. A stored rank for the box (#1 has 20) or the case would let the step buy toward first place + 11. *Fix:* set `smm.IR.museumPause.12396=buy` and `smm.IR.museumPause.12453=buy` now, and keep the sentence as advice.
5. **Minor, 3.4 and follow-up 8: the block's goods need placing at once.** `saveAmount` keeps one copy of each item, so the route never places a single copy. *Fix:* "After the block, and before the run, place one of each food, drink and accessory with `display put 1 <item>`. The four Cenobite pieces wait until the tattoo is claimed."
6. **Minor, 3.4 "Markets": the sale pace is out of date.** See the table. Our 15% share is now under one copy a day of the six consumables together, and about one of each equipment piece. *Fix:* restate those figures. The conclusion that the Choir is never the keeper still holds.
7. **Nit, 6.2:** 116,000 should be about 111,000. Add a review date for the Choir pause, such as 2027-01-31 with the box. 6.4 could note that an opened Choir would still take sole #1 if it were ever cased.

## Not verified

- Whether a box sale counts as net for the daily spending cap, which decides how fast its Meat could become milestones.
- Whether `smmDiet` or another path would look up a held case or box outside cache-only mode. I read only the main paths.
- Drop rates, and locket drops.
