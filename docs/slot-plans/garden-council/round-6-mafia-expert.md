# Garden slot plan, round 6: KoLmafia/ASH expert

Score: 9.7/10

The daily schedule can be built as written, and all four of my round 5 findings are fixed in the text. What is left concerns selling and breaking down, not the schedule. The planned listing would skip colossals at their present sales rate. `main` also changed today in the code F7 and F8 build on. Two smaller gaps concern where the breakdown runs and which repository holds the sale guard.

Line numbers are from this worktree (`8b1605e`) unless marked `main`, which is `origin/main` at `2940f25`. garbo was read at `bb3bf55`; libram and KoLmafia at `main`.

## Findings

### P2

**1. The surplus listing refuses colossals, whatever F7 decides (F7, F3, 5.2.1, section 4). Deduction 0.1.**

- **Evidence.**
  - In this worktree the portfolio skips any item with fewer than 5 sales in 14 days (`smm.spend.minSales`), before it looks at surplus (`smmSpend.ash:1315`).
  - On `main` the listing amount comes from `smmSpendDailyRate`. It is 0 unless at least 5 copies sold, on at least 3 dates (`smmLiquidMarketSteady`, `smmDailyPolicy.ash:250`).
  - pricegun shows 2 colossal sales in the last 14 days. The busier weeks of November had 6, so the item passes in some weeks and not in others.
- **Effect.** The colossal is most of the mushroom value in section 4. After Sacha approves selling, it could sit unlisted for weeks. F7's test "a colossal whose hold is set is listed" passes offline if its fixture has enough sales, so it would not show the problem. F0 step 5 relies on this same limit for buying, but the plan does not say that it also blocks selling.
- **Fix.** Say in F3 that the colossal has its own listing rule: one copy, at the recent sale price, without the steady-market check. In F7, give the colossal test 2 sales in 14 days.

**2. The baseline is out of date where F7 and F8 will be built (header, section 4, section 6, F7, F8). Deduction 0.1.**

- **Evidence.** `main` has moved since `8b1605e`. The change of 2026-12-24 for #546 reworked `smmSpendPortfolio`:
  - Our expected share of a market is now one figure, 15% by default, set by Sacha today (`smmEconMarketShare`, `docs/daily-spending.md` on `main`). 25% is only the upper limit.
  - A listing holds at most a week of expected sales.
  - A whole gap is bought at no more than the average price by default, not the average plus 10%.
- **Effect.** The policy does not change, but these figures do:

| Figure | Plan (25%) | At 15% |
|---|---|---|
| One colossal sale every | 15–28 days | about 25–47 days |
| Mushroom value a visit, by the plan's own method | 58k–76k | about 49k–60k |
| Surplus visits | a quarter to 60% | about 56% to 77% |
| Cost of holding the slot | 85k–147k | about 76k–131k |

- **Fix.** Rebase and update the baseline line. Recompute these figures, the slab share and the cashew limit in section 6 at 15%, or say why the garden uses 25%. Tell F7 and F8 to build on the new portfolio, including `smmListingQuantity`.

### P3

**3. The breakdown has no place in the day and no switch (5.2, F1, F3). Deduction 0.05.**

- **Evidence.**
  - F1 ships the whole level table. The breakdown worker comes two issues later, in F3. The right-hand column starts when "question 3 allows breakdowns", which may be before F3 exists.
  - Nothing says when the worker runs. `route` follows `garden.open` directly and deposits ranked items toward #1. Immense and colossal mushrooms are paused, but giant and bulky are not. A giant picked at level 4 for a bulky gap would go into the case before it is broken down.
- **Effect.** Small. Immense mushrooms pile up until F3, or a giant is displayed instead of becoming a slab and a bulky.
- **Fix.** Use the right-hand column only when question 3 is approved **and** F3 is live, through one setting. Run the breakdown inside step 4 of `garden.open`, straight after the pick.

**4. Part of F7 lives in another repository (F7, section 8). Deduction 0.05.**

- **Evidence.** The sale guard (`smmMuseumSaleQuantity`) and the spending guard (`smmMuseumReservedCopies`) are in KoLUtils (`smmUtils.ash:4981`, `:5063`). The plan never mentions KoLUtils. Both guards already have a per-item override: `smm.IR.museumSell.<id>` and `smm.IR.museumSpend.<id>`.
- **Effect.** An implementer who changes only this repository leaves the guards on the old rule.
- **Fix.** Name KoLUtils in F7 as a paired change. Record question 3's approval with `smm.IR.museumSpend.<id>` for the larger sizes.

**Note, no deduction.** F0 looks up homeowner's loam and gives it no pause. If F5 buys several trial doses at once, the route deposits all but one. Buy each dose just before using it.

## Round 5 findings, checked

| Round 5 finding | Result |
|---|---|
| 1. No healing before the garden fights | Fixed. 5.1 heals first without Meat and checks the gate again. F1 tests both cases, and section 9 counts a failed gate as a miss. |
| 2. Museum hold blocks the listing | Fixed in F7, with a test. |
| 3. Ledger missing on bad days | Fixed. It is written from `close.report`, which is last in the task list and runs in teardown. An error is only a note, and `garden.close` is registered before `close.spend`. |
| 4. Trial's second pass deposited | Fixed. The pause is `all` before the first purchase, and F5 checks it on day two. |

## What holds up

- **garbo (2.1).** Checked again at the pinned commit. `canSwapGarden`, `setupGarden`, `restoreGarden`, the three rose tasks and the "Swap Garden and Harvest" condition all match. Both setting names, `_garbo_blackRoseFightsDone` and `_garbo_roseGardenLooted`, are right, and setting them does skip those tasks.
- **Rock safety net.** garbo harvests a starting garden only if KoLmafia counts something growing. KoLmafia sets the rock seed count to 1 when any plot has grown, so the second safety net works.
- **Day passes.** An active pass sets `_blackRoseGardenToday`, which makes `canSwapGarden()` true, as 2.1 says. libram's `installed()` still sees only a planted rose, so F5's first step is needed.
- **Grandpa.** The `grandpa` command sends the topic, and KoLmafia stores `demonName15` from the reply. Our own worker does wait for quest step 9.
- **Mushroom breakdowns.** All six sizes and the house are plain usable items, used one at a time, so a worker that checks the result after each use is simple to write.
- **F7's purchase rule.** Buying, depositing in the same pass and setting c\* already happen in that order, in both versions of the portfolio. Leaving the test out of that path is a small change, and it lets c\* rise.
- **F8.** One check in `smmMuseumDepositAmount` covers the route, the spending step and `crimbo.store`. The spending step deposits without stopping at tenth place, so the test "a `top10` item stops at top ten" is the right one to have.
- **Buy map.** The three keep values match the file. Its price limits are far below market, so it will not buy paused items.
- **Tasks and state.** The teardown list, the capacity list, the repeatable close task, the reset of underscore settings at rollover and the ten-swap cap all fit the engine. A normal day with one retry and one later run stays within the cap.
- **Overlap with today's `main`.** The garden planner, route runner, Museum policy and task engine are unchanged there, so F1, F2 and F4 are not affected.
