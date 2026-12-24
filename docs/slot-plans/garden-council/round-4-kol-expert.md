# Round 4 review: Kingdom of Loathing expert

Score: 9.6/10

Lens: game mechanics. I rechecked section 2, the daily schedule, the absence table and 5.4 against:

- the saved wiki page texts (I did not contact the wiki);
- KoLmafia `main` source, data and test pages;
- garbo at `bb3bf55` and libram;
- the session logs of 2026-11-23 to 2026-12-23, counted again with a new script.

The daily schedule works in the game as written. I found one flaw in the day-pass trial and two wrong statements. None of them changes the daily schedule.

## Findings

### 1. P2: the day-pass trial can spoil its own result (R11, 5.4 step 2) — 0.2 points

**Evidence**

- Step 2 uses a pass, then plants the rose once by hand on the same day, then expects to "confirm growth on day two".
- When another garden replaces a planted rose, its maze "will be reset from scratch" after rollover (wiki *The Black Rose Garden*; R9).
- The wiki does not say whether the pass maze and the planted maze share their growth. Its page on the pass lists how pass growth is saved as an open question. KoLmafia knows only one `rosegarden` campsite action, which fits a shared maze but does not prove it.
- If they share it, planting the rose and digging it up on day one wipes the growth that day two is meant to show. The trial would then report that passes do not grow, after 54k, for the wrong reason.
- R11 lists three unknowns about passes but not this one.
- 5.1 already avoids the problem: with a pass active, the executor sets both garbo settings, so garbo never plants the rose. Step 2 instead uses those settings only "if the game refuses".
- 5.4 skips the rose step in `garden.open` only "on trial days". The later pass days in steps 3 and 5 need the same rule, or the default schedule plants and digs up the rose every day of the campaign.

**Fix**

- Set both garbo settings on every day with an active pass, and skip the `garden.open` rose step on all of those days.
- Drop the hand planting. If the answer is still wanted, try it only after growth has been confirmed, and use one more pass the next day to see whether the growth survived.
- Add to R11's unknowns: "whether digging up a planted rose also resets the pass maze".

### 2. P3: a snow machine gives nothing for a rock harvest (section 6, section 8, sources.md section 6) — 0.1 points

**Evidence**

- The trigger row says "Each harvest also gives a snow berry and an ice harvest".
- The saved wiki page *Snow machine* says: "When any garden (**except rock garden**) is harvested, it produces 1 snow berries and 1 ice harvest."
- Rock is the plan's daily harvest, so on the default schedule the machine gives nothing. It would pay only on the return from a Thanksgarden absence, or if another crop takes over step 3.
- The *Garden* page leaves the exception out, which explains the slip. The workshed plan (#548) may rely on this row.
- The two items are worth about 7.9k together (pricegun, 2026-12-24: ice harvest 6,760, snow berries 1,108). That is enough to matter when rock is compared with a cornucopia after the price spike.

**Fix:** change the row to "Rock harvests give nothing extra; any other harvest gives one of each. No schedule change", and correct sources.md. With a snow machine installed, the first trigger row should add those two items to the other crop's side.

### 3. P3: R3 calls the 12-20 maze normal, but it had no item to take (R3) — 0.1 points

**Evidence**

- R3 says that "on 12-08 and 12-20 the maze after a pick was normal", as evidence that a mushroom pick is not a harvest.
- On 12-20 garbo opened the maze to take items and found none it could take. The account evidence page records the same day as having no item point.
- garbo took an item on 26 of the 27 days when it was free to. The one exception is this pick day. (On 11-27 and 11-30 our own guard held the rose.)
- On 12-08 the maze was normal: one item and two fights. The 11-26 pick came after the rose visit, so it says nothing.
- So the evidence is one normal day and one day short of an item. A monster blocking the item could explain the second.

This does not affect the schedule, because the pick comes after both the rose visit and the rock harvest.

**Fix:** write "12-08 was normal; on 12-20 both fights were there but no item could be taken, so this is weak evidence". Keep the mushroom visit after the rock harvest, and give this as the reason.

## What holds up

**Rules**

- **R1, R2.** My recount gives 7 to 11 swaps on each of the 29 garbo days, and none on 11-29 and 12-16. Planting returns the old packet.
- **R3, growth.** The saved *Garden* page has the rule in the words the plan uses: one day of growth if nothing was harvested today, otherwise none.
- **R4, R5.** Every rock stage and Thanksgarden yield matches the wiki. KoLmafia reads each rock plot separately, so step 3's plot check can be built.
- **R6.** The drops per day match the evidence page. The wiki lists the trigger as unknown, and the plan says what is only a pattern in the logs.
- **R7, R8.** One piranha fight on each of the 31 logged days, one visit a day, and the level rose by one per visit through all the swaps. Three picks at level 11 each reset it to 1. One pristine seed in 31 fights is right.
- **R9, R10.** Both test pages hold the fights, items and chests the plan states. The wiki also reports two monsters and two other points on a pass's first day, which matches the day-1 maze here.
- **R12, R13.** Both match their sources, and the loam unknowns are marked.

**Schedule**

- **Order.** Rose, fresh rock, mushroom, grass is right under R3. The overnight rock is lost when the rose is planted, but fresh rock has the same one day of growth.
- **Missed steps.** `smmGardenEnsureGrass()` now harvests before it plants, so round 3's lost crop is fixed.
- **Sobriety and adventures.** Both kinds of garden fight come early in the day. Planting and rock harvests need neither.
- **garbo.** With tall grass planted at its start, garbo does its rose tasks and returns to tall grass. "Swap Garden and Harvest" does not fire, because the rose is dug up again before that task is checked. Setting the two garbo properties skips exactly the tasks the plan names.
- **Absence table.** Rock or Thanksgarden planted after a harvest has one more day of growth than the days missed. All three rows are right.
- **Ascension.** The dated setting picks the mushroom before a morning fertilize can block it.
- **Level rule.** A size-*k* mushroom takes *k* visits, and no growth is thrown away.
- **Locket rates.** I count the same 14, 10 and 6 days out of 29. The rose garden ghost is immune to physical damage, and `smmConsult.ash` already switches to spells for such foes.
- **Black Thorn estimate.** 14–16 chests, passes and keys add up to the stated 1.05M–1.3M.

**Dispositions.** All five of my round 3 findings are in the plan as claimed.
