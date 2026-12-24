# Round 7: Museum and Display Case

**Score: 9.2/10.** The plan serves the Museum goal and nothing in it is unsafe. The gaps are all in section 6.2. One is a free top-ten place from the train set's own products.

## What I checked

- I recomputed every cabinet, TakerSpace, Choir and train product from the 12-23 case file, stored ranks, the 12-05 capture, December logs and pricegun.
- I read public Museum pages: the 39 saved in round 6 and 12 today. Only item IDs were sent.
- I read the spending and Museum scripts and #579, and the earlier Museum papers after most of my own work.

**Confirmed:** 133 surplus Breathitin; star pops and Medical-Grade Wine each tie for #6; anti-freeze creams tie for #8; appliances tie for #1; Choir equipment (486,000) and Finery costs. Round 6's Museum findings were acted on.

## Findings

1. **Minor, fix first: train products already held are missed.** The plan's one line on ores and candies has no follow-up. The items below were in inventory and Hagnk's on 12-05. None is in the case or has a rank on file, so the route skips them. The December logs show no deposit or sale.

   | Item | Held | Rank if placed | Next step |
   |---|---|---|---|
   | vinyl ore | 942 | **#10, free** (next rival 230) | sole #1: 2,134 more, 320,000 |
   | velcro ore | 905 | #11 | top ten: 221 more, 33,000 |
   | styrofoam ore | 1,086 | outside | top ten: 1,135 more, 114,000; few sell |
   | cardboard ore | 1,067 | outside | top ten: 1,744 more, 174,000 |
   | Polka Pop | 791 | outside | top ten: 250 more, 470,000 |

   The train adds a few of each ore daily.
   *Fix:* add a row to the storage table. In follow-up 1, recheck stock, run `dc refresh` on the four ores, pull the Hagnk's copies and place them. Do not autosell these ores.

2. **Minor: the "goods to sell" setting would stop the Breathitin sale.** The plan sets `smm.IR.keepItem` above the number held. `smmPortfolioSurplus` subtracts that number, so the spending step would list none.
   - Breathitin does not need it: the case holds exactly the scripts' target (171 + 11), so the route deposits nothing.
   - Left alone, the step lists pulled Breathitin itself, up to a week of expected sales. That is about 100 copies now, inflated by the bulk sales of 12-21 and 12-22.

   *Fix:* use the setting only for goods short of #1, such as Extrovermectin. For Breathitin leave it unset, and pull in batches of the size wanted on sale.

3. **Minor: the gaps to be finished have no working buyer.** The step buys a whole gap only when the mall quote is at or under the average (`smm.spend.rankCapPercent` is unset, so 0). The plan buys only thin items by hand, and anchor bombs are not thin.

   | Item | Average | Quote 12-24 | Gap at the quote |
   |---|---|---|---|
   | anchor bomb | 10,836 | 11,880 | 725,000 |
   | tofu pop | 939 | 1,219 | 317,000 |
   | anti-creep cream | 16,759 | 16,861 | 51,000 |
   | anti-goosebump cream | 8,826 | 36,313 | 799,000 |

   - The step tried anchor bombs on 12-04 and bought none.
   - The goosebump average rests on 100-Meat sales from 11-09, so its gap really fails the 700,000 line. Anchor bombs are just over it.
   - By the plan's own rule, copies between ranks earn nothing, so bombs whose gap is never bought should be sold.

   *Fix:* cost gaps at the higher of average and quote. Move goosebump cream to "sold". Name the other three in follow-up 1 as purchases by hand, within the average plus 10%. If Sacha declines the anchor bombs, sell them.

4. **Nit: sell seven of the Medical-Grade Wines.** Five of the 12 secure the top ten (12 copies against 11). Sole #1 needs about 990,000 more, so the plan's rule says sell the rest: about 33,000.

5. **Nit: a free untradeable place waits on two decisions.** The hairpin held would tie for #8, but waits for the tattoo, which waits for the Artist quest and Sacha. *Fix:* place it if the quest is declined or not done by 2027-01-31.

I found no other missed untradeable placement.

## Not verified

- Holdings outside the case since 12-05.
- Mall supply for the ore gaps.
- Whether a garment's piece is random or chosen.
