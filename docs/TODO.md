# KoL aftercore: what is left to do

<!-- github-backlog-index -->
GitHub issues now track ownership and execution status. The [linked issue index](../.github/BACKLOG_ISSUES.md) maps these original entries to their issues, including any work owned by a related repository. Original scope, completion evidence and generated inventories are preserved below; use the linked issue before creating another task.
<!-- /github-backlog-index -->

Collected 2026-11-28 from every document in `docs/`, the code's own notes and the run logs of November 25 to 28. On 2026-12-01 the rest moved here too: every `TODO` comment in the KoL and KoLUtils scripts (section 9), the backlog lists that other documents kept, and the open items in the project's memory notes. This is the one list of open work; each line points at the document that explains it. When an item is done, remove it here and update that document. Do not start a backlog anywhere else: no `TODO` comments in code, no "still open" lists in other documents. The goal all of it serves is in [aftercore-goals.md](aftercore-goals.md).

## Where this stands

The December 2 passes fixed the leaf-jump precondition and reward, tattoo
reading, latte preferences, redundant combat actions, Guzzlr equipment, buff
duration accounting, Gingerbread purchases and diagnostics. The follow-up also
implements scoped state restoration, FantasyRealm progress, macro targeting,
PirateRealm long voyages, dartboard targeting, contextual songs, acquisition
limits, daily utility resources, native banish tracking, recurring cost
estimates, limited outfit rewards, exclusive-steal outfits and reachable
pickpocket reports. Resolved and stale notes were removed below; supporting
documents record the checks and limits. This list is not empty or complete.

The December 3 pass adds guarded CyberRealm free fights, complete Kiwi shop
input accounting, native Bastille score/command handling, prism-day Drip
guards, war exchange and Autumn-aton reports, and utility fixes for raid-log
parsing, hot-tub conservation, contextual boombox changes and zero-code Love
Potions. Completed implementation notes were removed; live acceptance,
measurements and the remaining implementation/research work stay below.

The December 4 code-only pass adds shared organ/cast/macro enforcement,
native banish costs and source holds, register-driven collection attempts and
source receipts, complete Display Case transfer dry runs and observed transfer
receipts, burning-leaf fights, contextual Photo Booth effects, ten
consumable tattoo mappings with funded acquisition, observed realm outcomes,
and a measured Fiesta target chooser. Changes are committed in both repos;
offline verification is recorded in the supporting documents. No live account
actions or acceptance claims are part of this pass. The remaining entries
below have not been declared complete.

The December 5 follow-up corrects guaranteed MP setup, adds battery/full-restore
forecasts, fixes Skeleton shop discovery and the legacy dependency installation,
and confirms 30 live Display Case transfers (435 owned copies) without spending
turns, adventures, cash or MP. It also removes the unidentified familiar-minigame
idea at Sacha's direction and repairs the Candle mumming progress threshold.
Scenario-specific acceptance and calibration below still need their evidence.
The resumed December 5 day now closes successfully after the final-garbo
zero-adventure fix and explicit receipt reconciliation; it is assisted evidence
and does not satisfy the five-unattended-days milestone.

- **Needs a live run** (section 1). Sacha granted exclusive ownership of the open session on December 3 and closed the GUI for the guarded runner. The turn-free follow-up refreshed six Museum rows (two now verified), captured the current Bastille leaderboard and checked the new reader. This does not establish unattended acceptance or the remaining encounter scenarios.
- **Needs measurements first** (section 7): the forced-noncombat comparisons, the audit's values, the Museum valuation, the seal-clubbing club and additional ability comparisons depend on figures nobody has measured yet.
- **Needs a mechanics or policy decision** (section 9): the remaining historical ideas do not define tested replacement behaviour. They remain research items rather than speculative default changes. Consumable tattoo-kit mapping and acquisition are implemented; trophy discovery and owned-outfit claims are now implemented and await live acceptance.

## 1. Check in the game first

These need the specific live scenario and its outcome, not just a successful compile.

- [ ] **December 4 worker acceptance.** Confirm the new reservation boundaries, leaf fights, Photo Booth effects, funded tattoo acquisition/use, owned-outfit tattoo claims, Cooler Yeti preparation, Peace Turkey selection, opportunistic shrunken-head preparation, bat-wing/Hulk workers, measured workshed/Möbius/Monodent/club/Mayam decisions, Lucky redirects and observed realm/grind endpoints in their real scenarios. The measured Fiesta chooser also needs fresh comparable full-chain values before allocating to an alternative. This pass was explicitly limited to code and offline checks. [daily script](daily-script.md), [IoTM route](iotm-route.md), [resource planner](resource-planner.md)

- [ ] **December 2–3 helper and adapter acceptance.** Check the changed daily resources, chosen yellow-ray preparation, banish tracking, limited outfit rewards, strange stalagmite, CyberRealm free fights, Bastille leaderboard-driven game stopping, prism-day hook, completed Cupid equipment sequence and long PirateRealm voyage in their actual scenarios. The Bastille reader and exhausted-game refusal passed live without playing; its game-stopping scenario needs fresh games. The prism hook needs a future liberation after applying the shared preferences. Offline fixtures and native-source checks are recorded in [daily-script.md](daily-script.md); they do not prove a live claim or voyage succeeded.
- [ ] **Completionism turn allocation.** The December 2 journal confirms a Leprecondo piece, three Heartstone letter gains, familiar equipment and one new locket monster. The locket required an interrupted attempt and a retry; 19 completion turns were charged across the phase. Measure the full 100-turn cap's cost to garbo before widening the sweep. [daily-script.md](daily-script.md#completionism)
- [ ] **Neverending Party hand-in (2026-12-01).** The snack and booze quests now wait to hand in until free turns would no longer be lost (`nepDelayTurnIn` in `nep.ash`). The 2026-12-01 run drew the Pay the DJ quest instead: dressed for Meat, it paid the DJ in 6 free fights and lost the other 4. The DJ quest now dresses for items until the free fights left could not pay what is owed, and stops after the free fights unless one more fight finishes it (`nepDJSelector`, `nepDJKeepGoing`). The revised policy preserves every free encounter and stops before a paid hand-in carrier. Its fresh-day acceptance and the DJ case remain. [daily-script.md](daily-script.md)
- [x] **NPC resale stock (2026-12-01).** The ceiling is now 30 days of a 25% share of the mall's sales (`smm.spend.npcBufferDays`, `smm.spend.npcMarketShare`), down from a year of all of it. The first pass under it, on 2026-12-01, still bought 6,954 Bowls of Scorpions for 3,129,300 Meat, listed at 460 for a projected profit of 69,540 (2%): a high-volume item fills the ceiling. The December 3 refreshed shop snapshot still contains 6,954 copies; no later restock appears in the December 1–3 session logs. There is no demonstrated sell-through or realised profit yet. Check subsequent sales before treating this margin as useful cash return. [daily-spending.md](daily-spending.md#npc-resale-batches) **Resolved 2026-12-09 (#159):** the 2026-12-08 shop check found 6,943 of 6,954 bowls still listed (11 sold in a week), so Sacha turned the pass off; `smm.spend.npcResale` now defaults off and only `true` runs it.
- [ ] **Beaten Up before a forced noncombat.** The MP-only cure after Poetic Justice was verified. Refusal to launch a carrier while Beaten Up still needs its real scenario. [quality cycle 33](daily-script-quality-cycles.md)
- [ ] **Black Rose Garden guard.** Fixed in cycles 22 and 23; no run has reached the task through the adapter since. [quality cycles](daily-script-quality-cycles.md)
- [ ] **`diet.ash` later phases.** Phase 1 was confirmed live: 288 adventures for 89,073 Meat, without spending a turn. Verify turngen and finish through the unattended runner with reconciled purchases; manual later consumption does not establish the full sequence. [diet.md](diet.md)
- [ ] **The second batch of IoTM route workers** (`more.*` in `smmIotmRouteMore.ash`). [iotm-route.md](iotm-route.md)
- [x] **Low-MP whole-day buff maintenance** (KoLUtils). The December 3 fix also bounds mood casts while above the reserve and disables arbitrary `lastChanceBurn` actions during bounded burning. Turn-free live checks preserved 46- and 45-MP reserves and restored settings; check that buffs stay up through a day that starts with little MP. [daily-script.md](daily-script.md) **Verified 2026-12-09 ([KoLUtils#24](https://github.com/sachamm/KoLUtils/issues/24)):** game day 2026-12-07 started at 998/23,396 MP and finished `SMM_DAILY_RESULT COMPLETE` with Fat Leon's Phat Loot Lyric never below 759 turns and The Polka of Plenty at 254+ turns; the only effect losses were deliberate removals or cures, and `burnMP` kept its reserve. Limits: 12-04 and 12-06 ended INCOMPLETE and 12-05 was operator-assisted, so this is one qualifying unattended day; the five-unattended-days milestone stays on #164. Reopen if a later low-MP day drops a mood buff.
- [ ] **Five unattended days in a row.** The acceptance milestone for `smmdaily`: no intervention, no unexplained failed task, reconciled spending. Re-score from those days. [daily-script-scorecard.md](daily-script-scorecard.md)

## 2. Account ownership and licence

Sacha renewed exclusive Tquilla ownership for the December 5 follow-up while
the account is idle and overdrunk. Live checks use the root/account leases and
preserve the login hooks. Scenario-specific acceptance still requires the real
resource, encounter and receipt; an exhausted or overdrunk refusal is not a
successful encounter test.

The diet optimizer licence was settled on December 1: the repository stays
private; ask tehtmi before publishing. [LICENSING.md](../LICENSING.md)

## 3. Completionism

- [ ] **Leprecondo pieces out of reach.** The gigantic chess set was confirmed. The sensory deprivation tank requires a fresh first-piece day in the Marinara Trench; a second piece takes 36 encounters. The fruit-smashing robot and kegerator need their wartime/postwar access, and the fully-stocked wet bar needs Hobopolis (The Purple Light District; not Dreadsylvania, per KoLmafia). Plan, 2026-12-10: [leprecondo-reach-plan.md](leprecondo-reach-plan.md).
- [ ] **Locket sweep reach.** The sweep only enters all-combat zones (`completionNoncombatZones` is off) and skips zones opened by using up an item. Widen it once a live run shows what is left. **2026-12-09 ([#166](https://github.com/sachamm/KoL/issues/166)):** the 2026-12-08 live run found no reachable target. Sacha asked for any means at one or two new monsters a day: the sweep now stops at `smm.daily.completionLocketDaily` (2), and `completion.fax` offers to change the clan fax to an unreachable monster, after a dialog and a minute of clan chat with no objection (clan rule). Live gate: a first fax change with Sacha present, and the night's `goodnight.adv.fax` fight adding the monster.

## 4. The daily run (`smmdaily`)

From [daily-script.md](daily-script.md#not-built-yet) and the [scorecard](daily-script-scorecard.md).

- [ ] **Forced-noncombat measurements.** The December 4 chooser supports Fiesta Exits and independent spike/Avalanche free-fight, instant-kill and paid-carrier profiles. Fresh comparable full-chain evidence is required before it changes the established Rift route; no account measurements were fabricated during the offline pass. [daily-script.md](daily-script.md#measured-forced-noncombat-selection-december-4)
- [ ] **Block a purchase before it happens.** Today's code and garbo still buy through KoLmafia's automatic buying and are checked afterwards. The December 4 cooperative acquisition callback now covers KoLUtils explicit buys/retrieval, including newAcquire/fullAcquire fallbacks, Museum replenishment, store deficits and fuel purchases inside the daily interpreter. A separate cooperative owned-craft callback holds unmodeled fees/paid methods before native creation. The integrated no-buy task fence also refuses cooperative explicit purchases. Scoped owned MP recovery, per-cast preparation, and finished-inventory consumption now close repository recovery and implicit-use purchase paths. Garbo intentionally remains unguarded. Native methods outside that contract, unsupported creation fees, purchase URLs, independent/delegated scripts and independent native recovery still require separate adapters. [quality cycles](daily-script-quality-cycles.md#remaining-purchase-boundary-and-live-acceptance-work)
- [ ] **Remaining planner coverage.** The December 4 pass adds diet/shared consumption enforcement, repository ASH casts, shared macro gates, native banish turn/fuel/fury costs, additional charge pools, per-target expiry and reusable exclusive banisher-source holds. Repeated kill casts, concurrent horizons and a bounded timed FIFO/phylum solver are now modeled, with exact free/paid timing and native costs. A staged free-preparation forecast and native equipped bat-rest, owned Oscus soda and eligible nuns adapters now model capped MP before allocation. The funded supplied-state forecast now covers explicit cash/paid setup and goal-bound collection-loss financing. Additional native setup sources and third-party actions still need complete cost/eligibility adapters; forecasts deliberately do not execute a plan. [resource-planner.md](resource-planner.md)
- [ ] **Museum valuation calibration**: determine the Meat price of a Museum place and calibrate liquidation values against realised sales. The bounded model and review-only garbo JSON/evidence exporter are implemented; no account price overrides or invented rank weights were installed.
- [ ] **Audit value calibration.** The daily audit and resource CLI now report reoptimized marginal economic/objective deltas for complete route models, keeping unmodeled or bounded comparisons unknown. Additional account values and calibration still wait on section 7 measurements.

## 5. Museum and collection

- [x] **Partly filled gaps.** `smmSpendPortfolio()` now pre-checks (the separate `smmSpendMuseumRanks()` and `smmSpendMuseumSales()` passes were removed as unused on 2026-12-10) Mall supply via read-only `searchmall` (`smmSpendCheckMallSupply` / `smmSpendParseMallSupply`, parsing KoLmafia's aggregated `  <qty> @ <price> meat` summary rows) before buying a whole Display Case gap. Because `searchmall` aggregates unfiltered raw results over a bounded 100-store sample and injects available NPC offers independently, it blocks a whole gap only when the sample is confirmed complete up to the ceiling (fewer than 100 total copies returned, or an above-ceiling Mall tier for a non-NPC item) and still short of the gap, while keeping the post-buy fallback check for unbuyable stores and races. Covered offline in `smmDailyMuseumOrderTest`; Closed as can't fix on 2026-12-10 (Sacha): ASH cannot read how many copies a listing holds, so a gap may still be bought only in part (#171).

## 6. IoTM route

- [ ] **Additional ability comparisons (research).** The December 4 source audit found existing local/garbo workers for the older daily resource families, including Chest Mimic, Apriling instruments, spring shoes, darts, Roman Candelabra and tearaway pants. A second adapter is not itself missing daily automation. Additional per-ability comparisons need complete opportunity costs and evidence of an improvement; do not duplicate current owners merely to add a row. Monodent wave/lightning workers are implemented and await account forecasts/acceptance. [iotm-route.md](iotm-route.md)
- [ ] **Existing adapter acceptance**: Peridot targeting and the December 4 leaf, Photo Booth, bat-wing and Hulk workers need their real scenarios. These are covered by the shared December 4 acceptance entry above; no live checks were authorized. [iotm-route.md](iotm-route.md)
- [ ] **Legendary club valuation and acceptance.** Across the Battlefield, Next Week and Back in Time now have complete-evidence workers with native use/win/choice/landing receipts. Fresh full-chain valuations, exact Across menu evidence and their live scenarios remain required before allocation. Skeleton of Crimbo Past and Meat Shield Maiden workers also need their live scenarios.

## 7. Measurements

From [resource-ledger.md](resource-ledger.md) and the scorecard.

- [ ] **Interpret remaining unlock availability.** A refreshed live snapshot of current ownership, gameplay counters, wallets, campground and workshed was captured on December 2 without turns. It is client-observed state, not an exhaustive proof of every unlock; verify the access of each remaining adapter before scheduling it. The raw snapshot stays outside Git.
- [ ] Real sales volume and what a turn costs in buffs; Barf against the Oasis with item proceeds counted. The cash return of a Barf turn is measured: 4,592 Meat ([resource-ledger.md](resource-ledger.md#measured-turn-value-november-2328-2026)).
- [ ] Whether each carrier and replacement chain is really free, with setup costs and failed attempts recorded.
- [ ] The best forced-choice targets against the full Rift reward sequence.
- [ ] Calibrate the liquidation model against realised sales, and supply fresh complete conditional locket-drop rates/quest gates before valuing those rewards.
- [ ] Collect live garbo phase samples and reconcile source costs with realised proceeds.
- [ ] A profitable use for the last Sword charge (99 of 100 used) and saber use (4 of 5) on 2026-11-27; none confirmed.

## 8. (Dropped 2026-12-01)

The garbo-guard items were dropped by Sacha on 2026-12-01: garbo always runs unguarded. The guard code stays, off (`smm.daily.garboGuarded`).

## 9. Low-priority historical ideas and research

These were `TODO` comments in the scripts until 2026-12-01; the comments are gone and the notes live here. These remain low priority: ascension-only unlocks are outside the permanent-progress objective, clan work is excluded, and the optimization ideas lack a defined benefit over an existing worker. They are retained as research, not marked implemented. Concrete receipt, restoration, resource and pricing faults found during this review were fixed. Each names the function it sat in.

**`smmUnrestricted.ash`**

- Sea quest: scope set by Sacha on 2026-12-07 (#194): a one-shot manual helper, `smmSeaFamily run [turns]` (`scripts/smmSeaFamily.ash`, default cap 30 turns), rescues Grandma and then Mom from the current `questS02Monkees` stage using `seaQuest()` preparation; temple bosses stay manual and there is no daily task. Built and tested offline only (`smmSeaFamilyTest`); its first live run still has to confirm the Little/Big Brother visits (`monkeycastle.php?who=1/2`), `grandpa note`, the black glass purchase (13 sand dollars) and the Abyss search. Once Mom is rescued, Mom's daily food (`mom <element>`) is a new daily resource to place in the route.

**Resolved historical research (2026-12-07, no code changes)**

- `grindSpacegate()` sniffing (#192, closed 2026-12-10): olfaction fails on Spacegate planets ("Everything on this planet smells too weird", KoL wiki, Olfaction) and KoLmafia marks every Spacegate monster NOCOPY, so there is no sniff to value.

Verified against `main` (`1dac8b1`) and approved by Sacha on 2026-12-07 to retire without code changes (execution status is tracked in the linked GitHub issues; original titles and immutable source links remain in [`.github/BACKLOG_ISSUES.md`](../.github/BACKLOG_ISSUES.md)):

- #181 (`scripts/smmAutomation.ash`, `redirectionDelayLocation()` pirate unlock redirects): ascension-only unlock with no approved aftercore target or bounded setup plan.
- #182 (`scripts/smmAutomation.ash`, `maximizerStringForDressup()` fiberglass foil): keep the existing `-equip fiberglass foil` Turtle Tamer exclusion; no demonstrated benefit for the proposed change (+10 ML hurts against scaling foes and start-of-fight damage breaks yellow rays).
- #183 (`scripts/smmAutomation.ash`, `redirectionDelayLocation()` remaining zap-wand redirects): no approved aftercore target for extending the plus-sign redirect to the rest of zap-wand acquisition; existing `defaultZap()` calls remain active.
- #184 (`scripts/smmAutomation.ash`, `redirectionDelayLocation()` Nemesis Unquiet Garves delay): per-ascension quest where both `< 5` and `>= 5` branches already route to `The Unquiet Garves` and the threshold only toggles a log notice; no further delay research needed.
- #187 (`scripts/smmUnrestricted.ash`, KGB buffs / `briefcase_if_needed` and frosty-hand Cargo pocket): no demonstrated benefit over existing KGB dispenser/banish and `bestCargoPocket()` owners; `coldResBuff()` and `autoColdResBuff()` have no callers in `KoL`.
- #188 (`scripts/smmUnrestricted.ash`, `applyMummingBuffs()` HP / Mysticality targets): existing outside-Ronin assignments already retain stat costumes and conditional Candle Mysticality; no demonstrated benefit for adding separate HP/Mysticality XP targets.
- #189 (`scripts/smmUnrestricted.ash`, `setupChoiceAdventures()` Jingle Bells / TT buffbot): only sets June cleaver choices; no Jingle Bells references or external buffbot consumer exist in `scripts/`.
