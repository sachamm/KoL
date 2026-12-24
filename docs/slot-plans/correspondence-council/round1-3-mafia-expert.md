# Round 1, reviewer 3: KoLmafia and ASH

**Score: 8.1/10.** The decision and the KoLmafia commands are sound. The follow-up issues are not yet buildable.

**Checked and correct:** the `eudora` command, keywords and ASH functions, and the New-You quest preferences. KoLmafia re-reads the setting from the server after a switch, so `eudora("newyou")` returning true is real confirmation. The kit bank was 954 on 2026-12-05.

**Not checked:** the six wiki pages returned as 403 errors.

## Must fix

1. **Issue 1 cannot apply section 5 (-0.4).** Nothing in the scripts knows tomorrow's item-farming block, and Clover prediction is issue 5. *Fix:* issue 1 sets only the ownership default plus a manual one-day override. Move the item-farming, Clover and price rows to issue 5.

2. **Quest work is misplaced and has no mechanism (-0.4).**
   - Issue 3 reads the message in `completion.read`, phase 4, but policy rule 1 needs the quest before the phase 3 grinds.
   - Garbo fights with its own macros, so its turns cannot cast the quest skill.
   - The completion phase does not rank by turns per point. It runs in a fixed order, and `completion.locket` takes what is left.

   *Fix:* read the quest in the phase 1 task; exclude garbo; add `completion.newyou` before `completion.locket`, with its own turn cap inside `completionTurns`.

3. **Timing against the nightly run is missing (-0.3).** Rollover is 03:30 UTC and the documented run starts at 21:00 local, about half an hour later. The delivery arrives as the run opens, and any switch in that run affects the *next* night. *Fix:* say this in section 6, put the task in phase 1 (so a halted day still switches), and verify at the next run's start.

4. **Measurement has no data source (-0.3).** Deliveries do not appear in session logs: none of 21 December logs searched names a kit or a correspondence message, though kits arrived daily up to the 4th. *Fix:* issue 1 parses the day's message for item, VIP total and quest, and journals them.

5. **Existing deposit code is overlooked (-0.2).**
   - All seven affirmations already have stored rankings, so the route's `museum.deposit` step (phase 2, before garbo) can place them.
   - `dc addall` already pulls from Hagnk's and the closet. Kits lack only a stored ranking.

   *Fix:* replace issue 2 with two manual commands: `dc --dry-run addall Black and White Apron Meal Kit`, then the same without `--dry-run`. Then `dc refresh` the item so later copies are handled.

6. **Autoscend does not switch correspondents (-0.2).** The installed copy only reads the page, and does not know the Apron. Libram does switch. *Fix:* correct section 7.

7. **The ascension checklist has no correspondent entry (-0.1)**, though section 5 defers to it. *Fix:* add one to issue 4.

## Optional

- Garbo uses Keep Free Hate only when it is worth less than three PvP fights and the hippy stone is broken. By default it never will.
- Identify owned correspondents by option value (1 to 6), not by name.
