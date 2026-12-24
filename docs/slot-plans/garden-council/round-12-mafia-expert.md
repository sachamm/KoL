# Garden slot plan, round 12: KoLmafia/ASH expert

Score: 9.85/10

The garden schedule, the test night, F8 and F9 can be built as written, and both of my round 11 findings are fixed. The two findings below are both in F7's rewritten text. Neither affects F0, F8, F9 or F1.

Line numbers are from this worktree (`2940f25`). I read garbo's `garden.ts`, `freeFight/index.ts` and `dailyItems.ts` at `bb3bf55`, and KoLmafia's `ChoiceControl` and `CampgroundRequest` at `main`. Sales are from pricegun, 2026-12-24.

## Findings

### P2

**1. The spending step can buy more of an item we hold for sale, and the plan then gives two opposite rules for the bought copies (F7). Deduction 0.1.**

- **What the plan says.**
  - The portfolio "never skips a gap for its cost, and deposits what it buys in the same pass". The one exception is an item marked "sell" "while we have copies listed or sold some in the last 14 days".
  - A "sell" item is "**never deposited automatically**", and a test asks for the same.
- **What changed.** The rule I proposed in round 10 had a third condition: "we hold loose copies". Round 11's rewrite dropped it. The same rewrite made loose, unlisted copies a normal state for a "sell" item.
- **Evidence.**
  - Buying needs only five sales in 14 days (`smmSpend.ash:1513`). Listing also needs a steady market (`smmLiquidMarketSteady`, `smmDailyPolicy.ash:250`: three selling dates, and no day above 80%). So an item with bunched sales can be bought but not listed.
  - Lodestone is close to that now: 183 of its 247 sales in the last 14 full days fell on 12-21. When the 42 sales of 12-13 leave the window, that one day passes 80%.
  - Loose copies count as stock (`smmMuseumStock`, `smmMuseumPolicy.ash:104`), so the portfolio sees a smaller gap and buys only the rest.
  - After a purchase, `smmSpendDeposit` (`smmSpend.ash:953`) deposits every loose copy up to first place, not only the bought ones.
- **Effect.** Take a few loose lodestones marked "sell", none listed or sold yet. The portfolio may buy the missing copies at about 27k each, within its caps. Then one of two things happens:
  - The deposit follows, and the copies Sacha chose to sell go into the case for good.
  - "Never deposited" wins, and the Meat is spent with the place still open.
- **Fix.**
  - Restore the condition: skip an item marked "sell" while we **hold loose copies**, have some listed, or sold some in the last 14 days.
  - Say what happens otherwise: with none held, listed or recently sold, the portfolio may buy the gap, and it deposits exactly the copies it bought. That is the only automatic deposit of a "sell" item.
  - Add two tests: a "sell" item with loose copies, none listed and a bunched market is not bought; a "sell" item with no copies is bought and deposited in the same pass.

### P3

**2. Nine items in the pause table have no starting answer (F7, section 7's table). Deduction 0.05.**

- **What the plan says.** The test starts from "Sacha's answers to the questions below", and takes over from the pauses once it holds them.
- **Evidence.**
  - No question covers these eight: Egnaro berry, the Disgeist and Cornbeefadon hatchlings, statuary chunk, black rose pentacle, pristine piranha seed, black thorn key and pressed black garden rose. Their pause starts after top ten, so their next step is #1, and question 1 asks only about top ten.
  - The ninth is the immense mushroom, if question 3 is refused. Its pause then ends on "F7's answer", but it is untradeable. It has no sale price, so the test cannot give an answer.
- **Effect.** The implementer has to choose a default. If that is "keep", the first route pass deposits every loose copy toward #1, and the answer can only change after three buying days.
- **Fix.** Add one line to "Starting answer": an item no question covers starts as **sell**, and the three-day rule can change it to keep. An untradeable item is always a keep, so if question 3 is refused, immense mushrooms are deposited.

## Notes for F1, no deduction

- **Reading the page before choosing.** The current worker sets `choiceAdventure1410` first, so KoLmafia takes the choice before a script can read the page. F1 has to stop at the choice, read the page, then choose. `smmIRAdventure` already does this for the Möbius ring's choice 1562.
- **Correcting the level.** On that page KoLmafia sets its count to the larger of the page and the old count. So the executor must read the page text itself, and correct the preference after the page has loaded and before it chooses.
- **Test night.** On the morning after, compare the page with the level after the previous day's fertilizing, not with the size seen on the previous day's page. The result (not run, waiting, passed, failed) needs a setting that survives rollover.

## Round 11 findings, checked

| Round 11 finding | Result |
|---|---|
| 1. Bunched sales make an item "unsaleable" and deposit it | Fixed, by removing the automatic deposit. Finding 1 above is a side effect of that rewrite. |
| 2. garbo wore the tearaway pants, not the route | Fixed in section 4, and F1 now has the work and a test. Nothing in the repo's scripts, data or combat files uses the skill. |

## What holds up

- **R8 and the test night (new).**
  - KoLmafia's count does only go up between picks (`ChoiceControl`, case 1410), so it would hide a reset.
  - Its own page parser tells plump, bulky, giant, immense and colossal apart by text. The immense and colossal pictures are the same, and the text separates them. So "the size on the page decides" can be built.
  - The 2022-03-13 log shows the count at 11 and an immense mushroom picked, as the plan says.
  - I searched the 2020 to 2026-11-19 logs for a night under another garden with a level above 1, and found none. The night is still untested, and keeping spores overnight until the test is right.
- **`garden.close`.**
  - The three conditions exist in the code: the `goodnight` done test, `smmDSecondsToCutoff()` and the teardown flag.
  - It needs both allow lists the plan names (`kSmmDTeardownTaskIds`, `smmDCapacityLockAllowsTask`).
  - Being repeatable, it plants the night's crop again if a later garbo run has planted tall grass.
- **`smmGardenEnsureGrass()`.** All garbo starts, the overdrunk one included, go through `smmDTGarboRunFor`, so one call there covers them.
- **garbo (2.1).** `canSwapGarden`, `setupGarden`, `restoreGarden` and the rose and mushroom tasks match the text. A start in tall grass ends in tall grass. Both garbo rose settings skip the tasks the plan names.
- **Combat setup and recovery.** The interrupted-route repair is still in `smmIRPrepareRoute` and the saved settings in `smmIRRunPlan`, so the shared begin/end pair is needed. A lock from the same day still stops the route.
- **Harvest requests.** The planner's `campground.php?action=rgarden1` to `rgarden3` are the same actions KoLmafia uses.
- **F8 and F9.** The code still behaves as they describe: the gap counts stored copies, while deposits and listings take only what is in the inventory.
- **5.5.** The planner parts to remove are all in `smmGardenPlanner.ash` under the names the plan gives.
