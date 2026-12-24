# Round 2: KoLmafia and ASH automation

**Score: 8.8 / 10.** The scheduler, Asdon load, visits and Crimbo test can all be built as described. Failure paths and one wrong count remain.

## Checked

- **Code:** the workshed, `smmdaily`, spending and labyrinth scripts, KoLUtils' Asdon helpers, and the KoLmafia, garbo and libram excerpts.
- **Logs:** journals and session logs for 12-01 to 12-23, recounted.
- **Confirmed:**
  - The run-start hook runs before every selector, and never on a dry run. No fight came before the run on the 12 days I counted.
  - 42 to 106 fights precede the `workshed` task on full days.
  - No encounter followed a finished `goodnight` on 11 days checked.
  - Veins are visited by position, so a consult fits between any two.
- **Round 1 dispositions** in my area are in the plan. 11 and 12 are incomplete (findings 1 to 3).

## Findings

1. **Minor: "a day that ends without `goodnight` (5 of 23)" is the wrong count.**
   - Five days never *started* it (12-01, 02, 04, 06, 22). Five more started it and recorded no end (12-03, 08, 10, 12, 16). On 12-11 it ended about a minute before rollover.
   - The plan's conditions therefore held on 12 of 23 evenings. Walking those dates gives 9 visits, about four in ten days, not five.
   - Loading to 3,000 when under 1,200 remain makes about every second visit an Asdon load. Two others in ten days are worth about 4,000 a day, not 7,000.
   - *Fix:* correct the count and section 3.2. Run the install from the closing phase once the nightcap is in and `goodnight` has finished or failed for the day.

2. **Minor: the backstop still uses the unsafe switch.** Section 4.1 says `smmWorkshedSwitch` buys, drives and aborts, then keeps the stage 3 task that calls it. After a partial load under 600 turns it buys fuel or aborts the run. If a TakerSpace delivery cannot be confirmed, the TakerSpace stays in all day.
   - *Fix:* the stage 3 task and `smmUnrestricted.ash` call the same safe return.

3. **Minor: the return does not cover a used change.** `smmdaily` is sometimes run again after `goodnight` (three times on 12-05). That run would find the visitor installed that evening, be refused the train set, and could log a missed return, which the stop rule counts.
   - *Fix:* return only when `_workshedItemUsed` is false; otherwise do nothing. Leave any open workshed choice before installing.

4. **Minor: the Asdon can be installed with no money to load it.** `goodnight` does its budgeted buying first. The allowance left at day's end was 0 on 12-05 and 12-17 and 51 Meat on 12-01, though ample on most days. The visit would use two changes and load nothing.
   - *Fix:* check the allowance and fuel quote before choosing the Asdon. If they do not cover a useful load (say 1,200 turns), take the other visitor.

5. **Minor: the modifier check cannot test the assumption.** `meat_drop_modifier()` adds up KoLmafia's own data, so it rises by 50 whenever the effect is active, whatever the game pays.
   - *Fix:* call it a presence check. For payment, compare the tourists' own Meat-drop line, divided by the recorded modifier, with and without the effect.

6. **Minor: day B of the mining test races the daily run.** The scheduled return will probably not exist by 12-30. A normal run fights in stage 2, then stage 3 installs the train set without consulting. On 15 of 23 days the run opened at about 21:00, half an hour after rollover.
   - *Fix:* start no `smmdaily` run on day B until the consult is taken. For day A, name `smm.daily.halt = garbo` as the way to stop after garbo.

7. **Nit:** the zero end of "0 to 50,000" for step 3 is unlikely: the labyrinth task fought no rooms on 12-22 or 12-23. Use 50,000.

8. **Nit:** `sources.md` cites `smmDTWorkshedDone()`, but nothing calls it.

## Not verified

- Whether labyrinth rooms count for the pill (section 5's first check covers it).
- Any limit on fuel held at once, supplies surviving removal, a late delivery, the overnight consult reset.
- Prices, which I did not recheck.
