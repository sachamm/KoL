# The diet: `diet.ash`

`diet.ash` plans the whole day's food, booze, spleen and other turn generation from live KoLmafia data, then buys and consumes it in four phases. `smmdaily` runs it (see [daily-script.md](daily-script.md)); by hand it is `call diet.ash [execute | turngen | finish] [options]`. The options, the phases and the stop point are described at the top of `scripts/smmDiet.ash`.

It replaced `scripts/diet.js` on 2026-11-25. The commands, options, preferences (`smm.diet.budget`, `_smm.diet.spent`, `_smm.diet.bought`, `_smm.diet.stopAt`) and printed plan are the same.

## Files

- `scripts/diet.ash`: the command.
- `scripts/smmDiet.ash`: the KoLmafia layer. It reads organs, skills, gear, daily counters, prices and Museum spare copies, splits the plan into phases around the rollover cap, applies the price rule and the diet's budget (see [daily-spending.md](daily-spending.md#the-diets-purchases)), and buys and consumes the plan.
- `scripts/smmDietOptimizer.ash`: the optimizer.

## Credit

The optimizer is an ASH port of the diet calculator by **tehtmi** at [lethe.xyz/kol/diets.php](https://www.lethe.xyz/kol/diets.php), which in turn credits **Eleron** and **houeland** for earlier work. `diet.js` carried the same code in JavaScript from 2023. Local changes are marked `smm:` in the file. [LICENSING.md](../LICENSING.md) records the same credit.

## Changes from diet.js

- Ode to Booze's adventures count only when you have the skill.
- The executor stops when a helper (a fork, mug or pill used just before its food or drink) fails to be used.
- The drink planned for the mime army shotglass is drunk before the other booze.
- The price check before buying also covers the potion of the field gar and pocket wishes the plan relies on.
- Museum spare copies and the smmUtils figures (rollover gain, good_night_adv turns, overdrunk sinks) are read by importing the ASH files. diet.js asked for them through the gCLI.
- A beer nuts plan that diet.js crashed on is skipped instead.
- Organ space another owner holds in the shared resource planner (`resources reserve organ.liver quest 2`) is left out of the plan; see [resource-planner.md](resource-planner.md).

PR #19's independent planner was not used. It never ran in game, did not have the stop point or budget work from PRs #13, #25 and #26, and its search would be slow in ASH. The first four items above come from it.

The December 3 branch retirement review retained its finite-chocolate-stock
regression scenarios in the current ASH suite. They exposed a missing bound:
the planner could select one owned chocolate for multiple daily tiers. Planning
now counts selected copies by item across those tiers, leaving the caller's
stock unchanged and resetting the count on every replan. Shared fancy/class
chocolates and the separate cigar, capsule and sculpture counters remain
independent as appropriate. Eight additional cases pass (104 diet checks total);
four of those cases failed before the stock-accounting fix. The obsolete JS
runtime is not reintroduced.

An item that cannot be bought (no listing at the price cap) is skipped with a
warning instead of stopping the run; only the nightcap still stops it. On
2026-12-06 one Sacramento wine could not be bought, the finish stopped before
the nightcap, and smmdaily then skipped the overdrunk turns and good_night
(`smmDietSkippable`, #162).

At finish the atomic preflight buys everything before anything is consumed
(#382), so a short mall fill used to fail the whole finish instead. Since #435
an item the finish could not buy in full is recorded in `_smm.diet.shortItems`
for the rest of the game day; nothing is consumed, and the finish plans again
(at most three times) with that item limited to the copies owned, including
the ones just bought. A short nightcap is replaced by the next best overdrink
the same way.

Code review council fixes (2026-12-23):

- #434: a planned purchase whose live price lookup finds no seller is dropped
  from the plan (or limited to spare owned copies), so a stale historical price
  no longer fails the final check on every rerun.
- #436: the game uses one Special Seasoning with every food eaten. When the
  plan has not bought one for a food, the diet closets the copies in inventory
  first and puts them back when it finishes; a closet failure skips that food.
  smmdaily fences Special Seasoning for garbo again when
  `smm.daily.garboNoDiet` is `false`.
- #437: sausages are ground only from spare magical sausage casings, and each
  casing's sale value is part of the sausage's planned price (not Meat paid).
  The owned-craft fallback runs only when every direct ingredient is owned in
  spare copies and those are not worth more than the planned purchase.
- #438: a helper that only adds adventures and cannot be got no longer costs
  its food or drink; Lucky Lindy counts one Lucky! by default (none while
  Lucky! is active); Three Sheets to the Wind's +10 is held against the cap
  when no turn follows the finish, even with an overdrunk sink; the overdrink
  must be larger than the liver the plan leaves free; and a pending-purchase
  record or fresh Museum credit that no longer matches the account is cleared
  or lowered (never raised) instead of blocking every later run that day.

## Plan v5 2.7 and decision D8 (#516)

Crimbo plan v5 (#469) item 2.7, with Sacha's decision D8 (2026-12-23: turns
before casing):

- **Stock used before casing.** One distention pill and one synthetic dog hair
  pill a day, and an owned spice melange and cuppa Sobrie tea, count as spare
  even while the Museum still wants every copy (`smmDietD8Copies`). Each has a
  once-a-day flag, so one copy is the most used.
- **Milk of magnesium** is bought at up to 2,000 Meat a copy whatever its
  average sale price says (`kSmmDietMilkCap`), within the diet's budget. No
  Pricegun request is made for it. Every other item keeps the average plus 10%.
- **Spice melange** (`tailx=N`): smmdaily passes X, the value of a turn in the
  labyrinth's tail, on a Crimbo day. When a plan would buy a melange, the diet
  plans the day again without it and keeps the melange only when X is above
  5,900 and the difference in cost (its price + the fill it makes room for)
  over the difference in adventures is under 0.85 x X. X can be a day old (the
  diet runs before the day's price search), hence the 0.85. Without `tailx` the
  diet decides as before; an owned melange is used either way.
- **Last call** (`finish lastcall`): smmdaily adds the word, with
  `overdrunk=0`, only when rollover is too close to spend the adventures above
  the stop point, or when the turn split finds garbo not worth its ticket for
  them. The finish then plans with no overdrunk turns and no sink. In place of
  its usual refusals it drinks the nightcap whenever the adventures held plus
  the projected rollover gain are at most 198 (`smmDietLastCallOk`), so at least
  two of the finish's adventures (any leftover fill first, then the nightcap)
  survive the cap, and the rest may pass it untrimmed; otherwise it answers
  `need_spend_down`. The gain is the projected one `smmDietProjectedRolloverLoss`
  uses, not a fixed 164. The finish grid counts no spend-down and no rollover
  loss after last call, and the last-call finish does not write
  `_smm.diet.stopAt`. A plain `diet.ash finish` is unchanged; the decision is in
  `smmDietFinishPreflightFrom`. Off-setting: `smm.daily.crimboLastCallNightcap =
  false`.

`smmDietTest`'s `testLastCallAndD8` covers each of these (43 checks).

**Superseded (#542, Sacha 2026-12-23):** the last-call rule above (the 198 test,
no sink, `need_spend_down` otherwise) is replaced; see the next section.

## Always nightcap and the wineglass slot (#542)

Sacha's decision of 2026-12-23: always nightcap with the most efficient drink,
burn what rollover would put over 200 with Drunkula's wineglass, and count the
off-hand the wineglass takes against those overdrunk turns. It supersedes plan
v5 2.7's last-call rule and #537. The whole rule, with smmdaily's side, is in
[daily-script.md](daily-script.md#always-nightcap-and-the-wineglass-burn-issue-542).

- **The wineglass sink, net of its slot** (`smmDietOverdrunkSink`,
  `smmDietCorrectSinks`). KoLUtils' `overdrunkSinks()` values it at a farming
  turn (garbo's `valueOfAdventure`) less its own estimate of the off-hand
  (sachamm/KoLUtils#109; a whole farming turn before that) unless
  `smm.WineglassTurnValue` is set. The diet replaces that figure rather than
  subtracting from it (#569), with a farming turn less its slot cost: option `wineslot=N`, else
  `smm.WineglassSlotValue`, else the best owned off-hand's valued modifiers less
  the wineglass's own (`smmDietWineglassSlotCost`). `smm.WineglassTurnValue`, when
  set, is your own net figure and is taken as it is.
- **Always an overdrink** (`alwaysNightcap`). In the late knapsack the overdrink
  may pass what the sink takes; those adventures lapse (`plan.lapse`) and are
  worth nothing, so the drink worth most net of that is chosen. The finish no
  longer refuses a projected rollover loss (`failed:rollover_loss` is gone); it
  still answers `need_spend_down` above the stop point, since those adventures are
  worth more spent sober.
- **Last call** (`finish lastcall`): overdrunk=0 but the sink stays; the room is
  200 - gain - the adventures held (`heldNow`), and `burnturns=N` caps the turns
  the sink can take (`smmDietSinkRoom`: N less those held past the cap). The
  preflight is always `ok`. The 198 test (`smmDietLastCallOk`) is removed.
- The Crimbo grid counts only burned turns at the sink's value
  (`smmDietPlanSinkTurns` less the lapse) and refuses no candidate for a rollover
  loss.

`smmDietTest`'s `testAlwaysNightcap` covers these, including a fixture where the
slot cost changes the drink chosen.

## Checks

- Before diet.js was removed, both optimizers were run on the same 37 random catalogs built from KoLmafia's item data, with random prices, organs, skills and helpers. Six were full size, about 1,400 items. diet.js crashed on one full-size catalog (the beer nuts case above). On the other 36 the plans matched exactly. In ASH a full-size plan takes about 0.5 to 1.5 seconds; diet.js took 30 to 100 ms.
- `tests/ash/smmDietTest.ash` (run by `tests/smmdaily-tests.sh`) covers the price rule, the buying cap, sausages, the budget and owned-only plans, every paid resource in the cost estimate, the adventure bounds behind the stop point, the phase split and the options. The suite also plans a day logged out and checks that the default budget matches `smmDailyGate.ash`.

The December 2 game-day journal confirms phase 1 buying and consuming a live
plan: 288 adventures gained for 89,073 Meat, with zero turns spent. The later
manual diet purchases and overdrunk state do not establish an unattended
four-phase sequence. That acceptance check was closed as completed in [#162](https://github.com/sachamm/KoL/issues/162).

On a machine whose `scripts/` folder still has an old `diet.js` next to `diet.ash`, type `call diet.ash`. A bare `diet` is ambiguous there. smmdaily always uses `call diet.ash`.

## Shared resource holds (December 4)

Planning preserves other tasks' stomach, liver and spleen reservations even
when adding future gear/cleaner capacity. Execution checks every unit before
helper preparation or acquisition and after acquisition. The modeled size
includes shotglass liver savings and positive costs in every organ. A
nightcap is excluded whenever another owner holds liver capacity. Sweat,
Ode, Recall and food/drink summons use the shared skill gate. Native calls
outside the diet and shared utilities require their own enforcement.

Logged-out validation: 112 diet checks, including mixed-organ costs,
shotglass savings, unavailable balances and nightcap refusal, plus compilation
of the daily entry point. This does not establish a live consumption result.

## Garbo diet comparison and coordination (#240)

### Comparison at 4,500 Meat/adventure

Measured from Tquilla's recorded live runs (`valueOfAdventure = smm.TurnValue = 4,500`, same account and organ space) and source-level mechanics (`docs/daily-script-council/claude-4-garbo-expert.md`, #162, #179):

| Metric | Garbo's diet (Nov 23 sample, `Tquilla_20261123.txt:53693`) | `diet.ash` (Dec 2 Phase 1; Dec 7–8 full days, #162) |
|---|---|---|
| Adventures & cash cost | **247 adv** for **113,000 Meat** (~457 Meat/adv; ~933k net reported; `247 × 4,500 − 113,000 = 998,500` gross minus cost) | **Dec 2 Phase 1 alone:** **288 adv** for **89,073 Meat** (~309 Meat/adv; `288 × 4,500 − 89,073 = 1,206,927`) — **+41 adv and 23,927 Meat cheaper** (~+208k Meat/day net) before phases 2–4. **Dec 7:** 73,291 Meat total (finish +34 adv / 16,846 Meat). **Dec 8:** 78,334 Meat total (finish +33 adv / 2,901 Meat), 64/64 items within `smmPriceCap`. |
| Optimizer scope | Multi-pass heuristic (`diet.ts`): sweatpants, distention pill, Refined Palate wish, Legendary Digestion noodle, shotglass, chocolates, clocks, tofu, Special Seasoning | Exact DP optimizer (`smmDietOptimizer.ash`, ~1,400 consumables): all 11 organ extenders, helpers, wishes, Gar-ish, speakeasy drinks, effect valuation (`smmDietEffectModifiers`), capacity gear, Stooper, `Three Sheets to the Wind`, rollover-capped nightcap (`_smm.diet.stopAt`) |
| Museum protection | None: ate 7 Special Seasoning (#2, needs 22,904) on Nov 19; `acquire.ts` pulls from Hagnk's and the mall store | `smmMuseumSpareCopies()`: never consumes reserved Display Case stock |
| Spending controls | No Pricegun ceiling or daily diet budget (3M per `acquire` cap) | Enforces `smmPriceCap` (Pricegun average + 10%) and `smm.diet.budget` (1,000,000 Meat/day) |

**Verdict:** Garbo's diet is **not optimal** for Tquilla — it trailed `diet.ash` by ~41 adventures and ~24,000 Meat in cost (~208,000 Meat/day net at 4,500/adv) in the recorded live samples, while bypassing Museum reserves, `smmPriceCap` and `smm.diet.budget`.

### Coordination without blocking garbo

Per Sacha's rule (2026-12-10: if garbo is not optimal, fill organs as fully as possible before garbo runs; never block garbo's own consumption or purchases):

1. **`fillBase` option (`diet.ash execute fillBase yes`):** Phase 1 (`diet`) plans strictly for base organs (excluding capacity gear, Stooper, overdrink candidates and rollover-only `Three Sheets to the Wind`). Previously, deferring `Three Sheets to the Wind` (3 liver) or a `smallestCover` unit to Phase 3 could leave 1–2 base organ slots empty, which garbo then filled. `fillBase` fills 100% of base stomach, liver and spleen (plus all planned cleaners) while preserving shared resource planner holds and leaving `_smm.diet.stopAt` untouched.
2. **`sweat` option and `diet.pregarbo` (`diet.ash turngen fillBase sweat yes`):** Registered in Phase 5 right after `forced.nc` and right before `garbo`. It casts any currently ready `Sweat Out Some Booze` casts (from sweat built during grinds/completion), fills any remaining base organ space (including from sweat or an item skipped in Phase 1), and consumes all currently available Phase 2 turngen (chocolates, essential tofu, simple items, Ancestral Recall and currently owned/grindable magical sausages).
3. **`garbo` (Phase 5):** Runs unguarded as `garbo -N nodiet` (`nobarf` is added on Crimbo-first days). It finds base organs full, ready sweat spent, planned cleaners used and available turngen consumed. Since #310 (D2 in [maximize-daily-goals-plan.md](maximize-daily-goals-plan.md)), `smm.daily.garboNoDiet` (default true) adds `nodiet` to `garbo`, `garbo.final`, the `diet.finish` spend-down and the overdrunk `garbo nodiet turns=N` sink, so diet.ash alone eats, drinks and chews. `nodiet` does not block garbo. It still buys and uses non-organ adventure items, and it still grinds and eats magical sausages.
4. **`diet.turngen` (`diet.ash turngen sweat yes`, Phase 6):** Runs after `garbo` and before `garbo.final` to consume any new sausages ground from casings dropped during garbo, cast any new `Sweat Out Some Booze` built during garbo, and write the full-day `_smm.diet.stopAt` (including capacity gear, Stooper, `Three Sheets to the Wind` and the nightcap) for `garbo.final`.
5. **`diet.finish` (`diet.ash finish yes`, Phase 6):** Casts any final sweat, wears capacity gear and Stooper, and consumes Phases 3–4. Since #542, it drinks the most efficient nightcap even where it cannot spend the adventures over its stop point sober. `goodnight.adv.excess` then burns the turns past 200 overdrunk with Drunkula's wineglass through the same `garbo nodiet turns=N` sink, so the finish does not hand organ space to garbo either.

### Live verification (game days Dec 17–23, 2026)

The coordinated order `diet` → `diet.pregarbo` → `garbo -N nodiet` → `diet.turngen` → `garbo.final` → `diet.finish` ran unattended on Dec 18, 20, 21 and 23 (BEGIN/END rows in `smm-daily-2771003-202612DD-*.txt`). Dec 17, 19 and 22 had interrupted or retried runs. Every garbo run that week recorded `nodiet` in `_garboCompleted`, because `garboNoDiet` merged in #310 on Dec 13.

Inside every `smmDaily garbo BEGIN`/`END` window (for example Dec 23, `Tquilla_20261223.txt` lines 9806–23169), garbo ate, drank and chewed nothing that takes organ space. It cast no `Sweat Out Some Booze` and used no organ cleaner. What garbo did consume:

- **Class chocolates and essential tofu:** 2–3 chocolate turtle totems on each game day, and 1 essential tofu on Dec 19, 20, 22 and 23. diet.ash had declined both in `diet.pregarbo` under the price rule ("Not buying chocolate turtle totem: … verified average sale price 0"; "Not buying essential tofu: the mall price is 14,443, verified average sale price 12,725"). Neither was held for a later diet.ash phase. This is the accepted D2 residual: garbo stays unblocked and may use non-organ turngen that the price cap leaves behind.
- **Magical sausages, Dec 17–22:** `diet.pregarbo` ate 23 of 23 on Dec 18–22 and 18 on Dec 17. Garbo ate the remaining 5 on Dec 17. Every day reached the cap of 23, so diet.ash lost nothing.
- **Magical sausages, Dec 23 (#240):** #437 (in the installed main, merge of #505) stops diet.ash grinding a `magical sausage casing` the Museum still needs. Casings are untradeable and a #1 target, so `diet.pregarbo` and `diet.turngen` planned no sausages. Garbo then ground 23 of those casings: 1 in its main run (line 12623) and 22 in the overdrunk `garbo nodiet turns=6` sink of `goodnight.adv.excess` (`eat 22 magical sausage`, line 48885). That sink ran outside the fence until #416. `nodiet` does not stop garbo's sausage grinding, and the default fence does not hold casings. So since #437, garbo consumes the casings diet.ash holds back. Sacha chose on 2026-12-24 to closet casings while garbo runs: `data/smm-prefs.txt` adds them to `smm.daily.fenceItems`, which covers the overdrunk sink since #416. The fence closets the casings held when garbo starts. A casing that drops during a garbo run can still be ground in that run. One live day still has to confirm that no casing held before the run is ground.

No organ space and no cleaner that diet.ash reserved went to garbo. Sausage casings held for the Museum are the one exception.

## Stage 1 Meat-farming optimizations (#796)

- **Effect turn capping and calibrated drop rates:** Positive consumable effect durations are bounded to the day's effect-valuation horizon (`smm.diet.maxEffectTurns` / `effectturns=N`, default 450 turns; `0` disables capping). Pure-effect consumables cap their copy count to remaining useful turns (`smmDietPureEffectCopyCap`), stackable adventure+effect consumables amortize across organ capacity (`smmDietAmortizedEffectTurns`), and `smmDietPlanNonAdvBenefit` caps cumulative credited turns per effect. `data/smm-prefs.txt` calibrates `smm.ItemDropValue = 0.5` and sets `smm.FoodDropValue = 0` / `smm.BoozeDropValue = 0` for Barf farming.
- **Split Crimbo/Barf `Synthesis: Greed`:** On active Crimbo days that still run Barf Mountain turns (`!nobarf` and remaining turns past the labyrinth curve or split cap), `smmDCDietValuationArgs` omits `meatdrop=0` and passes `synthtarget=N` (plus `meatoffset=K` while `crimbo.labyrinth` is still pending) so `diet.ash` only credits Meat Drop turns that survive past the pending labyrinth leg into Barf Mountain.
- **Tiny Stillsuit distillate:** When `tiny stillsuit` is owned and `familiarSweat` reaches `smm.diet.stillsuitMinSweat` (default 250 drams, 9+ adventures), `stillsuit distillate` enters the optimizer as a free 1-drunk unboosted booze (`round(sweat^0.4)` adventures; skipped by Ode to Booze, frosty mug, shotglass, mime army shotglass, Cooler Yeti, and nightcap overdrinks) and executes via `drink stillsuit distillate`.
- **Museum top-1 relax / top-1+50% remove rule (Sacha, 2027-01-01):** `smmMuseumProtectionTier` classifies cached Display Case standings into `full` (unknown or `< top 1`), `relax` (`>= top 1` and `< top 1 + 50%`), and `remove` (`>= top 1 + 50%`). For `magical sausage casing`, `relax` lets `diet.ash` grind up to the daily cap (`23 - _sausagesEaten`) from inventory casings while keeping bulk inventory fenced from `garbo`; `remove` lifts both the diet limit and the garbo fence. Paid Museum grind exemptions (`dailyGrindCollectionNeeded`, `smmDLDripRankGapActive`) relax once the Display Case reaches top 1.
