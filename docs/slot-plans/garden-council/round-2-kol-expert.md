# Round 2 review: Kingdom of Loathing expert

Score: 8.0/10

Lens: game mechanics. I checked section 2 and the schedule against:

- the saved wiki page texts behind the digest (I did not fetch the wiki again);
- KoLmafia `main`: source, data and test pages;
- garbo at `bb3bf55` and libram;
- the session logs of 2026-11-23 to 2026-12-24.

Most of section 2 is right and honest about what is unknown. One rule, R3, is stated correctly but not applied to the rose. As written, the new rock harvest may shrink or remove the rose maze that three other parts of the plan depend on.

## Findings

### 1. P1: harvesting rock first may cost the day's rose maze (R3, sections 1, 2.1, 5.1, 5.4, 7) — 1.2 points

**Evidence**

- The wiki's *Garden* page says a new crop has "one day's worth of growth if you have not harvested your crop today, or zero day's worth if you have". R3 repeats this.
- `garden.open` harvests rock in step 1 and plants the rose in step 2. garbo plants its rose later still. By R3 both plantings get **zero** days of growth.
- The plan calls garbo's rose visit "Unchanged" and relies on a day-1 maze for the locket visits, the F5 census and the "14 rose visits" acceptance test. Nothing says what a zero-day maze holds.
- The logs cannot settle it. No garden was harvested on any logged day, so every maze seen was planted with no harvest before it.
- garbo's code uses the opposite order. The comment on its harvest swap reads "only for day 1 swapping after doing black rose".
- The safety net has the same problem. If `garden.open` is missed, garbo's `setupGarden()` harvests the rock before any of its rose tasks.

Round 1's paper in this specialty approved "rock first" and missed this.

**At stake each day:** two free fights and an item point, plus the three missing locket monsters. The rock harvest is worth more than the fights and the item, but reordering may keep both.

**Fix**

1. Add the consequence to R3 and R9: a rose planted after a harvest should start at zero growth; its contents are **unverified**.
2. Make it F1's first live check. After the first rock harvest, plant the rose and read its age. The campground hover text gives "N days' growth", and KoLmafia parses it. Then list the maze's points. This costs at most one day's rose visit.
3. If the maze is smaller or missing, change the daily order to:
   - harvest first only if the planted crop is an absence crop, or rock with two or more days' growth;
   - plant the rose and open the maze, every day, not only while a monster is missing;
   - plant fresh rock, which has one day of growth because nothing has been harvested, and harvest it;
   - mushroom, then tall grass.
4. garbo's later planting should then show the same maze: the wiki quotes a bug-report reply that the maze stays the same for the rest of the day. That is untested after a harvest, so check it in the same trial.
5. Until the check is done, change "Unchanged" in section 1 and add this risk to section 9.

### 2. P2: a day pass and the planted rose exclude each other (R11, 5.4, F5) — 0.5 points

**Evidence**

- R11 says a pass is "used beside any garden". The wiki page says "Can be used alongside another garden (except for The Black Rose Garden)". With the rose installed, using a pass is refused: "You've already got a black rose garden, so this is of no use to you."
- The reverse case, planting the rose while a pass is active, is not documented. garbo does it every day. If the game refuses, `refreshBlackRoseGardenMonsters()` throws "Failed to plant the Black Rose Garden", which could stop garbo.
- The wiki lists as an open question whether pass growth needs consecutive days, lasts for the ascension, or is permanent. R11 mentions only consecutive days. The answer decides whether one missed day loses the campaign's growth.

**Fix**

- Correct R11, and add both unknowns to it.
- In F5 step 2, use the pass while another crop is planted.
- On trial days, plant the rose once by hand after the pass visit and before garbo starts. If the game refuses, garbo needs its rose tasks skipped on pass days.
- Add one skipped day to the trial after day two, or treat a missed day as a full restart in the cost estimate.

### 3. P3: the logs already answer the mushroom-pick question (R3) — 0.2 points

**Evidence**

- R3 says it is unverified whether a mushroom pick counts as a harvest.
- On 2026-12-08 the route picked a colossal. Later that day garbo planted the rose and got the normal day-1 maze: one item and two fights.
- On 2026-12-20 a pick was again followed by two fights. No item was taken that day, which a blocking monster could explain.

So a pick probably does not count as a harvest for a crop planted afterwards.

**Fix:** cite both days in R3 as evidence, not proof. It means the mushroom visit can sit anywhere in the sequence, which makes the reorder in finding 1 easier.

### 4. P3: the loam dose count depends on the same rule (5.4, R13) — 0.1 points

**Evidence:** the table says nine doses take a planted rose to full size in one day. That assumes it starts at one day of growth. After a rock harvest it would start at zero and need ten.

**Fix:** say "nine doses if nothing was harvested that day, otherwise ten", or plant the rose before the harvest on that day.

## What holds up

- **R1 and R2.** Every logged swap returned the old seed packet, and the game refused none. The two held rose plantings, 11-27 and 11-30, were smmdaily's own guard.
- **R4, R5, R7.** Rock stages, the Thanksgarden schedule and the mushroom levels match the saved wiki text and KoLmafia.
- **R6.** The wiki says any combat, even a lost one, and lists the trigger as needing research. The plan reports the logged pattern without calling it a rule.
- **R8.** The level rose through days of repeated swaps, and the 12-20 pick gave a colossal.
- **R9, R10.** KoLmafia's comment and the wiki agree on the rollover reset. The test pages show the 4-fight and 8-fight mazes as described.
- **Mushroom arithmetic (5.2).** A size-*k* mushroom takes *k* visits, and the pick rule never discards growth on an unwanted size.
- **Growth across rollover.** Rock planted after the day's harvest has one day of growth next morning. The absence table (1–2, 3–5, 6 or more missed days) is now correct.
- **Drunkenness and adventures.** The mushroom and rose fights are placed while sober with adventures left, and replanting needs neither. In 30 logged days of mushroom visits no wandering monster took the piranha plant's place.
- **Missed-step table.** Its rock yields are right. Only the effect on the rose is missing (finding 1).
- **Grandpa.** KoLmafia's quest log puts `step7` after Grandpa's rescue, so F4's code fix is right.
- **Dispositions.** Round 1's loam, fountain, blocked-chest, locket-rate, by-product and return-order findings are all in the plan as claimed.
