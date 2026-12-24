# Garden slot plan, round 10: KoLmafia/ASH expert

Score: 9.85/10

The garden schedule, F8 and F9 can be built as written, and both of my round 9 findings are fixed. Two small gaps remain. One is in F7's rule for when the spending step skips an item. The other appears only when tall grass becomes the default overnight crop.

Line numbers are from this worktree (`2940f25`). I read garbo's `garden.ts` at `bb3bf55` and KoLmafia's `ShopCommand`, `DisplayCaseCommand` and `GrandpaRequest` at `main` again. Sales counts are from pricegun, 2026-12-24.

## Findings

### P3

**1. F7's skip rule would shut items we resell out of the Museum purchases (F7). Deduction 0.1.**

- **What the plan says.** The portfolio "skips an item only while we hold loose copies marked for sale, have some listed, or sold some in the last 14 days". A test asks that "no item is both sold and bought within 14 days".
- **Evidence.**
  - Only the first of the three conditions depends on the keep-or-sell test. The other two apply to any item in our shop.
  - Our shop also sells items for other reasons. The NPC resale step buys from vendors and lists the copies in the same pass (`smmSpendNPCBuy`, `smmSpend.ash:775`), and `stockTop10Item` stocks a list of vendor goods (`smmUnrestricted.ash:154`). Both can list an item that still has an open Museum gap.
  - In the 11-26 capture, 16 of the 57 ranked items in our shop had an open Museum gap, five of them to top ten.
  - Of the 253 items the portfolio bought from 11-27 to 12-23, five were also in our shop or resold by the NPC step: grapefruit, lemon, bowl of rye sprouts, creamsicle and Gnollish pie tin. The first four were top-ten purchases. The rule would block such purchases whenever the listing or sale falls inside its window.
- **Effect.**
  - An item we resell regularly is never bought for the case, even when its gap is cheap and the test says "keep". This also contradicts F7's own "never skips a gap for its cost" and "keeps its present order".
  - Read literally, the new test also fails on every NPC resale, which buys and sells the same item by design.
- **Fix.**
  - Make all three conditions depend on the test: "It skips an item only while **the test marks it for sale** and we hold loose copies, have some listed, or sold some in the last 14 days."
  - Limit the test case the same way: no item **the test marks for sale** is bought by **the portfolio** within 14 days of a sale.
  - Add one case: an item with NPC resale copies listed and a cheap top-ten gap is still bought and deposited.

**2. When tall grass is the default overnight crop, patches from a missed day are dug up (section 6 first row, 5.1). Deduction 0.05.**

- **What the plan says.** With question 5 approved, a rock set worth less than one fertilizer makes grass the daily crop, and it stays planted overnight. Section 6 expects this from January.
- **Evidence.**
  - Step 1 of `garden.open` harvests a crop named in `smm.IR.gardenHeld`, or rock with two or more days' growth. Default overnight grass is neither: the held record is written only for an absence or a campaign.
  - Step 2 then plants the rose, which removes the standing grass. The fresh grass in step 5 has one patch.
  - `smmGardenEnsureGrass()` has the same limit: it harvests "the standing rock or absence crop". garbo does not cover this case either. Its `setupGarden()` does not harvest a garden that starts as tall grass.
- **Effect.** One missed day loses one patch and two lose two, about 15k each by the plan's own value. With rock, the missed-step table keeps that growth.
- **Fix.** Give overnight grass the same treatment as rock. In step 1: "If rock **or tall grass** is planted with two or more days' growth, harvest it", every patch. In `smmGardenEnsureGrass()`, harvest standing grass whenever nothing was harvested today, held or not. Add one F1 case: default overnight grass with two and with three patches, with `garden.open` run and missed.

## Round 9 findings, checked

| Round 9 finding | Result |
|---|---|
| 1. The market limit would deposit a Mu | Fixed. A rate of zero now means unknown, and the item is neither deposited nor listed. With today's sales, `smmSpendDailyRate` gives zero for the Mu and the colossal, so F7's two tests describe the real cases. |
| 2. A hand sale before F8 can be bought back | Fixed in question 1. |

## What holds up

- **The 180-day limit.** At today's rates our share of 180 days' sales is far above what is needed for gravel, whet stone, fertilizer and Stooper, so all four stay for sale.
  - *Note, no deduction.* If gravel stops selling after the holidays, its rate drops to zero around 01-05, because fewer than three selling days are left in the 14-day window. New gravel then waits, neither listed nor deposited. That can be undone later, and question 1 already moves the held copies by hand.
- **Shop commands.** `shop put using storage <n> <item> @ <price>` and `shop take all <item>` both exist and do what F7 and F8 say.
- **F0.** `display put <n> <item>` moves an exact count from the inventory. `grandpa Gulrosa the Black` stores `demonName15` from Grandpa's reply. The 44 hatchlings are the right number: KoLmafia lists 45, and one is already ranked. Looking them up is safe while the copies stay in storage, because the route deposits from the inventory only (`smmIRGenerateMuseumDeposits`, `smmIotmRoute.ash:74`).
- **Marshroom (new).** It is tradeable and displayable, so a lookup and an exact deposit work as for the other items.
- **garbo (2.1).** `canSwapGarden`, `setupGarden`, `restoreGarden` and the monster refresh match the text. `_garbo_blackRoseFightsDone` skips the refresh that would otherwise stop with an error.
- **Task wiring.**
  - Every garbo start goes through `smmDTGarboRunFor`, so one call there covers them.
  - `garden.close` needs exactly the two allow lists the plan names (`kSmmDTeardownTaskIds`, `smmDCapacityLockAllowsTask`). On a labyrinth day the finish also runs phase 7, so nothing more is needed.
  - `close.report` is on the critical list, so treating a ledger error as a note is right.
- **Recovery.** The interrupted-route repair is still in `smmIRPrepareRoute`, and the settings are saved in `smmIRRunPlan`, so the shared begin/end pair is needed. A lock from the same day still stops the route, and the plan handles that.
- **F8 and F9.** The code still behaves as they describe: the gap counts stored copies, while deposits and listings take only what is in the inventory (`smmMuseumStock`, `smmMuseumDepositAmount`, `smmPortfolioSurplus`).
- **5.2 and 5.5.** The level rules give one action in each case. The planner parts to remove are all in `smmGardenPlanner.ash` under the names the plan gives.
