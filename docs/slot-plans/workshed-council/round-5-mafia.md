# Round 5: KoLmafia and ASH automation

**Score: 9.6 / 10.** The scheduler, load, visits and Crimbo test can be built and run as described, including restarts and failures. Two small gaps come from text added after round 4. The third finding is a nit.

## Checked

- **Code:** the workshed module, engine, task list, `good_night`, spending step, Museum helpers, fax code, TakerSpace worker, and the KoLmafia and garbo excerpts.
- **Logs:** the daily journals and session logs for 12-01 to 12-23.

**Confirmed**

- **Return:** the run-start hook runs before the first task for every selector, and not on a dry run.
- **Restart on day A:** today's change is used, so stage 3 skips and the visitor stays. The new resume rule closes the round 4 finding.
- **Evenings:** `goodnight` ended on 13 of 23 days, once a minute before rollover (12-11). That leaves the 12 in section 3.4.
- **Halt:** `smm.daily.halt = garbo` stops before the labyrinth, clears itself, and holds the catch-up run.
- **Pill record:** paid `adventure.php` fights only, with the cabinet installed, up to the fifth consult.
- **Zones:** The Dire Warren and the Menagerie fallback are both underground and 100% combat. The Warren has no wanderers.
- **garbo:** it never swaps without `workshed=`, but does use a visitor left in.
- **Arithmetic:** the horizon, load size, 2,200-turn trigger, fuel cost and 2.8% gap recompute.

**Round 4 dispositions** in my area (2 and 11) are done and right.

## Findings

1. **Minor: the visit by hand can lose its whole gain to the next run (section 1, follow-up 3).**
   - The text says "next morning". The game day changes at 03:30 UTC, and on 9 of 12 days checked the next `smmdaily` run began within about three hours of that.
   - The new return does not exist yet. Today's run swaps at stage 3, after 40 to 106 fights. At 245 Meat each that is 10,000 to 26,000, against a gain of about 22,000.
   - Section 5 warns about this for day B, but the hand visit does not. It also leaves out two conditions from 4.1: an unused change and 15 minutes to rollover.
   - *Fix:* add "with today's change unused and at least 15 minutes to rollover; start no `smmdaily` run until the train set is back". The scheduled task is disabled today, so this concerns runs started by hand.

2. **Minor: the Crimbo pills use only half of the sales rule set on 12-24 (section 5).**
   - The plan takes the 15% share from #169. The same decision keeps a 7-day horizon: new copies are worth their sale price only within seven days of expected sales, after existing stock (`docs/daily-spending.md`, "Expected sales").
   - Breathitin's volume is 1,404, so the scripts expect 15 sales a day and a capacity of 105. The 133 in storage exceed that. By this rule the test's six pills count at autosell, and the test loses its 50,000 to 104,000 cost.
   - The plan's "4 to 9 a day" leaves out two bulk days. That is reasonable, but it makes the capacity smaller still.
   - *Fix:* state both rates, and say that 105,000 to 160,000 assumes holding the pills for weeks, outside the 7-day rule, so Sacha decides with that in view. Selling about 34 stored pills first would bring the six inside the scripts' capacity.

3. **Nit, for follow-up 4: the load comes after the day's buying.**
   - `good_night` runs the spending step, and `close.spend` runs it again. On 2 of those 12 evenings (12-05, 12-17) that left an allowance of 0. On the others at least 395,000 remained, so few loads are lost.
   - The spending step also records the Meat from which the next day opens, so fuel bought later lowers the next day's net.
   - *Fix:* place the load between `goodnight` and `close.spend`.

## Not verified

- The mechanics labelled untested. Each has a check and a fallback.
- Supplies surviving removal, any fuel limit, prices, ranks and holdings.

**Independence:** a late text search of this folder also printed single lines from other round 5 papers, one about the hand visit. My findings were already formed, and I did not open those papers.
