# Workshed usage plan

**Status:** approved by the council in round 20, mean 9.90 of 10 (2026-12-24). Nothing here has been run on the account; the steps marked for Sacha still need a yes. Round 1: mean 7.50. Round 2: mean 8.70. Round 3: mean 9.14. Round 4: mean 9.48. Round 5: mean 9.48. Round 6: mean 9.48. Round 7: mean 9.54. Round 8: mean 9.58. Round 9: mean 9.60. Round 10: mean 9.68. Round 11: mean 9.76. Round 12: mean 9.60. Round 13: mean 9.60. Round 14: mean 9.74. Round 15: mean 9.72. Round 16: mean 9.72. Round 17: mean 9.76. Round 18: mean 9.82. Round 19: mean 9.84. Round 20: mean 9.90 (efficiency 9.8, KoL 10, KoLmafia 9.9, Museum 9.8, IoTM 10); its small findings were then applied. Scores, findings and what was done: [dispositions](workshed-council/dispositions.md).
**Tracking issue:** [#548](https://github.com/sachamm/KoL/issues/548)
**Serves:** [aftercore goals](../aftercore-goals.md).
**Evidence:** the [source paper](workshed-council/sources.md) cites every mechanic, price and measurement used here. Labels: **measured** (Tquilla's own logs), **documented** (wiki, KoLmafia or library code), **estimate** (arithmetic on those), **untested** (needs a live check before anything relies on it).

## 1. The plan in brief

1. **On an ordinary Barf day, keep the model train set installed for every fight.** It pays about 174,000 Meat in cash a day, and no other owned workshed comes close.
2. **Use the daily change for visits.** The rule is one change a game day, so install a visitor at the end of day A and put the train set back before the first fight of day B. The visitor can be harvested on both days and the train set misses almost no fights. One visit uses two days' changes.
3. **First visitor: the Asdon Martin**, to load several days of Driving Observantly. The effect outlasts the swap, so one visit pays on every following Barf turn.
4. **Other visits:** try the cold medicine cabinet, then the TakerSpace, and keep whichever measures better.
5. **Crimbo exception, only until the labyrinth closes (about January 2):** labyrinth mining turns are not fights, so the train set earns nothing on them, but they should count toward the cabinet's timer. One two-day test decides whether to go on.
6. **Before any of that, use the workshed goods already in Hagnk's storage and in inventory** (section 6.2): 133 surplus Breathitin worth about 5.5 million Meat, 791 Polka Pop worth about 1.26 million, about 186,000 bottles of base booze (6.5 million at autosell) whose rum can fuel the Asdon, and copies that would fill Display Case gaps for nothing. This needs no workshed change.
7. **The boxed Hell's Bell Choir is Sacha's decision** (section 6.4). It stays boxed until answered, and only some of the demon wishes in section 6.3 wait for it.

**What Sacha can do now, with no new code**

1. **Decide on the Crimbo test** (section 5). If yes, run it before anything else that uses the slot, as early as possible, so a success can be repeated on the next pair of days.
2. **Use the stored goods** (section 6.2): place the gap-fillers in that section's "Place now" row, with the idle pizza cube (an exception to "prepared" that you can refuse), and start selling the surplus Breathitin. Block Polka Pop, rum and the three others named in section 6.2, and sell the Polka Pop once a run has shown that the block holds. Say whether the base booze is kept for anything else.
3. **Make one TakerSpace visit by hand,** when no Crimbo test is running or due within two days. It earns about 22,000 Meat and settles two untested rules.
   - *Evening:* when the evening's `smmdaily` run has ended, with today's change unused and at least 15 minutes to rollover, install it, collect and craft.
   - *After rollover:* before starting `smmdaily`, collect and craft again and put the train set back. If a run starts first, it does this itself, but only after 40 to 106 fights, which costs 10,000 to 26,000.
   - If it works, repeat it on free pairs of days.
4. **Load the Asdon the same way** on the last evening before ordinary days resume, if that visit's evening and morning steps worked (whether its late delivery came does not matter here). Fuel it with the rum already held. Start with about 13 bottles (3 fuel each; one drive takes 37), read the gauge and drive once. If that fails, put the train set back by hand before any `smmdaily` run, because today's switch would buy about 740 fuel or abort. If it works, load the rest: 3,000 turns of Driving Observantly take about 1,234 bottles, worth 43,000 at autosell, and are worth about 300,000 to 360,000 net. There is no need to wait for the scheduler.
5. **Answer the completion questions** in sections 6.1, 6.3 and 6.4: the pet rock and Cenobite set (about 40,000), the Artist quest with one garment (about 45,000 to 81,000), the vibrating demon's fax, the first demon wish (about 50,000), and the Choir box.

## 2. Rules that shape the slot

| Rule | Status | Consequence |
|---|---|---|
| One change a game day; the old appliance returns to inventory | documented | Installing costs only the day's change |
| An install made just after rollover uses the new day's change | documented | The evening install needs a safe margin before rollover |
| Filling an empty shed does not use the change | documented | Matters only after ascension |
| The train moves one station per fight, free fights included, and not on noncombats or mining | documented, measured | Its value follows fights, not turns |
| The train's layout and position survive removal | measured once (12-17) | A visit does not reset it |
| Asdon fuel and driving effects survive removal | documented | Load it, then remove it |
| The TakerSpace delivers once a day, on the day's first visit to it | documented | Two deliveries in a visit |
| It also delivers when installed late in the day | untested (implied by libram) | If not, the visit halves |
| Installing, fuelling, driving and consulting work after the nightcap drink | untested; a TakerSpace craft did (12-01) | Every evening visit depends on it. If one is refused, install just before that drink instead and charge the visit for the train fights that follow |
| The cabinet gives 5 items a day, 20 adventures apart | documented | |
| That wait is cleared at rollover | untested (KoLmafia keeps it as a daily value) | If not, the morning consult is lost |
| The cabinet's pill follows the last 20 paid zone fights, even those fought while it was out. The record stops at the day's fifth consult | documented | The offer can be set up in advance |
| Labyrinth room fights count as underground zone fights for the pill | untested (`crimbo26.php`, not an ordinary zone) | Set the record in an ordinary underground zone instead |
| KoLmafia records those fights only while the cabinet is installed | documented | Its own prediction is wrong after an install. Read the live offer |
| Ascension ejects the workshed and clears fuel, effects, supplies and layout | documented | No large prepaid load before an ascension |

## 3. What each option is worth

An ordinary Barf day has about 710 fights and 544 turns, 450 of them fights with Barf tourists (measured, 2026-12-03 to 12-15). Prices are 2026-12-24 averages.

| Option | As the daily keeper | As a two-day visit | Basis |
|---|---|---|---|
| **Model train set** | **about 174,000 cash**, plus 14,000 (autosell) to 63,000 (listed) in items | n/a | measured 245 Meat and 20–89 of items per fight |
| **Asdon Martin** | 54,000–66,000 | **54,000–66,000 for each Barf day loaded** | section 3.1 |
| **TakerSpace** | 11,000–12,000 | 22,000–24,000 | one anchor bomb (10,800) a delivery; gold is the limit |
| **Cold medicine cabinet** | 24,000–45,000 | **about 18,000** from pills; perhaps more, section 3.2 | replay of logged fights |
| **Hell's Bell Choir** (unopened) | unknown: depends on one drop rate | needs a block of fights, section 6.4 | |
| **Diabolic pizza cube** | about zero | about zero | section 3.3 |

These are alternatives for one slot. A keeper's value and a visit's value can be added; two keepers' values cannot.

**Cash and avoided cost.** Until the case holds 112 anchor bombs (51 on 12-23), a TakerSpace visit fills a gap the Museum goal would otherwise pay for. That is worth the same to the goal but adds no cash. After that the bombs are sold, and a visit is worth about 19,500 after a 10% discount.

**Check on the last change.** Until 12-17 the TakerSpace was the keeper, at about 11,500 a day. Replacing it (#337) was right by more than ten to one on ordinary days.

### 3.1 Asdon Martin

- **Gain:** Driving Observantly gives +50% Meat and +50% item drop. A Barf tourist has 250 base Meat, so +125 a fight, plus 13–39 of listed items.
- **Share:** 450 tourist fights in 544 turns, and the effect burns on every turn: 103 cash and 11–32 of items per effect turn.
- **Cost:** 37 fuel for 30 turns. The 70,248 bottles of rum held (section 6.2) give 3 fuel each and are worth 35 Meat at autosell: about 14 Meat a turn, with nothing to buy. A Barf day burns about 224 bottles and the train adds about 173, so burn the train's booze first and 25,000 rum lasts about 315 Barf days (vodka is sold, not burned). Without that stock, soda bread costs 25–49 Meat a turn (about 6 fuel for 240 Meat in the mall, or 120 made from NPC ingredients). Do not also count burned booze as train items.
- **Net:** 100–120 a turn, or **54,000–66,000 per ordinary day** (55,000 used below). With bought fuel it is 35,000–60,000.
- **It loses money** when Barf fights are under about 10% of the turns, or 20% to 40% with bought fuel. It is not loaded for mining days.

### 3.2 What the cabinet might add

Two consults of the same kind make a visit. All four rows after the first are **untested**, and none is counted in the horizon below.

| Offer | Two copies, at recent sales less 10% | What decides it |
|---|---|---|
| Extrovermectin | about 18,000 | the default after a Barf day |
| Special Reserve Wine | 27,000–48,000, less the cost of the buffs | the two highest stat buffs equal, at 6 or more. Thin market: one sale at 15,000 on 12-23 |
| Anti-freeze cream | up to 270,000, but only one or two sell a week | probably cold damage taken last |
| Anti-burn or anti-creep cream | about 50,000 or 30,000, also thin | probably hot or sleaze damage taken last |
| Breathitin | about 20,000: 70,000 (at 35,000 each, for the reason in section 5) less 50,000 for 11 underground turns | 11 of the last 20 paid fights underground. Barely better than Extrovermectin, so tried last |

The damage rule is inferred: each cream's effect resists one damage type (anti-freeze cold, anti-burn hot, anti-creep sleaze). The first cabinet visit therefore records all five offers, the stat buffs and the last damage taken, before any of this is pursued.

### 3.3 The pizza cube

A pizza could give at best 100 turns of a +200% Meat effect, about 41,000 at Barf. That needs ingredients with about 9,900 Meat of autosell, which cost about twice that or more, and 3 fullness that the diet already uses well. The rest of its products expire at rollover. It is not scheduled.

### 3.4 Horizon

| Horizon | Train set alone | With this plan | Difference |
|---|---|---|---|
| Ordinary day | 174,000 | about 229,000 | +55,000: Asdon 55,000, other visits 4,000, less 4,000 for risk |
| 30 ordinary days | 5.2M | 6.9M | +1.65M |
| Crimbo, one two-day test | | | +100,000 to +155,000 if section 5 holds, up to −70,000 if not |

- Train figures are cash only. The Asdon figure is about 75–90% cash; the rest is listed items.
- In December the evening conditions of section 4.1 held on 12 of 23 days, which allows three to four visits in ten days: two Asdon loads and one or two others at about 22,000.
- The risk charge is 10,000 a visit (section 4.1).

## 4. Default schedule and triggers

### 4.1 Ordinary days (from the end of the labyrinth)

**Morning return.** At the start of any `smmdaily` run, before the first task: if a visitor is installed and today's change is unused,

1. harvest it, if that takes no turn: craft, consult or deliver;
2. leave any open workshed choice;
3. install the train set, whether or not the harvest worked.

If today's change is already used, the visitor is tonight's, not a missed return, so leave it in.

The return never buys fuel, never drives and never aborts the run. The current `smmWorkshedSwitch` does all three when it leaves the Asdon, so the return needs its own path, and the stage 3 `workshed` task and `smmUnrestricted.ash` must use that path too. It belongs in the run-start hook (`smmDTRunStart`), so `smmdaily run garbo` also triggers it. Stage 3 stays as the backstop, but 40 to 106 fights come before it.

**All day.** The train set stays in. garbo manages its layout.

**Interrupted visits.** The visit ledger records each step. If a run stops after the install but before the load or consult, a later run on the same game day finishes that step under the same time and allowance checks. It needs no change. Without this, two days' changes are spent for nothing.

**Open choices.** `smmdaily` refuses to start inside a choice it does not know, before the return can act. The choices of the cabinet (1455), train set (1485), TakerSpace (1537) and, if it is opened, the Choir (1643) therefore join the choices it may walk away from, by loading the main page, and the install and the harvest both leave their own.

**Failures.** A refused, partial or failed install or harvest goes to the visit ledger and a warning. It is not a task problem, because that would mark the whole day incomplete. A failed return is still reported by the stage 3 backstop.

**Evening install.** From the closing phase, once the nightcap is in and `goodnight` has finished or failed for the day, because it still fights after dressing for rollover. All of these must hold:

- today's change is unused and the train set is installed;
- the game day is still the one the run began on, with at least 15 minutes to rollover;
- no fight or choice is open.

Otherwise there is no visit that day.

**Which visitor:**

1. **Asdon**, when all of these hold: fewer than 2,200 turns of Driving Observantly remain (four days, because about half of the evenings allow no visit; the effect then covers about 98% of Barf turns); the days covered are expected to be Barf days; and at least 1,200 turns of fuel are in stock, or can be bought within the day's remaining allowance. Add 3,000 turns, or what the fuel covers. Go to 6,000 if the first load runs as expected.
2. **The other visitor with the best measured net.** Until both are measured: a cabinet visit first, to read all five offers, then a TakerSpace visit. Value both at recent completed market sales, whether the copies are sold or placed in the case. Count only copies that fill a passing gap (section 6.2) or would sell within about 30 days at our usual share, after the stock already held.
3. **None**, when nothing is expected to clear 10,000 Meat.

The 10,000 floor is a risk charge: a lost train day costs 190,000 to 240,000 with items, so the floor covers one failure in about 20 visits.

### 4.2 Triggers that change the default

| Trigger | Action |
|---|---|
| Labyrinth mining is planned | Section 5 |
| Barf fights are expected to be under 20% of turns (40% with bought fuel) | No Asdon load |
| One day in 14 is lost to a missed return | Stop visits other than the Asdon until the cause is fixed |
| Two days in 14 are lost | Stop all visits until the cause is fixed |
| Another option is *forecast* above the train set from measured parts | Try it as keeper for one day, then decide |
| Ascension is planned within the loaded days | Stop loading; let the effect run out |
| An untradeable Display Case target can be made by a visit | Value the visit by the 700,000 rule in section 6.2 |
| A new workshed item, or a rule change to one of these | Redo section 3 for that option |

A return caught by the stage 3 backstop is not a lost day, but the train fights it missed are charged to the visit at 245 Meat each.

### 4.3 Who owns the slot

One module, `scripts/smmWorksheds.ash`, decides every change. The `workshed` task, the unrestricted script and the TakerSpace worker ask it. `workshed=` in `smm.daily.garboArgs` stays refused, because garbo would spend the change in the middle of the day.

If a visitor is left in, garbo fuels and drives the Asdon or takes cabinet consults by itself. That wastes little, but it hides a missed return, so the run warns before garbo when the train set is not installed.

KoLUtils also acts on a visitor. `postAdventure()` takes any ready cabinet consult, choosing by asking price, and `preAdventureChecks()` fills the Asdon to 150 fuel, at up to about 105 Meat a fuel, and aborts if that fails. Its free-kill, banish and yellow-ray helpers and this repository's Meat and item buff functions refuel in the same way. No fight falls between an evening install and the morning return, so ordinary visits are not affected. A scheduled visitor still needs a switch that keeps every automatic refuel, drive and consult off it, for early installs, cold fights and missed returns (follow-up 3).

## 5. Crimbo mining days: one test, then decide

**Why it could work.** From 2026-12-18 to 12-23 the labyrinth took 348 to 623 turns a day (veins and gem piles). On 12-20 the turn counter rose by one for each of them. So they should advance the cabinet's timer, while being no fight for either the train or the pill's record. If 11 of the last 20 paid zone fights were underground, every consult during the mining should offer Breathitin.

**Why the gain is discounted.** The 133 stored Breathitin come first in any sale queue. The market takes 24 to 60 on a usual day, and our share of sales is set at 15% (`smm.econ.marketShare`), so about 4 to 9 a day. The stock takes two to five weeks to sell and the test's pills come after it, so they are counted at 35,000 instead of 45,800.

**By the scripts' stricter rule the test loses money.** They give a sale price only to copies that sell within seven days (`liquidationDays`), and the stored 133 already fill that. The gain below exists only if the pills are held for some weeks. That is reasonable for an item with steady sales, but it is Sacha's call.

**What stands in the way.** `crimbo.labyrinth` waits for garbo, takes veins before rooms, and does not pause for a consult. The test therefore needs a small one-off script or a session at the keyboard. It must not be run by changing the daily task.

**Day A**

1. Pull the cabinet from Hagnk's (it was there on 12-05).
2. Set `smm.daily.halt = garbo` and run the day. It stops after garbo has spent its free fights with the train set in.
3. Fight in The Dire Warren until 11 fights have each cost a turn. Free fights are not recorded, so turn free kills off and begin only when no copied free fights are left. It is underground, always a fight, and has no wandering monsters. Its one monster, the fluffy bunny, is in Tquilla's ice house, so check that the first paid fight really is a bunny. If it is not, use Cobb's Knob Menagerie, Level 1. Labyrinth rooms might not count. This costs 50,000 to 57,000 in turn value.
4. Install the cabinet and read all five offers, the stat buffs and the last damage taken. Before the first consult, if no anti-freeze cream is offered, spend at most one paid fight (about 4,600 Meat) on a monster that deals cold damage, let it hit once, and read again. The 11 underground fights stay in the record through up to nine paid fights elsewhere. Take one or two anti-freeze creams ahead of Breathitin. If neither is offered, take the best offer now and every 20 turns, and end the test after today.
5. Do the cold fight and the mining in the browser or with plain KoLmafia commands. Repository functions that call `postAdventure()` would take the consult by themselves (section 4.3).
6. Consult, mine 20 turns, and repeat to five consults (80 turns).
7. Finish the day as usual (the halt in step 2 clears itself when it stops the run). Fights after the install lose their train income: 2 to 191 fights from 12-20 to 12-23, or up to 47,000 cash.

**Day B**

1. Start no `smmdaily` run, and keep scheduled runs disabled, until the train set is back. A run would fight first and then remove the cabinet unread.
2. If all five consults were taken on day A, the record was frozen, so the offer should be Breathitin again. If not, take whatever is best.
3. Install the train set and play the day as usual.

**Value of the test:** six Breathitins at 35,000 are 210,000, less 50,000 to 57,000 for step 3 and 0 to 47,000 of train income. That leaves **about 100,000 to 155,000** with the optional cold fight. If day B could mine 80 turns before its free fights, four more consults would add up to 140,000. That needs a change to the task order, so it is left out of the first test. **If a check fails, the test can lose up to about 70,000,** because step 3 is paid for before the first reading. It therefore needs a success chance of about 45% at worst (counting a TakerSpace visit it may displace); the turn counter of 12-20 makes that likely.

**Three checks, in order:** the offer after 11 underground fights; the timer on mining turns; the offer staying the same during mining. All are read on the cabinet's screen on day A. Take at least 20 more turns after the fifth consult, so that day B's consult does not depend on the wait clearing at rollover. That rule is checked on the first ordinary cabinet visit instead.

**Dates.** Start as early as possible and repeat a success on the next pair of days, noting that each pair adds six pills to the sale queue. After 2026-12-30 drop it, keeping the notes for the next event with long noncombat blocks. Running it needs Sacha's agreement, since this plan authorizes no account action.

## 6. Completionism and the Museum

### 6.1 Permanent progress

| Item | Route and cost |
|---|---|
| Train set, Asdon, cabinet, pizza cube | Nothing permanent found. No workshed in the slot is known to teach a permanent skill |
| **Pretentious Artist quest** (needed first for both outfit tattoos below) | KoLmafia records it as unstarted since the last ascension, and `smmIotmTattoos.ash` claims outfit tattoos only when it is finished. It takes a palette, a paintbrush and a pail of paint from three low-level zones, probably from noncombats: roughly 7 to 15 paid turns, or 32,000 to 69,000 Meat, perhaps more (estimate). Check the quest log, then talk to the Artist before spending a turn, and wear gear that lowers the combat rate. Finishing it also frees the Scorched Skeleton Suit tattoo, whose outfit is already owned |
| Golden pet rock familiar (TakerSpace) | Buy one hatchling when the price cap allows. Recent sales are at 30,650, but the average (19,400) is held down by a run of 100-Meat sales on 12-15, so the cap refuses it today. Wait for the cap, or Sacha approves one purchase. Set `smm.IR.keepItem.11703` to 1 now and clear it once one is hatched: otherwise the spending step may buy pet rocks at the cap and the route puts every one in the case. Do not craft it: its seven gold would make about 76,000 of anchor bombs. The 29 in the case stay there |
| Governor's Daughter's Fancy Finery tattoo (TakerSpace) | Needs the hairpin, petticoats and lace collar. The hairpin, one unopened luxury garment and a zap wand were held on 12-05, and the pieces zap into one another: about 12,500 for one more garment, or 44,000 without zapping. The unrestricted script otherwise takes the day's zap, worth up to 87,000, so zap for this only when that one is declined or worth under 12,500. Usually one or two such days, sometimes more. Claim the tattoo, then place the pieces. If the Artist quest is declined or not done by 2027-01-31, place the hairpin anyway |
| Cenobite Tattoo (Choir) | KoLmafia's Hellish Leathers outfit needs the mask, harness, chaps **and face-knife**, all tradeable: about 8,000 at the latest sales, 11,400 at the averages. Claim the tattoo, then place the four pieces. The scripts keep three of any equipment, so a set is not put in the case by itself |
| Seven Choir demons in the locket | See 6.3 |
| Black sunglasses (Choir) | A tradeable case at about 38.6 million; not worth buying now |
| Already done | Jolly roger tattoo and profane parrot familiar (TakerSpace) |

No script budget covers these, so follow-up 6 asks Sacha two separate questions:

- *The pet rock and the Cenobite set,* about 40,000. They do not wait for the quest. If Sacha agrees to the first wish in section 6.3, see first whether that demon drops the set. It is wanted for the case anyway, so if the quest is declined or not done by 2027-01-31, place it.
- *The Artist quest and one garment,* about 45,000 to 81,000. Buy the garment only with the quest.

Hatch the pet rock and open the garments as soon as they are bought, before the next `smmdaily` run, because the route may otherwise put them in the case.

### 6.2 Display Case

**The rule for any workshed product**

There are two milestones: a top-ten place, then sole #1. Take them in that order. Price the second as if the first were already filled.

1. *Cost of a milestone* = the copies still to buy, at the higher of the average and the current quote but never above the price ceiling, plus what the copies already held outside the case would bring: the sale price for what our 15% share of sales takes, and autosell beyond that.
2. *Under 700,000 Meat:* place the copies held, and let the rest be bought.
3. *Otherwise:* keep only the copies that hold a top-ten place, as `smmMuseumSaleQuantity` does, and sell the rest. Copies between two milestones earn nothing.
4. An item that has been started stays in until its cost is 20% over the line (840,000).
5. Autoselling cannot be undone. Before autoselling a stock that could reach a milestone, compare its cost with what the spending step recently paid for one, not only with the line.

The price ceiling is the goals' own: the recent average plus 10%. A gap whose quote is above it waits, unless Sacha approves the price. The line decides what happens to goods held and to purchases by hand. It does not bind the spending step, which has its own allowance.

*Why a fixed 700,000:* the scripts' own milestone value (the cost of the dearest whole gap bought that day) went from 2,050 on 12-14 to 1.79 million on 12-23, so it would change the answer daily. If Sacha ever sets `smm.IR.museumRankValue` (left unset on 12-24, [#169](https://github.com/sachamm/KoL/issues/169)), that replaces the line.

**Goods already held** (in Hagnk's or inventory on 2026-12-05; recheck stock, ranks and prices before acting)

| Verdict | Items |
|---|---|
| **Sell all** | 133 Breathitin: the case holds 182 against a leader's 171, so all are surplus, about 5.5 million over two to five weeks. 791 Polka Pop: about 1.26 million over two to three weeks; both milestones are over the line. 52 groggles and 23 tankards of spiced Goldschlepper (about 70,000) are also past the #1 target. 699 pink and 619 green candy hearts (about 670,000, at the 15% share), after the block. Last and after the block, if nothing uses them, the other train candies that fail both milestones ([list](workshed-council/display-case-snapshot.md#train-candies)): worth little, since few sell at the 100-Meat minimum |
| **Sell all but the top-ten count** | 48 Extrovermectin (390,000), 47 anti-pain creams (165,000 over about three months), 7 of 12 Medical-Grade Wines (33,000), 4 Homebodyl, 1 Fleshazole, 1 anti-burn cream |
| **Base booze** (once Sacha agrees that it is not kept for something else; order and timing below) | *70,248 rum:* keep 25,000 as Asdon fuel and autosell the rest (1.6 million), or keep it all. About 2,300 bottles listed at 100 Meat since November have not sold. First place is about 3.8 million bottles away, but the step may still buy bottles that it counts as on sale, so block it now. *Gin and boxed wine:* place 19,670 of 34,361 and 12,649 of 13,441. That reaches the top ten on the Museum pages of 12-24 and gives up 688,000 and 443,000 at autosell. Check the pages again first, and place at most 20,000 gin. *36,117 whiskey, 16,280 vodka, 15,570 tequila and the spare gin:* list all of it at the 100-Meat minimum. Vodka should sell steadily, the others only to a rare bulk buyer. After two weeks keep the vodka listed and autosell the tequila and gin that are left. Whiskey: if enough is left for the top ten (30,052 on 12-24, 1.05 million at autosell), place that number, because the step recently paid 1.28 to 1.79 million for single top-ten gaps, and autosell the rest |
| **Place now** | 4 star pops (#6), 942 vinyl ore (#10), 3 chili powder cutlasses, 59 tofu pops and 1 anti-creep cream (gaps that pass), the pizza cube (tie for #1), the stored copies of chrome, linoleum, asbestos, teflon and styrofoam ore, and six train candies ([numbers](workshed-council/display-case-snapshot.md#train-candies)) |
| **Place after the block** (see below) | 5 Medical-Grade Wines (#9), 2 anti-freeze creams (tie for #8, giving up 270,000), velcro and cardboard ore, and the other train candies whose top ten passes |

**What the slot makes from now on**

- *Placed:* anchor bombs (61 short, 725,000 at the quote, started), star pops, tofu pops, anti-creep and anti-goosebump creams, and train ores and candies up to the milestones that the snapshot passes (velcro and cardboard ore stop at the top ten).
- *Sold above the top-ten count:* Extrovermectin, Special Reserve Wine, prescription candy, and the anti-freeze, anti-burn, anti-odor and anti-pain creams. Polka Pop is all sold.

**Buying more copies is the spending step's work, not the slot's.** It already buys toward first place plus 11 for every item with a stored rank, at no more than the average price, and skips thinly sold items. The [Display Case snapshot](workshed-council/display-case-snapshot.md) applies the rule to every other workshed product, as input for follow-up 1. This plan adds only the limits that the slot's own goods need:

- *Block the step from buying goods that this plan sells, burns or stops at the top ten.* Otherwise it may buy back what is sold, or go on toward a first place that fails the rule: it has paid up to 4.88 million for one gap. The [snapshot](workshed-council/display-case-snapshot.md#do-not-buy-list) lists them. [#579](https://github.com/sachamm/KoL/issues/579) is adding a proper setting, `smm.IR.museumPause.<item id>` with the level `buy`, and [#590](https://github.com/sachamm/KoL/issues/590) adds its "stop at the top ten" level. Both must cover copies on sale too.
- *A block that needs no new code:* the step skips an item whose entry in `smm.spend.portfolioMiss` is recent, and an entry dated far ahead stays. With no run active, add entries of the form `<item id>:99999` and keep those already there. (An empty setting is fine. If an item already has an entry, replace it.) Begin with Polka Pop and the four listed items that already have a stored rank and can count as on sale today, rum, toast, Sheolive bread and Manhabbadon: `ash set_property("smm.spend.portfolioMiss", get_property("smm.spend.portfolioMiss")+",4342:99999,787:99999,641:99999,12399:99999,12402:99999")`.
  - *Test:* this comes from reading the code and is untested. After the next `smmdaily` run whose log has a line "Spending: portfolio selected", check that all five entries are still there. If so, sell the Polka Pop and add the rest of the list.
  - *If they are gone,* the rest waits for #579. To sell the Polka Pop sooner, set `smm.spend.rankPass` to `false` before the sale and leave it so until #579 blocks Polka Pop. It also pauses every other purchase of a whole gap, but turning it back on earlier could buy the sold stock back for up to about 1.94 million. That does not stop copies on sale (20% or more under the average): sell on any Polka Pop bought that way, and for the other four set `smm.spend.minDiscount` to 0.5 until the averages of rum and toast are under 125 and Sheolive bread and Manhabbadon sell at less than 20% under theirs. This misses other sales of 20% to 50% off meanwhile.
  - *Other machines:* these settings are not shared between computers. Set them on each one that runs `smmdaily`, or run it on this one only. Remove the entries when #579 works.
- *Before an item on the list is blocked,* do not place, sell or hide it. Copies hidden with `smm.IR.keepItem` no longer count as stock, so the step would see a larger gap. Leaving a rank unstored is not enough either, because the daily close, the route and `dc refresh` look ranks up by themselves. Never look up the boxed Choir through the scripts.
- *These need no block:* Breathitin, groggles and Goldschlepper, which are past the #1 target; the "Place now" row; and products with a stored rank that this plan only adds to or does not touch, such as the ranked ores and 18 of the train candies. Buying those stays the step's own decision. Whole gaps for the ores' first places cost over 5 million; a few cheap copies past the top ten are accepted.
- *Base booze:* for gin and boxed wine, read the Museum pages, place the exact numbers, and then set `keepItem` to 1,000,000, in one sitting with no `smmdaily` run in between. Block those two straight afterwards. Do all this only after the test above has passed, or once #579 works. Set the same `keepItem` for rum, whiskey, vodka and tequila once they are blocked. Leave it set for all six. The route leaves them alone today only because each pile is over 10,000 copies, and later it would put each day's train bottles in the case. The store restock also runs `dc top10` on rum, with no such limit, so set rum's `keepItem` as soon as its block has held, whatever is decided about selling.
- *One of each of the 16 Choir products* makes the top ten (Museum pages read on 12-24): about 116,000 at the latest sales or 170,000 at the averages. Wait to see what the wishes in section 6.3 drop, then buy the rest by hand. First places wait until the leaders' counts and the prices settle.
- *Purchases by hand:* the missing copies of the twelve blocked candies, velcro ore and cardboard ore cost about 2.7 million (3.6 million counting the copies held) for 14 top-ten places. Ask Sacha once for this sum. Buy the cheapest first, after the day's last `smmdaily` run and before rollover. That takes half the price off the next day's allowance (about 1.35 million for all of it), while a purchase before the step takes 1.5 times the price off the same day's (about 4 million).

**Script settings**

- *Placing:* the route holds back one or more copies of each item. Set `smm.IR.keepItem.<id>` to 0, or place by hand. By hand means the exact number, on the Display Case page or with `display put <number> <item>`. Do not use `dc top10` or `dc addall`, which place as many as they can.
- *Selling Breathitin:* leave `keepItem` unset. Pull it in batches of the size wanted on sale; the spending step then lists it by itself.
- *Selling anything short of #1:* the route puts it in the case once its rank is known, and the spending step never lists it. Set `keepItem` above the number held, before pulling it from Hagnk's, and list it by hand until follow-up 5 adds a lister. Do this only after the item is blocked. Goods left in Hagnk's are not touched, but the Polka Pop, the booze and most of the ores were in inventory. Do not autosell any ore or Polka Pop.

**Untradeable**

- *Finery pieces.* They come only from garments, and none is in the case. Claim the tattoo first, then place one of each, which ties for #8 to #10. Sole #1 costs about 550,000 to 650,000 a piece, so it only just passes the rule, and few garments sell. Buy them by hand over months, paying for each garment at most 700,000 divided by the copies missing (about 13,460 for the hairpin) and never more than the price ceiling (about 13,700). First check whether a garment lets you choose the piece. `smmTargets.ash` classes the pieces as bought with the package, which hides them, so `data/smm-target-sources.txt` needs a line for them.
- *Appliances.* Every holder of the cabinet, Asdon and TakerSpace on the Museum pages also has exactly one copy, so an idle one ties for #1. The scripts never take anything out of the case, so a cased appliance is not "prepared" in the goal's sense until Sacha takes it out by hand. Placing the cube, which has no use, is recorded here as an exception to that goal, which Sacha can refuse. The TakerSpace may follow if it loses the comparison in section 4.1. The cabinet may follow only if it loses *and* the Crimbo test failed or was given up for good. Each is the same kind of exception, so ask Sacha before placing it.

### 6.3 The Choir's demons without the box

All seven are missing from the locket, and each has a route:

- **Vibrating demon (cannot be wished for): by fax.** The OnlyFax bot lists it. `completion.fax` can already ask for it, with its usual clan-chat question, but it takes the lowest monster number first and about 117 come before this one. So ask in clan chat, fetch its photocopy by hand, and fight it at once by hand, wearing the locket. Do not leave it for `smmdaily`, which may skip it, and garbo then sends it back. It costs at most one turn and that day's garbo Witchess fax.
- **The other six: by wish,** about 50,000 each with the turn, and at most three wished fights a day. No faxbot lists them. Another player's photocopy or the Chest Mimic might be cheaper (both untested). The locket phase values a monster at 10,000 and adds at most two a day, so each step needs Sacha's yes:
  1. *The overdressed demon now,* on any day, with the locket on. It carries all ten equipment pieces, the Cenobite set included, worth about 38,000. Cast Feel Envy (Emotion Chip, three a day), which makes a monster drop all its ordinary items, then win normally. On a Spacegate day fight the demon first, because the scripts may use up all three there. If it is used up, a yellow ray does the same when Everything Looks Yellow is not running. This wish shows whether these demons can be wished for, and whether the equipment drops without the Choir (both untested). If the wish is refused, buy the Cenobite set, try a photocopy or the Chest Mimic for the six, and count their locket entries as a reason to open the box.
  2. *If it drops its pieces, the abdominous demon,* once the Choir products are blocked (section 6.2). It carries the three foods, last sold for about 47,000 together, at 30% each, which +234% item drop makes certain. KoLmafia marks them conditional, so they may need the Choir even if the equipment does not. *If the foods drop, the boozehound demon,* for the three drinks. The six copies are then the main repayment: 47,000 for the foods and 32,000 for the drinks at the latest sales, and falling. Reprice before each wish. If its three copies would cost under about 40,000 to buy, it is a locket purchase, so ask Sacha for it as one. The locket can also fight each of these demons again once a day, for up to about 40,000 a day at today's falling prices, less about 4,600 for each turn and the locket fights displaced. Keep one Feel Envy for each repeat of the overdressed demon. The foods and drinks are conditional drops, so rely on item drop for them.
  3. *The knife-faced, collector and attentive demons,* about 150,000, give a locket entry and nothing reliable besides. (Feel Envy gave none of the very rare drops in ten logged tries, so do not wish for the attentive demon in hope of its sunglasses.) They wait for the box decision, since opening it gives all seven. If the box stays shut on 2027-01-31, by choice or by default, Sacha is asked for them then. If step 1 drops nothing, step 2 waits as well.

### 6.4 The Choir box (Sacha's decision)

One boxed Hell's Bell Choir was in inventory on 12-05. Boxes sell for about 58.4 million.

**What opening gives:** a prepared Choir, as the completionism goal words it; seven free fights a day while it is installed; and all seven demons for the locket from one block of fights, with the locket worn and the bells changed between fights. Nobody displays an opened Choir, so instead of being kept ready it could hold #1 in the Museum. (The box itself would rank only about #53.) Demons replace only monsters met naturally, one kind per zone.

**What it earns**

- *Foods and drinks:* three of each a day, 78,000–80,000 at the latest sales, and falling. That is an upper limit: at a 15% share of sales it is about 18,000. They need the Choir in during two to five fights a day, so a visit must begin before the day's last fights and give up their train income. At 160,000 a visit with prices halving every three weeks, all future visits come to at most 2.5 million.
- *Equipment:* the overdressed demon's ten pieces are worth about 45,000 a day at a 15% share of sales, or 22,000 if each demon costs a paid turn (estimate). That adds at most 1.4 million over all future visits. Foods, drinks and equipment together reach at most 125,000 a day, still below the train set. If the locket can repeat these demons (section 6.3), part of this income does not need the box.
- *Black sunglasses case:* drop rate unknown ("very rarely"), and sales from 14 to 85 million in two weeks, 38.6 million on average. It is the only thing that could make the box pay. The table counts it alone, with 66 demons a day:

  | Case price | To match the train set as keeper | To repay the box in a year as well |
  |---|---|---|
  | 38.6 million | 1 in 14,600 fights | 1 in 7,600 |
  | 38.6 million, each demon also costing a paid turn | 1 in 5,300 | 1 in 4,000 |
  | 15 million | 1 in 5,700 | 1 in 3,000 |
  | 15 million, with paid turns | 1 in 2,100 | 1 in 1,550 |

  Look up a measured rate before deciding, and use the last column.

**What it costs:** the 58.4 million Meat that selling the box would bring. That would buy about 32 #1 finishes at the 12-23 milestone value of 1.79 million, or more of the cheaper ones. The box is unlikely to become cheap: it tracks a Mr. Accessory, and older workshed boxes sell for 80 to 192 million.

**Precedent:** Sacha opened three boxed IoTMs on 2026-11-28 for the completionism goal.

**Options:** (a) open it now; (b) keep it boxed as a recorded exception to the goal; (c) keep it boxed and decide on 2027-01-31, with or without a measured sunglasses rate; (d) sell it for the Museum, not before that date, because boxes of this month's item are probably at their cheapest now. **Recommendation: (c).** Meanwhile only the fax and the wishes that section 6.3 allows go ahead. The tattoo can be had without it, and so can all seven demons if the wishes and the fax work. Then only a prepared Choir needs the box. If no rate is known by that date, the default is (b) until one is published.

## 7. Interaction with other slots and selectors

| Part | Interaction |
|---|---|
| Garden and correspondence slots (#549, #550) | Separate slots. Turns are the only shared resource, and ordinary visits spend none |
| garbo | Rotates the train layout. Visits happen outside its run (see 4.3) |
| `diet.ash` | The cube would take 3 fullness from it. Cabinet pills are sold, not chewed |
| `crimbo.labyrinth` | Section 5 runs beside it, not through it |
| FantasyRealm, PirateRealm, `garbo.final` | Their paid fights change the pill's record, unless five consults were taken first |
| Forced noncombats | None: they do not move the train |
| `smm.workshed.target` | Stays `model train set`, meaning the keeper. Visits get their own setting |
| `smm.workshed.valuesFile` | Not used: it compares one-off installs in an exact context, not two-day visits |
| Spending cap | A load from stock spends no Meat. With bought fuel, 3,000 turns cost 74,000–147,000 and count against the day's half-of-net allowance |

## 8. Risks

| Risk | Effect | Control |
|---|---|---|
| The return is missed, or garbo is started by hand | Up to a day's train income | Run-start hook, stage 3 backstop, warning before garbo, stop rule |
| The evening install lands after rollover | Day B's change is gone and the visitor stays all day | 15-minute margin and game-day check |
| A step is refused after the nightcap | No evening visits as designed, and the +55,000 a day waits | First visit checks each step; the fallback is an install just before the nightcap drink |
| Supplies do not survive removal | Leftovers are lost | Craft in both halves of the visit; compare supplies next time |
| No delivery on a late install, or the consult wait is not cleared overnight | That visit is worth half | Read both on the first visit, then revalue it |
| Many mining or realm days follow a load | Prepaid turns burn at a loss | Load only for expected Barf days |
| The booze is gone, kept for something else, or gives less than 3 fuel | Fuel must be bought, at 25–49 Meat a turn, and 600 soda breads may move the price | Check stock and the first gauge reading; quote fuel before choosing the Asdon; cap its price; accept a partial load |
| Prices of Breathitin, wine or Choir goods fall | Lower return | Reprice at each decision; sell no faster than the 15% share |
| Holdings changed since 12-05 | A step finds nothing | Recheck stock before each first action |

## 9. Measuring the outcome

Keep a separate visit ledger. The daily metrics file accepts exactly its present columns, so adding to it needs a migration. Record: workshed at garbo's start, train steps, train Meat (from the session log), visitor, products and their value, cost, and Observantly turns left.

| Question | Measure | Decision |
|---|---|---|
| Is the train set earning as expected? | Train Meat per fight over five ordinary days | Under 200: check the layout and the log before anything else |
| Is Observantly active? | `meat_drop_modifier()` rises by 50 points. This shows presence only, since it reads KoLmafia's own data | If not, stop loading |
| Does the game pay it? | The tourists' own Meat-drop line divided by (1 + Meat bonus), with and without the effect: both should be near 250. Leave out fights that pay exactly 1,000, the limit after a free kill. Whole-fight Meat is too noisy, with a daily spread of about 440 | About 2,000 tourist fights each way, with the Meat bonus logged when it changes. Logging starts on the first ordinary day, while the scheduler is still being built, and no load waits for it. The bonus is about 1,700% already, so an unpaid effect shows as a gap of only 2.8%. A gap over 1.4%: revalue section 3.1 |
| Did the load pay? | 125 Meat × tourist fights covered, plus items, less fuel | Load again if the net is above 10,000 (section 4.1) and at least 20% of the turns were tourist fights (40% with bought fuel) |
| Does a visit cost train fights? | Fights from the install to the return | More than 5: find out why |
| Cabinet or TakerSpace? | Products at recent completed market sales, kept copies included, less costs such as buffs and missed train fights: one visit each, then the better one twice more | The better one becomes the default |
| Does the mining-day cabinet work? | Section 5's three checks | Any failure ends it |

No ordinary day has been logged with the train set in, because the labyrinth began the same week. Until it closes, 174,000 is an estimate from fight counts.

## 10. Follow-up issues

Filed on 2026-12-24:

1. ([#609](https://github.com/sachamm/KoL/issues/609)) **Workshed goods already held:** first block the items that the snapshot lists, as in 6.2, and add them to #579, which so far names only the Apron meal kits. Then recheck stock and ranks, run the rule in 6.2 again, then place and sell as it says. Section 6.2 says what waits for the block and what does not. Buy the single Choir copies that the wishes of follow-up 6 did not supply, except the Cenobite set, which that follow-up buys. The [snapshot](workshed-council/display-case-snapshot.md) lists the purchases that pass, for the spending step or by hand.
2. ([#610](https://github.com/sachamm/KoL/issues/610)) **Crimbo mining-day cabinet test:** one-off script or keyboard session, by 2026-12-30, with Sacha's agreement.
3. ([#611](https://github.com/sachamm/KoL/issues/611)) **Visit scheduler:** one safe return for all callers, evening install, walk-away choices, finishing interrupted visits, failure reporting, visit setting, stop rule and visit ledger. It includes a KoLUtils change that keeps every automatic refuel, drive and consult off a scheduled visitor, with one guard in the shared fuel function and one in the consult function. The visits by hand in section 1 come first and settle its untested rules.
4. ([#612](https://github.com/sachamm/KoL/issues/612)) **Asdon load:** size, Barf-day forecast, base booze as fuel, the train's bottles first (not vodka, which sells) and then the rum, with `smm.IR.museumSpend.<id>` set to `true` for each kind burned (the present fuel helper considers only craftable items, and the Museum guard reserves every bottle), and with the `keepItem` settings of 6.2. Only if fuel must be bought: a price cap, an allowance check, and its cost quoted before `goodnight` and held back from `smmSpendBudget()` until the load has run or is ruled out (`goodnight` already does the day's buying). Also a small first load to prove the steps, a loader that stops softly instead of aborting, fuel and drive in batches with the gauge read between them (no tank limit is documented), payment check.
5. ([#613](https://github.com/sachamm/KoL/issues/613)) **Cabinet and TakerSpace visits:** read and record all five offers, then try cold damage for the anti-freeze cream (at most one paid fight, as the day's last fight, after those of `goodnight`: keep one adventure and wear Drunkula's wineglass, check the fight text for cold damage, then dress for rollover again; ignore the reading if a later fight does damage), the wine tie and last the staged Breathitin; craft in both halves; apply the 700,000 rule, protect goods for sale from the route's deposits, and list surplus that is short of #1 while keeping the top-ten count; settle the untested rules, including the overnight wait. If the wine or a cream works, try installing 20 turns earlier for one more consult (about 26 train fights).
6. ([#614](https://github.com/sachamm/KoL/issues/614)) **Workshed completion steps that need no box:** first what does not wait for the quest: `smm.IR.keepItem.11703`, the pet rock, the vibrating demon by fax (then an ordering change so that monsters that cannot be wished for come first), the wishes as 6.3 orders them, with daily repeat fights from the locket if the demons drop their goods, and then the Cenobite set if the first wish did not supply it. An abdominous demon fought just before the train's diner stop may give a second food. Then the Pretentious Artist quest, both tattoos, the garment, the Finery pieces and their register line. Section 6.1 gives the two questions for Sacha. Last, correct [iotm-completion-audit.md](../iotm-completion-audit.md): it still says that the TakerSpace is installed and the train set idle, and it lacks the pet rock, both tattoos and the boxed Choir.
7. ([#615](https://github.com/sachamm/KoL/issues/615)) **Choir decision:** the four options in 6.4, for Sacha, after looking up the sunglasses rate. If the answer is (a): install the Choir before the last 30 to 35 Barf fights of one day and wear the locket. Set the left four bells to that day's most common tourist (0010 angry, 0001 garbage; check the first replacement), change the right three after each new demon, and stop when all seven are in. Leave choice 1643 before the next run, and cancel the wishes and the fax still open.
