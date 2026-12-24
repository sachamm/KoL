# Garden slot plan, round 11: KoLmafia/ASH expert

Score: 9.85/10

The garden schedule, F8 and F9 can be built as written, and both of my round 10 findings are fixed. The main finding is in F7's new rule for unsaleable copies: one unusual sales day could put copies that sell well into the Display Case for good. The other corrects a statement about the tearaway pants.

Line numbers are from this worktree (`2940f25`). I read garbo's `garden.ts` and `freeFight/index.ts` again at `bb3bf55`. Sales are from pricegun, 2026-12-24.

## Findings

### P2

**1. F7 would treat a well-selling item as unsaleable whenever its sales are bunched (F7). Deduction 0.1.**

- **What the plan says.** For an item the test says to sell: if the lookup works "but there is no steady market, the copies count as unsaleable surplus", and that surplus is deposited up to the next step. The rule of three buying days in a row covers only a change of the item's *answer* (keep or sell), not this.
- **Evidence.** The repo's steady-market check (`smmLiquidMarketSteady`, `smmDailyPolicy.ash:250`) needs three things: five sales in 14 days, three selling dates, and no single day above 80% of the sales. It was written to stop us from listing after one big buyer. It says little about whether an item can be sold. I ran it over the pricegun history:
  - **Lodestone** sold 243 copies in the last 14 full days, 183 of them on 12-21. As the older sales leave the window, that one day passes 80% on about 12-28, and stays above it until about 01-04 at the usual two or three sales a day.
  - **Black rose pentacle** sold 177, most of them on 12-19. It could fail the same way around 01-01.
  - **Pristine piranha seed** passed on 12-20, failed from 12-21 to 12-24, and passes again on 12-25.
  - **Unspeakachu** passes with six sales and fails after two quiet weeks.
- **Effect.**
  - On the first day the check fails, every loose copy up to the next step is deposited, and deposits are never undone. For lodestone that means copies worth about 27k each, although question 1 answers "sell".
  - The exception for copies worth more than half the steady c\* does not help. All four items are below 44k, and the limit would rise to 1.4M if c\* moved to 2.8M.
- **Fix.**
  - Count copies as unsaleable only when the item had **fewer than five sales in 14 days, on three buying days in a row**.
  - If it had enough sales but they were bunched, list nothing that day and deposit nothing within the 180 days. Work out the 180 days from plain 14-day sales times our share.
  - Add two tests: a held lodestone with 200 sales in 14 days, 90% of them on one day, is neither listed nor deposited; an item that drops from five sales to four for one day is not deposited.
  - The plan's existing F7 tests still pass with this rule.

### P3

**2. garbo, not the route, wore the tearaway pants in December (section 4, "visit extras"; 5.1 "Fights"; F1). Deduction 0.05.**

- **What the plan says.** "...except the pants, which the route has worn for this fight on one day in December."
- **Evidence.**
  - That day is 12-17. The piranha plant fight is inside garbo's run, under garbo's own task "Free Fight/Mushroom garden".
  - The route has no code for it. Its fight setup picks a familiar and the familiar's equipment only (`smmIRCombatLoadout`, `smmIotmRouteCore.ash:684`), and nothing in the repo's scripts casts "Tear Away your Pants!".
- **Effect.** An implementer would look for route code to reuse and find none. F1 names the test cases but not the work.
- **Fix.**
  - Say "garbo" in section 4.
  - Add to F1: a pants slot in the fight setup, and the skill as the first action of the route's combat script for these two monsters. The route already saves and restores the pants slot, so nothing more is needed.
- The value of about 2.2k stands. garbo seldom wears the pants for its own six leaf fights (only on 12-17 this month), so an earlier success rarely lowers garbo's odds.

## Notes, no deduction

- **Two patches against a rock harvest.** Step 1 harvests standing tall grass with two or more days' growth and then skips the rock. If rock is still the daily crop and question 5 is refused, that gives up a 26.6k rock set for two patches worth about 8k. It takes a missed `garden.close` followed by a missed day, so it will be rare. F1 can let step 1 take the grass only when it is worth more than the day's crop.
- **Evidence table.** `account-evidence.md` says 12-16 had no garden visit. The route did fight the piranha plant that day; only the Mushy Center visit is missing. R8 is unaffected.

## Round 10 findings, checked

| Round 10 finding | Result |
|---|---|
| 1. The skip rule blocks purchases of items we resell | Fixed. All its conditions now depend on the test, NPC resale listings are excluded, and there is a test. |
| 2. Overnight tall grass from a missed day is dug up | Fixed in step 1, `smmGardenEnsureGrass()` and F1's cases. |

## What holds up

- **Pause levels.** Lowering `all` to `top10` on an early "keep" is right. Until the shared test exists, `smmMuseumDepositAmount` deposits every loose copy up to first place, and nothing else would stop it at top ten.
- **garbo (2.1).** `canSwapGarden`, `setupGarden`, `restoreGarden` and the monster refresh match the text. garbo's harvest skips a tall grass start, so `smmGardenEnsureGrass()` must harvest the standing grass itself, as the plan now says.
- **Task wiring.**
  - Every garbo start goes through `smmDTGarboRunFor`.
  - `garden.close` needs the two lists the plan names (`kSmmDTeardownTaskIds`, `smmDCapacityLockAllowsTask`).
  - A finished `garden.open` keeps its checkpoint for the day, so planting rock at night does not reopen it.
- **Recovery.** The interrupted-route repair is still in `smmIRPrepareRoute` and the saved settings in `smmIRRunPlan`, so the shared begin/end pair is needed.
- **Fights.** `smmIRExecute` saves and restores all gear slots, so the locket and the pants both fit inside it. The Mushy Center follows the plant fight at once in the 12-23 log.
- **Buy-map keeps.** Fertilizer 200, cornucopia 100 and mushroom filet 50 are the values in `data/unrestricted_buy_map.txt`, and they do block listings below those numbers.
- **5.2 and 5.5.** The level rules give one action in each case. The planner parts to remove are all in `smmGardenPlanner.ash` under the names the plan gives.
