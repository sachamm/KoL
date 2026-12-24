# Round 6: KoLmafia and ASH automation

**Score: 9.4 / 10.** The scheduler, Asdon load, visits and Crimbo test can be built and run as described. One real gap remains: the daily route puts the goods the plan wants to sell into the Display Case. The second finding is a nit.

## Checked

- **Code:** the workshed module, run engine, task list, legacy tasks, `good_night`, IoTM route, Museum policy, the Asdon helpers in `smmUtils.ash`, and the KoLmafia, garbo and libram excerpts.
- **Logs:** daily journals and session logs for 12-01 to 12-23.
- I read three round 5 papers while still checking code, before settling my findings.

**Confirmed**

- **Return:** the run-start hook runs before the first task for every selector and never on a dry run. An unknown open choice stops it earlier, so the walk-away list is needed.
- **Restart on the install day:** the change is used, so stage 3 skips and the visitor stays.
- **Halt:** `smm.daily.halt = garbo` stops before the labyrinth and clears itself.
- **Asdon loaded by hand, then a run starts first:** nothing is lost except train fights. The helpers drive only when turns are short, and the switch tops up only below 600.
- **garbo:** without `workshed=` it never swaps, and at five consults it leaves the cabinet alone.
- **Cabinet:** KoLmafia records paid `adventure.php` fights only, while it is installed, up to the fifth consult. The Dire Warren and the Menagerie are underground and 100% combat.
- **Crimbo pills:** the stored #1 target with margin is 182 Breathitin, which the case already holds, so the route leaves them alone.

**Round 5 dispositions** in my area (2, 4 and 8) are done and right.

## Findings

1. **Minor: the route deposits the goods that section 6.2 says to sell.**
   - `smmIRGenerateMuseumDeposits` (`scripts/smmIotmRoute.ash`) places any inventory copy above the operating reserve when the item has a stored rank and is short of its Museum target. It ignores the sale value and whether #1 is within reach. It runs in the `route` task, stage 2.
   - *Seen in the logs:* on 12-12 it placed a Doc's Fortifying Wine with 428 still missing. Other December deposits had sale estimates of up to 178,680 Meat.
   - All four products on the "Sold" list have stored ranks and are short of #1: Extrovermectin, Special Reserve Wine, prescription candy and anti-burn cream.
   - *Effect:* the default reserve is one copy. If the 48 stored Extrovermectin are pulled to inventory, the next run can place 47, about 380,000 Meat of the planned 390,000. A cabinet visit's Extrovermectin, its only counted income (18,000), goes the same way.
   - Section 6.2 warns only that a rank can start buying. Its advice to set `smm.IR.keepItem.<id>` to 0 is the opposite of what sold goods need.
   - *Fix:* add to 6.2 and to follow-ups 1 and 5: "Before a copy to be sold reaches inventory, set `smm.IR.keepItem.<id>` above the number held, or list it in the shop before the next `smmdaily` run. Leave the rest in Hagnk's; the deposit step reads inventory only." Do the same for Breathitin if a fresh lookup shows a higher leader.

2. **Nit: "after the nightcap" is too early for a visit by hand (section 1, step 3).**
   - Overdrunk fax, Time-Spinner, locket and excess-turn fights follow the drink, and `goodnight` itself can fight. On evenings that finished, the run went on for 1 to 51 minutes after the diet's last step. Section 4.1 waits for `goodnight`; section 1 does not.
   - Little train income is at stake, but acting by hand can disturb an active run.
   - *Fix:* say "after the evening's `smmdaily` run has ended". The Asdon load in step 4 inherits this.

## Not verified

- The mechanics labelled untested. Each has a check and a fallback.
- Supplies surviving removal, any fuel limit, current stock, prices and ranks.
- That the route would place all 47 in one pass. It keeps at most 60 candidates a pass, so some could wait for a later run.
