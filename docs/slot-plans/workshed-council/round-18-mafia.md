# Round 18: KoLmafia and ASH review

**Score: 9.7/10.** The slot plan itself (keeper, visits, return, Crimbo test, Asdon load) still matches the code. One remedy added in round 17 does not do what the plan expects, and one sentence contradicts another.

## What I checked

- **Code, read again:** `smmWorksheds.ash`, the run-start hook, choice and `halt` handling, the task list, `smmSpend.ash`, `smmMuseumPolicy.ash`, the Feel Envy part of `smmConsult.ash`, and KoLUtils' fuel, cabinet and Museum-spend helpers.
- **Recomputed:** after one trial drive, today's switch wants 20 more drives, or 740 fuel, as section 1 says.
- **Data:** the saved monster file, live settings and December logs (read only), and today's pricegun page for Polka Pop.
- **Round 17 dispositions in my area:**
  - *Rows 1 and 2 (list scope, split row):* done, and the same in 6.2 and the snapshot. Finding 2 is a leftover.
  - *Row 3 (Feel Envy):* right. The demon's ten pieces are ordinary 5% and 10% drops.
  - *Row 4 (`keepItem` headroom):* right.
  - *Row 5 (Polka Pop remedy):* only partly works, finding 1.

## Findings

1. **Minor: `smm.spend.rankPass = false` is the wrong brake for Polka Pop (6.2, "These do not wait").**

   - *It does not stop every purchase.* `smmSpendGapOffer` returns the sale offer before it looks at `rankPass`, and `docs/daily-spending.md` says "leaving only sales". Copies at least 20% under the average would still be bought. That is about 1,494 today, and recent sales are at 1,771, so the leak is small now. It grows if the price falls during our own sale.
   - *It stops too much.* It pauses whole-gap buying for every item until #579 is built. The portfolio, sales included, spent about 7.9 million on 12-23, and its dearest whole gap was 1.79 million. The plan does not mention this cost.
   - *It can come too late.* The route or the daily close can store the rank, and `close.spend` can use it in the same run. A check by hand between runs would miss that.

   *Fix:* block the one item before selling starts. The step skips any item whose entry in `smm.spend.portfolioMiss` is less than three days old. An entry dated far ahead never expires, and the step keeps it when it rewrites the setting (`smmSpendRankDue`, `smmSpendRankMissString`). So, with no run active, add `4342:99999`, keep the entries already there, and remove it when the #579 list works. It covers both purchase paths and needs no code. I read the code but did not run it, so confirm after the next run that the entry is still there. Keep `rankPass` only as a fallback, with its cost stated.

2. **Nit: the `keepItem` timing contradicts the "do not wait" list (6.2, "Script settings").**

   "Do this for Polka Pop now, and for the rest only once the #579 list works" also covers Yummy Tummy beans, Senior Mints, Cold Hots and Mr. Mediocrebar, which 6.2 says can be sold at once. Without `keepItem`, the route may put them in the case if a rank gets stored. They are not on the do-not-buy list, so by its test their gaps are out of the step's reach and hiding them should be safe.

   *Fix:* "Do this now for Polka Pop and those four candies, and for goods on the #579 list only once it works." Groggles and Goldschlepper are past the #1 target and need no setting.

## Not verified

- How the 7.9 million of 12-23 divides between sale copies and whole gaps.
- The current gaps of the four candies in finding 2 (taken from the snapshot).
- Stock since 12-05, current Museum pages, and the untested mechanics in section 2, which the plan labels and gates.

**Independence:** I read the round 16 and 17 KoLmafia papers after the plan and most of the code. A text search then showed me single lines from other papers of rounds 14 to 17, and one line of the round 18 IoTM paper, saying that `rankPass` exists and `false` turns it off. I had already read that code, and I did not open the paper.
