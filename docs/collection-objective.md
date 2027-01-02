# Standing automation objective: Museum collections

The primary objective is **rank #1 for every permanent displayable item in the Museum**, with **top ten accepted as an intermediate result**. Rankings measure copies actually in the Display Case. Inventory, closet, storage, shop listings, learned familiars, tattoos and buffs do not themselves improve that rank.

**Expiring items excluded (Sacha, 2027-01-02):** All expiring items — including quest items (`it.quest`), rollover-expiring items (`Lasts Until Rollover`), and `perishable` items (`"perishable"` attribute) — are excluded from Museum / Display Case consideration across `smmMuseumPolicy.ash`, `smmSpend.ash`, `smmTargets.ash`, `dc.ash`, `event.museum`, and Crimbo close automation (`smmMuseumDisplayable`).

Meat is purchasing power for this objective. An action can be productive by generating cash to buy missing collection items, acquiring missing copies directly, or providing an earning improvement whose future collection return covers its opportunity cost. Maximum daily Meat and exhausting daily charges are not independent win conditions.

## Implemented in the shared daily route

- Use `dc.ash`'s existing validated Museum ranking cache and lookup helpers. Compare against other collectors, excluding our own entry so an existing lead does not ratchet its own target upward. Prefer strictly exceeding the strongest other collection, with the existing overshoot setting as a buffer; separately track the strict top-ten entry threshold.
- Count Display Case copies separately from eligible owned stock. Owned stock can fund a placement, but it is not reported as an achieved Museum rank until a transfer is confirmed. Keep worn equipment and shop listings out of committed case stock. Respect existing `saveAmount` operating-stock rules, with `smm.IR.keepItem.<item ID>` as an explicit override. The route and `dc.ash` share this rule (`smmMuseumKeep`).
- Value a retained tradeable copy at avoided acquisition cost, capped at the remaining target. Value surplus at realizable sale proceeds. Never add both for the same copy. If a needed copy is consumed in a recipe or drink, charge replacement cost; a batch can contain both needed and surplus inputs.
- Score progress toward the next rank milestone as separate non-cash utility, using `smm.IR.museumRankValue`. Without it, a milestone is worth half a point at the Museum's Meat price c\* (`smm.museum.placePrice`): the spending portfolio records it as twice the cost of the dearest whole gap it bought outright that day (`smmMuseumRankValue`, 2026-12-03). Until a gap has been bought, the default is the existing value of a turn. Unavailable ranking data receives no invented direct-collection credit or rank claim.
- Compare placement with profitable crafting/transformation in the same resource solve. New outputs are earmarked first, not immediately deposited ahead of their possible conversions. Placement uses the same physical-item capacity as crafting; selected placement quantities are transferred in batches and must produce the expected increase in the actual case count. When KoLmafia's count falls short after a transfer the game accepted (it books an item whose name holds a comma under the wrong item), the case and the inventory are re-read from the game, and the deposit is confirmed only if the case holds the copies and the inventory no longer does. The route never removes case copies.
- Keep unrated route outputs reserved. The common `stockItem` helpers preserve these holds and stock needed for the acceptable top-ten threshold. They do not make hidden Museum requests during store heartbeats. Unknown rankings block automatic stocking of that item until a usable snapshot or explicit per-item liquidation policy exists.
- Keep a Gross Prophet chrysalis as a collectible hatchling in Museum mode. A learned familiar cannot be displayed. Other one-time learning, tattoo use, consumable use and item destruction require accounting for the collectible copy's opportunity cost.
- The garden slot is run by the garden schedule ([slot-plans/garden.md](slot-plans/garden.md) 5.1): several plantings a day in a fixed order (rose, rock, mushroom visit, tall grass, the night crop), at most 10 verified swaps. The mushroom is fertilized to the open top-ten gap that needs the fewest visits and picked there (5.2). The route still prints every owned garden's forecast for comparison, with Museum credit for a limited gap counted once.

## Owned copies and item values

Owned copies are never free while the Museum still needs them. `smmMuseumSpareCopies(item)` counts the copies beyond the #1 target (with buffer); only those may be spent, and an item without a usable ranking snapshot has none. `smmMuseumOwnedValue(item, quantity)` prices spending copies: spare copies at what they could otherwise be turned into (`smmItemLiquidValue` from `smmValue.ash`: mall, conversion or autosell), needed copies at their replacement price (`smm.IR.museumCopyValue.<item ID>`, else the mall price). An untradeable needed copy with no explicit value is effectively priceless and is never spent.

Untradeable items that no recipe makes can never be replaced, so they are held longer (Sacha, 2026-12-15): they stay in the Display Case or in reserve until we hold first place with 50% to spare, that is 1.5x the count that takes first place (strongest other collection + 1), and never less than the usual #1 target. Only copies above that may be used. KoLUtils `smmMuseumKeepTarget` applies this in `smmMuseumReservedCopies` (every `museumSafe*` guard and `smmMuseumSpareCopies`), and `SmmMuseumGoal.keep` applies it in `smmMuseumInput`.

Making a new copy always costs its inputs, even after #1: `smmItemValue` prices an item that can't be bought by what it is made from (FantasyRealm mead = 100 Rubees x the value of a Rubee).

`diet.ash` follows this: owned untradeable food, drink and spleen items are limited to spare copies, and a bought item is bought fresh instead of eating a reserved copy.

Scripts outside the route spend items through the `museumSafeEat/Drink/Overdrink/Chew/Use/Create` wrappers in `smmUtils.ash` (and `consume()`, which checks the same rule). They behave like the built-ins but refuse to spend copies the Museum still needs; for tradeable items they first get fresh copies with `retrieve_item`. Crafting checks every ingredient, and `fullAcquire` only folds when every other owned form has a spare copy. Reusable items are not checked. A blocked spend prints why and names `smm.IR.museumSpend.<item ID>=true`, the per-item override.

One narrow exemption: the locket sweep may use a grimstone mask the Museum reserves, at most 2 ever, while Rumpelstiltskin's zone still has missing locket monsters (`smmCMaskBlock`, #166; the reasons are in [daily-script.md](daily-script.md)). No other script may.

Deliberately not guarded: installing IoTM workshed and campground items (model train set, Dramatic range, Queue Du Coq kit, saltwaterbed), which is how those items are used, and the IoTM route's own crafting, which already applies this policy through `smmMuseumInput`. Store stocking still protects only the top-ten threshold (`smmMuseumSaleQuantity`), because a sold tradeable copy can be bought back.

## Commands and controls

```text
iotmroute plan
iotmroute run
museumroute floaty rock helmet
```

`museumroute` refreshes your case and reports actual Museum thresholds, eligible owned stock, the acquisition gap, and rough funding at the current one-copy market quote. It does not buy items or move copies. Bulk availability/prices may differ. Existing `dc --dry-run rankup <item>` remains available for reviewing purchases before using the existing buying utilities.

Museum policy is enabled by default. Relevant settings:

- `smm.IR.museum=false`: opt out to the previous monetary policy.
- `smm.IR.museumDeposit=false`: hold acquired copies without automatic placement.
- `smm.IR.museumBuffer`: override the existing `smm.dcOvershootAmount` (default 11).
- `smm.IR.museumRankValue`: utility of completing a rank milestone, separate from Meat proceeds. Unset: half of `smm.museum.placePrice`, or a turn's value.
- `smm.museum.placePrice` (written by `smmSpend`): c\*, Meat per Museum point, from the dearest whole gap the spending portfolio bought that day, counted only once the case itself holds the place ([#591](https://github.com/sachamm/KoL/issues/591)); `smm.museum.placePriceItem` names that item. It is written once at the end of a portfolio pass. From five buying days on it is the **steady c\***: the median of the last seven buying days, each at its dearest whole gap ([#599](https://github.com/sachamm/KoL/issues/599), garden plan 5.2.1). Before that it is the day's own value. The spending step owns it, so every reader gets the steady value: the route's rank value, the completion unlock value, the metrics and the keep-or-sell test. Nothing limits the portfolio's own purchases by it, because they set it.
- `smm.museum.placePriceDays` (written by `smmSpend`): those buying days, `<yyyyMMdd>:<price>`, oldest first. `_smm.museum.placePriceDay` is today's dearest whole gap.
- `smm.museum.placePriceEstimate` (written by `smmSpend`): fallback c\* for the completion and metrics reports when no whole gap has been bought. A pass that buys no whole gap stores twice the quoted cost of the cheapest verified whole gap its allowance could not cover. The route's rank value does not read it.
- `smm.IR.museumCopyValue.<item ID>`: explicit replacement/opportunity value when market acquisition is unavailable; it is not a claim of resale value.
- `smm.IR.museumSell.<item ID>=true`: explicit liquidation override for that item's automatic store stocking, to fund other collection goals.
- `smm.dcAllowRemoval=true`: let `dc top10` (and the store stocking that calls it) take copies out of the case again. By default copies in the case stay there, so the stocker no longer undoes the route's deposits toward #1.
- `smm.IR.keepItem.<item ID>`: operating copies to retain rather than placing or consuming them; zero can override an equipment/hatchling category reserve. The route's Museum step and `dc` (`dc top10`, `addall`, `rankup` and the store stocking that calls them) both hold these copies back. A run reserve is never lowered by it.
- `smm.IR.museumPause.<item ID>`: a per-item pause with four levels ([#579](https://github.com/sachamm/KoL/issues/579), [#590](https://github.com/sachamm/KoL/issues/590)). Under every level, copies you own still count as Museum stock and can still be used or sold by hand.
  - `buy`: `smmSpend` never buys this item. That covers the Display Case portfolio, the buy map, NPC resale, `smmSpendGuardedBuy` and KoLUtils acquisitions during a daily run. Copies you own are still deposited, and a surplus can still be listed. Purchases outside `smmSpend` (garbo, the diet, a `dc rankup` typed by hand outside a run) are not covered.
  - `all`: no automatic step deposits the item (the route, the spending step, `crimbo.store`), and the Display Case portfolio neither buys nor lists it. The route gives a copy no Museum value and does not hold new copies for a deposit. Other `smmSpend` purchases (the buy map, a guarded buy) still go through, so a key or pass bought for use is not deposited.
  - `top10`: the same as `all`, but only once the case holds the top ten. Until then copies are deposited up to tenth place, and the portfolio buys only the gap to the top ten, never toward first place.
  - `sell`: every level at once: never bought, never deposited ([#613](https://github.com/sachamm/KoL/issues/613)).
  - `off` lifts a default; blank uses it. Any other value counts as every level at once, so a typo neither buys nor deposits. The defaults are in `kSmmMuseumPauseDefaults` (`scripts/smmMuseumPolicy.ash`): `buy` for the Black and White Apron Meal Kit (11472), whose first place is over 45,000 copies away with no place in between, and the 72 goods on the workshed plan's [do-not-buy list](slot-plans/workshed-council/display-case-snapshot.md#do-not-buy-list) ([#609](https://github.com/sachamm/KoL/issues/609)). Of those, 20 are `top10`: the ones the plan stops at the top ten with nothing to buy (ten cabinet products, gin, boxed wine and eight train candies). Four are `sell`: the three single-stat wines and the luxury garment. The other 48 are `buy`. That includes velcro ore, cardboard ore and twelve train candies whose missing top-ten copies are to be bought by hand: `buy` does not stop deposits at the top ten, so set those to `top10` once the case holds it. The rose maze's drops are paused too ([#596](https://github.com/sachamm/KoL/issues/596), [garden plan](slot-plans/garden.md) section 7): `all` for the black thorn key (12331) and the statuary chunk (12333), `top10` for the black rose pentacle (12332). When one of these pauses ends, set the item to the next level or to `off`: blank brings the default back. `smm.IR.museumSell` does not lift a pause. Hand commands (`dc`, `display put`, `shop put`) ignore it, and a pause does not take down a listing already in our shop.

### Keep or sell: garden goods

F7 of the [garden plan](slot-plans/garden.md) ([#599](https://github.com/sachamm/KoL/issues/599), answered by Sacha on 2026-12-25). It covers **only the items of section 7's pause table** (`kSmmKeepSellItems` in `scripts/smmMuseumPolicy.ash`); extending it needs its own approval. `smm.IR.keepOrSell=true` turns it on. Without it these items behave like any other, except that three rules always hold: a Mu is never listed automatically, cashews and slabs are paused by default (below), and approved fertilizer use protects the fertilizer.

- **Answers.** Each item has one answer for the top ten and one for first place: *keep* deposits up to that step and no further; *sell* deposits nothing automatically and lets the portfolio list the copies.
  - Top ten kept at any price: the nine rocks, cornucopia, cashew, thanksgiving turkey, mushroom slab, Unspeakachu.
  - Everything else starts as "sell": every step to first place, the top ten of Stooper and Mu, and the items the questions do not name.
  - The eight Thanksgiving shop items are an approved keep: owned copies are deposited once they reach the top ten together. They are never bought or listed.
  - Immense mushrooms stop at the top ten, because breakdowns use them.
- **The test.** On each buying day a step is a keep if every copy missing from the case, at its average sale price, costs at most half the steady c\*. An answer changes only after three buying days in a row with the other result (`smm.IR.keepSell.<item ID>.ten` and `.first`). A day without a known price breaks the row. There is no test before five buying days.
- **Pauses come first.** A `museumPause` set by hand always wins, so clear it (blank) to hand the item over. Cashews and slabs are paused at `all` by default until the cashews are spent and the Mushroom Masquerade tattoo is settled, and so are the black thorn key and the statuary chunk; set those to `off` to hand them over.
- **Not sold by the portfolio:** Mu (by hand), the colossal while `smm.IR.museumSell.10488=true` (the garden lists one at a time), and fertilizer while it is used on the grass.
- `smm.IR.museumKeepTo.<item ID>` (written by `smmSpend`): `ten` or `none`, read by KoLUtils' sale and spending guards.

The existing paid-turn and cumulative collection-loss budgets still apply. Do not invent historical/current Museum quantities when the source is unavailable. Goal completion requires observed case counts and a usable ranking snapshot, and competitive thresholds can change later.

## Further work

This is the collection objective and the first rank-aware routing layer, not a claim of completed collections. Continue missing IoTM adapters in reverse release order. The spending step now makes one budgeted purchase/listing allocation across its rotating pool of verified quotes; see daily-spending.md for its ranking and cash rules. Repository legacy consumption, combat-item macros and owned-input production chains now share the collection guards described below. The existing common stocking helpers are guarded, but arbitrary third-party scripts and direct commands are not intercepted.

## Museum ranking store

Every Museum answer is kept and reused across days.

- **File:** `data/smm-museum-ranks-<player id>.txt`, one line per item: time of the request, number of collectors, your count and rank on that page, and the first 11 entries of the list (tied players each get an entry).
- **Requests:** there is no daily limit. Every request goes through `smmMuseumFetch` in `smmUtils.ash`, which counts them in `_smm.museumLookupsUsed` (cleared at rollover) for reporting. `dc refresh` and `targets refresh` pause a second between requests.
- **Use:** `lookupCollection` and the Museum guards use the stored ranking whatever its age. They ask the Museum only for an item never looked up; if that request fails, the ranking is unknown and the guards reserve every copy.
- **Rotation:** `dc refresh [n]` renews the `n` stalest rankings (default: everything looked up more than 20 hours ago). It covers the Display Case and every stored item: never-checked first, then oldest. Items you hold no copy of count as 30 days fresher, so the ones you are collecting come round first. It then lists the displayable items you own (inventory, closet, Hagnk's) that have no stored ranking, most copies first, without looking them up: a stored ranking lets `smmSpend` buy the item, so set `smm.IR.museumPause.<item ID>=buy` first where that is unwanted.
- **One item now:** `dc refresh <item>`.
- **Status:** `dc cache` shows how many rankings are stored, their ages, lookups made today, and how long a full pass takes.

The old daily `_smm.DCTop10For<item>` preferences are no longer written or read.

## Legacy consumption audit (December 4)

The repository ASH audit routes destructive `use` calls in automation,
unrestricted daily work and free MP setup through the common Museum guard,
including PvP helpers, quest sacks and consumable buffs. Existing route/diet
workers retain their explicit input models; IoTM installation remains exempt.
Reusable tools stay usable. The recovery script now checks shared organ holds,
uses guarded sausage consumption and stops when MP does not improve. PvP sweat
and mojo-filter loops stop on refusal instead of retrying unchanged state.

KoLUtils also guards owned crafting chains, preserving needed intermediate
collectibles and disabling automatic acquisition for the whole chain. The
utility fixture passes 222 checks and the daily gate passes 702; current Mafia
compiles both `smmdaily` and recovery. External scripts, combat item submission
and arbitrary purchase/choice URLs require their own explicit boundary; these
checks do not claim to intercept KoLmafia globally.

## Garbo value previews (December 4)

`museum-values export <requested-items.tsv> <new-smm-preview.json>` writes a
reviewable JSON object in garbo's current `garbo_item_values.json` format plus
an evidence TSV. The request map contains `item`, `true/false`. Output must be
a new `smm-*.json` basename; it cannot overwrite existing previews or install
account policy. No export was run against an account during offline work.

Each included item needs fresh cached Museum evidence matching the actual
Display Case count (seven days by default, `smm.IR.valueExportMaxRankAgeDays`,
maximum 30). Missing/future evidence refuses. The next copy's sale estimate
uses bounded liquidation capacity after existing stock. A needed copy can use
its known attainable replacement price or an explicit `museumCopyValue`.
Rank utility is included only when `smm.IR.museumRankValue` is explicitly set;
no empirical Meat price for a rank is invented. The evidence table separates
sale, replacement and utility instead of labeling their sum realized income.

These are one-copy marginal snapshots: inventory, market depth and rank tiers
change them. Review the evidence before using a preview with garbo. The format
follows upstream
[`price_garbo.ts`](https://github.com/loathers/garbage-collector/blob/main/packages/garbo/src/price_garbo.ts)
and [`garboValue.ts`](https://github.com/loathers/garbage-collector/blob/main/packages/garbo/src/garboValue.ts).
The seven-case fixture covers stale/unknown inputs, missing retained value,
explicit utility, completed tiers and JSON omission of unknown rows.

### Offline valuation and liquidation calibration

Two read-only offline calibration layers support calibrating `c*` (Meat per Museum
place) and liquidation parameters without mutating account preferences or installing
ungrounded overrides:

- **ASH helpers (`scripts/smmMuseumValues.ash`)**: `smmMVCalibratePlacePrice(gaps, budget)`
  filters invalid gap rows (including `points > 1.0`), orders valid buyable gaps by Meat
  per Museum point, and performs strict prefix allocation so the returned
  `[marginalPlacePrice, nextUnaffordablePlacePrice]` bracket for `c*` is never inverted.
  `smmMVCalibrateLiquidation(...)` compares observed realised sales for stocked items over
  a positive observation window against Pricegun 14-day market volume and quoted prices,
  reporting realised share (clamped to the 25% policy cap), realised/quoted price ratio,
  and capacity deltas against `smmDailyLiquidCapacity`.
- **Offline CLI (`tools/calibrate-museum-valuation.cjs`)**: ingests exported
  KoLmafia shop logs (omitting buyer names) or sealed, reliable `smm-income-opening-*.txt`
  files (verifying `zz:seal`, `meta:shopReliable`, `meta:shopUnknown`, and `meta:shopRows`
  receipt-count consistency), Pricegun/market snapshots (requiring explicit `activeDays`
  and `maxDayShare`, rejecting duplicate items, and enforcing `minSales`, 3+ active dates,
  and the 80% single-day spike filter), and fresh Museum gap snapshots (requiring explicit
  `rankAgeDays` and integer quantities, flagging upper-tail IQR outliers, excluding
  supply-censored unstocked items from realised-share statistics, and requiring an explicit
  `--days` or `--from`/`--to` observation window plus `--sales` input while rejecting
  receipt spans wider than the declared window). Note that `existingStock` is an
  end-of-window snapshot, so items listed only late in the window can appear as
  zero-turnover unless filtered to items stocked throughout the window. Without
  `--budget`, it reports frontier percentiles without inventing a single `c*`; with
  `--budget`, `impliedHalfPointMilestoneValue` reports `c* / 2` for a 0.5-point milestone.

```text
node tools/calibrate-museum-valuation.cjs --sales <shop-log-or-opening> [--no-sales-in-window] (--days <n> | --from <YYYY-MM-DD> --to <YYYY-MM-DD>) --market <market.tsv> --gaps <gaps.tsv> [--budget <meat>] [--json]
```

An empty `--sales` file is unreliable evidence, because a failed or truncated export is empty too; pass `--no-sales-in-window` when nothing sold in the window. The command exits 2, after printing the report, when a requested section is INCOMPLETE.

**Policy decision (#169, Sacha, 2026-12-24):** `smm.dailyGrind.marketShare` is
0.15 in `data/smm-prefs.txt`. Over December 10–23 the 75th percentile of the
realised share was 0.159, and the stocked high-volume items sold above that at
about market price. `smm.dailyGrind.liquidationDays` stays at its default of 7:
no script records daily shop stock, so it can't be calibrated.
`smm.IR.museumRankValue` stays unset, so the self-updating `c*` / 2 applies.

### Display Case transfer previews and receipts

`dc --dry-run` now propagates through top10/auto, addall, IoTM-wide,
location-wide and shelf-wide transfers, alongside top1 and rankup. Projected
receipts are labeled and leave inventory, closet, storage and the case alone.
Deposits use only eligible owned inventory/closet/storage, preserve operating
reserves, exclude locked storage, and never use native retrieval to buy a missing
copy. Confirmed receipts use the observed case delta even when a native request
returns false or only part of the request moved. A success flag without a case
change yields no receipt. Museum policy still keeps existing case copies unless
removal was explicitly enabled. The offline fixture exercises all transfer CLI
paths and refused, partial and stalled requests using synthetic stock.

## Proposed crafted-copy exception (disabled)

A modeled sale after reaching the top ten assumes explicit permission to sell verified non-scarce crafted surplus below first place. The existing first-place target remains in force. Unknown ranks never authorize a sale. Scarce stock, tested-item rules, pauses, sale keeps and unplaced holds remain protected. Recheck listing eligibility after a deposit because a top-ten pause can begin holding stock at that point.

The draft separates direct Museum and retained copies from sale copies. Only the first two add to both craft and Museum holds. A verified deposit releases the matching quantity once. A depleted hold must stay released when new stock arrives. Ordinary route holds still allow genuine surplus to be listed.
