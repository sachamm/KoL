# Round 6 review: Kingdom of Loathing expert

Score: 9.7/10

Lens: game mechanics. I read the whole plan, sources.md, account-evidence.md, the round 5 dispositions and my round 5 paper. I checked the changed mushroom rules against the archived session logs (2016 to 2026-11-19) and the live logs to 12-24, the fountain effects against KoLmafia's `modifiers.txt`, and the rose rules against the saved wiki page.

The rules in section 2 and the daily schedule are right. Both findings are in the new right-hand column of 5.2's level table. The first corrects advice I gave in round 5.

## Findings

### 1. P2: a crop at levels 6 to 10 should be finished, not picked (5.2, level table) — 0.25 points

**What the plan says.** Once breakdowns are allowed, *L* > *T* means "pick, and break down to *T*". Only level 11 is exempt. The text adds: "Growth already made is never wasted either way."

**Why that is wrong.** Levels 5 to 10 all give the same immense mushroom (R7). Picking at level 9 therefore throws away four visits of growth. Finishing always pays, by the plan's own prices:

| Level today | Extra visits to 11 | Gain per extra visit if the colossal is broken down (a house more, 217k) | Gain per extra visit if it is sold (1.0M, less the 181k breakdown) |
|---|---|---|---|
| 10 | 1 | 217k | 819k |
| 9 | 2 | 109k | 410k |
| 8 | 3 | 72k | 273k |
| 7 | 4 | 54k | 205k |
| 6 | 5 | 43k | 164k |

- Every figure in the third column beats a surplus visit (36k), and every figure in the last beats a visit to a colossal that sells (91k).
- Breaking the colossal down still gives one mushroom of size *T*, at most five visits later. It also gives a house, which is an unsold size with an open top-ten place of its own.

**When it happens.** Probably at the change-over. The crop stood at 4 after the 12-23 visit, and today's planner, like the left column, mostly keeps growing toward a colossal. If F7's question 3 is answered while the crop is at 6 to 10, the right column picks it the next day. The same happens when a ranking refresh reopens a gap in the middle of a colossal (step 6 of the order of work).

**Fix**

- Add to the "afterwards" column: "From level 6, fertilize to 11, whatever *T* is. Then pick, and sell the colossal if none is held; otherwise break it down to *T*."
- Limit "pick, and break down to *T*" to levels up to 5.
- Correct the "never wasted" sentence.
- Name levels 6 and 10 in F1's level-table tests.

### 2. P3: the grow-to-5 exception should cover plump and free-range too (5.2, level table) — 0.05 points

**Evidence.** While slabs are still wanted, one immense mushroom supplies two slabs and any one smaller size in five visits. Growing the size and the slabs separately costs more:

| Size wanted | Visits for the size alone, plus its slabs at 2.5 visits each | Through an immense | Saved |
|---|---|---|---|
| Bulky | 3 + 5 | 5 | 3 |
| Plump | 2 + 5 | 5 | 2 |
| Giant | 4 + 2.5 | 5 | 1.5 |
| Free-range | 1 + 5 | 5 | 1 |

The plan applies the exception only to giant and bulky. If owned copies already close those two gaps, it grows each plump at level 2 and then grows separate immense mushrooms for the same nine slabs. The nine-slab limit caps the loss at a few visits.

**Fix:** apply the exception to every size while the nine slabs are not covered.

## What holds up

**Mushroom rules**

- **Breakdown steps (R7).** The archive has the colossal step once (2022-06-10: a house and an immense) and the plump step four times. No log shows an immense, giant or bulky being used, so "checked on first use" and the matching trigger in section 6 are the right treatment.
- **Arithmetic.** I recomputed 36.2k a surplus visit, 217k a house, the 58k–76k blend and the "quarter to 60%" of surplus visits. Four giants and three bulkies through immense do give ten slabs.
- **F0 step 4.** Immense mushrooms now stay out of the case, which removes the permanent mistake I raised in round 5.

**Other rules**

- **R1 to R6 and R8 to R13** match the sources I could read. The unknowns that matter are marked: rose growth after a harvest, pass behaviour and loam limits.
- **R9** matches the saved wiki page: the maze stays the same for the rest of the day after a swap, then resets at rollover.
- **R3** now has both archived cases, so the rock harvest no longer rests on the wiki alone.

**Schedule**

- **Order and overnight crop.** Rose, rock, mushroom, grass is right. Rock planted at close starts at zero and has one day's growth by morning. If it is uprooted for the rose, fresh rock has the same one day.
- **Drunkenness and adventures.** Both garden fights run early, behind a gate. Planting and harvesting need neither sobriety nor adventures, so `garden.close` works after the nightcap.
- **Absence table.** Growth on return is the number of missed days plus one. That gives 2 to 3 small rocks, 8, 11 or 15 cornucopias, and large rocks from six missed days, as the plan says.

**Uses I looked for and found covered or not worth adding**

- **Blood fountain.** Its cheap effects are only HP, MP and initiative, so leaving it out of the daily steps costs nothing.
- **Large rocks.** The logs show the lodestone and molehill mountain already in use, so no rock needs to grow to day 7 for them.

**Dispositions.** All three of my round 5 findings are in the plan as claimed. Finding 1 above is a fault in the rule I proposed then, not in how the author applied it.

## Limits

- The wiki was not queried again. The immense, giant and bulky breakdowns remain unconfirmed by any log.
- One search of the council folder also returned part of a line from this round's efficiency paper, about breaking down a size whose own gap is open. I did not open that paper, and I leave that point to it. Neither finding here comes from it.
