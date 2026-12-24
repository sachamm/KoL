# Garden slot plan, round 4: KoLmafia/ASH expert

Score: 9.2/10

The plan describes the current code and garbo correctly, and the schedule can be built where it says. All six of my round 3 findings are fixed in the text. What is left is five local gaps. Three of them would cost Meat or settings if an implementer followed the plan literally.

Line numbers are from this worktree. garbo was read again at `bb3bf55`.

## Findings

### P2

**1. F0 step 3 lets the portfolio buy the Thanksgiving shop items at mall prices (section 7, F0, F7). Deduction 0.2.**

- **Evidence.**
  - Section 7 says buying the shop's items "waits for F7". But F0 step 3 runs `dc refresh` on "the eight unranked shop items" first, before F8 exists.
  - A stored ranking is what makes an item a purchase candidate (`smmSpend.ash:1288-1297`). A top-ten gap then goes ahead of every first-place gap at full price (`smmPortfolio.ash:12-16`).
  - The only other gate is five recent sales (`smmSpend.ash:83-86`, `:1315`). Counted the way the code counts it, four of the eight pass today: gravy boat 21, turkey blaster 39, stuffing fluffer 156, glass pie plate 7.
  - Mall averages are about 38k, 19k, 19k and 44k. At the plan's 6.7k a cashew, a three-cashew gravy boat costs about 20k and a two-cashew pie plate about 13k.
- **Effect.** Within the day's allowance, the spending step can pay two to three times the shop price for the boat and the plate, or buy the fluffer the plan leaves out. No one has decided that yet.
- **Fix.** Move the eight items (not the house, the bomb, the mushroom sizes or the rose products) out of F0 step 3. Pause them under F8, then refresh them. The pause ends with F7's answer. The plan already does this for the six consumed items, so it is one more line in F8.

**2. The begin/end pair would miss the route's recovery step, and `garden.open` is now the first caller (5.1 "Fights", F1). Deduction 0.2.**

- **Evidence.**
  - 5.1 says the setup, the `smm.IR.activeEpoch` lock and the gear restore sit "inside `smmIRRunPlan`", and F1 splits that function.
  - The checks for an interrupted earlier route are not there. They are in `smmIRPrepareRoute`: clearing an old day's lock and restoring its settings and outfit (`smmIotmRoute.ash:669-677`), recovering a stale outfit (`:678`), and refusing a lock from the same day (`:679-680`).
  - Today `route` is the day's first route call, so those checks run first. `garden.open` comes before it. Nothing at run start does the same job (`smmDailyTasks.ash:958-969`, `smmDailyLegacy.ash:992-1001`).
  - `smmIRRunPlan` saves the current settings over `smm.IR.savedSettings` (`:695-700`), and `smmIRExecute` overwrites `smm.IR.pendingGear` (`:394-395`).
- **Effect.** After a KoLmafia crash inside a route, the next `garden.open` would save the route's own temporary settings as if they were the user's: route combat script, empty recovery script, no scripts around fights. Its end step then "restores" them and clears the lock, so `route` no longer sees anything to repair. The saved outfit is lost too.
- **Fix.** In 5.1 and F1, say that the begin step includes lines 665-680 of `smmIRPrepareRoute`, moved into one shared function that both callers use. If a lock from the same day is found, `garden.open` does no fights and leaves a note. Add a test: stale lock with saved settings, then `garden.open`; the user's settings come back.

**3. F7 cannot sell fertilizer while the buy map keeps 200 of it (F7, F8, section 4). Deduction 0.2.**

- **Evidence.**
  - `data/unrestricted_buy_map.txt:202` lists Poké-Gro fertilizer at 300 Meat, keep 200. Line 201 keeps 100 cornucopias, and line 343 keeps 50 mushroom filets.
  - The surplus listing holds back the larger of the operating keep and that number (`smmSpend.ash:605-624`). No other script lists fertilizer: `stockStore` has no row for it.
- **Effect.** If Sacha approves selling, nothing is listed until more than 200 copies are held. At three a day that can take over two months, and up to about 3M at the plan's price stays unsold. The same applies to the first 50 filets from colossal breakdowns. F7's one shared test does not touch this, because the hold is a separate rule.
- **Fix.** Add to F7 (or F3 for the filets): remove or lower the buy map rows for fertilizer, cornucopia and mushroom filet when their sale is approved. The fertilizer row's 300 Meat worth is out of date anyway. Extend F7's test: with the gap judged not worth closing, a small held stock of fertilizer is listed.

### P3

**4. One key, pentacle or pass cannot be used with the default keep (F8, F5, F6). Deduction 0.1.**

- **Evidence.** F8 says a paused item "can still be used", and its test expects a chest worker to use a paused key. The worker asks `smmIRMayConsume(key,1)` (`smmIotmRouteExtras.ash:148`, `:398`), which needs one copy more than the operating keep (`smmIotmRouteCore.ash:368-372`). The default keep is 1 (`smmMuseumPolicy.ash:97-102`; `smm.dcSaveAmount` default 1). So a single key is refused, paused or not, and the last key of a campaign is never used.
- **Fix.** In F8, set `smm.IR.keepItem.<id>=0` for the six consumed items together with their pause. The pause then does the protecting. State the test with exactly one key held.

**5. The maze census is needed in F1, not F5 (5.1 step 2, first live check, F1, F2, F5). Deduction 0.1.**

- **Evidence.** Step 2 says "Record its points (F5's census)". The first live check compares garbo's maze with that record, and F2's rows need the monsters offered. Both ship with F1, while F5 is near the end of the order. F1's own list does not name the census.
- **Fix.** Put a small census in F1: store the parsed points (`smmIRParseGarden`, `smmIotmRouteCore.ash:482-497`) in one daily property that the ledger copies. F5 keeps the day-pass detection and the history by age. Say how the check compares: garbo's fights and items in the session log against the stored points, since the executor cannot see garbo's page.

## Round 3 findings, checked

| Round 3 finding | Result |
|---|---|
| 1. `keepItem` 9999 makes the portfolio buy | Fixed. F8's pause is the right shape and ships first. One test in `smmMuseumDepositAmount` covers the route, the spending step and `crimbo.store`, because all three call it (`smmIotmRoute.ash:78`, `smmSpend.ash:923`, `smmDailyCrimbo.ash:1761`). The colossal hold in F0 is safe: two sales in the window, and the portfolio needs five. |
| 2. Lookups deposit pieces the plan uses | Fixed for the six items. Findings 1 and 4 are what is left of the same side effect. |
| 3. Old mushroom rule between F1 and F3 | Fixed. The level rule is in F1, with a test that runs before any route pass. |
| 4. Exhausted day | Fixed. `garden.close` plants after a skip to teardown. |
| 5. Capacity lock list | Fixed, with a test case. |
| 6. Telling garbo no fight is left | Fixed. Both properties are the ones garbo reads: `_garbo_blackRoseFightsDone` also makes `refreshBlackRoseGardenMonsters` return before it plants anything, so the refused-planting error cannot occur. |

## What holds up

- **garbo (2.1).** The starting garden is captured when garbo loads, so planting tall grass before each start is enough. `setupGarden` harvests a leftover rock or Thanksgarden crop, and `restoreGarden` ends on tall grass. The three rose tasks and the harvest swap match the text.
- **One hook for garbo.** Every garbo start goes through `smmDTGarboRunFor` (`smmDailyTasks.ash:1111`), including `garbo.final`, the nightcap spend-down (`:1401`) and the overdrunk sink (`:1247`). One call to `smmGardenEnsureGrass()` covers them all.
- **Tasks.** A repeatable task is never marked done (`smmDailyCore.ash:577-580`), so `garden.close` can run in every close phase and act only when its condition holds. The teardown and capacity lists are plain name lists (`:473`, `:956-958`).
- **Night retry.** `nightcap.before` already calls the route after the store step (`smmUnrestricted.ash:5878-5890`), so a second try at the mushroom visit has a natural place.
- **State.** Properties that start with `_smm.` reset at rollover, as the existing daily ones do. Setting the harvest mark before the first request is the safe order.
- **Mushroom and rose workers.** Both dispatch paths exist and check their results (`smmGardenPlanner.ash:302-318`, `smmIotmRoute.ash:303-313`). The executor has to set `smmIRChosenGarden` itself, because the garden dispatcher refuses otherwise (`smmGardenPlanner.ash:291`). F1's test before any route pass will catch that.
- **c\*.** The daily maximum is already recorded (`smmSpend.ash:1022-1025`, `:1391-1395`), so a median of the last seven buying days needs only a short stored list.
- **Runner.** `Invoke-KolDaily.ps1` needs no change. Its emergency block only dresses for rollover.
- **Issue cut.** F8 first, then F1 with F2, is the right order. Each issue can be tested offline with the planting seam F1 names. The new test file does need its line in `ASH_TESTS` (`tests/smmdaily-tests.sh:535`).
