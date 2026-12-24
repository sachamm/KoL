# Round 11 review: Kingdom of Loathing expert

Score: 9.8/10

Lens: game mechanics. I read the whole plan, sources.md, account-evidence.md, the round 7 to 10 dispositions and my papers from rounds 7 to 10. I also:

- listed, for every day with a mushroom visit from 2020-03 to 2026-12-23, which garden stood overnight;
- read how KoLmafia learns the mushroom level (`ChoiceControl.java` case 1410, `CampgroundRequest.java`);
- checked the round 10 changes against the saved wiki pages for grass, rock, Thanksgarden and the rose.

There is one finding. It is about a rule the plan has relied on since round 1, and my earlier papers missed it too.

## Finding

### 1. P2: nothing shows that the mushroom level survives a night under another garden, and the planned check would not notice a reset (R8; 5.1 `garden.close`; sections 8 and 9; F1, F2) — 0.2 points

**What the plan changes.** `garden.close` leaves rock planted at rollover every night. Until now garbo's `restoreGarden()` put the spores back at the end of each run.

**What the evidence covers.** R8 rests on 9 to 11 swaps a day from 12-10 to 12-19, all within one day.

- On every logged day in 2026 with a mushroom visit, the last garden planted was mushroom spores. That includes the days R8 cites.
- Since 2020 the logs show four times when another crop took over from the mushroom garden (2022-05-23, 2022-06-14, 2022-09-04 and 2023-01-03). Each time the mushroom had been picked that same day, so there was no level to lose.
- So no log shows a level above 1 going through rollover with another crop planted.

**Why it matters.** The black rose behaves in just this way: its maze survives swaps for the day, then resets at rollover (R9). The wiki is silent on the mushroom, as R8 says. The level may well survive, but the plan states it as shown.

**Why the check would miss it.** Section 9 says "the ledger records the level around each visit. One unexplained reset stops the swap". That level is KoLmafia's own count:

- The campground page shows the same `mushgarden.gif` at every level, so KoLmafia fills in the `mushroomGardenCropLevel` preference.
- At the Mushy Center it reads the real size, but keeps `Math.max(mushroomLevel, currentLevel)`. It can raise the count and never lower it.
- The existing worker's success check compares the same preference.

After a reset, the preference and the ledger would go on rising. The first sign would be a pick that gives a smaller mushroom than expected.

This has happened with a smaller error. On 2022-03-07 one visit was counted twice. On 2022-03-13 the preference said 11, and the pick gave an **immense** mushroom, not a colossal.

**What it could cost.** The first night under rock could lose the whole standing crop, up to eleven visits at 36k to 91k each. If the level reset every night, no visit would ever get past level 1. That ends the top-ten sizes and the 47k–53k a day, the slot's largest job.

**Fix**

1. **R8:** say that the level survives swaps within a day, and that a night under another garden is **unverified**.
2. **5.1 `garden.close`:** plant **mushroom spores** overnight until the test below has passed. This costs nothing after a normal night, because fresh rock has the same one day of growth in step 3 (R3). Only a missed day loses its rock.
3. **The test, one night:** at level 2 or 3, just after a pick, leave rock overnight. Next morning read the size on the Mushy Center page before choosing.
   - Same size: use rock overnight from then on.
   - Smaller: keep spores overnight for good, and set the preference to the size shown.
4. **Every visit (F1, F2):** take the level from the page, not only from the preference. The page tells levels 1 to 4, "immense" (5 to 10) and colossal ("walk around inside") apart. If the page shows less than the preference, trust the page, correct the preference and record it. Pick a colossal only when the page shows one.
5. **If the level does not survive:** an absence crop (section 6) costs the standing mushroom too. Pick it on the last day before leaving, and add the lost levels to the comparison.
6. **F1 tests:** preference 4 with a page showing 1; preference 11 with a page showing "immense" (fertilize, don't pick); test not yet passed, so close plants spores.

The schedule, the mushroom rule and the questions to Sacha stay as they are.

## Note, no points deducted

Section 4 says "the route has worn" the tearaway pants for the piranha plant on one day in December. That was garbo, on 12-17. The route has never worn them for this fight.

## What holds up

- **Growth and yields (R3 to R6).** They match the saved wiki pages: Thanksgarden 1/3/5/8/11/15 then a megacopia, rock 1–3 small, 1–3 medium, one large, and grass one patch a day to seven, then very tall.
- **Copying (section 7).** `monsters.txt` marks the piranha plant and Thanksgolem `NOCOPY` and has no such mark on the golem, gnome or ghost. The ghost is fully resistant to physical damage, as F4 says.
- **Tall grass as the daily crop.** Step 1, `smmGardenEnsureGrass()`, `garden.close` and the F1 cases now cover a missed day, as round 10's dispositions claim.
- **Plant fights.** The tearaway pants are in 5.1 with the right 50% first try. The skill costs no MP (`classskills.txt`), and the 12-17 log shows it cast on the piranha plant.
- **Fountain.** Leaving it out of the daily routine is right. Its Meat effects are +50 HP and +25 MP, or +50 initiative.
- **Drunkenness and adventures.** Both kinds of garden fight run early, sober and with adventures left. Planting needs neither, so `garden.close` works after the nightcap.
- **Absence yields.** Growth on return is the missed days plus one, and the three rows use it correctly.
- **Snow machine.** The row now says what is unknown about repeated grass patches.

## Limits

- The wiki was not queried again. I used the saved pages.
- I did not pull prices again. The figures in the finding are the plan's own.
- The logs cannot show whether the level survives the night. Only the one-night test can.
