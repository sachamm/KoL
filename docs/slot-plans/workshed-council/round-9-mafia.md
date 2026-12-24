# Round 9: KoLmafia and ASH review

**Score: 9.6/10.** The scheduler, the switch, the visits by hand, the Crimbo test and the selling rules match the code. The remaining gaps are where section 6.2's new verdict table meets the spending step. None is unsafe.

## What I checked

I read the plan, sources, dispositions and round 8 papers, then the workshed, spending, Museum, TakerSpace and task code and KoLUtils' sale guard. I compared them with KoLmafia's stored ranks and quotes and the 12-23 spending log.

**Confirmed**

- **Switch:** today's switch buys fuel for an Asdon with under 600 turns loaded. The `route` task (stage 2) can craft a TakerSpace delivery before stage 3 swaps it out.
- **Deposits:** the route places only items with a stored rank or a Museum hold. Polka Pop has neither, so "do not store its rank" works.
- **Breathitin:** the stored target is 171 + 11 = 182, which the case holds.
- **Verdict table:** I recomputed the ores, cottage cheese and most "buy to #1" rows. They match, except the parrot. The totals of 6.4 and 7.3 million add up.
- **Round 8, row 3** is done and right.

## Findings

1. **Minor: the 700,000 line does not bind the spending step, and its only control does not exist yet (6.2, section 10).**
   - `smmSpendPortfolio` buys toward first place plus 11 copies for any stored rank. On 12-23 it paid 1.79 million for one gap and still had 27.9 million of allowance.
   - *Choir drinks:* Manhabbadon's rank is already stored. Its quote is 12,000 against an average of 26,871, so it counts as on sale. The step may buy one copy, then up to 11 more, for about 140,000 to 260,000. The plan says to decide later. Sheolive bread is also stored and follows if its quote drops.
   - *Goods being sold:* Medical-Grade Wine, Homebodyl, Fleshazole and the anti-pain and anti-burn creams have stored ranks but are not on the do-not-buy list. The step may buy them while Sacha sells them. `keepItem` hides the held copies, so the gap only looks larger. A whole gap is unlikely to be listed, but copies at 20% off are bought singly.
   - #579, which adds the list, is open, and section 10 does not make it a prerequisite.

   *Fix:* say that the line governs held goods and purchases by hand, and that the step may go past it. Put #579 before follow-up 1's sales, and list the five goods there while they are being sold. Until then, accept the Choir purchases or remove those two stored ranks.

2. **Minor: three "buy to sole #1" rows cannot be bought under the plan's own price limits, and one is underpriced (6.2).** The step pays at most the average, and purchases by hand stop at 10% over it.

   | Item | Average | Quote 12-24 | Over |
   |---|---|---|---|
   | profane parrot | 4,292 | 30,035 (latest sale 9,499) | 600% |
   | golden pet rock | 19,405 | 30,660 | 58% |
   | tofu pop | 939 | 1,219 | 30% |

   Rule 1 uses the higher of average and quote, so the parrot gap is about 511,000, not 161,000. It still passes.
   *Fix:* mark these rows "wait until the quote is within 10% of the average, or Sacha approves the price", and correct the parrot. Purchases become about 6.8 million, of which 1.35 million waits.

3. **Nit: single Choir foods must go into the case at once (6.2).** `diet.ash` looks up and stores the Museum rank of food and drink it finds held (`smmDietLoadMuseumSpare`). Manhabbadon and Sheolive bread got theirs during the diet, on days when one dropped. A copy bought by hand and still held at the next diet can make that item a purchase candidate too.
   *Fix:* add "place each copy by hand as soon as it is bought".

## Not verified

- Mechanics labelled untested; each has a check and a fallback.
- Mall supply for any whole gap, and the parrot quote beyond KoLmafia's stored price.
- Current stock outside the case, and ranks since the stored lookups.
- The costs of the tattoo kit, the Choir equipment and the Finery.
