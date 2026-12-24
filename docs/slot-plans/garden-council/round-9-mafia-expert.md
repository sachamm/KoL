# Garden slot plan, round 9: KoLmafia/ASH expert

Score: 9.8/10

The garden schedule, F8 and F9 can be built as written, and both of my round 8 findings are fixed. The first finding below is about F7's market limit, which is new in this revision: with the repo's own sales rate, it would put a Mu in the Display Case for good.

Line numbers are from this worktree (`2940f25`). garbo's `garden.ts` was read again at `bb3bf55`, and KoLmafia's `ShopCommand` and tall grass code at `main`. Sales counts are from pricegun, 2026-12-24.

## Findings

### P2

**1. F7's market limit would deposit a Mu instead of leaving it for sale (F7, question 1's table, question 5, section 7's pause table). Deduction 0.15.**

- **What the plan says.** Only copies the market would take count toward a step's cost: our share of 180 days' sales, with `kSmmGlutDepositDays` and `smmLiquidUnitValue` as the model. The rest count at zero, "so they go into the case".
- **Evidence.**
  - `smmLiquidUnitValue` (`smmDailyPolicy.ash:278`) does not work out a sales rate; it is given one. Its caller for the garbo prices passes `smmSpendDailyRate` (`smmDailyTasks.ash:990`, `smmSpend.ash:395`). That rate is **0** for any item with fewer than five sales in 14 days, or without a steady market (`smmLiquidMarketSteady`, `smmDailyPolicy.ash:250`).
  - Mu sold three copies in the last 14 full days, so its rate is 0. The pristine piranha seed sold four, so its rate is 0 too. Unspeakachu sold exactly five and can drop to 0 any day.
  - At a rate of 0 no copy counts. The next step then costs nothing, which is under half the steady c\*, so the test says "keep".
- **Effect.**
  - Mu's pause ends when the answer is "sell" and the test is live. The route then deposits the Mu, and deposits are never undone.
  - This contradicts question 1's table ("sell" at both levels) and question 5 ("sold, by hand"). One copy is worth 10M to 45M, and nearly all of question 5's value depends on selling it.
  - The rule of three buying days in a row does not help, because the rate stays at 0.
- **Fix.**
  - Say which rate the limit uses: plain 14-day sales × our share, without the five-sale and steady-market checks. That gives about 5.8 Mu and 7.7 piranha seeds in 180 days, so both are sold, as intended. Gravel at six sales in 14 days still goes into the case, because the garden adds far more than the market takes.
  - Keep the steady-market checks for automatic listings only.
  - If the sales history is missing or unreadable, the answer must stay as it was. It must not become "keep".
  - Keep a full pause on any item that is sold by hand, Mu first, until it is sold or Sacha decides to display it.
  - Add a test: a held Mu with three sales in 14 days is neither deposited nor listed.

### P3

**2. Selling gravel by hand before F8 is live can make the spending step buy it back (F7 question 1). Deduction 0.05.**

- **Evidence.**
  - The plan asks for the gravel and whet stone answer "as soon as possible", and for "sell" it says "the pause stays". That pause exists only once F8 has shipped.
  - Copies in our shop do not count as stock (`smmMuseumStock`, `smmMuseumPolicy.ash:104`). Listing stored copies can therefore open a top-ten gap that they were covering.
  - Without the pause, the portfolio may buy that gap, as long as the price and budget caps allow it. It leaves out our own listing and buys from other shops.
- **Effect.** We could sell gravel and buy it at holiday prices in the same evening.
- **Fix.** Add to the "Sell" line: "only once F8's pause is live for that item; until then the copies stay in storage, where they count as stock and the route does not deposit them."

## Round 8 findings, checked

| Round 8 finding | Result |
|---|---|
| 1. A "sell" answer would display the rocks | Fixed. A "sell" ends a pause only when the shared test is live, and the early sale is by hand. Finding 1 above is about what the test does once it is live. |
| 2. The evening listing takes the fertilizer | Fixed in the pause table, the buy-map line and F7's tests. |

## What holds up

- **Hand sale command.** `shop put using storage <n> <item> @ <price>` is valid KoLmafia syntax and takes the copies straight from storage.
- **Tall grass for long absences (new).**
  - The growth counts fit the rollovers: six missed days give seven patches, and seven or more give very tall grass.
  - KoLmafia reads each stage from the campground picture. It treats very tall grass as one harvest and the earlier stages as one patch per request, as the planner's current harvest code does.
- **Harvesting held grass before garbo (new).** This is needed. garbo's `setupGarden()` skips a tall grass start, and its rose and mushroom tasks then replace the crop. Putting the harvest in `smmGardenEnsureGrass()` covers every garbo start.
- **garbo (2.1).** `canSwapGarden`, `setupGarden`, `restoreGarden` and the rose and mushroom tasks match the text. Both garbo rose settings do what 5.1 says.
- **Market limit for the other items.** For gravel, whet stone, lodestone, slab, cornucopia, cashew, turkey and Stooper, today's rate is above 0 and our 180-day share is larger than the top-ten step. The limit does not change their rows in question 1's table.
- **F9.** The code still behaves as described: the gap counts stored copies, and the deposit moves inventory only (`smmSpendTenGap`, `smmMuseumDepositAmount`).
- **F8.** The three levels fit the code. The deposit check belongs in `smmMuseumDepositAmount`, and the portfolio needs its own.
- **Tasks and state.** The teardown list, the capacity-lock list and the "is `goodnight` done" test exist as the plan uses them. The interrupted-route repair is still in `smmIRPrepareRoute`, outside the run itself, so the shared begin/end pair is needed.
- **5.2 and 5.5.** The level rules still give one action in each case. The planner parts to remove are all in `smmGardenPlanner.ash` under the names the plan gives.
