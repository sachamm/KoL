# Maximized Daily Goals Plan (`smmdaily` v2)

**Status:** Council-Approved Plan (2026-12-11; Round 1: `8.57/10` → Round 2: `9.86/10` → **Round 3: `10.00/10` unanimous** across 5 specialist reviewers; approved by Sacha).  
**Tracking Issue:** [#285](https://github.com/sachamm/KoL/issues/285)  
**Baseline:** Reconciled against `main` (`1c63eec`, 2026-12-13 — incorporating merged PRs #255, #257–#259, #264–#268, #280–#284, #287, #289; #288 (#274) merged later that day; #269's PR #290 is still open).  
**Supersedes:** [daily-script-plan.md](daily-script-plan.md) (2026-11-23, retained for historical record and council papers).  
**Serves:** [aftercore-goals.md](aftercore-goals.md).

---

## 1. Objective, Confirmed Decisions & Non-Negotiable Invariants

`smmdaily` serves two goals from [aftercore-goals.md](aftercore-goals.md):
1. **Goal 1 (Museum):** Reach #1 (top 10 accepted) in the Museum for every Display Case item by spending free, cheap, daily, and expiring resources to produce unbuyable items and liquid Meat, then converting Meat into Museum placements.
2. **Goal 2 (Completionism):** Maximally unlock and prepare every owned non-clan IoTM (zones, Combat Lover's Locket, Heartstone, Leprecondo, Sea maps, Toy Cupid Bow familiar equipment, IoTM tattoos/trophies). Progress wiped on ascension is excluded.

### Confirmed Policy Decisions (2026-12-11)
- **D1 — Garbo Fence & Dormant Guard Stack (Approved — Split into D1a & D1b):**
  - **D1a (Selective Inventory Fence — approved; built and switched on in Phase 2, `smm.daily.garboFence` stays `false` until then):** Enable `smm.daily.garboFence = true` for `inflammable leaf|drum machine`, dynamically add `Cincho de Mayo` *only* when `smmDTFiestaExitsLeft() > 0` at garbo start, persist borrowed garbo prefs in `smm.daily.garboFencePrefs`, auto-unfence a clean settled fence (`direction == 0`) on startup after `smmDPreflight()`, and keep Museum-reserved `inflammable leaf`/`drum machine` copies out of Hagnk's/shop (see §2).
  - **D1b (Dormant Guard Stack — Retire in Phase 4):** Keep `smm.daily.garboGuarded = false` permanently; retire the 4 dormant guard files (`smmDailyGarbo.js`, `smmDailyGarboAdapter.js`, `smmDailyBuyGuard.ash`, `smmDailyGarboEvidence.ash`) and their 14 tests in Phase 4 once 5 clean unattended runs + `smm-daily-metrics-v1` are live. *Tracked and carried out in [#545](https://github.com/sachamm/KoL/issues/545), which records how each prerequisite stood; the setting is gone with the files.*
- **D2 — Single Diet Owner (Option A):** `diet.ash` owns all organs (stomach, liver, spleen, mojo filters, Sweat Out Some Booze), non-organ turngen, and nightcap math. Build on `diet.pregarbo` (`diet.ash turngen fillBase sweat yes`, merged in PR #257) by programmatically injecting **`nodiet`** into `smmDTGarboCommand()` and `smmDTGarboFinalCommand()` (which also drives `diet.finish`'s Sweat Out Some Booze spend-downs via `smmDTGarboRun()`, controlled by `smm.daily.garboNoDiet = true`), keeping `diet.pregarbo` `[OPT]` so a transient non-organ failure never blocks `garbo`, and letting post-garbo `diet.turngen` grind newly-dropped sausage casings before `garbo.final`.
- **D3 — Value-Driven Completionism (100-Turn Sanity Cap):** `smm.daily.completionTurns = 100` is strictly a sanity ceiling over all paid completion turns, never a flat target. Free-fight ride-alongs run first (0 paid turns), Tier 1 positive-ROI unlocks run immediately, and Tier 2–3 paid turns are admitted strictly by marginal EV against `smm.TurnValue` under `smm.completion.dailyBudget` (see §3.4).
- **D4 — Carve Out Garbo First:** Garbo's purchases—already bounded by PR #284's matched `logprint("smmDaily garbo BEGIN/END <id>")` segments in `session_logs(1)`—are tracked in `_smm.spend.garbo` by a shared zero-cycle parser (`scripts/smmPurchaseLog.ash`) used by **both** `smmSpendRefreshOperating()` and `smmDailyGate.ash`, and excluded from `_smm.spend.operating` and `smmSpendAllowance()` deductions (avoiding double-penalizing `close.spend`, since garbo's Meat outflows already reduced `smmSpendNet()`).

### Non-Negotiable Invariants
1. **No Display Case removals** (`smm.dcAllowRemoval = false`).
2. **Critical-path isolation:** Optional task failures/aborts never block the revenue and rollover core (`forced.nc` → `sword.seed` → `garbo` → `nightcap` → rollover dressup → `close`). Early critical prerequisites (`day.open`, `mp.bootstrap`, `diet`) receive `kSmmDCriticalMaxAttempts = 2` (1 retry on abort) before halting with `CRITICAL_EXHAUSTED` so downstream phases never run on broken state (amended 2026-12-23, #419: `breakfast.second` and `forced.nc` are ordinary tasks, since garbo needs neither, and a breakfast summon `mp.bootstrap` cannot confirm is a shortfall that costs no attempt); on overdrunk nights, the guarded emergency rollover dressup in `Invoke-KolDaily.ps1` still protects rollover gear unless `haltKind == "INVARIANT"`.
3. **Rollover dressup on every overdrunk night, without relying on ASH `finally`:** In KoLmafia, `KoLmafia.permitsContinue()` becomes `false` after an ASH `abort()`, so gear-changing `maximize()` calls inside `finally` do not execute. Rollover dressup is therefore enforced via (a) an early pre-fragile task `goodnight.rollover_prep`, (b) post-`burnOverdrunkExcess()` re-dressing, and (c) a fresh top-level CLI `try;` emergency dressup in `tools/Invoke-KolDaily.ps1` (where `permitsContinue()` is reset). The emergency block runs only when overdrunk: a sober night that halts before `goodnight.rollover_prep` (for example `CRITICAL_EXHAUSTED` in `diet`/`garbo`) keeps its adventures for a manual or resumed run, so the runner does not change gear for it, and `diagnostics` reports that night `INCOMPLETE` rather than as a lost outfit.
4. **Honest accounting & acceptance integrity:** Never double-count kept vs. sold copies; never claim asking prices as realized cash; a night salvaged by runner resume after an optional-task abort preserves Meat and rollover but remains honestly marked `INCOMPLETE` (`candidateForLiveReview = false`) in `KolDailyDiagnostics`/`KolDailyEvidence`, preserving strict 5/5 unattended acceptance (#164).
5. **Account ownership & GitHub workflow:** Exclusive root/account leases for any live test; issue claiming and branch isolation per [AGENT_WORKFLOW.md](../.github/AGENT_WORKFLOW.md).

---

## 2. D1 Design: Selective Garbo Fence (`garboFence`) & Guard Stack Retirement (`garboGuarded`)

### 2.1 Exact Mechanics & Real Limits of `smmDailyFence.ash`
Inspecting `scripts/smmDailyFence.ash`, `scripts/smmDailyTasks.ash`, and `data/smm-prefs.txt`:
- **Inventory-only protection (honest boundary):** `smmDFence()` unequips (`smmDTakeOff`) and closets **inventory** copies (`item_amount(it)`) while `autoSatisfyWithCloset = false`, using dual-file intent/settlement journaling (`smm-daily-fence-<id>[-backup].txt`). Toggling `autoSatisfyWithStorage = false` does **not** close garbo's Hagnk's/shop bypass because `garbo`'s `acquire.ts` calls `take_storage`/`take_shop` directly (`autoSatisfyWithShop` is already `false`). Therefore, the true invariant for Museum-reserved `drum machine` and `inflammable leaf` copies is keeping them in the **Display Case** (or pulled into inventory before fencing), never sitting in Hagnk's or the mall store.
- **Item-by-item impact under D2 = Option A (`garbo nodiet`):**
  - **`Special Seasoning` (#2):** With `garbo nodiet`, garbo no longer runs `diet.ts` and does not consume or buy Special Seasoning; fencing it for garbo is no longer required (`diet.ash` already respects Museum spares). An existing fence list that still names it should drop it when D1a ships; the D1a list is exactly `inflammable leaf|drum machine` (+ conditional `Cincho de Mayo`).
  - **`inflammable leaf` (untradeable):** Garbo burns ~410 leaves/day into lassos and a day shortener purely from inventory (`tasks/dailyItems.ts:614-633`) and cannot buy them from the mall. Closeting inventory **100% stops** this leak (~30k–60k/day + Museum rank protection) with zero garbo breakage.
  - **`drum machine` (#4):** Closeting inventory protects owned inventory copies; garbo may still buy fresh mall copies if `sandwormValue() > mallPrice` (accepted under unguarded garbo). Upward-only DC deposits permanently protect Museum copies.
  - **`Cincho de Mayo`:** Only needs fencing when `smmDTFiestaExitsLeft() > 0` at garbo start (e.g., if `forced.nc` failed/skipped). Once `forced.nc` finishes all Fiesta Exits, leaving Cincho unfenced lets garbo monetize leftover `<60` Cinch.
- **Crash-recovery hardening for `garboFence = true`:**
  1. Persist borrowed garbo prefs (`autoSatisfyWithCloset`, `garbo_autoUserConfirm`) in a durable pref `smm.daily.garboFencePrefs` (matching `smm.daily.buyFence` in `smmDailyCore.ash`), restored on run startup so a forced kill never leaves prefs poisoned.
  2. In `smmDRun()` **after** `smmDPreflight()` (verifying `current_round() == 0 && !handling_choice()`, per `smmDailyFence.ash:247`) and **before** `day.open`: if `smmDFenceCurrent.direction == 0 && smmDFenceCurrent.fenced != ""` (clean settled fence from a prior mid-garbo crash), auto-run `smmDUnfence()`. Reserve manual abort strictly for ambiguous mid-transfer states (`direction != 0`).

### 2.2 Retiring the Dormant Guard Stack (`garboGuarded = false`)
- **Footprint:** 684 lines across 4 production files (`smmDailyGarbo.js`, `smmDailyGarboAdapter.js`, `smmDailyBuyGuard.ash`, `smmDailyGarboEvidence.ash`) plus 14 test files that run on every CI build for code disabled since 2026-11-30 (dropped by Sacha on 2026-12-01: garbo always runs unguarded, and the guard code stays off behind `smm.daily.garboGuarded`).
- **Why retire in Phase 4:** `smmDailyGarboAdapter.js` monkey-patches private, unexported garbo bundle symbols (costing 8 quality cycles 20–27). Once 5 clean unattended runs + `smm-daily-metrics-v1` are live, whole-run deltas + `garboResults*` + session-log Barf parsing replace `smmDailyGarboEvidence.ash` (#179) without monkey-patching garbo internals.

---

## 3. Unified Economic & Valuation Engine

### 3.1 Museum Score & Marginal Turn Value
- **Score:** `S = N₁ + 0.5 × N₁₀` (verified DC copies only; unify `smmTargets.ash` and `smmMuseumPolicy.ash` to strictly beat 10th-largest other collection: `others[count-10] + 1`).
- **Turn Value (`smm.TurnValue` & `valueOfAdventure`):** `4,500` Meat/turn now (6-day Barf cash average: `4,592`). After ≥5 consecutive `COMPLETE` runs, recalibrate weekly to the 7-day exponentially weighted mean of measured Barf raw Meat/turn + calibrated liquid drops (excluding Sword of S Words loot), clamped to `[3500, 10000]`.

### 3.2 Exact D4 Spending & Half-of-Net Accounting (Zero Import Cycles)
1. **Shared leaf parser (`scripts/smmPurchaseLog.ash`):** Zero-import-cycle leaf imported by **both** `scripts/smmSpend.ash` and `scripts/smmDailyGate.ash`, extracting PR #284's matched-segment parser so standalone `smmSpendBudget()` / `smmSpendRefreshOperating()` and `smmDBookPurchases()` / `smmDPriceCheck()` use one identical parser.
2. **Garbo log boundaries (built on merged PR #284, #278):**
   - `smmDTGarboRun()` emits `logprint("smmDaily garbo BEGIN " + segmentId)` immediately before `smmDCommand(command)` and `logprint("smmDaily garbo END " + segmentId)` inside `finally` (covering `garbo`, `garbo.final`, and `diet.finish`'s Sweat Out Some Booze garbo spend-downs, which invoke `smmDTGarboRun()`).
   - **Hard-kill resilience:** Only a **matched** `BEGIN`/`END` pair with identical `segmentId` attributes purchases to `p.garbo = true` (per PR #284's `scripts/smmDailyGate.ash:41-66`). If a forced kill leaves an unmatched `BEGIN`, that incomplete segment is conservatively audited as non-garbo rather than risking exempting subsequent manual purchases—without depending on non-logged `print()` task headers.
3. **Carve out garbo first (D4 arithmetic):**
   - `garboSpend = sum(p.quantity * p.price for p where p.garbo == true)` → persisted monotonically in `_smm.spend.garbo`.
   - `nonGarboOperating = max(alreadyBooked, max(0, logTotal - smmSpendLoggedSpent() - dietBought - garboSpend))` → persisted in `_smm.spend.operating` (both in `smmSpendRefreshOperating()` and `smmDBookPurchases()`).
   - `net = smmSpendLiquidMeat() + smmSpendSpent() - startMeat`. *(All Meat outflows—garbo, mall `dietBought`, and non-mall diet spend `_smm.diet.spent - _smm.diet.bought`—already reduce `liquidMeatNow` and `net`. Under Sacha's standing diet rule in [daily-spending.md](daily-spending.md#the-diets-purchases), mall `dietBought` continues to debit the half-net allowance once while non-mall diet spend is not deducted a second time; D4 specifically carves out `garboSpend` first so garbo's operating costs do not additionally crowd out `close.spend`.)*
   - `collectionAllowance = min(my_meat(), max(0, floor(max(0, net) * smmSpendFraction()) - smmSpendSpent() - nonGarboOperating - dietBought))`.
   - `smmDBudgetProblem()` evaluates the exact same formula (`spent + nonGarboOperating + dietBought <= floor(max(0, net) * fraction)`) and reports `_smm.spend.garbo` on its own audit line.
4. **Price ceilings:**
   - Positive-return / operating buys (`smmSpendPositiveReturn`): ≤ `smmPriceCap(average)` (**110%** of verified Pricegun average, Sacha 2026-11-30).
   - Discount sales (`smmSpendPortfolio` Tiers 1–2): ≤ `min(tier1Price, floor(0.80 * average))` (≥20% off).
   - Bulk non-sale DC rank fills (`smmSpendPortfolio` Tiers 3–4): ≤ `floor(average * (100 + smm.spend.rankCapPercent) / 100.0)` with `smm.spend.rankCapPercent` defaulting to **`0`** (**100%** of verified average, clamped `[0, 10]`).

### 3.3 Repairing `smmSpendPortfolio()`, Reviving `c*`, and Unifying Liquidation (`q`)
1. **Pre-ranked candidate queues:**
   - **Gap queue (45 of `maxLookups`):** All known-rank gaps sorted by `(toTen ? 0 : 1)` then `historical_price * gap_qty` ascending (routing `historical_price == 0` into a dedicated 10-slot discovery slice so unpriced cheap items are never starved), rotated by `smm.spend.portfolioCursor` and skipping items inside `smm.spend.rankMiss` (`rankRetryDays = 3`).
   - **Surplus queue (15 of `maxLookups`):** Held surplus items sorted by `surplus * historical_price` descending, rotated by `smm.spend.surplusCursor`.
2. **Tier-1 small-lot sale discovery without over-reservation:**
   - For top gap candidates where `mall_price(it)` (5th-cheapest listing) is within `1.25 × floor(0.80 * average)`, run read-only `searchmall` (capped at `smm.spend.maxSaleChecks = 15` inspections per pass to bound request load) to detect 1–4 copy ≥20% discounts without blind probe buys.
   - **Quantity cap fix:** Set Tier-1/2 discount `offer.quantity = min(gap, supply.availableAtDiscount)` so `smmPortfolioPlan()` never over-reserves budget and starves later offers.
3. **Reviving `c*` (`smm.museum.placePrice`) without downward overwrite:**
   - Track `todayMaxPlacePrice = 0` across all completed whole-gap buys (Tiers 3–4) in a `smmSpendPortfolio()` pass, setting `todayMaxPlacePrice = max(todayMaxPlacePrice, 2 * totalActualCost)` (never letting a cheaper Tier-4 buy overwrite a pricier Tier-3 buy downward).
   - At pass end, if `todayMaxPlacePrice > 0`, update `smm.museum.placePrice` (using 7-day EMA/median once ≥5 buy days exist). If no whole-gap buy occurred, store the cheapest verified next-unbought whole gap in `smm.museum.placePriceEstimate`, and update `smmMuseumRankValue()` (`scripts/smmMuseumPolicy.ash`) to resolve `smm.IR.museumRankValue` → `smm.museum.placePrice` → `smm.museum.placePriceEstimate` → `kTurnValue` so `c*` never silently falls back to `4,500`.
4. **Unified Liquidation Model (`q`) & Bug-Free Surplus Throttle (`scripts/smmDailyPolicy.ash`):**
   - Unify the conflicting 7-day × 10% and 180-day × 20% models into one shared model: require `volume14 >= smmSpendMinSales()`, ≥3 distinct selling dates in the 14-day window, and no single date >80% of volume; otherwise `q_daily = 0`. When valid, `q_daily = smm.econ.marketShare * (volume14 / 14.0)` (default `marketShare = 0.15`, calibrated in Phase 3).
   - Daily farming/grind valuation uses `liquidHorizonDays = 30`; glut-deposit review uses `glutDepositDays = 180`.
   - **Fixed listing throttle:** `targetShop = q_daily > 0 ? max(1, ceil(q_daily * 7)) : 0`; `listQty = min(surplus, max(0, targetShop - shop_amount(it)))`. When `shop_amount(it) >= targetShop` (or `q_daily == 0`), `listQty == 0` — zero dripping onto gluts.

### 3.4 Real-Value Completionism Allocator (D3 — 100-Turn Sanity Ceiling)
All paid completion turns stay under hard ceiling `smm.daily.completionTurns = 100` and never touch `garboLeaveTurns + garboReserveTurns`. Tier 2–3 paid turns additionally obey `smm.completion.dailyBudget` (default `180000` Meat forgone = ~40 turns at 4,500/turn; Tier 1 positive-ROI unlocks exempt):

| Tier | Work & Ordering | Exact Valuation & Admission Rule |
|---|---|---|
| **0. Free Ride-Alongs** | Combat Lover's Locket + Heartstone (`smmHStealMacro`) + Toy Cupid Bow | **0 paid turns.** Unlock `smmHStealMacro()` (`scripts/smmHeartstone.ash`) across *all* non-garbo combats whenever `Heartstone` is equipped and wanted letters exist. Equip Locket & Heartstone on compatible free/scheduled fights. **Cupid Bow exclusion:** Restrict free Cupid rides to low-drop fights (vote, Daily Dungeon, non-drop NEP/Eldritch); **never** displace familiars on high-value drop fights (`goodnight.adv.{fax,locket,spinner}`, Sword-equipped fights) or underwater non-water-breathing familiars. |
| **1. Positive-ROI Unlocks (Exempt from `dailyBudget`)** | Heartstone Tier-1 **`GONE \| LUCK`** + `completion.seamaps` (0 turns, sand dollars, runs *before* `fishing`) | **Code fix (`scripts/smmHeartstone.ash`):** Update `smmHLocked()` so while any Tier-1 word (`GONE`, `LUCK`) is locked, only locked Tier-1 words are returned—preventing `smmHWanted()` from unioning `BOOM`/`STUN`/`BUDS`/`BUFF`. The one exception is a `heartstoneLetters` prefix that matches a locked Tier-2 word **and no locked Tier-1 word** (so a held `B` finishes `BOOM`, `BUDS` or `BUFF` first); priority tests cover that shared-`B` case. `BOOM` was in this tier until #773: its kill costs its turn (#766), so it saves none. Per-word letter value: `V_letter(word) = NPV_30d(word) / remaining_letters` (`GONE` ≈ 37.5k/letter, `LUCK` ≈ 120k/letter). Admit whenever `smmCHeartScore(z, tier1Wanted) * min_V_letter >= smm.TurnValue`. |
| **2. Finite Permanent IoTM Unlocks** | Leprecondo 1st piece/day (≤6 encounters; underwater #7/#15 in nightly Stage 3 `completion.leprecondo.sea` **before** `fishing`—acquiring `Fishy` + water-breathing first, suppressing Cupid Bow for non-underwater familiars, skipping cleanly if #7/#15 are already discovered, then letting `fishing` burn remaining `Fishy` down to `<= 1`) + Heartstone Tier-2 (`BOOM \| STUN \| BUDS \| BUFF`; `BOOM` is a certain kill that costs its turn, #766) + IoTM tattoos/trophies | Valued at `V_unlock = smm.completion.unlockValue` (see §5.2 for its default). `V_letter(tier2) = V_unlock / 4`. For Leprecondo (both sea and land, sharing `_smm.completion.turnsUsed` and `smm.completion.dailyBudget`): admit 1st piece/day iff `(V_unlock / remaining_encounters_to_6) >= smm.TurnValue` (never chases 2nd piece at 36 encounters). Charges `smm.completion.dailyBudget`. |
| **3. Combat Lover's Locket Paid Sweep** | Missing copyable non-boss monsters via safe zones + **Peridot of Peril** 1-turn snipes + explicit safe mixed-zone whitelist (`smm.daily.completionSafeMixedZones`, #166) | **Decoupled from raw `c*`:** Explicit `V_locket = smm.completion.locketValue` (default `10000` Meat/monster). Before each turn, compute `EV(z) = smmCZoneScore(z) * V_locket + smmCHeartScore(z) * V_letter(activeTier) + cupid_bonus` *(no unimplemented `liquid_drops(z)` term until Roadmap Week 3 calibration)*. Spend turn iff `EV(z) >= smm.TurnValue` AND remaining `smm.completion.dailyBudget >= smm.TurnValue`. |

---

## 4. Daily Stage Architecture, Resource Ownership & Reliability Engineering

### 4.1 Critical-Path vs. Optional 8-Stage Nightly Graph (`critical` Flag in `scripts/smmDailyCore.ash`)

```text
[Stage 0: Preflight]    startup restore (smm.daily.garboFencePrefs + buyFence) -> smmDPreflight()
                        -> clean direction==0 auto-unfence -> day.open [CRIT] -> ask.fax [OPT] -> store.open [OPT]
[Stage 1: Bootstrap]    mp.bootstrap [CRIT] -> breakfast.second [CRIT]
                        -> drip.prep [OPT, GATED: drippyJuice < needed && dripRankGap]
                        -> diet execute fillBase [CRIT, Option A owner; fixes #274, #275]
[Stage 2: Free Work]    cyber.free [OPT] -> route [free] [OPT] -> deeds [OPT]
                        (Tier 0 Locket/Heartstone/low-drop Cupid rides active)
[Stage 3: Grinds]       completion.seamaps [OPT, 0 turns, non-museum]
                        -> completion.leprecondo.sea [OPT, non-museum, acquires Fishy + water-breathing BEFORE fishing]
                        -> fishing [OPT, burns remaining Fishy down to <= 1]
                        -> bounty [OPT] -> hold [OPT] -> science [OPT] -> nep [OPT, hard-block turn-in until 10/10 free, #158]
                        -> pregrind [OPT, Seek out a Bird aligned] -> dolphin [OPT] -> workshed [OPT]
                        -> Museum grinds SORTED dynamically by (Δpoints*c* + liquid_net)/turns (museumTurns=100)
                        -> route.paid [OPT, excluding Sword seed]
[Stage 4: Completion]   completion.read [OPT] -> value-gated Tier 1-3 (Heartstone -> Leprecondo -> Locket) [OPT]
[Stage 5: Revenue Core] forced.nc [CRIT, fixed Rufus #276 + opportunity-cost Tuba/Sneakisol]
                        -> sword.seed [CRIT, 1 paid turn, EXEMPT from museumTurns, AFTER forced.nc]
                        -> diet.pregarbo [OPT, turngen fillBase sweat BEFORE garbo; PR #257 base]
                        -> garbo -N nodiet [CRIT, D1a selective fence, matched garbo BEGIN/END #278]
[Stage 6: Nightcap]     nightcap.before [OPT, sober Saber 5/5 if worthy] -> diet.turngen [CRIT, sausages/sweat]
                        -> garbo.final nodiet [CRIT] -> diet.finish [CRIT, calls smmDTGarboRun w/ nodiet on spend-downs, #274]
                        -> goodnight.rollover_prep [CRIT, early rollover dressup before fragile tail]
                        -> completion.fax [OPT] -> goodnight.adv.{fax,spinner,locket,daycare,excess} [OPT; Sword 100 / Saber opt-3]
                        -> goodnight [CRIT, Bastille warn #262 merged PR #287, burnOverdrunkExcess BEFORE final rollover dressup #263]
[Stage 7: Close]        close.unfence [CRIT] -> close.book [CRIT, D4 carve-out] -> close.store [OPT]
                        -> close.spend [OPT, repaired portfolio + c*]
                        -> close.report [CRIT, upsert data/smm-daily-metrics-v1-<id>.txt]
```

### 4.2 Exact Fixes for Game Mechanics, Diet & Resource Ownership
- **Diet bugs (#274, #275, #240) in `scripts/smmDiet.ash`:**
  - **#274:** Move `settings.overdrunkTurns` and `settings.hasSink` initialization *before* `smmDietBuildConsumables()`, and set `bonusadv = 0` for `Three Sheets to the Wind` whenever `settings.overdrunkTurns > 0 || settings.hasSink` (covering `goodnight.adv.*` and `burnOverdrunkExcess()`).
  - **#275:** When `available_amount($item[genie bottle]) > 0 && get_property("_genieWishesUsed").to_int() < 3`, skip `smmDietAcquire("pocket wish", 1)` and exclude those free bottle wishes *only* from `smmDietPlanPurchaseCost()` (cash budget), letting `cli_execute("genie effect ...")` spend the free bottle wish—while the optimizer (`smmDietHelpers`) **continues pricing every wish at `pocket wish` mall opportunity cost (~50k Meat)** so `diet.ash` never wastes a 50k bottle wish on a low-EV effect; buy/use a `pocket wish` only after all 3 bottle wishes are used.
  - **#240 (`garbo nodiet`):** Pair the already-merged `diet.pregarbo` (`diet.ash turngen fillBase sweat yes`, PR #257) with `smm.daily.garboNoDiet = true` programmatically injecting `nodiet` in `smmDTGarboCommand()` and `smmDTGarboFinalCommand()` (covering `garbo`, `garbo.final`, and `diet.finish`'s Sweat Out Some Booze garbo spend-downs via `smmDTGarboRun()`). Keep `diet.pregarbo` `[OPT]` so a transient non-organ failure never blocks `garbo`. Garbo's emergency MP sausage recovery (`restore.ts:73`, minimized by `mp.bootstrap`/`mpLow`) is documented as an accepted unguarded-garbo residual.
- **Forced-NC carrier economics (#276, #177):**
  - Fix `grindRufusAndTheShadowRiftsForFree()` (`scripts/smmUnrestricted.ash`): credit the ~11 free Rift fights **only** on the 1st Rufus quest of the day; confine subsequent Spikes (5) and Avalanches (3) to free fights/kills (NEP, vote, Eldritch, leaf, Bullseye).
  - **Ownership & opportunity-cost accuracy:** Remove unowned **Clara's Bell** (Oct 2014; guard on `available_amount() > 0` only). Gate **Apriling Band Tuba** (competes for 2 daily slots against Saxophone/Quad Tom) and **Pill Keeper Sneakisol** (competes against `pillkeeper free semirare` `Lucky!`) strictly on explicit opportunity-cost comparison.
- **Sword, Saber, Bullseye, NEP & Grinds (#158, #180, #271):**
  - Run **`forced.nc` → `sword.seed` → `diet.pregarbo` → `garbo`** so `forced.nc` never burns Sword kills or overwrites the seed.
  - Handle remaining Saber 5/5 (`Use the Force`) sober in `nightcap.before`, or inside `goodnight.adv.{locket,fax}` using **option 3 ("drop your things")** — never option 1 ("friends") overdrunk.
  - Fix #271 (`scripts/smmConsult.ash`, building on merged PR #282): exclude *all* free fights (vote, NEP, Eldritch, burning-leaf, sausage goblin) from Dart Holster Bullseye and defer to active combat intents (Heartstone steal, Saber Force, Sword kill, forced-NC carrier).
  - Hard-block NEP quest turn-in until `_neverendingPartyFreeTurns == 10` (#158); enforce Daily Dungeon skip gear; halt PirateRealm when reliquary rank is met; gate `drip.prep` on `drippyJuice < needed && dripRankGapActive`; align `Seek out a Bird` before peak drop windows.
  - Combat stability: fix #273 (dress before healing in function-started fights & free spike carrier); build on merged PRs #280 (#277), #282 (#270), #283 (#272), #284 (#278).

### 4.3 Runner & Engine Fault Containment (Closing 6.0 → 9.9 Live)
1. **Two-tier failure policy (`scripts/smmDailyCore.ash`):** Add `boolean critical` to task registration, constant `kSmmDCriticalMaxAttempts = 2` (attempt 1 + 1 retry), and set `_smm.daily.haltKind` (`""` | `"TASK_ABORT"` | `"CRITICAL_EXHAUSTED"` | `"HALT"` | `"INVARIANT"`) + log token (`SMM_DAILY_HALT_<KIND>`):
   - Non-critical `smmDTaskProblem` checkpoints `_smm.daily.error.<id>` (and marks `failed = true` once `nextTries >= maxAttempts`) and **continues** without setting `smmDStopRun`.
   - `smm.daily.halt` sets `_smm.daily.haltKind = "HALT"` (never bypassed by runner resume).
   - Once a `critical` task exhausts `kSmmDCriticalMaxAttempts = 2`, mark `failed = true` and set `_smm.daily.haltKind = "CRITICAL_EXHAUSTED"`. On any subsequent `smmdaily run`, an already-failed critical task whose `done_fn` is still false **continues blocking** downstream phases (restoring `CRITICAL_EXHAUSTED`) until explicitly retried (`smmdaily retry <task>`) or confirmed done in game state.
   - Hard stops (`INVARIANT`: open fight/choice, epoch mismatch, ambiguous fence `direction != 0`, journal `GAP`) halt immediately with zero retries.
2. **Unrolled CLI `try;`/`else;` resume in `tools/Invoke-KolDaily.ps1` (#269):**
   - KoLmafia CLI scripts have no loop construct; emit **5 unrolled top-level `try;`/`else;` blocks** (Attempt 1 + 4 resumes):
     - One signal, `_smm.daily.resumeNeeded`: clear it immediately before **every** attempt (before Attempt 1 at login, and inside each resume block right before its `smmdaily run`), and set it to `"true"` **only** inside each `else;` branch alongside `SMM_DAILY_COMMAND_FAILED`.
     - Attempts 2–5 execute `smmdaily run` **only** when `my_id().to_int() > 0`, `_smm.daily.runnerAuditEpoch` matches, `_smm.daily.complete == ""`, `current_round() == 0 && !handling_choice()`, and either (`_smm.daily.resumeNeeded == "true"` and `_smm.daily.haltKind == ""`) or `_smm.daily.haltKind == "TASK_ABORT"` (a critical task that stopped cleanly with its one retry left). `_smm.daily.haltKind` is cleared at runner login and at the start of every non-dry `smmdaily run`, and each run keeps only its most serious kind, so a `TASK_ABORT` from attempt N cannot outlive attempt N+1.
   - Because the signal is cleared before each attempt, a stale value from an earlier attempt or an earlier runner invocation can never start a pass: gating on it guarantees a normal non-aborted incomplete run never triggers redundant passes, while 5 invocations allow up to **two** persistently aborting optional tasks (each taking 2 attempts to quarantine: 1–2 on A, 3 quarantines A & aborts B, 4 aborts B, 5 quarantines B & completes `forced.nc`/`garbo`/`nightcap`) to be salvaged on the same night—with `KolDailyDiagnostics`/`KolDailyEvidence` still honestly marking the salvaged night `INCOMPLETE` (`candidateForLiveReview = false`).
3. **Guarded emergency rollover dressup in `tools/Invoke-KolDaily.ps1` (#262, #263):**
   - Immediately before `New-KolDailyAuditCommand`, emit a standalone `try; ... else; ash print("SMM_DAILY_ROLLOVER_DRESSUP_FAILED");` block gated on `my_id().to_int() > 0`, matching `_smm.daily.runnerAuditEpoch`, **`get_property("smm.daily.runner") == "true" && get_property("smm.daily.dryRun") != "true"`** (honoring dry-run mode), **`get_property("_smm.daily.haltKind") != "INVARIANT"`**, `my_inebriety() > inebriety_limit()`, `current_round() == 0 && !handling_choice()`, running with `nobuy` (`autoSatisfyWithMall/NPCs/Coinmasters=false`, `autoBuyPriceLimit=-1`, restored in `finally`), so it can **never** mutate dry runs, act on invariant breaches, or abort audit, `END` boundary, or logout. Add `'SMM_DAILY_ROLLOVER_DRESSUP_FAILED'` to `$dailyFailures` in `tools/KolDailyDiagnostics.ps1` (+ unit test in `tests/kol-daily-diagnostics-tests.ps1`).
   - Inside `scripts/smmUnrestricted.ash` (merged PR #287 for #262): Bastille `assert` downgraded to warning and early/final rollover dressup added; for #263, run `burnOverdrunkExcess()` before final rollover dressup (or re-dress immediately after in `scripts/smmDailyLegacy.ash`). Never rely on ASH `finally` for `maximize()` after an abort.
4. **Heartbeat-scoped `smm.daily.active` (building on merged PR #281), burn guards (#261), prompts (#260) & pre-login verify:**
   - Keep `smm.daily.active` as the **plain `epoch` string** (100% backward-compatible with exact-equality checks in `smmSpend.ash` and `smmDailyCore.ash`), and store the epoch-ms timestamp in a separate preference `smm.daily.activeHeartbeatMs` (refreshed at each task boundary and cleared alongside `smm.daily.active`). The heartbeat moves only at task boundaries, so an expired heartbeat does **not** prove the run is dead (one long task can outlast `rolloverBufferMin`). Automatic cleanup therefore happens only on **confirmed process termination**: `Invoke-KolDaily.ps1` clears both markers after its KoLmafia process has exited (normal exit or `Stop-Process -Force`). `smmPreAdventure.ash` never clears them: on `smm.daily.active != smmDEpoch()` it keeps aborting (preserving `smmDRequireActiveDay()`'s protection against an old run spending the new day), and its message uses the heartbeat age only to tell Sacha whether the run looks dead and to run `smmdaily reset` once no KoLmafia run is left.
   - Decrement `tries` + verify progress in `burnInstaKills()` and Time-Spinner loops (#261).
   - Route remaining direct `user_confirm()` calls (`fr.ash`, `gbc.ash`, `GodLobster.ash`, `remove_properties`) through `smmConfirm()` (#260).
   - Add `verify smmConsult.ash` to `tools/Invoke-KolDaily.ps1` and bump expected compile count from `4` to `5` in `Get-KolDailyCompileProblem`.

---

## 5. Modularity, New Settings Inventory & Daily Metrics Ledger

### 5.1 File-Size Hygiene (Carving Out Leaf Modules)
Keep `smmDailyTasks.ash` thin by extracting two focused modules:
- `scripts/smmPurchaseLog.ash` — shared `SMM_GARBO_BEGIN`/`END` + `^buy` incremental parser (imported by `smmSpend.ash` and `smmDailyGate.ash`, zero import cycles).
- `scripts/smmDailyMetrics.ash` — atomic dual-file (`-backup.txt`) versioned idempotent metrics ledger.

### 5.2 New Settings & Preferences Inventory

| Property / Setting | Default | Scope | Declared In | Purpose |
|---|---|---|---|---|
| `smm.daily.garboNoDiet` | `true` | shared (`smm-prefs.txt`) | `smmDailyCore.ash` | Injects `nodiet` into `garbo`, `garbo.final`, and `diet.finish` spend-downs (D2) |
| `smm.daily.garboFencePrefs` | `""` | local crash-restore | `smmDailyCore.ash` | Persists borrowed `autoSatisfyWithCloset` / `garbo_autoUserConfirm` across crashes (D1a) |
| `smm.daily.activeHeartbeatMs` | `""` | local runtime | `smmDailyCore.ash` | Epoch-ms heartbeat beside plain-epoch `smm.daily.active` for safe stale-marker cleanup |
| `_smm.daily.haltKind` | `""` | daily (`_` pref) | `smmDailyCore.ash` | Halt classification (`TASK_ABORT` / `CRITICAL_EXHAUSTED` / `HALT` / `INVARIANT`) |
| `_smm.daily.resumeNeeded` | `""` | daily (`_` pref) | `Invoke-KolDaily.ps1` | The one CLI abort signal gating unrolled resume Attempts 2–5: cleared before every attempt, set only in `else;` |
| `kSmmDCriticalMaxAttempts` | `2` | constant | `smmDailyCore.ash` (PR #290) | Attempts a critical task gets per day (attempt 1 + one retry) before `CRITICAL_EXHAUSTED` |
| `smm.daily.completionTurns` | `100` | shared (`smm-prefs.txt`) | `smmCompletion.ash` (existing) | Sanity ceiling on all paid completion turns a day (D3); never a target |
| `_smm.spend.garbo` | `0` | daily (`_` pref) | `smmSpend.ash` | Monotonic garbo purchase total carved out of operating spend (D4) |
| `smm.spend.rankCapPercent` | `0` | shared (`smm-prefs.txt`) | `smmSpend.ash` | Ceiling % above average for bulk non-sale DC rank fills (`[0, 10]`; 0 = 100%) |
| `smm.spend.maxSaleChecks` | `15` | shared (`smm-prefs.txt`) | `smmSpend.ash` | Per-pass cap on read-only `searchmall` Tier-1 ≥20% sale inspections |
| `smm.spend.surplusCursor` | `0` | local state | `smmSpend.ash` | Rotation cursor for surplus shop-listing queue |
| `smm.museum.placePriceEstimate` | `0` | local calibration | `smmSpend.ash` | Fallback `c*` from cheapest verified next-unbought gap when no buy occurred |
| `smm.econ.marketShare` | `0.15` | shared (`smm-prefs.txt`) | `smmDailyPolicy.ash` | Unified market-share factor for `q_daily` liquidation model |
| `smm.completion.dailyBudget` | `180000` | shared (`smm-prefs.txt`) | `smmCompletion.ash` | Daily forgone-Meat cap for Tier 2–3 paid completion turns (Tier 1 exempt) |
| `smm.completion.unlockValue` | `0` | shared (`smm-prefs.txt`) | `smmCompletion.ash` | Permanent IoTM unlock value `V_unlock`; `0` (the default) means `min(500000, max(50000, 0.5 * c*))` |
| `smm.completion.locketValue` | `10000` | shared (`smm-prefs.txt`) | `smmCompletion.ash` | Per-monster Locket completion value (decoupled from raw `c*`) |
| `smm.daily.completionSafeMixedZones` | seeded with the curated list | shared (`smm-prefs.txt`) | `smmCompletion.ash` | Explicit whitelist of mixed zones with verified non-mutating NC defaults (#166) |

### 5.3 Daily Metrics Ledger (`scripts/smmDailyMetrics.ash` → `data/smm-daily-metrics-v1-<playerid>.txt`)
Written atomically with `-backup.txt` validation using a **versioned filename** (`data/smm-daily-metrics-v1-<playerid>.txt`, protecting ASH `file_to_map` against future v2 column shifts) plus a `schemaVersion = 1` column, keyed by **`epoch`** (idempotent upsert per day, incrementing `runCount` on `close.report` reruns so `repeat`-flagged `close.report` never duplicates rows):
- **Status:** `schemaVersion`, `epoch`, `runCount`, `runResult`, `quarantinedTasks`, `failedTasks`
- **Turns:** `turnsTotal`, `turnsMuseum`, `turnsCompletion`, `turnsForcedNC`, `turnsGarbo`, `turnsOverdrunk`
- **Cash & D4 Spend:** `startMeat`, `endMeat`, `netMeat`, `shopReceipts`, `garboSpend`, `dietBought`, `dietNonMall`, `nonGarboOperating`, `collectionSpent`, `allowanceRemaining`
- **Calibration Signals (exact sources):** `garboTotalMeatPerTurn` (`garboResultsMeat / garboResultsTurns`), `barfRawMeatPerTurn` (parsed strictly from session log's Barf Mountain combats; `0` if unavailable—never conflated with whole-run garbo Meat), `barfTurns`, `swordKills`, `saberUses`, `forcedNCUsed`, `riftYieldEst`, `heartstoneLetters`, `leprecondoPieces`, `locketNew`, `museumDeltaCopies`, `museumVerifiedRanks`, `cStarPlacePrice`.

---

## 6. Phased Execution Roadmap, Parallel Prep & Test Gates

*(Coordination note, 2026-12-13: PRs #255, #257–#259, #264–#268, #280–#284, #287, #288 and #289 are merged. PR #290 (#269) is open; check their issues for the current owner before building on them.)*

| Phase | Timeline | Scope & Linked Issues | Mandatory Offline & Live Exit Gates |
|---|---|---|---|
| **Phase 1A** | Days 1–3 | **Fault Containment, D2/D4 & Zero-Regret Bugs** (#260–#261, #263, #269 PR #290, #273, #274 PR #288, #275; plus D2 `garboNoDiet`, D4 `smmPurchaseLog.ash` building on merged PR #284, `drip.prep` gating, `forced.nc -> sword.seed -> diet.pregarbo -> garbo`, `smmDailyMetrics.ash`) | New offline tests pass: PS 5-block unrolled resume (`_smm.daily.resumeNeeded`, `HALT`/`CRITICAL_EXHAUSTED`) + dry-run/invariant-gated emergency rollover diagnostics + 5-verify tests; ASH matched `smmDaily garbo BEGIN/END` + `smmSpendRefreshOperating` D4 tests; `smmDiet` #274/#275 tests; `smmDailyMetrics` schema/upsert tests; full `smmdaily-tests.sh` green. |
| **Phase 1B** | Days 4–8+ | **5-Day Live Burn-In (#164)** (with Phase 2 offline coding in parallel on separate task branches) — Run unattended nightly schedule on Windows with exclusive account ownership. | **5 consecutive unattended `SMM_DAILY_RESULT COMPLETE`** runs with 0 manual interventions, 0 lost rollover outfits, and 5 valid `smm-daily-metrics-v1` rows. |
| **Phase 2** | Week 2 | **Economic & Strategy Optimization** (#158, #165, #166, #177, #180, #271 (PR #282 merged), #276; plus `smmSpendPortfolio()` repair & `c*` revival, D3 four-tier completionism, D1a selective fence) | Offline suites verify Tier-1 quantity capping, monotonic `c*` + `smmMuseumRankValue()` fallback, glut zero-drip throttle, `smmHLocked()` Tier-1 priority, underwater water-breathing + Cupid suppression before `fishing`, Bullseye free-fight exclusion, and opportunity-cost Tuba/Sneakisol; live runs confirm `c*` written, 0 wasted Bullseyes, 10/10 NEP free turns, Heartstone `GONE`/`LUCK` unlocked (Tier 1; `BOOM` revalued to Tier 2, #766/#773); D1a flips `smm.daily.garboFence = true` only after its fence/unfence tests pass. |
| **Phase 3** | Week 3 | **Live Calibration from Metrics Ledger** (#175, #177–#179; building on merged #167/#170 & PR #255) — Calibrate `smm.TurnValue`, `c*`, `smm.econ.marketShare` (`q`), and forced-NC Rift baseline from ≥5 clean `smm-daily-metrics-v1` rows; re-score [daily-script-scorecard.md](daily-script-scorecard.md). | Demonstrated live scorecard ≥ **9.5/10**; #175–#179 updated/closed with measured account data. |
| **Phase 4** | Week 4 | **Prune Dead Complexity & Re-Baseline Docs** (#155, #156) — After 7 clean `plan` days, retire `smmDailyLegacy.ash` and `combatMpBudget`; execute **D1b** (retire dormant guarded-garbo stack); synchronize [daily-script.md](daily-script.md) & [daily-spending.md](daily-spending.md); enable only calibrated net-positive remaining workers (#155). | Zero doc-vs-code drift, clean single-path codebase, demonstrated live scorecard ≥ **9.9/10**. |
