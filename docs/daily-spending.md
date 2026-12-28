# Daily spending and grind controls

This is how `dailyGrind()` applies the spending rules in the aftercore goals: Meat goes first to purchases with a positive return, then to items on sale, biggest discount first; at most half of the day's net Meat is spent; nothing is bought more than 10% above the market price (Sacha, 2026-11-30); and "cheap" means 20% or more under the market price. The market price is the item's recent average sale price, read from Pricegun, not the current lowest mall listing.

The code is in `scripts/smmSpend.ash`, with NPC resale planning in `scripts/smmNpcResale.ash`. The earlier spending passes ran on November 25. **The new NPC resale pass and November 26 corrections have only been tested offline, logged out.** Set `smm.spend.dryRun = true` for the first day to see what it would buy.


## The day's ledger

The day opens at the Meat (on hand, closet and storage) held when the spending step last finished, which is normally the previous night's `close.spend` in the plan profile. Shop sales made since then, including while logged out, therefore count as today's net. The very first run has no earlier figure and opens at the Meat held at that moment.

The day's net is the Meat held now, minus the opening figure, with this script's own purchases added back. The collection budget is half of the net, less this script's spending, operating purchases and actual diet purchases, and never more than the Meat on hand. A day that loses Meat has a collection budget of zero.

**Other purchases.** `smmdaily` (see [daily-script.md](daily-script.md)) reads the day's session log and books every purchase that neither this step nor `diet.ash` made (the old daily code, garbo, buying by hand) as operating spend in `_smm.spend.operating`. Actual diet purchases are tracked separately in `_smm.diet.bought` and also debit the shared half-net cap exactly once. The diet retains its own additional planning budget. Collection allowance refreshes operating purchases while a daily run is active. Direct third-party and early diet spending can still exceed the eventual cap; the final report then remains incomplete rather than claiming compliance.

Only Meat is counted: items gained are not valued until they sell. Anything else that moves Meat between two runs (a gift, a manual Display Case purchase) lands in the next day's net too.

The cash budget is not labeled as verified resource profit. `day.open` now records a separate observation boundary: current cash, a local-session-log anchor and normalized shop receipts. The closing report separates observed new shop proceeds, cash gains following combat wins, other logged gains/losses, pre-observation cash and remaining unexplained movements. It preserves duplicate receipts and detects lost anchors, unparsed history and changed local-log boundaries. Buyer names are not stored in the new normalized evidence.

This observation window begins after login, so it cannot reconstruct overnight income, login breakfast, old-stock cost basis or every unlogged purchase/transfer. An unavailable opening does not turn the full historical shop log into today's income. `SMM_DAILY_INCOME_COVERAGE OBSERVED_WINDOW` means the specified window's source records were retained, while `RESOURCE_PROFIT UNVERIFIED` remains explicit. Shop proceeds are gross receipts, not earnings. The budget continues to follow the existing cash-basis policy, including overnight shop sales; no new exclusion of those proceeds is inferred.

## The spending step

Plan `goodnight` leaves stocking to `close.store` and the final portfolio pass to `close.spend`. If `close.spend` is off, dry or waiting for garbo, there is no fallback pass and the last completed spending step remains the boundary. Legacy `dailyGrind()` and `good_night()` retain their spending calls. It can run any number of times: each run spends only what the budget still allows.

1. **Positive return.** Reads `data/unrestricted_buy_map.txt` (item, what one copy is worth, how many to keep on hand). It buys an item when the mall price is under that worth, never paying more than the average sale price plus 10%, best return per Meat first. When Pricegun has no verified average, it skips the purchase. It buys only the shortfall against copies on hand, and copies listed in our own shop count as held, so it never buys an item it is selling.
2. **NPC resale.** Screens the installed KoLmafia NPC catalog for supported, accessible Meat shops. Compares pants-only batches with batches using one sleaze jelly, ranks profitable offers by projected profit per Meat committed, and recalculates quantity against the remaining daily budget immediately before buying. See the details below.
3. **Display Case portfolio: quotes.** One pass (`smmSpendPortfolio`) prices Museum items, then makes a single allocation that covers both buying toward Display Case places and listing surplus copies. It looks at tradeable items with a stored Museum ranking that hold surplus beyond the buffered first-place target, or that are short of first place while the collection budget (step 4) is above 0. It quotes at most `smm.spend.maxLookups` items a run, in three lanes that take turns (figures for the default 60):
   - **Gaps with a stored price (35):** to the top ten first, then by historical price times copies missing, cheapest first.
   - **Gaps without a stored price (10):** so that cheap items KoLmafia has never priced are found too.
   - **Surplus (15):** the most Meat at historical prices first.

   A lane that cannot fill its share leaves the rest to the others. Half of the first and third lanes is their best candidates, picked afresh each run. The other half, and all of the second lane, goes round by item id from the lane's own cursor (`smm.spend.portfolioCursor`, `smm.spend.surplusCursor`, `smm.spend.discoveryCursor`), so every candidate is reached over the days.

   An average sale price counts for a purchase only when at least `smm.spend.minSales` copies sold. Nothing is bought to probe for a price. The quote is KoLmafia's `mall_price`, the fifth-cheapest copy. A gap is offered in one of two ways:
   - **Copies on sale:** those listed at least `smm.spend.minDiscount` (20%) under the average. A read-only `searchmall` finds them and counts them, because the quote alone misses a sale of one to four copies. The pass makes at most `smm.spend.maxSaleChecks` such searches: first for quotes already under the sale price, then for quotes within 1.25 times it. Only the copies found are offered, never more than the gap, and at most the dearest one's price is paid. So a four-copy sale does not reserve the Meat for a hundred.
   - **The whole gap:** when no copies are known to be on sale. It may be bought only whole, paying no more than the average plus `smm.spend.rankCapPercent` (default 0, at most 10), and only while the quote is under that. `smm.spend.rankPass = false` turns these off, leaving only sales.
4. **Display Case portfolio: allocation.** Actions are ordered in tiers, and each item gets at most one action:
   1. surplus listings
   2. sale gaps toward the top ten
   3. sale gaps toward first place
   4. other gaps toward the top ten
   5. other gaps toward first place

   Within a tier, the biggest discount comes first, then the smallest quoted ceiling cost. Purchases spend the **collection budget**: the day's budget, but never more than the Meat on hand above `smm.spend.meatReserve` (default 0). The reserve applies only to this portfolio (`smmSpendCollectionBudget`), never to steps 1 and 2 or to other tasks' buys, so saving for a skillbook does not starve positive-return buys (#370). Copies bought go into the Display Case. The gap counts closet and storage copies, so when they close the place the purchase was for, the deposit pulls them in too, up to that place and no further ([#591](https://github.com/sachamm/KoL/issues/591)). The operating keep is met from stored copies first. A whole gap bought records its price per place in `smm.museum.placePrice` only once the case itself holds the place. Surplus is listed only up to a week of expected sales, counting the copies already in our shop (see [Expected sales](#expected-sales-q)), so nothing is added to a glut. It is listed at the lower of the quote and the average, and at least one Meat over the autosell price. An existing lower price in our own shop is kept, and the ask is then raised to at least 90% of the mall price (`smmMarketAsk`). Listings add nothing to the allowance until a copy sells.

Every purchase rechecks the current gap and the remaining collection budget. A whole gap is attempted only when its entire ceiling cost fits, and only when a read-only `searchmall` pre-check shows every missing copy at or under the ceiling. `searchmall` prints aggregated raw quantity/price summaries (`  <qty> @ <price> meat`, not filtered by `canPurchase()`) over a bounded 100-store sample, and it adds available NPC offers independently. Copies in our own shop are taken out of that total. The gap is skipped when the search fails, or when the sample shows too few copies, even if more might be listed beyond it: unknown stock buys nothing. Passing the pre-check does not certify complete buyable supply, so a purchase can still fill only part of a gap (#171).

An item whose quote leads to no purchase and no listing is not quoted again for `smm.spend.rankRetryDays` days (default 3, kept in `smm.spend.portfolioMiss`). That covers no usable average, too few sales, a quote over the ceiling, too little budget, short supply and a glut in our shop. Any purchase or listing clears the miss, so a partly filled gap is quoted again on the next run. When Pricegun does not answer, nothing is recorded. On 2026-11-24 nine gaps (about 2.5M Meat for nine #1 places) were bought by hand; that is historical evidence, not a corrected unattended run.

Some items are never bought here (`smmSpendBuyBlock`), whichever step asks. A surplus of them can still be listed:
- **Keep-or-sell items** ([#599](https://github.com/sachamm/KoL/issues/599), only while `smm.IR.keepOrSell=true`, [Museum settings](collection-objective.md#keep-or-sell-garden-goods)): before the portfolio, kept steps that the owned copies reach are closed with the exact count, closet and storage included. The portfolio lists the copies of a step marked "sell" by the usual steady-market rule. It buys such a step only while we hold no loose copy, list none and sold none in 14 days, then only the whole gap, and it deposits exactly the bought copies. The test's cost limit never applies to purchases. Copies that will not sell by themselves are named at the end of the step and in `close.report`.
- **Paused items:** `smm.IR.museumPause.<item ID>` set to `buy`, and by default the Black and White Apron Meal Kit and most of the workshed plan's do-not-buy list ([Museum settings](collection-objective.md)). The levels `all` and `top10` ([#590](https://github.com/sachamm/KoL/issues/590)) stop only the portfolio: with `all` it neither buys nor lists the item, and with `top10` it buys only the gap to the top ten and, once the case holds the top ten, buys and lists nothing. Cabinet and TakerSpace surplus held this way is listed by `workshed.surplus` instead ([#613](https://github.com/sachamm/KoL/issues/613)). Neither level blocks the buy map or a guarded buy.
- **The Crimbonium pickaxe, while KoLmafia lists Uncle P's offer** ([#588](https://github.com/sachamm/KoL/issues/588)). The mall search shows that offer as millions of copies at one price, but the price rises with each one bought that day. The pickaxe ladder buys with its own request and is not affected. The block ends by itself when KoLmafia drops the offer from its store list, which can be a little after Uncle P stops selling it; until then the mall search would still show copies that are not there.
- **Pending gem-pickaxe craft quarantine** ([#707](https://github.com/sachamm/KoL/issues/707)): while `smm.crimbo.gemPickaxePending` is non-empty, both `Crimbonium pickaxe` and the pending elemental Hell gem are blocked across `smmSpendWanted`, `smmSpendBuy`, `smmSpendGuardedBuy`, and `smmSpendPortfolio`, so `close.spend` never buys a quarantined gem whose full inventory floor reduced `smmMuseumStock` to `0`.

Every purchase is sized by the most it may pay per copy, so the budget cannot be exceeded. When a concurrent store sale arrives during `smmSpendBuy` (making observed Meat loss smaller than `bought * limit`), `smmSpendBuy` confirms the exact purchase cost from `session_logs(1)` between transaction markers; if the log line is delayed or unavailable, it books the conservative upper bound `bought * limit` into `_smm.spend.spent`, leaves `_smm.spend.logAdjustment` unchanged so a later log line is never double-booked into operating spend, and sets `smmSpendLastBuyEstimated` so `smmSpendPortfolio` still deposits bought copies while skipping `smm.museum.placePrice` updates ([#703](https://github.com/sachamm/KoL/issues/703)). Crimbo close top-up buys (`smmDCCTopUpItem`) similarly persist a conservative pre-purchase reservation in `_smm.daily.crimboCloseSpent` before buying and reconcile it after return. In a dry run nothing is bought or listed, no cursor moves and no miss is saved. The pass does nothing at all when KoLmafia cannot refresh our shop's stock.

Each run prints `Spending: portfolio sale checks <made> of at most <cap>, <n> with copies on sale; <n> surplus items not listed (…)`, and each listing prints the shop's stock, its target and the expected sales a day.

Price lookups are capped per pass per run. NPC resale and the portfolio rotation remember where they stopped and continue from there next run, so the lists are covered over several days. The collection purchase passes make no Museum requests; the NPC pass may look up the jelly's ranking to protect owned copies. Run `dc refresh` to store more rankings.

### NPC resale batches

**Off by default since 2026-12-09.** Sacha turned the pass off after the
December 8 shop check: 6,943 of the 6,954 Bowls of Scorpions bought on
December 1 were still listed, so 11 sold in a week (about 110 Meat profit on
3.1M Meat held). The listed stock is left in the shop. Set
`smm.spend.npcResale = true` to run the pass again; everything below describes
it when on. The pass needs KoLmafia started from its real folder: through a
junction, KoLmafia's NPC store list reads as empty and the pass says so and
stops ([#689](https://github.com/sachamm/KoL/issues/689)).

The December 2 turn-free snapshot still found the full 6,954-Bowl batch from
December 1 in the shop. It therefore supplies no evidence that this batch's
projected 69,540-Meat margin has been realised. Keep stock and projected profit
separate from sales; the turnover check was settled in [#159](https://github.com/sachamm/KoL/issues/159):
only 11 of 6,954 bowls sold in a week, so Sacha turned the pass off on 2026-12-09. No new resale batch was purchased by this pass.

The December 5 follow-up refreshed the shop again: all 6,954 Bowls of Scorpions
remain listed at 460 Meat. All 2,823 returned shop-log rows parsed, with no
Scorpion-bowl receipt. The returned window is finite; this is evidence of
unchanged stock and no observed turnover, not an exhaustive sales history.
The projected margin is still unrealised. No new resale batch was bought.

Demand is Pricegun's observed market sales over the **previous 14 complete UTC dates**, with zero for dates without sales and today's partial bucket excluded. At least three selling dates and `smm.spend.minSales` units are required; a single date contributing over 80% of volume is rejected as a spike. This is sampled market demand, not a promise that our shop will capture those sales.

The stock ceiling is `floor(volume / 14 × min(365, npcBufferDays) × npcMarketShare)`: the share of the whole mall's sales one shop expects to make, over the horizon. The defaults are 30 days and 25%, set on 2026-12-01 after a year of the whole mall's sales (14,261 bowls of rye sprouts, 3.85M Meat) was bought in one pass on 2026-11-30. Subtract all copies already in inventory, closet, storage, equipped or in the mall shop; Display Case copies stay out of this resale stock calculation. Thus 39 sales a day across the mall allow 293 copies, and none while 293 are held. Repeated runs cannot buy more stock on top of unsold copies. A lower remaining budget shrinks the batch, and a batch that no longer covers its costs is skipped.

The listing price is the lower of the recent average sale price and the median of Pricegun's returned recent transaction prices, rounded down. An existing lower shop price is retained and used to calculate profitability. NPC quotes in Mafia's mall-price cache are not evidence of mall resale proceeds. Newly bought copies are listed at this price, retaining any existing per-buyer limit; old copies are not added to the listing. These are projected proceeds; prices and demand can change while stock is selling.

Travoltan trousers must be in inventory or equipped and usable. Already-owned designer sweatpants or replica designer sweatpants can supply the same 5% discount instead. No equipment is bought automatically. Five Finger Discount is included when known. The script checks the exact visible item, vendor row, bulk-buy button and Meat-only price with the pants worn. Inaccessible stores, outfit conflicts, quantity-restricted catalog offers, closed holiday shops, coinmasters and special Doc Galaktik pricing are excluded rather than guessed from the old research snapshot.

For a jelly batch, include both the jelly's value and the spleen it displaces. The spleen default is `1.88 × smm.TurnValue`, the historical adventure yield per spleen of a sweet spleen item; `smm.spend.npcSpleenValue` can override it, including zero when that spleen would otherwise expire unused. Only an owned spare jelly beyond the Museum reserve is consumed. Otherwise one fresh copy is explicitly bought at no more than its average sale price, on the same spending budget. Unknown jelly prices or full spleen disable jelly batches while leaving pants-only trades available. The jelly is chosen only if its net profit beats both pants-only resale and skipping the purchase.

All price requests, stock checks, equipment changes and jelly acquisition finish **before chewing**. Automatic item sourcing is temporarily disabled. After confirming exactly one jelly disappeared and one spleen was used, the next game request is **one direct NPC bulk purchase of one item**. It never goes through `buy()` or falls back to the mall after chewing. Each further jelly-assisted item batch requires a fresh jelly. Previous pants and sourcing settings are restored afterward.

Quantity reserves enough cash for the full pants-only charge plus any jelly acquisition, even though the expected jelly charge is lower. Actual Meat paid is booked to `_smm.spend.spent`; `_smm.spend.logAdjustment` reconciles the NPC log's potentially higher pants-only quote so `smmdaily book` does not charge the discount again as operating spend. Failed listings leave the new stock in inventory, where it prevents a duplicate restock.

Before consuming or purchasing, `smm.spend.npcPending` records the item ID, quantity, expected unit cost and starting Meat. Failed/ambiguous chewing, an interrupted request, or an unexpected quantity/charge stops spending without retrying. This marker survives rollover. Check the session log, inventory, Meat and any remaining one-purchase discount; reconcile spending counters if execution was interrupted before booking, then clear the marker manually. Do not clear it just to retry an uncertain purchase.

In a dry run, no pants, jelly, Meat or shop listings are changed and the NPC cursor is not advanced. Printed offers are conditional previews against the current budget, rather than a simulated shared portfolio with hypothetical purchases deducted. Offline tests cover the demand window, annual ceiling, budget arithmetic, discount choice, vendor rows, receipt checks and log reconciliation; the actual game requests remain untested until a live run.

This replaces the old trigger in `secondBreakfast()` that ran `buyMallSpecials()` whenever total Meat was over 100,000,000.

| Setting                    | Default             | Meaning                                                                                                   |
| -------------------------- | ------------------- | --------------------------------------------------------------------------------------------------------- |
| `smm.spend.enabled`        | true                | `false` turns the step off.                                                                               |
| `smm.spend.dryRun`         | false               | `true` prints what would be bought and buys nothing.                                                      |
| `smm.spend.fraction`       | 0.5                 | Share of the day's net that may be spent. Capped at 0.5.                                                  |
| `smm.spend.minDiscount`    | 0.2                 | Discount that counts as a sale. Never under 0.2.                                                          |
| `smm.spend.minSales`       | 5                   | Copies sold recently before an item's average sale price is trusted for NPC resale or Display Case sales. |
| `smm.spend.maxLookups`     | 60                  | Items priced per pass per run.                                                                            |
| `smm.spend.maxSaleChecks`  | 15                  | Mall searches a portfolio pass may make to look for copies on sale. Zero buys no sales.                   |
| `smm.spend.rankPass`       | true                | `false` stops the portfolio buying gaps that are not on sale.                                             |
| `smm.spend.rankCapPercent` | 0                   | Percent above the average a gap that is not on sale may be paid, clamped to 0–10.                         |
| `smm.spend.rankRetryDays`  | 3                   | Days before an item whose quote led to nothing is quoted again (`smm.spend.portfolioMiss`).              |
| `smm.econ.marketShare`     | 0.15                | Our shop's expected share of the mall's sales, clamped to 0–0.25. See [Expected sales](#expected-sales-q). |
| `smm.spend.meatReserve`    | 0                   | Meat the Display Case portfolio's purchases leave on hand. Only the portfolio uses it; see step 4.       |
| `smm.spend.npcResale`      | false               | `true` turns on the NPC resale pass. Off by default since 2026-12-09 (see below).                         |
| `smm.spend.npcBufferDays`  | 30                  | Total resale-stock horizon, clamped to 0–365 days. Zero disables restocking.                              |
| `smm.spend.npcMarketShare` | 0.25                | Share of the mall's recent sales one shop expects to make, 0–1. Zero disables restocking.                 |
| `smm.spend.npcSpleenValue` | `1.88 × turn value` | Opportunity cost per spleen spent on jelly, in Meat.                                                      |

## Expected sales (q)

One figure, `q`, says how many copies of an item our shop can expect to sell a
day. It is `smm.econ.marketShare` (default 0.15, clamped to 0–0.25) times the
item's sales over the last 14 complete UTC dates, divided by 14. It is 0 unless
the market is steady: at least `smm.spend.minSales` copies sold, on at least
three dates, with no single date above 80% of the copies. The code is
`smmLiquidDailyRate` in `scripts/smmDailyPolicy.ash`. It replaced two models
that disagreed, 7 days of a 10% share and 180 days of a 20% share.

| Used for | Rule |
| --- | --- |
| Surplus listings | Our shop holds at most 7 days of q, and at least one copy when q is above 0. With q at 0, or a full shop, nothing is listed. |
| Farming and route values | New copies are worth their sale price only within `smm.dailyGrind.liquidationDays` (default 7) days of q, after existing stock. |
| garbo's price overrides (`smm.daily.garboValueItems`) | Full liquid value within 180 days of q, falling after that; never under autosell. |

`smm.dailyGrind.marketShare` is the older name of the share. It still works when
`smm.econ.marketShare` is not set.

Sacha settled both figures on 2026-12-24 (#169): a 0.15 share, and a farming
horizon that stays at 7 days instead of the 30 in the approved plan.

## The diet's purchases

`diet.ash` follows the same price rule and has its own budget, apart from the half-of-net rule.

**Never above the average sale price.** Before it settles on a plan, the diet looks up the average sale price (Pricegun) of every item the plan would buy in the mall. An item listed above its average is not bought: the plan is limited to the spare copies already owned, or made without the item, and a line says so. When it buys, the most it pays per copy is the planned price plus 30%, and never more than the average. Pricegun having no sales for an item, or not answering, counts as "unknown": no mall purchase is authorized. Spare owned copies can still be planned at their existing opportunity value. Items an NPC store sells for no more than the mall are not checked. KoLmafia's own mall buying (`autoSatisfyWithMall`) is switched off while the diet fetches an item it could not buy under its cap, because that path knows neither cap.

**Its own budget.** The diet may pay `smm.diet.budget` Meat a day (default 1,000,000, set by Sacha on 2026-11-29; `budget=N` on the command line overrides it for one run). `_smm.diet.spent` holds what its runs have paid today. Every run plans the rest of the day, and the purchases of that plan (copies beyond the spare ones owned, at the planned price) must fit in what is left. A plan that does not fit is made again with an adventure valued 15% lower, as often as needed, so the purchases that return the fewest adventures per Meat go first. When nothing is left, or nothing worth buying fits, the plan uses only what is owned. Either case prints an orange line.

The estimate counts everything the plan pays Meat for: store and mall purchases, the blue mana behind Ancestral Recall, pocket wishes, speakeasy drinks and sausage grinding. The budget also holds while the plan is carried out, because prices can rise between the plan and the purchase: no purchase may cost more than the Meat left at that moment, and a speakeasy drink, a store purchase or a sausage grind that no longer fits is skipped. Making an item from what is owned costs nothing and is always allowed. The run then stops with "cannot get" for that item, and the next run plans within what is left.

`smmdaily` leaves the diet's purchases (`_smm.diet.bought`) out of operating spend to avoid counting them twice, then debits them separately from the same allowance. They also lower the day's cash net like any other cost. A day that brings in 1,000,000 and pays 200,000 for the diet has netted 800,000: half is 400,000, of which 200,000 is already spent, leaving at most 200,000 for collection before other commitments. The report prints the diet's figures separately, and the price check covers its mall requests too. Food and drink bought through garbo, `tquillaFillUp` or by hand remain operating spend.

`tests/ash/smmDietTest.ash` checks the price rule and the budget; `tests/smmdaily-tests.sh` runs it.

## Grind controls

The paid-turn grinds that follow the IoTM route are `oasis`, `beerLens`, `ghostCostume`, `spacegate`, `fantasyRealm`, `pirateRealm`, `dailyDungeon`, `drip` and `gingerbread`.

- `smm.dailyGrind.<name> = false` skips that grind. `true` runs it whatever its logged return.
- `smm.dailyGrind.maxPaidTurns` is an optional daily turn budget shared by all of them. Once it is used up, the rest are skipped. Unset means no limit. It is separate from the route's own `smm.IR.maxPaidTurns`, which is also uncapped unless set.
- Each grind's turns, Meat change and items gained are logged and printed at the end of the run. Items are counted across inventory, closet and Display Case, at their average sale price (Pricegun), never above the lowest listing. An item with no recent sales counts at its autosell price: its listing is an ask nobody has met. Until 2026-11-24 the lowest listing was used, which valued 154 Oasis turns at 37.6M Meat (they brought about 75 mojo filters and 369,000 Meat) and kept the test below from ever skipping a grind. The history from then is cleared once, at the first grind after the change (`smm.grind.valueVersion = 2`), and is not used to skip anything before that.
- **Turn-value test.** The log is kept across days, weighted toward about the last 14. Once a grind has `smm.dailyGrind.minDays` (default 5) logged days, it is skipped while its return per turn is under the value of a turn. One that is clearly losing, under half the value of a turn, is skipped sooner, after `smm.dailyGrind.earlyDays` (default 2). A grind that brought in an untradeable item the Display Case still needs within its last `minDays` logged days is not skipped while that item is still short (`smm.grind.histMuseumItems.<grind>` keeps which ones): such an item has no price, and unbuyable Museum items come first. Once the Display Case has enough, the grind is judged on its return like any other. A grind that lost Meat has a negative return per turn and is judged the same way; only a grind with no logged turns counts as having no history, and it always runs. Until 2026-12-23 every negative return was read as "no history", so a losing grind was never skipped (#439).

A skipped grind prints an orange line with its figures. To clear a grind's history, remove its `smm.grind.hist*.<name>` properties.

The Oasis block now keeps banishes back only for the banisher grinds still to do that day: 4 for beer lenses, 8 for the li'l ghost costume, none when both are done.

## November 26 accounting and allocation corrections

Every `smmSpend` allowance decision during an active daily run first refreshes operating purchases from the session log, including purchases before `close.spend` and inside legacy `good_night`. Its common purchase boundary requires a verified average and clamps each caller's limit. Sacha's standing policy is that daily garbo runs unguarded: it buys at its own limits, and its purchases are booked to `_smm.spend.garbo` from the session log between the `smmDaily garbo BEGIN` and `END` markers, outside the shared allowance. The optional guard that could cap garbo's buys was never turned back on and was retired in [#545](https://github.com/sachamm/KoL/issues/545). Direct URLs and delegated third-party code are outside the common boundary and rely on the closing audit. The diet also fails closed on unknown mall averages; NPC purchases retain their documented treatment.

The closing price audit checks each mall request independently against an integer per-copy cap rounded down from its quoted average. Cheap purchases cannot cancel expensive requests for the same item. One quote per distinct item is reused; the default `smm.daily.priceCheckLookups` is 150. The report discloses unknown averages and unchecked items, so a lower explicit lookup limit cannot silently claim full coverage. Each audit keeps independent per-request evidence outside Git in `data/smm-price-audit-<date>-<ascension>-<player>-<journal-seq>.txt`, referenced by its journal notes; rerunning an audit does not erase earlier quotes.

These log lines are purchase requests, not proof of fills. Above-cap requests are potential violations requiring review of actual receipts and quote timing; cached quotes are not a reconstructed historical market. `SMM_DAILY_PRICE_AUDIT VERIFIED_REQUEST_CAPS` means the observed request ceilings passed, not that every purchase on other machines was observed. Unknown coverage, potential excess, evidence write failure or recorded spending above the shared cap prevents the close's complete marker. No purchases are undone or retried by the audit.

The version-4 grind ledger retains signed physical ownership changes across storage and equipment, session transactions and separate native-loot estimates. Consumed owned inputs count at Museum-aware opportunity value; selling reduces stock as well as adding Meat. Buying then consuming is charged through its cash cost. Equipment moves and reusable returns do not manufacture production.

Future paid-turn selection and collection-loss settlement use a separate **marginal liquidation estimate**. Positive copies receive sale-price value only within `floor(liquidationDays × q)` ([Expected sales](#expected-sales-q)), after subtracting existing non-Display-Case stock. Other positive copies receive only their autosell floor. The default horizon is 7 days, with a 15% market share; settings `smm.dailyGrind.liquidationDays` and `smm.econ.marketShare` clamp to 0–30 days and 0–25%. Zero gives autosell-only selection. The demand window, three selling-date requirement, spike rejection and conservative recent-price median reuse the NPC market parser; at least `smm.spend.minSales` units are required. Missing, stale or sparse demand gives no mall premium.

The full signed inventory estimate remains diagnostic. Evidence records the marginal estimate, demand, capacity and existing stock for each changed item. Version-3 and older selection history is discarded once; selection needs fresh samples. This is a conservative planning estimate, not realized sale proceeds or a calibrated guarantee of our market share. It can understate slow valuable drops. It does not increase the cash spending budget or liquidate any items automatically. To compare these parameters (`smm.dailyGrind.liquidationDays`, `smm.econ.marketShare`) against exported realised shop receipts offline without mutating settings, run `tools/calibrate-museum-valuation.cjs` (see [collection-objective.md](collection-objective.md#offline-valuation-and-liquidation-calibration)).

The old exemption for any recently acquired untradeable item is replaced by a known gap for a named output and a funded collection-loss allocation. See the daily-script operational corrections for settings and interruption behavior. The 100-adventure Museum cap remains in addition to that allocation.

When the optional guard is explicitly enabled, direct garbo `use`, `eat`, `drink`, `overdrink` and `chew` calls preserve the existing Museum reserve. Replacement copies use the guarded purchase path within automatic-buy settings, and finished copies must be present before native consumption. Unknown-rank existing stock stays reserved; reusable tools remain usable. This boundary does not cover crafting, ancillary items, direct URLs or delegated code.

## Prompt controls

Each yes/no prompt can be answered ahead of time with `smm.dailyGrind.<name> = true` or `false`. Unset, it asks as before.

| Name               | Prompt                                                           |
| ------------------ | ---------------------------------------------------------------- |
| `sea`              | Grind the sea location?                                          |
| `stopForBounty`    | Stop for the bounty?                                             |
| `useBanishers`     | Continue into the banisher section? `false` stops the run.       |
| `highItem`         | Continue into the high item drop section? `false` stops the run. |
| `dolphin`          | Use the dolphin whistle?                                         |
| `gingerbreadItems` | Grind Gingerbread City items when the leaderboard can't be won?  |

Other settings:

- `smm.dailyGrind.incomeReport = true` brings back the `currentIncome` and `incomeCalculator` reports, which are now off by default because they spend a turn of Asdon fuel and two outfit changes to print numbers.
- `smm.dailyGrind.asdonTurns` is no longer read: the workshed return never drives the Asdon (#611). The visit scheduler's Asdon load (#612) burns only base booze already held and spends no Meat.

## Museum-led choices

- The dolphin whistle is used when the item is worth more than a turn, or when the Display Case is known to be short of it.
- The Spacegate takes the zoological sample kit when both kits are usable and the Display Case is further short of zoological samples than plant samples.
- Not done yet: PirateRealm still always goes for Red Roger's reliquary, and the Drip choices are fixed. Both need new routes in their own scripts.

A missing li'l pirate or ninja costume, or a missing FantasyRealm reward, now prints a red warning and the run continues, so one failure no longer leaves the later daily resources unused.

## Collection portfolio (December 4)

After positive-return purchases, `smmSpendRun` now uses one bounded quote pool
and one allocation for collection purchases and surplus listings. It makes no
purchase probes before comparing items. Verified sale discounts come first
(top-ten gaps before first-place gaps); other rank gaps are ordered by their
full quoted ceiling cost. Non-sale gaps must fit in full. Sale quantities may
use a smaller allocation, and every actual buy rechecks the live daily budget
and its ceiling. Quote discovery rotates across stored Museum items, as step 3
of [the spending step](#the-spending-step) describes.

Only inventory beyond the buffered first-place target, operating stock and
earmarked holds may be listed. For an item in the buy map the listing also
leaves the buy map's keep quantity in inventory: a listed copy would be bought
back by the next positive-return pass. An item the [keep-or-sell test](collection-objective.md#keep-or-sell-garden-goods)
governs is the exception, a kept first place included: the buy map neither stocks
it nor holds its listings back (#688). Unknown rankings cannot authorize a listing.
Listings never increase the allowance: proceeds enter the cash ledger only
when a sale actually occurs. Existing lower shop prices and per-buyer limits
are retained. This is a deterministic bounded allocation, not a claim of a
global optimum or of available bulk quantities at a mall quote. The offline
Museum-order fixture covers cross-item competition, input evidence preservation,
whole-gap affordability, unknown rankings and unrealized sale proceeds.

During `smmdaily run`, cooperative KoLUtils acquisition uses an interpreter-local
typed purchase callback into `smmSpendLibraryBuy`. Explicit buys, `newAcquire`,
`fullAcquire`, Museum replenishment, store deficit retrieval and Asdon fuel
purchases use the shared half-net allowance and verified average-plus-10%
ceiling. Refused or partial purchases cannot fall through to native automatic
retrieval. Owned closet/storage moves remain available; implicit recipe sourcing,
fees and paid crafting are excluded under this policy. Purchases execute
sequentially so one offer cannot reuse cash already committed to another.
The callback is restored even on an abort. Plain garbo explicitly clears it
for its worker and restores it afterward, preserving Sacha's unguarded policy.
This covers cooperative repository calls in the daily interpreter; independent
scripts, purchase URLs and arbitrary native recovery still have separate
boundaries. KoLUtils also preserves the purchased Asdon fuel identity and stops
when a fuel request makes no progress rather than buying repeatedly.

The daily interpreter also installs `smmAcquisitionCraftAdapter` around owned-
input KoLUtils creation. Its free-method check runs before preparing ingredients
and again immediately before each native create. Ordinary cooking/mixing,
sufficient free fancy crafts, Knoll meatpasting and available still uses have
explicit support; paid turns, unmodeled fees and other methods are held. Owned
inputs alone do not prove a native operation is free. Automatic box-servant
repair is disabled during the scoped create, and restored afterward. Both
cooperative adapters clear for plain garbo and restore on return or abort.
Empty craft adapters retain standalone behavior. This closes that cooperative
fee path; it does not intercept arbitrary native methods or independent code.
The 46-case outcome and 288-case Utils fixtures include method, fee, logged-out
and callback-reentry refusals.

## Free craft allocation and recovery (offline draft)

The daily portfolio has separate discovery and dispatch hooks. Without a verified adapter it uses its existing two-argument planner. The craft-aware planner charges owned inputs at achievable proceeds, includes charge opportunity costs and reserves the same store depth and inventory across offers. A listing consumes spare inventory immediately and supplies no spendable cash. A zero-cash recipe still uses charges. Every selected prefix must fit the remaining collection allowance and the separate daily craft ceiling. A whole gap must fit before the first purchase. Untradeable utility is separate from tradeable discounts and cannot enter the sale tiers.

The purchase adapter is disabled. At [KoLmafia r29564](https://github.com/kolmafia/kolmafia/tree/4647b358106179d7b3213e4a0c604e8425923d2e), [visit_url](https://github.com/kolmafia/kolmafia/blob/4647b358106179d7b3213e4a0c604e8425923d2e/src/main/java/net/sourceforge/kolmafia/textui/RuntimeLibrary.java#L4811-L4852) uses GenericRequest outside relay overrides. Its [502 setting](https://github.com/kolmafia/kolmafia/blob/4647b358106179d7b3213e4a0c604e8425923d2e/src/main/java/net/sourceforge/kolmafia/request/GenericRequest.java#L1775-L1783) does not establish [timeout safety](https://github.com/kolmafia/kolmafia/blob/4647b358106179d7b3213e4a0c604e8425923d2e/src/main/java/net/sourceforge/kolmafia/request/GenericRequest.java#L1828-L1835) or [redirect safety](https://github.com/kolmafia/kolmafia/blob/4647b358106179d7b3213e4a0c604e8425923d2e/src/main/java/net/sourceforge/kolmafia/request/GenericRequest.java#L2051-L2067). The script never changes that setting. A false value alone cannot authorize any submission. There is no native purchase fallback. Fixture examples exercise only the offline classifier. No live store, password handling, NPC receipt, creation, listing, cast, plan use or craft deposit has been accepted.

The draft ledger uses two matching generations in `smm-freecraft-ledger-v1-<id>.txt` and its `.bak.txt` companion. Preserve both files and the Daily journal if reconciliation stops. An ambiguous receipt freezes further purchases, including when the visible delta is zero. Verify the original quantity, session markers, inventory, case and currency changes before any manual resolution. Do not retry a purchase to test its outcome. Shared accounting stores absolute targets and a signed correction equal to prior correction plus logged purchases minus the charge. Rollover keeps outstanding holds and leaves yesterday's spend behind. Changing the emergency outfit preference cannot settle an open transaction.
