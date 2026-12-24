# Garden slot plan, round 1: KoLmafia/ASH expert

Score: 6.8/10

The policy is sound and its reading of garbo and KoLmafia is accurate. The deductions are for the build: section 5.1 describes one clean pass a day, but the route runs several times and the close phase sometimes runs before the day's garbo. The route's solver also cannot run a swap sequence as it stands, and the issue order would stop the mushroom visits for a while.

Line numbers are from this worktree. garbo is at `bb3bf55`, KoLmafia at `main`. Log references give behaviour only.

## Findings

### P1

**1. The rollover guard would fire in the middle of the day (5.1 step 5, section 8, F2).**

- **Evidence.** The plan puts the guard "in the `close` phase beside `close.outfit`". That task is registered `repeat` (`smmDailyTasks.ash:2449`) and runs at the end of every run that reaches the close phase, finished day or not. In the logs for 12-01..12-23, the close phase ran before the day was finished on four days. On 12-04, 12-14 and 12-19 a garbo run came after it (on 12-14 it had run three times by then, with a critical task out of attempts). On 12-11 it ran five times before `goodnight`.
- **Effect.** The guard would plant rock. The next `smmdaily run` skips `route`, because `smmDLRouteDone` reads a flag for the day (`smmDailyLegacy.ash:85-87`), so nothing plants tall grass again. garbo then starts with rock and `restoreGarden()` puts rock back, so paid fights after garbo lose their fertilizer. That fails the section 9 criterion "tall grass planted for every paid fight after the route".
- **Fix.**
  - Plant rock only when `goodnight` is done today, or rollover is inside the buffer, or last call has passed. Otherwise leave the garden alone. By 5.1's own table a missed guard costs nothing, so a strict condition is safe.
  - Make "tall grass is planted" its own small repeatable step just before `garbo` and `garbo.final`, not only the last step of the route.
  - Add tests: close phase with garbo unfinished; critical task exhausted; `goodnight` done; past last call.

**2. The route's solver cannot run the sequence harvest, mushroom, tall grass (5.1 steps 1-3, F1).**

- **Evidence.**
  - `smmIRGardenEvaluate` picks one garden, once per route call (`smmIotmRoute.ash:688`). Replans call only `smmIRGenerate` (`:764`), which never picks again.
  - `smmIRGardenGenerate` offers either one switch or the chosen garden's work, then returns (`smmGardenPlanner.ash:242-252`). `smmIRGardenDispatch` refuses work for any other garden (`:291`).
  - The solver selects actions by value, prunes low scores above 60 candidates, and orders by the `YYYY-MM` prefix (`smmIotmRoute.ash:599-603`). "Plant tall grass" has no value of its own there.
  - The loop breaks on Beaten Up, an open choice or a pending club copy (`:748-749`), or at `smm.IR.maxActions`. So "before the route ends, whether or not step 2 ran" is not guaranteed.
- **Fix.** State in 5.1 and F1 that the schedule is a fixed sequence outside the solver: a pure `smmGardenNextStep(state)` returning harvest, plant X, visit, or done, and a thin executor. Call it from its own smmdaily tasks (for example `garden.open` beside `route`, and the tall grass step from finding 1). Keep the planner for forecasts and printout, and stop it from generating `garden.switch`.

### P2

**3. "Nothing has been harvested today" has no source, and the route runs up to four times on a normal day (5.1 step 1, F2).**

- **Evidence.** KoLmafia has no harvested-today preference; `defaults.txt` has only `_mushroomGardenVisited`, `_mushroomGardenFights`, `_blackRoseGardenReset`, `_blackRoseGardenToday` and `_pokeGrowFertilizerDrops`. The planner ran two to four times on each day from 12-18 to 12-23, and seven times on 12-05 (`route`, `route.paid`, `nightcap.before`, `goodnight.adv`). As written, each later pass would plant rock again to look. The six-swap cap is per run, so it does not limit the day.
- **Fix.** Record `_smm.garden.harvested` before the first harvest request. Also set it when a fresh rock garden shows 0 growth, which covers a harvest garbo or a person made. Make the cap per day. Add a table to 5.1 saying what each later pass does: ensure tall grass, retry an owed mushroom visit, never harvest again.

**4. Step 1 throws away an absence crop (5.1 step 1, section 6).**

- **Evidence.** Section 6 plants Thanksgarden for a 4-6 day absence. On return, step 1 says "if [rock] is not [planted], and nothing has been harvested today, plant it and harvest", which replaces the 15 cornucopias unharvested. The absence also has no trigger in code: nothing tells the guard that one is planned. The same applies to a rose planted for 7 days or more, which 5.4 says the next step 1 replaces.
- **Fix.** Step 1 first harvests whatever is planted if it has growth worth more than a day-1 rock harvest, then moves on. Name the setting (for example `smm.IR.gardenAbsence=<return date>`), who sets it, and that it expires.

**5. The issue order breaks the mushroom visits (section 10).**

- **Evidence.** The order is F2 (rock and guard) before F1 (swaps). With today's planner, the guard leaves rock planted; the next route may make one change, to mushroom, and then starts a 14-day hold (`smmGardenPlanner.ash:37-42`, `:284-286`). The guard plants rock again that night, and `smmIRGardenMayChange` refuses the change back for 14 days. The mushroom visit stops.
- **Fix.** Ship F1's swap helper and schedule first or in the same change, then F2. F4's storage deposit is independent and can go first. F1 should also list what it retires: `gardenPlanEpoch` (which pins the first choice for the day, `:206-210`), the external-change check (which treats garbo's swaps as a manual change, `:152-157`), `gardenAttemptDate`, `gardenChangeDate` and the `gardenHold*` settings, plus the `iotmroute status` line that prints them (`iotmroute.ash:14`).

**6. The daily rock harvest would be refused by `smmIRGardenShouldPick` (5.1 step 1, 5.3, F2, F4).**

- **Evidence.** Both the generator (`smmGardenPlanner.ash:258`) and the worker (`:294`) ask `smmIRGardenShouldPick`. It credits Museum value to the first pick only and sale value to later ones (`:102`, `:113`). Whenever a rock's Museum value is above its sale price, waiting scores higher at ages 1 and 2, and can go on to the medium or large rocks. F4 replaces this rule for the mushroom only.
- **Fix.** F2 must say that rock is harvested at any growth, without `smmIRGardenShouldPick`, in both places. Test ages 1, 2, 3, 4 and 7 with a Museum gap present.

**7. The rocks and fertilizer will be placed in the Display Case, not sold (sections 1, 4, 7, 9, F7).**

- **Evidence.** The plan counts 26.6k a day as Meat. `smmIRGenerateMuseumDeposits` offers every inventory item with a stored ranking until the #1 target is met (`smmIotmRoute.ash:76-92`, `smmMuseumPolicy.ash:164-169`). The ranking store has entries for the small rocks. The logs show the same path taking Poké-Gro fertilizer: it was deposited on 18 days from 11-29 to 12-18. The section 9 test "rock value of at least 20k a day" would pass without a single sale.
- **Fix.** Widen F7 from the colossal to every tradeable garden output, and say which result the 26.6k assumes. Until F7 is decided, call it value at market price, not Meat. In section 9 report sold and placed copies separately.

**8. The planner has no tests to reuse (section 10).**

- **Evidence.** "The planner's tests" do not exist. `smmIRGardenEvaluate`, `smmIRGardenFuture`, `smmIRGardenShouldPick` and `smmIRGardenYield` appear in no file under `tests/`. `smmIotmRouteGuardsTest.ash:6-17` covers only the mushroom gate, the owed choice and one refused dispatch. The worker calls `use()` and `campground.php` directly, so a swap cannot run offline.
- **Fix.** Give F1 a new `smmGardenPlannerTest.ash`, added to `ASH_TESTS` in `tests/smmdaily-tests.sh`, covering the pure next-step function: rock planted or not, already harvested, gate failed, garbo left another garden, cap reached, unconfirmed swap, absence crop. Add a test seam for planting and for reading the garden, as the route already has for quotes. If new smmdaily tasks are added, update the order and mapping tests and the task table in `daily-script.md`.

**9. The ledger cannot be built as described (section 9, F3).**

- **Evidence.** The journal is one file per day (`smm-daily-<id>-<day>...txt`), so a 14-day report has no single place to read. `smm-daily-metrics-v1` has a fixed 36-column format (`smmDailyMetrics.ash:8-11`). Fertilizer drops, rose fights and "paid fights with tall grass planted" happen inside garbo, where smmdaily sees nothing.
- **Fix.** Specify a separate garden ledger file keyed by day, filled at close from `session_logs(1)` by a pure parser that follows `use 1 <seed>` lines, `[turn] zone` headers and item lines. Test it on a trimmed, anonymised log fixture.

### P3

**10. More than the rose check blocks the garbo guard (section 8).** With `garboGuarded` on, `smmGuardConsume` also refuses `use()` of a seed packet that the Museum rule reserves: the seeds are `usable`, not reusable, and one owned copy is counted as reserved unless the Museum target is already met (`smmDailyBuyGuard.ash:172-174`, `:279-300`). Five refusals in a row stop garbo (`smmDailyGarboAdapter.js:121-131`). Fix: the note should require an exemption for all garden seeds. The setting is off today.

**11. A failed mushroom visit can be retried (5.1).** The table says a skipped visit loses a growth step. On 12-18, 12-19, 12-21 and 12-22 the fight came in one route pass and the Mushy Center choice in a later one. Fix: say that `nightcap.before` plants spores again if `_mushroomGardenVisited` is still false and the character is sober, then plants tall grass.

**12. Overdrunk behaviour contradicts the route (section 6).** The table says steps 1, 3 and 5 still run when overdrunk. Today the overdrunk pass evaluates without committing (`smmIotmRoute.ash:688`) and `goodnight.adv` is such a pass. Fix: say that the overdrunk pass makes no garden change; only the guard does.

## What holds up

- **garbo (2.1).** `canSwapGarden`, `setupGarden`, `restoreGarden`, the mushroom task and the rose tasks match the source at `bb3bf55`, and the session logs show the same swaps. Starting with tall grass does end with tall grass, since `restoreGarden()` runs in garbo's cleanup.
- **The safety net.** A rock garden with growth at garbo's start is harvested by `setupGarden()`: KoLmafia lists the rock seeds with count 1 when any plot has growth.
- **Swap verification.** `use()` of any garden seed makes KoLmafia read the campground again (`UseItemRequest`), and `my_garden_type()` returns `rock` even when all plots are at 0 growth. So the check works for the guard's fresh plant too.
- **KoLmafia tracking.** `mushroomGardenCropLevel`, `_blackRoseGardenReset`, `_blackRoseGardenToday` and `_pokeGrowFertilizerDrops` behave as the plan says.
- **Crop level across swaps (R8)** and the 7 to 11 swaps a day (R2) are visible in the logs.
- **Native breakfast.** `harvestGardenSoftcore=none` stays right, and the legacy garden helpers do defer to the route.
- **The storage deposit gap (F4)** is real: `smmMuseumStock` counts closet and storage, `smmMuseumDepositAmount` only inventory.
- **The runner's emergency block** needs no garden step.
- **R3 as an open risk**, with a first-run check and a fallback, is handled properly.
