# Round 18: Museum and Display Case

**Score: 9.6 / 10**

## What I checked

- I recomputed the verdicts in section 6.2 and the snapshot from the case file of 12-23, the 12-05 stock capture, stored ranks, and the Museum pages and pricegun averages saved on 12-24.
- I read the spending step (`smmSpend.ash`, `smmMuseumPolicy.ash`) and its December log lines.
- The round 17 dispositions in my area (1, 2, 4, 5, 6) are in the plan.

These hold: the Breathitin, Extrovermectin, Polka Pop, anti-pain and candy heart sums; the gin, boxed wine and whiskey counts; the free places (twelve candies, wines, star pops, vinyl ore); the first-place costs that I sampled.

## Findings

1. **Minor: the 5 million limit in the do-not-buy test is too low (6.2, snapshot).**

   The plan says the step can afford gaps "under about 5 million", because it once paid 4.88 million. That is its largest purchase, not its limit. Its remaining allowance passed 5 million on 10 of the 16 days from 12-08 to 12-23, and reached 35.5 million on 12-23. That day it chose two gaps worth up to 12.6 million (3,797 worst candy) and 21.8 million (138,150 stolen sushi). Only the mall's supply stopped them.

   These goods are sold or stopped at the top ten by the plan, fail the rule at the next milestone, and are not on the list:

   | Goods | Next milestone | Cost, in millions |
   |---|---|---|
   | bubblewrap, linoleum, chrome, asbestos ore | #1 | 5.2, 6.7, 6.7, 10.7 |
   | Mr. Mediocrebar, Yummy Tummy bean, Cold Hots, Senior Mints (after selling) | top ten | 5.5, 7.1, 13.6, 13.6 |
   | jabañero gum, tamarind gum, lavender heart, Gummi-Gnauga, pixellated heart, gummi salamander | #1 | 8.1, 8.2, 7.6, 9.4, 12.9, 13.0 |

   The four ores have stored ranks, so the step can already consider them. A purchase needs every copy listed at or under the average. That is unlikely for most, but it bought 48,772 candies on 12-08.

   *Fix:* raise the limit to about 25 million, or drop it, and add these fourteen. Ask #579 for a "stop at the top ten" setting as well as a full block. Then the step can still buy the top-ten places that pass, and the ores and candies need not be bought by hand.

2. **Minor: the Polka Pop check can come too late, and its remedy is broad (6.2, "These do not wait").**

   The plan says to watch for a stored rank and then set `smm.spend.rankPass` to `false`. But the route can store a rank (`smmMuseumRetainGains`), and `close.spend` runs later in the same `smmdaily` run. The 1.94 million could be spent before anyone looks. The setting also stops every other gap bought at the average price, and it does not stop purchases of copies on sale (`smmSpendGapOffer` handles those first).

   *Fix:* block the one item before the sale starts. The step skips an item whose entry in `smm.spend.portfolioMiss` is recent (`smmSpendRankDue`), and an entry with a future day number stays there. With no script running, append `4342:30000` (today is about 20,811), and remove it once #579 works. This is untested, so confirm after the next run that the entry is still there. Otherwise, set `rankPass` to `false` before the sale, not after a rank appears.

3. **Nit: two gaps in the "Place" rows.**
   - Fourteen candies pass for the top ten with some to buy. The rule says to place the copies held; the snapshot says to "keep" them; neither row names them. Say that the six on the do-not-buy list wait for #579, and whether the other eight are placed now.
   - Only one bubblewrap ore was outside the case on 12-05. Drop it from "Place now", or say that new train ore is meant.

## Not verified

- Stock outside the case after 12-05.
- How many copies the mall lists for the gaps in finding 1.
- Live Museum pages and quotes, and the state of #579.

**Independence:** I formed findings 1 and 3 before opening the round 16 and 17 Museum papers, and finding 2 after. I read no other round 18 paper.
