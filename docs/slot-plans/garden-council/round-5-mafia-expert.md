# Garden slot plan, round 5: KoLmafia/ASH expert

Score: 9.7/10

The plan describes the current code and garbo correctly, and every piece can be built where it says. All five of my round 4 findings are fixed in the text. Four small gaps are left: one P2 and three P3. None changes the policy or the schedule; each is one or two sentences in section 5 or 10.

Line numbers are from this worktree (`8b1605e`). garbo was read again at `bb3bf55`, libram at `main`. I also checked the session logs from 11-24 to 12-23.

## Findings

### P2

**1. `garden.open` has no healing step, and the route's own healing now comes after it (5.1 "Fights", step 4, F1). Deduction 0.1.**

- **Evidence.**
  - Both garden fights need a third of maximum HP: the mushroom visit (`smmGardenPlanner.ash:227-229`) and the rose fights (`smmIotmRouteCore.ash:1048`).
  - Today the route heals itself with free bat-wing rests (`smmIotmRouteCore.ash:1473-1480`), then plans again and finds the visit. `garden.open` runs before `route`, and the shared begin step switches KoLmafia's recovery off (`smmIotmRoute.ash:711-713`). The hook that runs before each task restores MP only (`smmDailyGate.ash:672-687`).
  - It happens. On 3 of the 29 days with a route run (12-12, 12-17, 12-23) the first plan had neither the mushroom visit nor the locket note. Both are left out when HP is under a third; the locket note can also be missing for low MP or used-up locket fights, which do not fit those mornings. On 12-12 the route rested until it replanned with "character state changed (gate, ...)", and the next action was the visit. On 12-17 the visit only happened in `nightcap.before`.
- **Effect.** On about one morning in ten, the locket fight and the mushroom visit are skipped. The night retry covers steps 4 and 5 but not step 2, so garbo takes that rose fight, usually without the locket. The section 9 acceptance line counts only days "that passed the gate", so the ledger would not show the problem.
- **Fix.** In 5.1 and F1: if HP is under the gate or the character is Beaten Up, the executor first heals without spending Meat, then checks the gate again before steps 2 and 4. A bat-wing rest gives at most 1,000 HP, so allow a healing skill from spare MP as well (`deeds` cured 12-17 that way, with Cannelloni Cocoon). Add the test case "low HP, healing available". In section 9, count a day whose gate failed as a miss with a reason.

### P3

**2. F7's listing would still be blocked by the route's Museum hold (F7). Deduction 0.1.**

- **Evidence.**
  - Whatever a route worker gains is marked in `smm.IR.museumHold.<id>`, up to the first-place gap (`smmMuseumRetainGains`, `smmMuseumPolicy.ash:213`, called at `smmIotmRoute.ash:418`). The colossal picked on 12-20 has such a mark in the log.
  - The surplus listing subtracts that hold (`smmSpend.ash:619-624`, `smmPortfolio.ash:47-50`). The hold only shrinks when copies are deposited or first place is near (`smmMuseumHeld`, `smmMuseumPolicy.ash:151`).
  - F7 names the deposit step, the sale guard, the listing and the buy map. It does not name the hold. Its test uses fertilizer, which garbo's fights bring in, so it never has a hold.
- **Effect.** After Sacha approves selling, F7's test could pass while colossals, and rocks harvested through `smmIRExecute`, stay unlisted.
- **Fix.** Add to F7: an item the test says to sell has no Museum hold. Add a test with a colossal or gravel whose hold is set.

**3. The ledger is not written on the days that go wrong (section 9, F2). Deduction 0.05.**

- **Evidence.** The row is updated "after the day's spending step". `close.spend` is not a teardown task (`smmDailyCore.ash:473`), so it is skipped after a critical failure. It also waits for garbo (`smmDailyTasks.ash:1329`). The row's "garden at rollover" also needs `garden.close` to have run, and the plan does not say which comes first.
- **Fix.** Write the row from `close.report`, which is last in the list and runs in teardown. A ledger error must be a note only, because `close.report` is a critical task. Register `garden.close` before `close.spend`. On the next run, rebuild yesterday's row from its session log, which the parser can already do for the baseline.

**4. The route can deposit the trial's second day pass (5.4 step 2, F5, section 7's table). Deduction 0.05.**

- **Evidence.** The day pass and the key are paused only "after top ten", with `keepItem` 0. Until the case holds top ten, the route deposits every copy in the inventory (`smmMuseumPolicy.ash:164-169`, `smmIotmRoute.ash:74-90`). `route` runs right after `garden.open`, so a second pass bought on day one goes into the case that morning. F5's check covers only the moment "when a chest opens".
- **Effect.** The trial misses its second day, which the plan counts as a restart, and buys another pass. Nothing is lost from the case.
- **Fix.** Set the pause to `all` for the pass during the trial, and for the pass and the key during the campaign. Or buy each pass on the morning it is used.

## Round 4 findings, checked

| Round 4 finding | Result |
|---|---|
| 1. Shop items bought before F7 | Fixed. Cashew and all eight shop items are fully paused, and F0 step 3 no longer looks them up. |
| 2. Interrupted-route repair | Fixed. 5.1 and F1 name `smmIRPrepareRoute`, the same-day lock rule is there, and the test checks that the user's settings come back. |
| 3. Buy map keeps 200 fertilizer | Fixed. F7 lists all three rows, and the numbers match `data/unrestricted_buy_map.txt:201-202`, `:343`. |
| 4. Default keep refuses the last key | Fixed. With `keepItem` 0, `smmIRMayConsume` (`smmIotmRouteCore.ash:368-378`) allows the only key. The test holds exactly one. |
| 5. Census needed in F1 | Fixed. The daily property is in F1, and the check says what it compares. |

## What holds up

- **garbo (2.1).** All statements match the source. `_blackRoseGardenReset` is set by our own swaps too, but "Swap Garden and Harvest" still cannot fire, because garbo has no rose planted when that task is considered.
- **An empty maze does not stop garbo.** I followed this case because the first live check allows for it. The refresh returns no monsters, garbo plants the rose once, finds nothing to fight, sets `_garbo_blackRoseFightsDone` and replants grass (`tasks/freeFight/index.ts:1232-1262`). The cost is one wasted swap, so the live check is safe to run.
- **Day passes.** libram's `installed()` tests only `myGardenType() === "black_rose"`, so F5's first step is needed.
- **One hook for garbo.** Every garbo start in smmdaily goes through `smmDTGarboRunFor` (`smmDailyTasks.ash:1111`), including the last-call run and the overdrunk sink. With `route.paid` and `crimbo.labyrinth`, `smmGardenEnsureGrass()` covers the paid work that follows a missed `garden.open`.
- **Task engine.** A done test of "harvest settled and grass planted" works with the engine, which checks it before a task runs (`smmDailyCore.ash:972`). If garbo ran first, `garden.open` counts as done and the owed mushroom visit falls to `nightcap.before`, as the plan says.
- **`garden.close`.** Its three conditions, the teardown list (`:473`) and the capacity list (`:956-958`) are right. A later run the same day is safe, because the grass function plants again without a second harvest.
- **F8.** One test in `smmMuseumDepositAmount` covers the route, the spending step and `crimbo.store`; the portfolio needs its own check. `dc` commands by hand bypass it, which is what F0 and the hand-placed seed packets need.
- **Spade digs.** The dig worker only checks the last adventured zone (`smmIotmRoute.ash:314-323`), so it can run inside the executor right after the visit. The logs show the digs giving pollen there.
- **Level rule.** It is a pure function and can be tested offline. For an untradeable size the pick, deposit and gap all read the same stored ranking.
- **Steady c\*.** The day's dearest gap is already recorded, so the median needs only a short stored list. Its source, the daily plan's "7-day EMA/median", is quoted correctly.
- **Runner.** `Invoke-KolDaily.ps1` needs no change. Its emergency block only dresses for rollover.
- **Issue cut.** F8 first, then F1 with F2, is right. Each issue has a clear edge and offline tests.
