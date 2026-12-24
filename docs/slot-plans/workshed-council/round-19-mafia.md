# Round 19: KoLmafia and ASH review

**Score: 9.8/10.** The plan matches the code. The new block for single items works as section 6.2 says. Two small additions would make its test and its reach reliable.

## What I checked

- **Code, read again:** `smmWorksheds.ash`, the run-start hook, the known-choice exits, all of `smmSpendPortfolio` and its helpers, both other buying passes in `smmSpend.ash`, `smmMuseumPolicy.ash`, the route's deposit generator, and KoLUtils' Asdon, cabinet and Museum-spend helpers.
- **The block (round 18, row 1):**
  - *Logic:* I ported the three small functions behind `smm.spend.portfolioMiss` and ran them over eight days. `4342:99999` survives every rewrite, and the item is skipped each day. If an item already has a dated entry, the later pair wins, so appending is enough.
  - *Reach:* the skip comes before sales, whole gaps and surplus listings. The only other list-driven buying pass uses `unrestricted_buy_map.txt`, which names nothing on the do-not-buy list.
  - *Conflicts:* no other script writes the setting. Goods that rely on automatic listing (Breathitin) are rightly not blocked.
- **Stored ranks, live file of 12-23:** they agree with the plan. Polka Pop, the 39 train candies, anti-freeze cream, and velcro, cardboard, vinyl and styrofoam ore have none. The base booze, the other cabinet products and the ores left to the step have one.
- **Other round 18 rows:** the `keepItem` timing is now one rule, and it does not contradict the "need no block" list. The "place now" and "after the block" candies agree between the plan and the snapshot (six now, the rest later).
- **"If nothing uses them" (train candies):** `pr.ash` can use seven of them to lower stats in PirateRealm, but the December logs show no such use. No change needed.
- **Recomputed:** 13 bottles for one drive, and 740 fuel for today's switch after one trial drive. Choice numbers 1455, 1485, 1537 and 1643 are right.

## Findings

1. **Nit: the Polka Pop test can pass without testing anything (6.2, "A block that needs no new code").**

   The plan looks "after the next `smmdaily` run whether the entry is still there". The setting is rewritten only when the Display Case part of the spending step runs to its end. That does not happen every day: the 12-22 log has no portfolio line, and the live setting has entries dated for the 12-21 and 12-23 game days but none for 12-22. After a day like that, the entry would still be there although nothing had tested it.

   *Fix:* add "and that the log of that run has a line `Spending: portfolio selected`; otherwise look again after the next run".

   Typing the whole setting again also risks losing entries. A safer way to add one, in the gCLI, is:

   `ash set_property("smm.spend.portfolioMiss", get_property("smm.spend.portfolioMiss")+",4342:99999")`

2. **Nit: the block and the `keepItem` values exist only on the machine where they are set (6.2).**

   `docs/shared-settings.md` says that Tquilla plays on more than one machine, that `smm.spend.portfolioMiss` is local and must never be shared, and that `smm.IR.*` state is left out of the shared file. A run on another machine would therefore ignore the block. It could buy back goods being sold, or put them in the case. This machine has a session log for every day of December, so the risk is small now.

   *Fix:* add one sentence: "Both are local to one machine: set them on every machine that runs `smmdaily`, or run it only on this one until #579 works." Follow-up 1 could ask that #579's setting be shareable.

## Not verified

- The block in a live run. My check was a port of the code, not a KoLmafia run.
- Why the portfolio did not run on 12-22.
- Whether another machine is in use at present.
- Stock since 12-05, current Museum pages and prices, and the untested mechanics of section 2, which the plan labels and gates.

**Independence:** I read `dispositions.md` and the round 18 KoLmafia paper before finishing my own view, because the block came from that paper. A text search showed me single lines of other papers from rounds 1 to 18. I saw the file names of other round 19 papers but did not open them.
