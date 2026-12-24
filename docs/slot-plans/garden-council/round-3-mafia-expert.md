# Garden slot plan, round 3: KoLmafia/ASH expert

Score: 8.6/10

The schedule can now be built where the plan says, and the round 2 findings in my area are handled. The largest problem left is in F0, the step meant to need no code. Its hold setting makes the spending step buy the held items again and leave them undeposited. The other findings are small and local.

Line numbers are from this worktree. garbo is at `bb3bf55`.

## Findings

### P1

**1. `keepItem` 9999 is not a neutral hold: the spending step buys against it (sections 1, 5.2.1 and 9, F0). Deduction 0.5.**

- **Evidence.**
  - `smmMuseumStock` is the copies owned minus `smmMuseumKeep` (`smmMuseumPolicy.ash:104-108`). With a keep of 9999 it is always 0.
  - Both gap tests use that number: `smmMuseumMissing` (`smmMuseumPolicy.ash:110-112`) and `smmSpendTenGap` (`smmSpend.ash:916-920`). Every copy owned outside the case stops counting, so the gap grows to the full distance from the case count.
  - The portfolio then treats the item as a purchase, and top-ten gaps come before all first-place gaps (`smmSpend.ash:1286-1332`; `smmPortfolio.ash:18-45`). Gravel and whet stone have stored rankings and thousands of recent sales, so they pass the quote tests.
  - After a purchase, `smmSpendDeposit` moves `item_amount - keep`, which is 0 (`smmSpend.ash:922-925`, `smmMuseumPolicy.ash:168`). The copies stay in inventory, the gap stays open, and the next time the portfolio reaches the item it buys the same gap again.
  - `smmSpendPlacePrice` returns 0 while copies are still missing (`smmSpend.ash:1014-1016`), so these purchases are not recorded in c\* either.
- **Effect.** The plan's own figures for the two top-ten gaps from zero are about 1.14M and 563k. Section 9 says "Held copies wait, and nothing is lost". In fact the hold can spend that Meat for no Museum place, more than once. The colossal is safe from this, because it sells too rarely to pass `smmSpendMinSales`. Fertilizer is exposed when it is at least 20% under its average price.
- **Fix.**
  - Take gravel and whet stone out of F0's hold. The garden produces no rocks before F1, so nothing needs holding yet.
  - In F1, add a real per-item pause, for example `smm.IR.museumPause.<id>=true`. While it is set, the route and the spending step do not deposit the item, and the portfolio neither buys nor lists it. Owned copies still count as stock and can still be used. The skip in `smmSpendCrimboSellBlocked` (`smmSpend.ash:1270-1272`) is the pattern, but it covers selling only.
  - Until that exists, hold the colossal with `keepItem`. For fertilizer, either accept the deposits a little longer or ship the pause first as its own small change.
  - Test offline: a paused item with owned stock gives no deposit, no purchase and no listing.

### P2

**2. Refreshing the rose products turns on automatic deposits of items the plan wants to use (section 7, F0, F5). Deduction 0.3.**

- **Evidence.**
  - The route deposits any displayable inventory item that has a stored ranking (`smmIotmRoute.ash:74-79`), down to the default keep of one copy.
  - Statuary chunk and black thorn key have no stored ranking today, which is why they have not been deposited. F0's `dc refresh` changes that for all eleven items.
  - F1 can do the same without F0. A drop from the executor's rose fight goes through `smmMuseumRetainGains`, which looks up an item it has not seen (`smmIotmRoute.ash:418`, `smmMuseumPolicy.ash:213-219`).
- **Effect.** After the next route pass, all but one of the chunks are in the case, and the route never takes copies out. The plan needs 23 chunks for the cherub statue and more for tombstones (F5), and it needs the keys for chests. The default keep also blocks the use of a single key: `smmIRMayConsume` requires one more than the keep (`smmIotmRouteCore.ash:368-378`).
- **Fix.** In F0, get and hatch the cherub statue before any `dc refresh`. Put chunks, keys and pentacles on the pause from finding 1 before their refresh, or leave those three out of it. `keepItem` cannot do this job, because it also blocks their use. F5 sets the key's keep to 0 when the campaign is approved.

**3. Between F1 and F3 the executor would run the old mushroom rule, and before the route that rule always picks (5.1 step 4, section 10 order). Deduction 0.3.**

- **Evidence.**
  - The level rule of 5.2 is in F3, but the order is F1, F2, F4, F3. F1's step 4 already says "fertilize or pick under 5.2".
  - The only rule in the code is `smmIRGardenShouldPick`. It reads the global `smmIRGardenHorizon`, which only `smmIRGardenEvaluate` sets (`smmGardenPlanner.ash:17`, `:149`). That runs inside `smmIRPrepareRoute` (`smmIotmRoute.ash:688`), after `garden.open`.
  - With the horizon at 0, both future values are 0 and the test becomes "pick is worth at least 0" (`:111-116`, `:96-97`). It would pick at any level and throw the growth away every day.
  - The mushroom worker also returns false unless `smmIRChosenGarden` equals the planted garden (`:291`), and that global has the same problem.
- **Fix.** Move the level rule into F1 as a pure function of the level and the open gaps. It is a few lines and testable offline. F3 keeps the refresh, the storage and closet deposits, the register lines and the 5.2.1 rules. Say that the executor sets its own inputs and does not rely on the route's globals, and add a test that runs it before any route pass.

### P3

**4. An exhausted day does not plant the absence crop, contrary to 5.1. Deduction 0.1.**

- **Evidence.** 5.1 says `garden.close` joins the teardown tasks "so an exhausted day still plants an absence crop". Its condition is that `goodnight` is done or the cutoff has passed. When a critical task is exhausted earlier in the day, `goodnight` is skipped because the character is not overdrunk (`smmDailyTasks.ash:1701-1703`), and `smmDSecondsToCutoff()` is still positive. The task runs and does nothing.
- **Fix.** Add a third case: the run has skipped to teardown (`smmDTeardownOnly` without `smmDFinishOnly`). If the day is retried later, `smmGardenEnsureGrass()` replants the grass. Test it.

**5. `garden.close` also needs the capacity-lock list. Deduction 0.1.**

- **Evidence.** While the diet's liver-capacity lock is on, only the tasks named in `smmDCapacityLockAllowsTask` run (`smmDailyCore.ash:956-958`, `:990-995`). `close.outfit` had to be added both there and to the teardown list, for the same kind of cut day.
- **Fix.** Name both lists in F1. The close step changes no gear, so it is safe under the lock.

**6. garbo should be told when no rose fight is left for it (5.1 step 2 and first live check, F4, F5). Deduction 0.1.**

- **Evidence.**
  - A day-1 maze has two fights. If both are missing locket monsters, or if the fallback works the whole maze, garbo finds none. It then still plants the rose, dresses and runs one fight task with no target before it sets `_garbo_blackRoseFightsDone` (`tasks/freeFight/index.ts:1231-1268`).
  - On day-pass days a refused planting is worse. `refreshBlackRoseGardenMonsters` throws "Failed to plant the Black Rose Garden", which ends garbo's run (`resources/garden.ts:92-108`).
  - F5 says garbo's rose tasks "must be skipped" on pass days, but not how.
- **Fix.** Both tasks are controlled by two daily preferences. Set `_garbo_blackRoseFightsDone=true` when step 2 leaves no fight, and also `_garbo_roseGardenLooted=true` when the items are taken or a day pass is active. Neither needs a garbo change.

## Round 2 findings, checked

| Round 2 finding | Result |
|---|---|
| 1. `garden.grass` as a task | Fixed. One function, called by the three runners. `smmDTGarboRunFor` is the single garbo start (`smmDailyTasks.ash:1111`), including the overdrunk one (`:1247`). |
| 2. Combat setup and locket | Fixed in 5.1 and F1. The begin/end split of `smmIRRunPlan` (`smmIotmRoute.ash:693-716`, `:769-773`) is the right cut, and F4 wears the locket. |
| 3. Spade digs | Fixed. The logs agree: on ordinary days the route makes all eleven digs with the mushroom garden planted and gets pollen each time. |
| 4. Route still harvests and picks | Fixed in 5.5 and F1's tests. |
| 5. Done test and failure | Fixed. A finished task stays finished for the day (`smmDailyCore.ash:971`), so `garden.close` planting rock later does not reopen `garden.open`. Findings 4 and 5 are what is left. |
| 6. Ledger sources | Fixed. `_smm.museum.placePriceDay` already exists (`smmSpend.ash:1022`), so "whether a gap was bought that day" can be read directly. |
| 7. Held rose has no state | Fixed by `smm.IR.gardenHeld`. |

## What holds up

- **garbo (2.1).** `canSwapGarden`, `setupGarden`, `restoreGarden`, `bestHarvestSwap` and the rose and mushroom tasks do what the plan says. Starting on tall grass ends on tall grass, and a rock garden left at garbo's start is harvested.
- **Rose first.** garbo replants the rose on its own, and KoLmafia records only that the maze resets at rollover (`CampgroundRequest.parseGarden`). The first live check is the right test, and it has a workable fallback.
- **Rock.** The harvest worker refuses through `smmIRGardenShouldPick` in two places, the generator (`smmGardenPlanner.ash:258`) and the dispatcher (`:294`). 5.3 bypasses it correctly. KoLmafia reads each plot's stage from the campground page, so "read, then harvest" works.
- **Swap cap.** The sequence needs four or five of our own swaps, plus two for a mushroom retry and one at close. Ten is enough.
- **Ledger.** garbo's BEGIN and END markers are in the session log (`smmDailyTasks.ash:1153-1159`), so the split at the end of garbo's main run is readable.
- **The rest of F0.** `dc addall` moves storage and closet copies and follows `keepItem` (`dc.ash:51`, `:67-87`). `keepItem` 0 is right for the untradeable sizes and the house. `grandpa Gulrosa the Black` is the topic KoLmafia parses into `demonName15`, and it does need breathing gear.
- **Runner.** `Invoke-KolDaily.ps1` needs no garden step.
- **Issue cut.** F1 with F2 is the right first unit. The case list runs offline with the planting seam. The new test file must also be added to `ASH_TESTS` in `tests/smmdaily-tests.sh`.
