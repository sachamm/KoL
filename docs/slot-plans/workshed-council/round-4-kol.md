# Round 4: KoL game rules

**Score: 9.3 / 10.** The mechanics are right or labelled untested, and the round 3 fixes are in place.

## What I checked

I read the plan, sources, dispositions, code excerpts, game data and the LOATHERS Choir overview. I replayed the session logs and recomputed the main sums.

**Confirmed**

- **Change rule, Asdon, train set:** as cited. Gin and vodka give 3 adventures and autosell for 35, so about 12 Meat a fuel.
- **Cabinet:** 11 of the last 20 paid `adventure.php` fights, frozen at five consults. Tied top buffs of 6 or more give Special Reserve Wine. Choices 1455, 1485 and 1537 are right.
- **Environments:** Barf Mountain is indoor. The Dire Warren, The Old Rubee Mine and the labyrinth are underground.
- **Choir:** the break-even rates recompute (1 in 14,600, 7,600 and 5,300). Only the vibrating demon is `NOWISH`.
- **Crimbo test:** 106,000–160,000 recomputes.
- **Round 3 rows 2, 9 and 12:** done and right.

## Findings

1. **Minor: the test cannot answer its fourth check (5).** The plan reads "the wait clearing overnight" on the morning of day B. The wait is only 20 turns, and day A usually goes on much longer: 12-18 to 12-23 had 348 to 623 labyrinth turns, and the five consults take 80. The wait then runs out before rollover, so day B's consult works whether or not rollover clears it. The test would record a false pass. Ordinary cabinet visits rely on that rule, because no turns follow their evening consult.
   - **Fix:** drop check 4 from section 5. Say that at least 20 turns must pass after the fifth consult, which makes day B's Breathitin safe either way. Leave the overnight question to the first ordinary cabinet visit.

2. **Minor: The Dire Warren step needs a stop rule (5, day A step 3).** The zone's only monster, the fluffy bunny, is banished in Tquilla's ice house (`banishedMonsters`). In the logs, all 387 fights there were free Witchess copies. Another 14 visits were a turtle-taming noncombat, so "always a fight" is slightly wrong.
   - The step should still work. Search summaries say that banishing every monster in a zone brings them all back (wiki, Banishing), and that an ice-housed bunny still appears there (a forum thread). I could not open either page.
   - Leftover copies would give free fights, which do not enter the record.
   - **Fix:** say "until 11 fights have each cost a turn", start only when no copied fights are left, and check that the first paid fight is a bunny. If not, use another underground zone, such as Cobb's Knob Menagerie, Level 1 (100% combat, though wanderers can appear).

3. **Minor: the evening rules could be tested now, by hand (4.1, 10).** Section 4 starts when the labyrinth closes, and the evening checks wait for the scheduler (follow-up 3). TakerSpace and cabinet visits do not depend on Barf fights. One hand-run TakerSpace visit would show whether an install works after the nightcap and whether a late install delivers, and earn about 22,000. A cabinet visit would answer the overnight question. The +45,000 a day depends on the first answer.
   - **Fix:** add to follow-up 3: with Sacha's agreement, make one manual visit first, on evenings that do not clash with the Crimbo test.

4. **Nit: the fax fight may be free (6.3).** The first seven vibrating demons each day are free. The sources do not say whether a faxed one qualifies.
   - **Fix:** say "at most one turn".

5. **Nit: no tank limit is documented (4.1, 8).** A 3,000-turn load is 3,700 fuel. I found no cap in the code or two KoLmafia forum threads, but one user reports script errors when asking for 740 at once.
   - **Fix:** in follow-up 4, fuel and drive in batches, reading the gauge between them.

## Not verified

- Wiki and Forums of Loathing pages directly.
- What The Dire Warren gives with the bunny banished and no copies left.
- Whether installs, fuelling and consults work when overdrunk. The plan gates this.
- Whether labyrinth rooms count for the pill, and the sunglasses drop rate.
