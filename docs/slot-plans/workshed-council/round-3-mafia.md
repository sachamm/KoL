# Round 3: KoLmafia and ASH automation

**Score: 9.4 / 10.** Everything in my area can be built and run as described. Three small gaps remain, each a sentence or two to fix.

## Checked

- **Code:** `smmWorksheds.ash`, the `smmdaily` engine, task list and spending scripts, `smmUnrestricted.ash`, the TakerSpace worker, the Windows runner, KoLUtils' Asdon helpers, and the KoLmafia, garbo and libram excerpts.
- **Logs:** session logs for 12-01 to 12-23, and the run logs that reached `goodnight`.
- **Confirmed:**
  - The run-start hook runs for every selector, never on a dry run, and before the first task.
  - KoLmafia sets `_workshedItemUsed` only when it replaces an appliance, and clears it daily, so "already used, do nothing" is a sound test on a rerun.
  - All of `good_night`'s own fights, and its budgeted buying, come before the proposed install.
  - In the nine run logs that show it, 2 to 33 million Meat of allowance was left after `goodnight`, so the Asdon check should rarely refuse a load.
  - `smm.daily.halt = garbo` stops after garbo even if garbo fails, clears itself, and the runner does not resume past it. The next `smmdaily run` goes on to the labyrinth, and stage 3 skips because the change is used.
  - Without `workshed=`, garbo never swaps. It would drive the Asdon and take cabinet consults, as 4.3 says.
  - Recomputed and agreed: 103 Meat an effect turn, 35,000–60,000 a day, 75,000–147,000 for a 3,000-turn load, 191 fights = 47,000.
- **Round 2 dispositions** in my area (8 to 11, 13) are in the plan and right.

## Findings

1. **Minor: an open workshed choice blocks the run before the return can act.** Section 4.1 step 2 leaves any open workshed choice, but `smmDRun` calls `smmDPreflight` before the run-start hook. Preflight refuses to start in any choice outside the known list (1324–1328 and 1646–1659). The cabinet (1455), train set (1485) and TakerSpace (1537) are not on it.
   - If a harvest or an evening install stops inside one, a rerun in the same KoLmafia session ends at preflight as an `INVARIANT` halt, which the runner does not resume.
   - An install that leaves its choice open also stops the run before the remaining closing tasks.
   - *Fix:* say in 4.1 that the install leaves its choice too, and that the three choices join `smmdaily`'s known walk-away choices, so a restart reaches the return.

2. **Minor: Cobb's Knob Treasury is a poor zone for the 11 fights.** `combats.txt` gives it 85% combat, and noncombats do not enter the record. Eleven fights take about 13 turns, or 59,000 Meat, not "up to 50,000".
   - *Fix:* name The Dire Warren: underground, 100% combat, no wanderers (`adventures.txt`, `combats.txt`). Eleven fights are then 11 turns, and the 50,000 and the 110,000–160,000 range stand. Add that free kills must be off, because a free fight is not recorded.

3. **Minor: a failed visit would mark the whole day incomplete.** The present `workshed` task reports a failure as a task problem. `smmDCompletionProblem` turns any task problem into an incomplete day, and the runner then makes a second pass.
   - *Fix:* add to 4.1 that a refused, partial or failed install or harvest is logged in the visit ledger and as a warning, never as a task problem. A failed *return* should still be reported by the stage 3 backstop.

4. **Nit: missed train fights are counted from the wrong point.** Section 9 counts "fights before the return". Fights after the install on day A are lost too, and `smmdaily` is sometimes run again after `goodnight`.
   - *Fix:* count fights from the install to the return.

5. **Nit: day B's "start no `smmdaily` run" should name the scheduled tasks.** The main one is disabled today, but `docs/daily-script.md` describes re-enabling it at 21:00, soon after rollover, with a 09:00 catch-up.
   - *Fix:* add "keep the scheduled runs disabled until the train set is back".

## Not verified

- The mechanics the plan labels untested: late delivery, overnight consult reset, supplies surviving removal, labyrinth rooms and the pill.
- Whether the game limits stored fuel or a driving effect's length. I found no limit in the code.
- Prices and Museum ranks.
