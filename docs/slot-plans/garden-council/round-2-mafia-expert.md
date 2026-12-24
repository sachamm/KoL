# Garden slot plan, round 2: KoLmafia/ASH expert

Score: 8.0/10

The policy is sound, the code and garbo descriptions are accurate, and the round 1 findings in my area are really handled. What is left is in how F1 and F2 attach to smmdaily. Two points would stop an implementer who follows the text literally; the rest are small gaps in state and ownership.

Line numbers are from this worktree. garbo is at `bb3bf55`. Log references give behaviour only.

## Findings

### P2

**1. `garden.grass` cannot be one task (5.1 task table, F1). Deduction 0.5.**

- **Evidence.**
  - The plan registers one repeatable task that runs "before each task with paid fights (`route.paid`, `garbo`, `crimbo.labyrinth`, `garbo.final`)". The engine walks the task list once per run (`smmDailyCore.ash:1277`) and aborts if an id is registered twice (`:541`). `repeat` means "runs on every `run`", not "runs at several places" (`:444`).
  - The four targets sit in phases 3, 5, 5 and 6 (`smmDailyTasks.ash:2404`, `:2424`, `:2425`, `:2435`).
  - On Crimbo-order days the engine moves `route.paid` behind `crimbo.labyrinth` (`smmDailyTasks.ash:392-394`, `:408-413`). A separate row placed before it would stay behind in phase 3, because only turn-spending tasks move.
  - A row that runs whether or not its target will run would also plant grass on a rerun after `goodnight`, and `garden.close` would then plant rock again.
- **Fix.** Make it a function, not a task: `smmGardenEnsureGrass()`, called at the start of `smmDLRoutePaid` (`smmDailyLegacy.ash:66`), `smmDTGarboRunFor` (`smmDailyTasks.ash:1111`, which is every garbo start of the day) and `smmDTCrimboLabyrinth`. It then runs only when the target runs, and moves with it. F1 has two tasks, not three. The task order tests and the table in daily-script.md shrink to match.

**2. The executor's fights run outside the route's combat setup (5.1 steps 2 and 3, F1). Deduction 0.4.**

- **Evidence.**
  - `garden.open` is its own task before `route`. Today the piranha plant fight runs inside `smmIRRunPlan`, which sets the combat script `smm-iotm-route`, auto-attack, moods, recovery and the no-buy settings, takes the `smm.IR.activeEpoch` lock and restores everything afterwards (`smmIotmRoute.ash:693-716`, `:769-773`). Gear is saved and restored by `smmIRExecute` (`:394-417`). Discovery and the cleanup of an interrupted route happen in `smmIRPrepareRoute` (`:666-686`).
  - That setup is written inline in `smmIRRunPlan`, so nothing else can call it. `smmIRAdventure` itself is a bare `adv1` (`smmIotmRouteCore.ash:156-169`).
  - Step 2 also needs the locket worn. The route's loadout chooses only a familiar and its equipment (`smmIotmRouteCore.ash:686-704`). The code that wears the locket is `smmCWear` in `smmCompletion.ash:1354`, which the route files do not import.
- **Effect.** A "thin executor" that calls the existing workers would fight with whatever combat script, mood, familiar script and buying settings are active, and would not recover from an interruption the way the route does.
- **Fix.** Add to F1: split the settings block of `smmIRRunPlan` into a begin/end pair, and run each garden fight through `smmIRExecute` inside it, under the same lock and stale-gear recovery. Add to F4: wear the locket for step 2, and confirm the photograph with `get_locket_monsters()` after the fight.

### P3

**3. The spade digs would happen after the garden is uprooted (4, 5.1 steps 3 and 4). Deduction 0.2.**

- **Evidence.** The plan makes the mushroom visit the last adventure so that the route's digs follow it, and counts about 4.5k a day for them. But step 4 plants tall grass before `route` starts, so all eleven digs would be made with no mushroom garden planted. In the logs from 12-01 to 12-23, every dig in the garden's zone was made with the mushroom garden planted. Nothing shows that a dig still gives piranha pollen once it is gone. The worker checks only `lastAdventure` (`smmIotmRoute.ash:315`), so it would not notice.
- **Fix.** Either run the item digs in step 3, before step 4, or list this as unverified in section 9: check the first dig's output, and move the digs if it is not pollen.

**4. The route still harvests and picks on its own (5.5, section 8). Deduction 0.2.**

- **Evidence.** Section 5.5 removes `garden.switch`, the hold, the plan lock and the guards. It does not remove the route's `garden.harvest` and `garden.mushroom` actions (`smmGardenPlanner.ash:253-271`). Section 8 calls the executor the only *planting* owner. If `garden.open` stops halfway with spores planted, the next `route` pass makes the choice at `:265` with the horizon rule, which can pick a size 5.2 forbids. If it stops with grown tall grass planted, the route can harvest that and use up the day's harvest.
- **Fix.** Say in 5.5 that the planner stops generating all three action kinds, and that the workers are called only by the executor. Test it: with spores planted and the visit owed, the route generates no garden action.

**5. When `garden.open` is done, and whether it may fail the day, is not stated (5.1). Deduction 0.3.**

- **Evidence.**
  - A non-critical task whose done test stays false is marked failed after two starts (`smmDailyCore.ash:1093-1107`, `maxAttempts` at `:157`). Any failed task, or any task with a recorded error, makes the day INCOMPLETE (`:1326-1331`).
  - The plan expects ordinary days when the mushroom gate fails or one swap is unconfirmed. If the done test includes the visit, or the executor reports a problem, those days end INCOMPLETE, and the runner can start a second pass, for a garden step worth a few thousand Meat.
  - `garden.close` is not in the teardown list (`:473`), so it is skipped once a critical task is exhausted on a day without the labyrinth. That is harmless for rock but loses an absence crop.
- **Fix.** State in 5.1: `garden.open` is done when the harvest is settled and tall grass is planted, even if a visit is still owed. An unconfirmed swap or a failed gate is a journal note, never a task problem. Add `garden.close` to the teardown list. Test both.

**6. Two of the ledger's sources are wrong or too heavy (5.2.1, section 9, F2). Deduction 0.2.**

- **Evidence.**
  - *c\*.* `smm.museum.placePrice` is written only when a whole gap is bought (`smmSpend.ash:1391-1397`) and otherwise keeps its old value. It did not change at all from 12-17 to 12-20, and the daily metrics ledger repeats the same figure on 12-18, 12-19 and 12-20. A "median of the last 14 buying days" built from it would count days without a purchase.
  - *Sales.* Copies sold and Meat received are not in the session log. They come from the store log, which `smmDailyIncome.ash` already parses per item (`:5-28`).
  - *Baseline.* One day's log is about 10 MB, and 12-22 is over 100 MB. Reading the whole month with one `session_logs(n)` call loads all of it into memory.
- **Fix.** Record `_smm.museum.placePriceDay` and treat an empty value as a day without a purchase. Take sales from the store log. Write the row after `close.spend`, as an update of the day's row, using the log snapshot `close.report` already holds (`smmDailyTasks.ash:2323-2327`). Run the baseline one day at a time.

**7. A rose planted on purpose has no state (5.1, 5.4, section 6). Deduction 0.2.**

- **Evidence.** `garden.grass` leaves "a campaign rose" alone, `garden.open` replaces "a rose left planted by an interrupted run", and after an absence the rose must be used "before any other planting". Nothing in the plan tells the three apart. The only setting, `smm.IR.gardenAbsence`, holds a date and expires on that date, which is the day the code needs it.
- **Fix.** Have `garden.close` record what it planted and why (for example `smm.IR.gardenHeld=<crop>|<reason>|<until>`), and let `garden.open` clear it after the absence crop has been used. A rose without that record is an interrupted run. Add the case to F1's list. The rose part can wait for F5.

## Round 1 findings, checked

| Round 1 finding | Result |
|---|---|
| 1. Guard fires mid-day | Fixed. `goodnight` done today is readable (`smmDailyTasks.ash:1765` does the same), and the buffer and last call are one existing test, `smmDSecondsToCutoff()` (`smmDailyCore.ash:625`). |
| 2. Solver cannot run a sequence | Fixed by the fixed sequence and pure next-step function. |
| 3. "Harvested today" | Fixed. A `_` preference clears at rollover, and the fresh-rock reading covers a harvest made by garbo or by hand. |
| 4. Absence crop | Fixed for Thanksgarden. The rose case is finding 7. |
| 5. Issue order | Fixed: schedule and guard ship together in F1. |
| 6. `ShouldPick` refuses rock | Fixed in 5.3 and F1, with the right ages to test. |
| 7. Deposited, not sold | Fixed throughout; F7 is asked first. |
| 8. No planner tests | Fixed. The case list is good and all of it can run offline with the seam. |
| 9. Ledger | Mostly fixed; finding 6 has the rest. |
| 10, 11, 12. Guard exemption, retry, overdrunk | Fixed. |

## What holds up

- **garbo (2.1).** `canSwapGarden`, `setupGarden`, `restoreGarden`, `refreshBlackRoseGardenMonsters` and the mushroom task match `resources/garden.ts` and `tasks/freeFight/index.ts`. Starting with tall grass ends with tall grass. If a rose is left planted when garbo starts, garbo will not uproot it, so the grass step just before garbo is needed.
- **R3** is word for word in the wiki's *Garden* page: one day of growth if nothing was harvested today, none otherwise. Rock first is the right order.
- **R8** has a second witness: our own older code says the crop level persists when another garden is planted (`smmUnrestricted.ash:2018`).
- **F0 needs no code.** `dc addall` moves copies from storage, then the closet, then deposits (`dc.ash:67-87`), and follows `smm.IR.keepItem.<id>` (`:51`). `dc refresh <item>` and `--dry-run` exist.
- **Holding the colossal** with `smm.IR.keepItem` works: `smmMuseumDepositAmount` subtracts it (`smmMuseumPolicy.ash:168`).
- **The Grandpa check** is wrong as described (`smmIotmRouteExtras.ash:180-182`), and KoLmafia's `monsters.txt` does list the golem's drop as "black rose key".
- **Day-pass blindness** is real: discovery looks only for the planted rose (`smmIotmRouteCore.ash:569`). KoLmafia records the pass in the campground and in `_blackRoseGardenToday`, so F5's first step is small.
- **Legacy helpers** all defer to the route, including the garden branch in `beforeOverdrunkGoodNight`.
- **The runner** needs no garden step.
- **Issue cut.** F0 to F7 are separable, and the order works. F1 is large but should not be split: the schedule, guard and state only make sense together.
