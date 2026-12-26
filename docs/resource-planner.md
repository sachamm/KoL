# Shared resource planner

The planner allocates limited resources across competing tasks. It compares **incremental** Meat value, preserves named reservations, supports budgeted collection goals, and explains skipped actions. It does not perform combat, buy items, change equipment or install a workshed.

The implementation lives in `smmUtils/scripts/smmResourcePlanner.ash`. The `resources.ash` command lives in the KoL repository and imports that library. `smmUtils.ash` applies reservations in its existing `skillToUse()` and `skillsAvailable()` functions, covering the existing banish, replacement, yellow-ray and free-kill selectors. With no current reservations, selection retains its existing behavior. A priority tie-break bug in that selector was also corrected.

## Commands

```text
resources status
resources status all
resources demo
resources reserve doctor.xray quest 2
resources release quest
resources clear
```

`demo` uses synthetic values to demonstrate why two complementary actions can beat the best individual action. `status` reads cached Mafia state without refreshing the server or requesting prices. `status all` includes unavailable sources and unknown state. The initial live inventory includes 59 property-backed pools and five shared color cooldowns. It is scoped to unrestricted aftercore; unknown properties and missing sources cannot supply capacity.

`reserve` replaces that owner's reservation for one pool; it does not add to it. Other owners cannot use those units. Reserving more than the current unreserved balance is rejected. Reservations expire on a change of date or ascension. `release` removes that owner's holds. `clear` removes all holds. Neither command changes real Mafia usage counters.

Existing routines run as owner `legacy` unless explicitly wrapped in `smmRPBegin(owner)` / `smmRPFinish(lease)` or the caller sets `smmPlanner.owner`. Prefer the wrapper; it restores the previous identity even on a failed action. No reservations are created automatically on installation.

The current character also supplies `mp.current`, `turns.paid`,
`organ.stomach`, `organ.liver` and `organ.spleen`. Logged-out balances are
unknown and zero. These pools represent resources on hand; future recovery,
turn generation and organ clearing are not assumed. Observed changes are net
capacity changes, so changing an organ limit can also change the snapshot.

IoTM route actions charge declared skill casts to shared MP and a separate
local surplus constraint, preserving `smm.IR.mpReserve` (default 30) after
other owners' reservations. A block's declared cast or one-shot combat intent
is charged once. Cast and combat-prefix wrappers recheck the actual cost and
do not trigger MP recovery to cross the reserve. Paid actions charge both
the shared adventure pool and the route's daily cap; Cup rewards also charge
the shared liver pool. Preparation refuses an unaffordable declared cast.
The diet subtracts other owners' organ holds from its planned capacity,
including capacity supplied by gear and cleaners. Each consumed unit checks
its modeled stomach/liver/spleen costs before preparation and again after
acquisition. Shotglass units retain their zero liver cost; any other owner's
liver hold disables a nightcap. Diet sweat, summon, Recall and Ode casts use
the shared skill reservation gate. The shared consumption helpers and
`use_skill_if_needed` also enforce applicable holds. Importing the planner
does not intercept other direct native calls globally. The repository calls
that bypassed the gates were audited and converted in
[#556](https://github.com/sachamm/KoL/issues/556), which also records the item
uses left alone and why. `scripts/smmPlannerGate.ash` holds the checks KoLUtils
has no call for: combat macros sent with `run_combat`, and daily pools spent by
gCLI commands or page visits (wishes, nuns, free rests, Time-Spinner minutes,
latte refills, camera copies). Fights are checked before they start, so a hold
rarely leaves one open. While anything is reserved, the mood before a Crimbo
fight and in `smmHallo` is the bounded `moodExecute`, not KoLmafia's own.
Direct ASH casts in the automation,
consult, daily setup, FantasyRealm and unrestricted helpers now use the shared
reservation wrapper, preserving native return types. PvP and legacy spleen
consumption use the guarded helpers. The shared macro executor checks complete
explicit setup costs and inserts a server-side MP floor before each cast,
including repeats; held daily-charge loops need a bounded worker and refuse.
Unknown macro skill expressions and conditional costs are conservative under
holds. Garbo and other third-party scripts deliberately run unguarded (Sacha,
2026-12-01), so their native calls and macro submissions are not integrated.
Shared skill selectors also honor explicit MP holds, even for skills without
a mapped daily-charge pool. Zero-MP alternatives remain available; absent an
active reservation, the prior selector eligibility behavior is retained.

The guarded December 3 live check read 46 MP, 24 adventures and zero remaining
stomach, liver or spleen. The route had 16 MP above its default reserve.
Temporary named holds for all available MP and adventures reduced the route's
usable capacities to zero; an otherwise affordable Leash cast and its worker
refused before preparation. All holds and owner settings were restored, with
no changes to turns, adventures, Meat, MP, organs or familiar. This proves the
current-state and reservation boundary, not a recovery or consumption outcome.

## Model a planning block

```ash
import <smmResourcePlanner.ash>

SmmRPResource [string] pools = smmRPLiveResources();
// Count only fights verified to permit this block's loot replacement.
pools["carrier.free"] = new SmmRPResource("compatible free fights", 10, true, "");

SmmRPAction [string] actions;
actions["sword"] = smmRPNewAction("Sword incremental loot", 10, 600);
actions["sword"].costs["sword.loot"] = 1;
actions["sword"].costs["carrier.free"] = 1;

// An alternative familiar competes for the same fights, not an additional ten.
actions["bones"] = smmRPNewAction("Bones minus forgone familiar income", 10, 400);
actions["bones"].costs["carrier.free"] = 1;

SmmRPContext context = new SmmRPContext("farm", 5000, false, 0, 20000);
SmmRPPlan plan = smmRPSolve(actions, pools, smmRPReservations(), context);
smmRPReport(plan, actions, context);
```

The figures above are examples, not measured prices or recommendations for your account. Workers must supply current realizable sale values, encounter compatibility, source availability and any change in familiar/equipment income. A plan is optimal only within those supplied assumptions. Use separate blocks when monsters, prices, buffs or familiar roles change. Shared counts represent fights or currency units; do not count the same encounter in two independent budgets.

Each action's economic value is:

```text
direct_meat + loot_value + adventure_delta * turn_value + avoided_cost
    - input_cost - displaced_value - future_cost
```

Positive `adventure_delta` means adventures saved or gained; a paid extra fight uses `-1`. For Sword, subtract the original monster's **item** loot and forgone familiar/equipment income. Native Meat is unchanged, so it is neither an added benefit nor an item-loot displacement. A drop-destroying free kill must subtract destroyed loot as well as crediting a genuinely saved turn. A buff's value is its benefit over remaining eligible encounters, after caps, rather than its nominal percentage.

All costs in `action.costs` are positive integral units per use. Currency recipes may consume multiple pools simultaneously. For mutually exclusive installations across the block, set `choice_group = "workshed"` and distinct `choice` strings. Matching choices can coexist. Do not use a block-wide exclusive choice for familiars that can be switched between fights; shared carrier capacity models that competition.

Nonlinear returns, escalating BCZ substat costs, setup costs, cooldown progress, rewards that create more capacity, and sequential dependencies must be represented by worker-generated bundles or by replanning after each step. This solver does not assume that future drops, free rests or copied fights already exist. Do not assign a constant per-use value to an escalating or declining reward unless that approximation is intentional.

## Collection goals

For a missing untradeable reward, set `goal`, `missing` and `collection_value`. Enable collection in the context and set `collection_budget`. `missing` caps the number of premium-bearing actions. `collection_value` is your willingness to pay per reward, not a resale price. An action's negative economic delta consumes the shared `budget.collection` capacity, rounded up per use; total expected loss cannot exceed that budget.

Completed goals, disabled collection mode, unknown values and nonpositive marginal returns are reported explicitly. Never give a repeatable duplicate the missing-item premium.

## Plan files

```text
resources plan smm-planner-example.txt farm 10
resources plan my-plan.txt farm 10 20000
resources reserve-plan my-plan.txt farm 10 20000
```

The first numeric argument is the caller-verified number of compatible free carriers. The optional second number enables collection with that Meat-loss budget. `plan` only reports. `reserve-plan` additionally reserves the selected live resource demands in one ledger write after taking another local snapshot and checking for staleness. It replaces all reservations belonging to that owner. Carrier forecasts and collection budgets remain local to the block.

Files are tab-separated, with the ID as the map key followed by these fields in order:

```text
id description limit eligible valued direct_meat loot_value adventure_delta avoided_cost input_cost displaced_value future_cost costs goal missing collection_value choice_group choice
```

`costs` has comma-separated `pool=units` terms. Duplicate costs, malformed numbers and nonpositive costs are rejected. A blank/false `valued` field does not mean a free action: it excludes the candidate. `eligible` is an explicit assertion by the producer, not proof of game eligibility. The example file contains synthetic values and is for checking the interface.

`smm.TurnValue` supplies CLI turn value, defaulting to 5000 if unset. `smmPlanner.nodeLimit` defaults to 20000; the library caps it at one million. The solver uses bounded branch-and-bound, not a greedy ranking. On cutoff, the result remains feasible and explicitly reports that optimality was not proven. A block accepts at most 64 eligible candidates and an action limit of 10000. Split larger horizons into coherent blocks.

## Sword adapter

`smmRPSwordCandidate(native, target, carriers, native_item_bonus, sword_item_bonus, familiar_and_gear_displacement, sale_values, verified_carrier)` builds a candidate from Mafia drop data. Supply `float [item] sale_values` containing realizable per-item values, including explicit zeroes when appropriate. Native and replacement item bonuses can differ after changing familiar/equipment.

The target must already match `swordOfSWordsMonster`; switching targets is a separate setup decision. Both monsters must be eligible copyable nonbosses, and the caller must verify the carrier preserves drops and remains free. Missing prices, conditional/unknown drop rates and unsupported flags leave the candidate unvalued. Pickpocket-only, bounty and accordion-only drops are excluded. More complex conditional-drop strategies should provide their own explicitly verified valuation instead of overriding the uncertainty with zero.

## Execute through a worker

The planner never executes its description or a file-supplied command. A worker decides how to implement a selected action and rechecks target, gear, cooldowns, resource counts and value immediately before use.

```ash
// After validating and optionally reserving the plan:
SmmRPLease lease = smmRPBegin("farm");
try {
    // Existing worker performs one verified action and processes its real results.
} finally {
    smmRPFinish(lease);
}
```

`Finish` takes a new local snapshot and releases only this owner's reservation units that were observably consumed. Failed/no-op actions retain their holds. It never releases another owner's reservation or changes real usage counters. It does not attribute consumption across a date/ascension change. Nested workers should finish leases in stack order.

`smmRPPlanIsCurrent(plan, actions, resources, reservations, context)` detects changed budgets, reservations, owner, valuations and action settings. Rebuild state before calling it. This is a local freshness check; it cannot detect unseen server changes. Avoid concurrent workers sharing the same account, or serialize their snapshot/action/observation sections.

The reservation gate covers mapped skills chosen through the shared selectors. Direct `use_skill()` calls that bypass `smmCast`, hand-written combat macros, passive Sword loot, item uses, shop purchases and third-party scripts must call the planner APIs themselves. They cannot be intercepted by importing this library. Installing the engine therefore does not yet automate every monthly item or replace every legacy routine's fixed preferences. This repository's own calls go through `smmCast`, the guarded item helpers, `executeScript` or `smmPlannerGate.ash` ([#556](https://github.com/sachamm/KoL/issues/556)); the offline suite fails on a bare `use_skill` or `run_combat` with macro text. Three gaps inside KoLUtils (latte refills before a banish, the backup camera skill in macros, and the sneak chooser) are tracked in [KoLUtils#115](https://github.com/sachamm/KoLUtils/issues/115).

## Validation

The planner's own checks run in KoLUtils: `tests/run-tests.ps1 -MafiaJar <KoLmafia jar>` runs `smmUtilsMechanicsTest` logged-out (CI also runs it in the Pacific/Auckland and Asia/Kathmandu time zones). This repository's `tests/smmdaily-tests.sh` runs the `resources.ash` command fixtures, including `tests/ash/smmFundedPlanTest.ash`. Both use a throwaway KoLmafia runtime and test preferences, never your game session. Checks cover global allocation versus a greedy trap, shared resource capacity, owner reservations, negative marginal value, collection limits/budgets, unknown state, incompatible choices, search cutoff, stale plans, actual-observation commits, caller-data immutability and legacy-selector integration. Thirty independently enumerated allocation cases compare the optimizer against a brute-force reference. Registry checks resolve every source and property against Mafia.

No live game actions are needed for these tests. Live resource state, prices, encounter-specific outcomes and per-item worker implementations still require their own checks. See [#155](https://github.com/sachamm/KoL/issues/155) for worker acceptance and [the session-log check](#forecast-amounts-checked-against-session-logs) for the MP preparation forecasts.

## Native banish boundaries (December 4)

Banish skill costs now use Mafia's native turn-free metadata, including paid
turns for Heartstone, Batter Up, Screech and Monodent. Asdon fuel, fury,
Snokebomb and ring charges are shared pools. Reserve the one unit of
`banish.slot.<skill id>` to protect that source's existing FIFO records from
another owner. This permission is reusable and requires an explicit release;
it is not a fictional consumable charge or a claim to one particular FIFO
entry. Native post-cast durations and individual monster/phylum records drive
expiry. These boundaries do not choose the optimal future replacement date
or establish encounter-specific value for a banish.

[#557](https://github.com/sachamm/KoL/issues/557) reviewed that question on
December 24 and built no valuation worker, because no zone the run spends
turns in rewards banishing a monster:

- Barf Mountain's three tourists carry `NOBANISH`.
- Shadow Rift monsters keep appearing while banished, although KoLmafia has no
  flag for it. In the logs of November 23 to December 23, with Pyramid Rift
  monsters on the banish list, the next fight there was a listed monster 93
  times in 226; the same test in the Oasis gave 0 in 520.
- The local banish grinds (oasis, beer lens, ghost costume) are off or below
  the turn value.

What the banishers are worth instead, as free escapes for garbo, is in
[resource-ledger.md](resource-ledger.md#what-the-banishers-were-worth-in-december-2026).
`banish-plan`, `reserve-banish-plan` and `banish-timeline` refuse a boss, a
`NOBANISH` monster or a Shadow Rift monster as a target: they name each one with
its reason and stop before solving or reserving anything, even when other
targets in the file are fine ([#607](https://github.com/sachamm/KoL/issues/607)).

Reopen the valuation question when a local banish grind is switched back on;
a permanent multi-monster zone takes over ten paid turns a day; garbo's
`farmingMethod` moves off Barf Mountain
(not possible with the present class, [#605](https://github.com/sachamm/KoL/issues/605)); a garbo update changes
how it escapes in the Rift; the shadow brick sale price falls below 2,000
Meat; or a live test shows a banish holding in the Rift or in Dinsey.

## Repeated combat forecasts (December 4)

The consult checks the whole predicted spell sequence against physical MP,
other owners' shared holds and native daily-resource costs before choosing it.
An active route also retains its configured MP floor. An unaffordable preferred
spell falls back only to a modeled kill that fits both HP and round budgets;
otherwise it refuses before submitting the kill. Free-for-all is explicitly a
single instant-kill cast. Unmodeled overdrunk spell formulas are skipped rather
than sent into a damage assertion. The server-side per-cast gate remains in
place because actual damage can differ from the forecast.

The damage parser now reports unknown/zero when no per-action stat record is
present instead of dividing by zero. The consult fixture passes 60 checks,
including full-sequence holds, physical MP, large horizons and absent records.
Existing survival calculations deliberately credit no unproven end-of-fight
healing, so the historical HP-versus-healing notes no longer describe an open
implementation requirement. Encounter-specific banish values were reviewed in
[#557](https://github.com/sachamm/KoL/issues/557) and not built; see
"Native banish boundaries" above. Wider forecasts have no open issue; open one
before building any.

## Banish horizon commands (December 4)

`resources banish-plan <needs.txt> <prices.txt> <owner>` compares assignments
without casting anything. `reserve-banish-plan` additionally uses the existing
fresh-snapshot reservation boundary. Need-map columns are `id`, `target`,
`horizon`, `value`, `valued`; source-price columns are `skill`, `per_cast`,
`displaced`, `valued`. Benefits cover the complete supplied horizon. Per-cast
prices include MP/fuel/other opportunity cost; native paid turns are charged
separately at the context's turn value. Existing banish value is an explicit
one-time displacement cost, never silently zero.

Native post-cast durations determine repeat counts. MP, fuel, fury and daily
charges repeat for every projected cast; source overwrite permission is held
once. The bounded solver assigns competing sources jointly, respecting target
choice conflicts and other owners' reservations. Only currently castable,
equipped, mapped monster sources participate; no assumed future refills or
recharge are created. Phylum overlap and temporal FIFO replacement are outside
this concurrent-block model. They are done in the timed FIFO and phylum
solver below. Optimality claims apply only to
that supplied model and the existing search limit. Actual casts still require
a worker's eligibility, horizon and value recheck. The CLI compiles on current
Mafia; the 238-check utility fixture passes current and pinned runtimes.

## Timed FIFO and phylum forecasts (December 4)

KoLUtils `smmBanishTimeline.ash` solves a supplied block of at most 100 paid world
turns and 24 dated cast opportunities. It compares the normalized reward of
the surviving weighted encounter table against the same block with only its
initial banishes. A monster covered by both a phylum and a target banish is
removed once. Bosses, native NOBANISH and Shadow Rift encounters remain visible. Exhausting
the entire table is not assigned a guessed fallback reward.

Free casts preserve the paid-turn clock and may occur in sequence at one
boundary. Paid casts replace that turn's ordinary farming encounter and use
the declared carrier reward instead; they do not also earn imaginary farming
loot. Both branches fund the same paid horizon, whose common opportunity cost
cancels in the marginal comparison. Cast inputs include all other setup,
equipment displacement and resource opportunity costs. Native MP, fuel, fury
and charges accumulate, while source overwrite permission is held once.

Each source has its own native FIFO queue and post-cast duration. Expiry and
actual cast order determine which record is evicted, including multiple free
casts at one paid offset. Initial records require explicit expiry/order and a
known retained value **outside this modeled block**; within-block displacement
is already counted by the encounter distribution. Unknown initial records,
ambiguous FIFO order and aliased source permissions refuse. Other owners'
resource/source holds constrain every branch. The plan retains its exact event
sequence and labels a node-limited result as bounded, never optimal.

Review with `resources banish-timeline <sources> <encounters> <initial-or-dash>
<events> <paid-horizon> <owner>`. These are tab-separated maps:

- Sources: `id`, `skill`. Native queue, type, duration, reset and free/paid
  metadata are read from Mafia; unsupported effect/recharge resets refuse.
- Encounters: `monster`, `weight`, `value`, `known`. Supply the complete stable
  table with all normal appearance/queue conditions and net encounter rewards.
- Initial: integer `id`, `source`, `target`, `family`, `expires`, `order`,
  `retained`, `known`. Expiry is relative to the start; initial order is negative
  and unique within its source. Use `-` only for an explicitly empty state.
- Events: `id`, `offset`, `source`, `target`, `input`, `carrier_value`, `valued`,
  `costs`. Native per-cast costs are automatic; extra `pool=units` costs cannot
  replace them. Declared events must be feasible encounters/setup opportunities.

This command is read-only and installs no forecast, reservation or execution
policy. Supplied probabilities, rewards, initial state and carrier feasibility
require account evidence; no automatic future refills or setup capacity is
created. The utility fixture covers paid/free timing, delayed replacement,
phylum overlap, retained-value loss, shared holds and bounded-search reporting.

## Resource marginal values (December 4)

`resources marginal-values` accepts the same request file, owner, compatible
free-carrier count and optional collection budget as `resources plan`. For
each resource it solves the full competing allocation, removes one unreserved
unit and solves again. The economic/objective losses are shown separately;
removing collection capacity can lower utility while avoiding an economic loss.
A price is known only when both searches prove an optimum and every relevant
competing action/capacity is complete. Missing models, other-owner holds and
bounded unfinished searches do not become fictional zero prices. Physical
resource records and reservations are never mutated.

The logged-in daily audit also reports these deltas for shared pools represented
in its current route candidates, with a 2,000-node bound per comparison. This
is a model-derived opportunity value, not a measured account return. Unmodeled
resources remain explicitly unknown. When `smmIRGenerate()` prunes candidates
above its 60-action limit or fails to prove an optimum, `smmAuditGuardMarginal`
(`scripts/smmAuditCalibration.ash`) forces the reported marginal deltas to stay
`unknown` rather than presenting a bounded comparison as a complete-model delta.
For offline supplied-state comparisons, `resources marginal-values-offline
<file.txt> <resources.txt> <holds-or-dash> <owner> <turn-value>
[collection-Meat-budget]` evaluates `smmRPMarginals` without reading live
resources or reservations, and `node tools/audit-calibration.cjs <file.json>`
compares modeled values against observed section 7 measurements, flags stale,
missing, under-sampled or drifted entries, and runs parameter sensitivity sweeps
without mutating preferences or fabricating live values. The utility fixture
passes 260 checks, including joint alternatives, owner holds, incomplete
valuations, bounded search and immutable physical capacity. Live measurement
calibration is tracked in [#170](https://github.com/sachamm/KoL/issues/170) and
the measurement issue [#177](https://github.com/sachamm/KoL/issues/177).

## Preparation before allocation (December 4)

KoLUtils `smmResourcePreparation.ash` compares optional ordered free preparations
with the economic block they enable. Every preparation declares its consumed
shared resources, capped outputs, opportunity cost and complete/known state.
It never treats future MP as current physical capacity. Choices at one order
are alternatives; later orders can depend on earlier supplied capacity. Other
owners' holds apply before preparation and during the resulting allocation.
Preparations and allocations share a node bound, with bounded outcomes labeled
as such. Empty or unprofitable preparation stays unused. Physical resources and
reservations are not changed.

`resources setup-plan <actions> <setup-prices> <owner> <compatible-free-fights>`
provides read-only native adapters for already-equipped bat-wing rests,
normal-mode fratboy nuns visits, and physically owned Oscus soda, eternal car
battery, License to Chill and Platinum Yendorian Express Card. Since December 24
it also covers an equipped latte's Gulp Latte, inventory-owned magical sausages,
free rests and Sip Some Sweat (see [the December 24 adapters](#further-native-mp-adapters-december-24)). Price rows are `pool`, `opportunity`, `known`, including explicit zero when justified.
The adapter reads actual remaining uses, caps 1000 MP per rest/visit and the
guaranteed 200 MP per soda at native maximum MP, and updates a supplied route
MP constraint without borrowing another
owner's reserve. There is no gear acquisition or invented free-rest/Cinch
conversion. Planned preparations must be executed and observed, then replanned,
before future capacity can be reserved or spent. Existing fingerprint checks
prevent reserving an inner plan against the earlier physical state.

This staged model is deliberately an economic block. The adapters it once
lacked are done:
- **Paid/cash preparations and collection-loss financing:** the funded
  supplied-state forecast below.
- **Further native MP sources:** the December 24 adapters, which closed
  [KoLUtils#25](https://github.com/sachamm/KoLUtils/issues/25).

Arbitrary future refills stay excluded by design. The generic API accepts at
most `kSmmRPPrepChoiceLimit` (72) explicit choices and refuses 73. The historical 268-check
utility fixture covered an
enabled profitable cast, unchanged physical capacity, held charges, displaced
value, output caps, unknown forecasts and the combined search bound.

The December 4 integration keeps the named `banish.snokebomb`, `banish.shout`
and other earlier hold names as aliases of `banish.slot.<skill id>`. They protect
one reusable overwrite permission for the entire native source, not individual
queue positions that a different worker could overwrite. Either spelling blocks
the other for another owner; the owner may use either. Native queue sizes still
describe FIFO mechanics. Skill costs emit the canonical permission once, so
aliases cannot manufacture another queue or repeat a permission cost per cast.
## Funded preparation scenarios

`resources funded-setup-plan <actions> <preparations> <resources>
<holds-or-dash> <owner> <turn-value> <collection-budget>` is a read-only,
supplied-state forecast. It reads no live state, quotes or account allowance.
Use the existing action-request TSV schema. The other TSV map schemas are:

- Preparations: `id`, `description`, `order`, `known`, `opportunity`, `costs`,
  `gains`, `caps`, `cash`, `paid_turns`, `goal`.
- Resources: `pool`, `label`, `remaining`, `known`, `reason`.
- Holds: integer `id`, `resource`, `owner`, `units`; `-` explicitly means empty.

Resource lists use `pool=units,pool=units`, without duplicates. A cash purchase
needs both existing `meat.current` and an already funded `budget.setup`; paid
setup consumes `turns.paid` and a supplied `route.paid` cap too. All declared
action purchases must likewise include their physical cash and budget costs.
These are supplied facts, not permission to spend or inferred future earnings.
Preparation cannot output cash, financing or paid-turn capacity. `opportunity`
is the complete setup cost, including at least cash and paid turns at the
supplied turn value; never count those costs again in the enabled action.

With a positive collection budget, every positive-cost preparation names a
modeled `goal`. The full preparation opportunity loss is financed upfront;
negative downstream goal actions use what remains. A constrained allocation
must actually select each funded beneficiary, so an incompatible ordinary
optimum cannot divert its earmarked setup. This is deliberately conservative:
future profit does not credit the budget. Unknown funding, underpriced setup,
invalid holds, uncapped gains and missing beneficiaries refuse the forecast.
An infeasible intermediate prefix may become feasible after a later stage.
Same-order alternatives cannot depend on each other's outputs.

The report separates full economic/objective value from the downstream
allocation, and reports combined collection-loss funding. No setup executes,
no reservation is written, and future capacity cannot be reserved against the
pre-setup fingerprint. Observe each preparation, then replan. The overall
search bound is 20,000 nodes. The eight-case command fixture exercises TSV
round-trips and a complete logged-out command; 25 utility cases cover funding,
holds, shared horizons, goal constraints, staged inputs and bounded searches.
A generic action's `goal` labels its collection utility and beneficiary; it is
not an inferred item-stock pool. When several supplied actions compete to fill
the same finite demand, declare a shared resource (for example `need.widget`
with capacity 1 and cost 1 on each action). The native IoTM route now supplies
these per-item copy and rank-tier capacities for guaranteed production workers.
The shared `food.sausage` pool counts the native remaining 23-per-day allowance
independently of stomach capacity or physical inventory. Consumption costs and
diet unit costs spend one use; a recovery owner's hold therefore survives
zero-fullness diet allocation. Native casts during a cooperative daily run are
prepared individually against current MP and reservations before dispatch.

Native MP sources use separate stages, allowing a priced combination such as
one nuns visit plus soda to beat two bat rests. All ten native sources together
need at most 72 choices, exactly the `kSmmRPPrepChoiceLimit` model bound. Every source
needs an explicit known opportunity price (including a justified zero); normal-mode access and
finished soda/battery inventory are required. Oscus soda forecasts its guaranteed
200 MP and the eternal car battery 45 MP, rather than their 250/50 averages.
The native [restore ranges](https://github.com/kolmafia/kolmafia/blob/4838933632865fa6c467b69533848db656035ec0/src/main/resources/data/restores.txt)
are 200–300 and 45–55. Feasibility must survive the lowest roll; actual gains
are observed before replanning. An owned License to Chill forecasts a full
restore to the current MP cap, with its own explicit `mp.chill` opportunity
price and daily charge. A restore above one million MP promises only that
conservative model limit; its other rewards are not credited here. All
alternatives share the same total node bound.
`mp.nuns`, `mp.oscus`, `mp.chill` and
`mp.battery` expose daily charges to holds, and the free-MP worker checks those
holds before selecting or dispatching them. Bat-wing equipment restores in
finally; failed restoration stops further actions for reconciliation. Native
forecasts are read-only and must still be executed, observed and replanned.

The [Express Card adapter](https://github.com/sachamm/KoLUtils/pull/30), integrated
at utility revision `7e9694ef4c68f17577b2e1b515183dd9a83c7b59`, adds one optional
`express-card` stage. It requires an active unrestricted character, a physically
inventory-owned Platinum Yendorian Express Card, known unused `expressCardUsed`,
known current MP below maximum, and an explicit known nonnegative `mp.pyec`
opportunity price. Accessible, closeted, purchasable or clan-stash stock cannot
substitute for inventory. Empty, malformed or unknown flags grant no charge.

The price must cover spending the multi-benefit daily charge now rather than
later, including the owner's effect-extension and zap-reset timing value; an
explicit justified zero is allowed. The forecast credits only MP, capped by
native maximum, the supplied route reserve and the one-million-MP gain bound.
It simulates exactly one `mp.pyec` charge without using the card, acquiring or
borrowing stock, zapping, or mutating inventory/counters/holds. The cooperative
item-use gate shares that pool: another owner's hold excludes the charge while
its owner retains access. The existing bedtime card-use policy remains unchanged.
Observe actual preparation before replanning; this forecast is not an executor
or live acceptance evidence. [Remaining planner coverage](https://github.com/sachamm/KoLUtils/issues/25)
closed on 2026-12-24 with the adapters below. [Purchase-boundary coverage](https://github.com/sachamm/KoL/issues/168) stays open.

## Further native MP adapters (December 24)

Four more read-only `setup-plan` stages were merged into KoLUtils on
2026-12-24. Each needs an explicit known nonnegative opportunity price, and
honors other owners' holds on its pool. Each credits only a guaranteed amount,
capped at native maximum MP, the supplied route MP and the one-million-MP gain
bound. None acquires, crafts, equips or executes anything.

| Stage (order) | Pool and price row | Guaranteed MP | Choices | Integration |
| --- | --- | --- | --- | --- |
| `magical-sausage.N` (6) | `food.sausage` (shared 23/day allowance) | 999 each (KoLmafia `restores.txt`, zero fullness). Inventory stock only, bounded by the sausages needed to reach max MP. Not credited on paths whose diet rules bar it. | up to 23 | [KoLUtils#110](https://github.com/sachamm/KoLUtils/pull/110) at `992a34f` |
| `gulp-latte` (7) | new `mp.latte` (`_latteDrinkUsed`, 1/day) | Half of max MP, rounded down (`[MP/2]`). Needs the mug equipped; refills, HP and mug swaps are not modeled. It's a combat skill, so the price must cover having a fight available. | 1 | [KoLUtils#107](https://github.com/sachamm/KoLUtils/pull/107) at `0eec05e` |
| `free-rest.N` (8) | `rest.free` (shared with the Cinch refill guard) | No more than the dwelling's own Base Resting MP, KoLmafia's resting total and 100 (the least a Getaway tent rest gives; 125 before [KoLUtils#114](https://github.com/sachamm/KoLUtils/pull/114), merged at `d9f96dc`). Variable bonuses, beds and percent boosts are never credited; a dwelling without base MP grants nothing. Bat-wing rests keep their own stage. | up to 10 | [KoLUtils#108](https://github.com/sachamm/KoLUtils/pull/108) at `f901570` |
| `sip-sweat.N` (9) | `sweat.points`, priced per sweat point | 50 per cast, charging 5 sweat. KoLmafia records neither number, so the amount follows the KoL wiki (Data:Sip Some Sweat), as Sacha approved on [KoLUtils#106](https://github.com/sachamm/KoLUtils/issues/106). | up to 20 | [KoLUtils#111](https://github.com/sachamm/KoLUtils/pull/111) at `7e9f34f` |

`rest.free` tracks the native free-rest allowance left after `timesRested`.
Cincho refills preserve that pool's holds and refill enough points above other
owners' `cinch.points` reservations. Each rest must confirm free-rest and Cinch
progress with no cash/turn/adventure loss or epoch change before another request.
This execution guard does not forecast a free-rest-to-Cinch conversion rate.

### Forecast amounts checked against session logs

On 2026-12-24 all ten native MP amounts were compared with the MP gains and
charge counters in existing session logs, 2022-04-01 to 2026-12-23
([#558](https://github.com/sachamm/KoL/issues/558)). This was read-only: nothing
was cast, used or rested for the check. "Clean" means the log shows current and
maximum MP with nothing that changes either before the restore.

| Source | Forecast | Logged result | Status |
| --- | --- | --- | --- |
| Bat-wing rest | 1000 | 385 of 385 gained 1000; `_batWingsRestUsed` +1 | Confirmed |
| Fratboy nuns | 1000 | 3,192 of 3,230 visits gained 1000, including all 5 clean ones; `nunsVisits` +1. The other 38 gained less or nothing. A visit near maximum MP would do that, but the logs don't show maximum MP for each. | Confirmed |
| Oscus's neverending soda | 200 | 463 uses gained 200–300; `oscusSodaUsed` set | Confirmed as the minimum |
| Eternal car battery | 45 | 1,246 uses gained 45–55; `_eternalCarBatteryUsed` set | Confirmed as the minimum |
| License to Chill | Full restore | 26 of 26 clean uses filled to exactly maximum MP; `_licenseToChillUsed` set | Confirmed |
| Express Card | Full restore | The one clean use (2024-06-14) filled to exactly maximum MP: 9,538 of 24,371, then +14,833; `expressCardUsed` set | Confirmed, one clean sample |
| Gulp Latte | Half of maximum MP, rounded down | 8 of the 9 uses with a maximum MP reading gained exactly half, rounded up. The ninth had an older reading and gained more than half. `_latteDrinkUsed` set | Confirmed; at most 1 MP low |
| Magical sausage | 999 | All 27,592 logged single sausages with a gain gave 999, and batches of 5, 22 and 23 gave 999 each; `_sausagesEaten` +1 each | Confirmed |
| Free rest, dwelling | Dwelling's base MP | Every rest in a named dwelling gained its base (big rock 5, Newbiesport tent 10, Frobozz house 40) or exactly double; `timesRested` +1 | Confirmed as the minimum |
| Free rest, Getaway tent | At most 125 | 9,358 rests from 2025 on gained 100–150, mean 124.9; `timesRested` +1 | Corrected to 100 |
| Sip Some Sweat | 50 for 5 sweat | All 1,695 single casts gained 50; `sweat` fell by 5 in all 1,688 that logged it | Confirmed |

Limits:
- The tent correction changes no current forecast, because no dwelling's base
  resting MP is above 100.
- Chateau rests are unchecked: the account has no Chateau, and KoLmafia's value
  for one is 125 MP.
- The logs prove amounts and charges. They don't exercise `setup-plan` itself on
  the logged-in account, which has only run logged out.
