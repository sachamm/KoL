# Round 8: KoLmafia and ASH review

**Score: 9.7/10.** The plan matches what the scripts, KoLmafia and garbo do, and its follow-ups can be built safely. One small gap remains, in section 6.2.

## What I checked

I read the plan, sources and dispositions, then the code in this worktree, KoLUtils and the saved KoLmafia and garbo excerpts.

**Visits and the switch**

- `smmWorkshedSwitch` collects a pending TakerSpace delivery before it swaps, so section 1's fallback for the TakerSpace visit holds.
- After one 30-turn trial drive, `fueled_asdonmartin` asks for 20 more drives, or 740 fuel, and can abort. The warning in section 1, step 4 is right. With 600 or more turns loaded it buys nothing.
- After a visitor is installed, `_workshedItemUsed` stops any later run that day from swapping it back.
- `smmDTRunStart` runs before the first task for any selector and is skipped in dry runs.
- The preflight refuses an unknown open choice, and choices 1455, 1485 and 1537 are not on the safe list. `smmIRWalkAway` already leaves 1537 by loading the main page, which is the method the plan asks for.
- `good_night()` dresses for rollover, calls `smmSpendRun()` and then fights. The plan's order fits that.

**Crimbo test**

- `smm.daily.halt = garbo` stops the run after garbo finishes and clears itself. The scheduled runner's catch-up then holds off.
- On the resumed run, stage 3 finds the change used and leaves the cabinet in.

**Selling and placing**

- Breathitin: 171 plus the default 11 extra copies is 182, the number in the case. Every inventory copy above the operating reserve is therefore surplus that `smmSpendSurplus` can list.
- The spending step lists nothing that is short of first place, and pays at most the average for a gap that is not on sale (`smm.spend.rankCapPercent` defaults to 0). It needs five recent sales.
- No script here chews the cabinet's pills; `burnSpleen` uses only agua de vida.

**Fax:** `smmCFaxTarget` takes the first candidate a faxbot has, so asking for the vibrating demon by name is needed.

**Arithmetic recomputed and agreed:** Asdon cost and net per turn, the 3,000-turn load, the horizon, the late-return cost, the Crimbo range, the sunglasses rates in the 38.6 million row, and the 2.8% payment gap.

**Round 7 dispositions in my area** (2, 4, 5 and 6) are done and right. On row 6 the author is correct: `smmMuseumSaleQuantity` is at `smmUtils.ash:4981` in KoLUtils, and it protects the top-ten count as rule 2 says.

## Findings

1. **Minor: refreshing the ore ranks will start purchases that the plan does not mention (section 6.2, follow-up 1).**
   - Follow-up 1 refreshes the ranks of the four ores, none of which has a stored rank (sources). Section 6.2 itself warns that a stored rank can start buying.
   - `smmSpendPortfolio` considers every tradeable item with a stored rank. It buys whole gaps to the top ten first, then gaps toward first place plus 11 copies.
   - At the plan's figures that is about 33,000 for velcro, 114,000 for styrofoam and 174,000 for cardboard. Vinyl's first place, about 320,000 in the round 7 Museum paper, could follow. Each needs a quote at or below the average and room in the allowance.
   - The table only says to keep the ores. The "Pass" list leaves out vinyl, although 320,000 is under the 700,000 line.
   - *Effect:* up to about 640,000 of allowance could be spent without a stated decision. The purchases serve the Museum goal, so this is not unsafe.
   - *Fix:* add one sentence to 6.2: "Refreshing the ore ranks lets the spending step buy these gaps, which is intended: velcro, styrofoam and cardboard to the top ten, and vinyl to #1, which passes the rule. If Sacha does not want that, place the vinyl by hand and leave the ranks unread."

## Not verified

- The mechanics labelled untested. Each has a check and a fallback.
- Supplies surviving removal, any fuel limit, and current stock, prices and ranks.
- The count of about 117 fax candidates ahead of the vibrating demon, the 12 of 23 qualifying evenings, and the 40 to 106 fights before stage 3. I relied on earlier rounds for these.
