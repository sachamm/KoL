# Round 19: Museum and Display Case

**Score: 9.6 / 10**

## What I checked

- I recomputed the verdicts of section 6.2 and the snapshot from the case file of 12-23, the 12-05 stock capture, stored ranks, and the Museum pages and pricegun data saved on 12-24.
- I read the spending step, the Museum policy and the KoLUtils shop stocker.
- Round 18's Museum dispositions (1, 2 and 4) are in the plan.

These hold:

- **Free places:** gin 19,670, boxed wine 12,649, the twelve candies, wines, star pops, vinyl ore.
- **Sales:** Breathitin surplus, Extrovermectin, anti-pain creams, candy hearts.
- **Costs:** ore gaps, anchor bombs (725,000), the 16 single Choir products (170,000 at the averages), Finery.
- **The block:** `4342:99999` works as described when I read the code. `smmSpendRankDue` returns false for a future day, and `smmSpendRankMissString` writes the entry back. Nothing else writes that setting.

## Findings

1. **Minor: rum, gin and boxed wine are not safe from the spending step, and rum is exposed today (6.2 "Base booze", snapshot "Left to the step on purpose").**

   The plan leaves them unblocked because their next gap is "out of the step's reach". That is true only of whole-gap purchases. When copies are on sale (at least 20% under the average), `smmSpendGapOffer` offers a *partial* purchase: every copy found at or under the sale price, whatever the size of the gap. `smmPortfolioPlan` then cuts it to the remaining allowance. This tier also comes before all ordinary gaps.

   Rum meets that test now. Its pricegun average on 12-24 is 158, because single copies sold at 1,000 and 10,000 on 12-23. The sale price is therefore 126, and rum is listed at 100. Its rank is stored, and first place is about 3.8 million copies away.

   When the rotation reaches rum while the average is still 125 or more, the step can spend its whole remaining allowance on it. An allowance of 2.76 million (passed on 14 of 16 December days) would buy about 27,600 bottles at 100. They autosell at 35, a loss of about 1.8 million for no rank. The only other limit is the supply that `searchmall` shows. With `keepItem` at 1,000,000 the bottles are not even deposited (`smmMuseumDepositAmount` gives 0), and a purchase clears the miss, so it can repeat on the next run.

   Gin and boxed wine average 100 and are safe today, but one odd sale would expose them too.

   *Fix:*
   - Add rum (787) to the block at once, with Polka Pop.
   - Add gin (237) and boxed wine (1005) as soon as their top-ten numbers are placed.
   - Replace "out of reach" in both files with the real reason: a partial purchase on sale needs no reach.
   - Add one line for chrome, linoleum, asbestos and bubblewrap ore and cottage cheese. Their first place fails too, so block them once they reach the top ten, or accept the small risk explicitly.
   - Tell #579 that "stop at the top ten" must also stop purchases on sale.

2. **Nit: section 1 tells Sacha to start selling Polka Pop now, but section 6.2 forbids it until the block is proved.**

   *Fix:* "start selling the surplus Breathitin, and the Polka Pop once its block has held for one run (section 6.2)".

3. **Nit: the test of the block can pass without testing anything.** `smmSpendPortfolio` returns before it touches the setting when the shop cannot be refreshed, and a dry run never writes it.

   *Fix:* count the test only if that run's log has the line "Spending: portfolio selected … actions".

## Not verified

- Stock outside the case after 12-05.
- How many rum bottles are listed at 126 or less, and on which day the rotation reaches rum. I found no portfolio purchase of rum in the December logs.
- Live Museum pages and quotes, the state of #579, and the block in use.

**Independence:** I read the round 18 Museum paper and the dispositions before I finished my own checks. Finding 1 came from reading the code and is not in either. I read no other round 19 paper.
