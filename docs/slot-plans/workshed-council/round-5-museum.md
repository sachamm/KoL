# Round 5: Museum and Display Case

**Score: 9.2/10.** The plan serves the Museum goal and nothing in it is unsafe. The remaining gaps are all in section 6.2.

## What I checked

I recomputed the gaps for every workshed product with a stored rank, from the 12-23 case records, the 12-05 capture and the prices in `sources.md`. I also read `smmSpend.ash`, `smmMuseumPolicy.ash` and the December spending logs. I read the round 4 Museum paper before finishing, so overlap with it is not fully independent.

Confirmed: 133 surplus Breathitin; the four kept gaps' costs, counted to sole #1; star pops and Medical-Grade Wine each reaching a tie for #6; round 4's Museum findings acted on.

## Findings

1. **Minor: two of the "cheap gaps to buy" are already #1.** The case file the plan used was written before the 12-23 spending step ran. The step then bought both:

   | Item | Case at the close | Stored leader |
   |---|---|---|
   | Profane eye patch | 134 | 123 |
   | Tankard of spiced rum | 283 | 272 |

   *Fix:* remove both, and correct the spiced rum rank in `sources.md`.

2. **Minor: "storing a rank is how these are handed to it" is wrong for this list.**
   - Of the nine gaps left, eight have had a rank on file since November. Only the tattoo kit lacks one.
   - The step also skips items with fewer than five recent sales (`smm.spend.minSales`). The price data shows a volume of 4 for the tattoo kit, cutlass and bone broth, and 1 for the harpoon. At those volumes a stored rank does not get them bought.
   - *Fix:* in follow-up 1, buy the thin items by hand under the usual price cap. Leave the rest to the step.

3. **Minor: the scripts buy to the leader plus 11, not to sole #1.** `smmMuseumGoal` adds a margin of 11, and both purchases in finding 1 stopped exactly there. The plan's costs leave it out:

   | Gap | Plan's count | With the margin |
   |---|---|---|
   | Anti-creep cream, after the stored one | 3 copies, 50,000 | 13 copies, 218,000 |
   | Sheolive bread | 5 copies, 96,000 | 15 copies, 288,000 |
   | Manhabbadon | 2 copies, 54,000 | 12 copies, 322,000 |
   | Anchor bomb | 61 copies, 661,000 | 71 copies, 769,000 (over the line) |

   Both Choir items already have ranks on file, so the step can buy them at any time.
   *Fix:* say that the keep line counts to sole #1 without the margin. Buy creams and Choir goods by hand to the count wanted, and put the two Choir items on the #579 list until then.

4. **Minor: the kept gaps are never finished.** At one or two non-Asdon visits in ten days and two bombs a visit, 61 anchor bombs take 150 to 300 days. Copies between ranks earn nothing: the next places are 3 bombs away (#3) and 10 away (#2). Section 3 counts each bomb as an avoided purchase, which is true only if the gap will really be bought.
   *Fix:* add the kept gaps (anchor bomb, tofu pop, anti-goosebump cream) to the buying list. Add the golden pet rock too: 17 copies, 330,000 at the average or 521,000 at recent sales, so it passes the line. If a gap will not be bought, sell the visit's copies.

5. **Nit: the do-not-buy rule is too wide.** It covers everything sold as surplus, including prescription candy (917,000 to #1) and anti-burn cream (1.1 million). On 12-23 the step paid 1.79 million for one gap and ended with 27.9 million of its allowance unspent. Blocking these two gives up cheaper #1 places.
   *Fix:* list only goods whose gap is far beyond that, such as Extrovermectin (10.4 million) and Special Reserve Wine (3.3 million).

I found no untradeable placement that the plan misses.

## Not verified

- Rivals' counts since the lookups, mostly from 11-23 to 11-28.
- Holdings outside the case after 12-05.
- Ranks for the Finery pieces, pizza cube, tattoo kit, anti-freeze cream, Choir box and 14 Choir products.
- Mall supply at these prices, and the text of #579.
