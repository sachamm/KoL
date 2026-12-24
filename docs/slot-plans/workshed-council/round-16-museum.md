# Round 16: Museum and Display Case

**Score: 9.6 / 10**

## What I checked

- I recomputed the verdicts in section 6.2 and the snapshot from the case file of 12-23, the 12-05 stock capture, stored ranks, the public Museum pages saved on 12-24, and pricegun averages fetched again today.
- I read how the spending step finds gaps, prices them and lists surplus (`smmSpend.ash`, `smmMuseumPolicy.ash`), and the sale guard in KoLUtils.
- The round 15 dispositions in my area (1, 2, 3 and 5) are in the plan. Number 3 has a side effect (finding 1).

These hold:

- **Booze:** 186,017 bottles, 6.51 million at autosell. Gin 19,670 and boxed wine 12,649 reach the top ten, giving up 688,000 and 443,000. Whiskey needs 30,052.
- **Sales:** Breathitin, groggles and Goldschlepper are past the #1 target. The Breathitin, Extrovermectin, anti-pain cream and candy heart sums agree.
- **Free places:** the twelve candies, 5 Medical-Grade Wines, 4 star pops, 942 vinyl ore.
- **First places:** anchor bombs 725,000; Finery 548,000 to 648,000 a piece; the ten Choir equipment pieces about 490,000 at the ceiling; one of each of the 16 Choir products 170,000.

## Findings

1. **Minor: setting `keepItem` on the gin and boxed wine before they are placed can make the spending step buy what is already held (6.2, "What does not wait").**

   The plan says to set `smm.IR.keepItem` above the stock for all six kinds "before any pile is placed or listed". Kept copies do not count as stock (`smmMuseumStock`), and the top-ten gap is the tenth place less the case and the stock (`smmSpendTenGap`, `smmSpend.ash:948`).

   | | Top-ten gap today | After `keepItem`, before placing | Cost at the average |
   |---|---|---|---|
   | boxed wine | 0 | 12,649 | 1.26 million |
   | gin | 0 | 19,670 | 1.97 million |

   Both have a stored rank and an average of at least 100, so the step's price limit reaches the mall minimum. It paid up to 1.79 million for single gaps from 12-20 to 12-23, so the wine is within its reach and the gin close to it. The plan also says to read the Museum pages before placing, so a `smmdaily` run can fall between the two steps. The step would then pay 1.26 million for a place that the held wine fills for 443,000.

   The other four kinds are not a problem. For vodka and tequila the setting raises the gap to about 2.7 million, which makes a purchase less likely. Whiskey averages 99.99, so its limit is 99, below the mall minimum.

   *Fix:* set `keepItem` at once for rum, vodka, whiskey and tequila. For gin and boxed wine, read the pages, place the exact numbers by hand, and set `keepItem` straight afterwards, all in one sitting with no `smmdaily` run in between. If Sacha does not agree to place them, leave their setting alone while the piles are over 10,000.

2. **Nit: two snapshot figures.**
   - *Candy brain:* the snapshot says that first place fails for every candy in its second table except Bit O' Ectoplasm. After the top-ten place (1,771 copies), candy brain needs 5,899 more to pass the leader's 7,669. At 108, which is both the average and the stored quote and the price its own row uses, that is 637,000, so it passes.
   - *Chrome ore:* tenth place on the saved page is 1,766, not 1,706. The top ten costs about 63,000 instead of 57,000. The verdict stands.

   *Fix:* correct both.

## Not verified

- Stock outside the case after 12-05.
- How many boxed wines and gins the mall lists at 100. The step skips a whole gap when it sees too few, so finding 1 is a risk and not a certainty.
- Live Museum pages. I used the copies saved earlier today.
- Most quotes. I used averages, except where a quote is named.

**Independence:** I read the round 15 Museum and KoLmafia papers and searched other papers of rounds 10 to 15 for `keepItem` only after my own recomputation. I read no other round 16 paper.
