# Workshed usage plan

**Status:** in council review (2026-12-24). Round 1: mean 7.5. Scores, findings and what was done: [dispositions](workshed-council/dispositions.md).
**Tracking issue:** [#548](https://github.com/sachamm/KoL/issues/548)
**Serves:** [aftercore goals](../aftercore-goals.md).
**Evidence:** the [source paper](workshed-council/sources.md) cites every mechanic, price and measurement used here. Labels: **measured** (Tquilla's own logs), **documented** (wiki, KoLmafia or library code), **estimate** (arithmetic on those), **untested** (needs a live check before anything relies on it).

## 1. The plan in brief

1. **On an ordinary Barf day, keep the model train set installed for every fight.** It pays about 174,000 Meat in cash a day, and no other owned workshed comes close.
2. **Use the daily change for visits.** The rule is one change a game day, so install a visitor at the end of day A and put the train set back before the first fight of day B. The visitor can be harvested on both days and the train set misses almost no fights. One visit uses two days' changes.
3. **First visitor: the Asdon Martin**, to load several days of Driving Observantly. The effect outlasts the swap, so one visit pays on every following Barf turn.
4. **Other visits:** try the cold medicine cabinet, then the TakerSpace, and keep whichever measures better.
5. **Crimbo exception, only until the labyrinth closes (about January 2):** labyrinth mining turns are not fights, so the train set earns nothing on them, but they should count toward the cabinet's timer. One two-day test decides whether to go on.
6. **Before any of that, sell what is already there:** 133 surplus Breathitin sat in Hagnk's storage on 2026-12-05, worth about 5.5 million Meat. This needs no workshed change.
7. **The boxed Hell's Bell Choir is Sacha's decision** (section 6.2). It stays boxed until answered, and nothing else waits for it.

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
| The cabinet gives 5 items a day, 20 adventures apart | documented | |
| That wait is cleared at rollover | untested (KoLmafia keeps it as a daily value) | If not, the morning consult is lost |
| The cabinet's pill follows the last 20 paid zone fights, even those fought while it was out. The record stops at the day's fifth consult | documented | The offer can be set up in advance |
| KoLmafia records those fights only while the cabinet is installed | documented | Its own prediction is wrong after an install. Read the live offer |
| Ascension ejects the workshed and clears fuel, effects, supplies and layout | documented | No large prepaid load before an ascension |

## 3. What each option is worth

An ordinary Barf day has about 710 fights and 544 turns, 450 of them fights with Barf tourists (measured, 2026-12-03 to 12-15). Prices are 2026-12-24 averages.

| Option | As the daily keeper | As a two-day visit | Basis |
|---|---|---|---|
| **Model train set** | **about 174,000 cash**, plus 14,000 (autosell) to 72,000 (listed) in items | n/a | measured 245 Meat and 20–101 of items per fight |
| **Asdon Martin** | 35,000–60,000 | **35,000–60,000 for each Barf day loaded** | section 3.1 |
| **TakerSpace** | 11,000–12,000 | 22,000–24,000 | one anchor bomb (10,800) a delivery; gold is the limit |
| **Cabinet: Extrovermectin** | 24,000–45,000 | about 18,000 | replay of logged fights |
| **Cabinet: Special Reserve Wine** | not estimated | 27,000–42,000, **untested** | offered when the two highest stat buffs tie at 6 or more; thin market |
| **Cabinet: Breathitin after 11 paid underground fights** | not estimated | 20,000 or more, **untested** | two at 35,000, less at most 50,000 for the 11 turns |
| **Hell's Bell Choir** (unopened) | below the train set | section 6.2 | |
| **Diabolic pizza cube** | about zero | about zero | 3 fullness and a priced ingredient set for an item that expires at rollover |

These are alternatives for one slot. A keeper's value and a visit's value can be added; two keepers' values cannot.

**Cash and avoided cost.** Until the case holds 112 anchor bombs (51 on 12-23), a TakerSpace visit fills a gap the Museum goal would otherwise pay for. That is worth the same to the goal but adds no cash.

**Check on the last change.** Until 12-17 the TakerSpace was the keeper, at about 11,500 a day. Replacing it (#337) was right by more than ten to one on ordinary days.

### 3.1 Asdon Martin

- **Gain:** Driving Observantly gives +50% Meat and +50% item drop. A Barf tourist has 250 base Meat, so +125 a fight, plus 13–39 of listed items.
- **Share:** 450 tourist fights in 544 turns, and the effect burns on every turn: 103 cash and 11–32 of items per effect turn.
- **Cost:** 37 fuel for 30 turns. Soda bread gives about 6 fuel and costs 240 Meat in the mall or about 120 made from NPC ingredients: 25–49 Meat a turn.
- **Net:** 65–110 a turn, or **35,000–60,000 per ordinary day** (45,000 used below).
- **It loses money** when Barf fights are under roughly 20% to 40% of the turns, so it is not loaded for mining days.

### 3.2 Horizon

| Horizon | Train set alone | With this plan | Difference |
|---|---|---|---|
| Ordinary day | 174,000 | about 226,000 | +52,000: Asdon 45,000, other visits 7,000 |
| 30 ordinary days | 5.2M | 6.8M | +1.6M |
| Crimbo, per two-day test pair | train income kept, less about 90 fights | | +100,000 to +300,000 if section 5 holds |

Train figures are cash only. Ten days hold five visits: two Asdon loads and three others at about 22,000.

## 4. Default schedule and triggers

### 4.1 Ordinary days (from the end of the labyrinth)

**Morning return.** At the start of any `smmdaily` run, before the first task, look at what is installed. If it is a visitor:

1. Harvest it, if that takes no turn: craft, consult or deliver.
2. Install the train set whether or not the harvest worked.

The return never buys fuel, never drives and never aborts the run. The current `smmWorkshedSwitch` does all three when it leaves the Asdon, so the return needs its own path. It belongs in the run-start hook (`smmDTRunStart`), not in a task, so `smmdaily run garbo` also triggers it. The stage 3 `workshed` task stays as the backstop, but 40 to 106 fights come before it.

**All day.** The train set stays in. garbo manages its layout.

**Evening install.** After `goodnight` has finished, because it still fights after dressing for rollover. All of these must hold:

- today's change is unused and the train set is installed;
- the game day is still the one the run began on, with at least 15 minutes to rollover;
- no fight or choice is open.

A day that ends without `goodnight` (5 of 23 in December) gets no visit.

**Which visitor:**

1. **Asdon**, when fewer than 1,200 turns of Driving Observantly remain (two days, because the next chance is two evenings away) and the days the load covers are expected to be Barf days. Load up to 3,000 turns. Go to 6,000 if the first load runs as expected.
2. **The other visitor with the best measured net.** Until both are measured: a cabinet visit first, to read all five offers, then a TakerSpace visit.
3. **None**, when nothing is expected to clear 10,000 Meat.

The 10,000 floor is a risk charge: a lost train day costs 190,000 to 250,000 with items, so the floor covers one failure in about 20 visits.

### 4.2 Triggers that change the default

| Trigger | Action |
|---|---|
| Labyrinth mining is planned | Section 5 |
| Barf fights are expected to be under 40% of turns | No Asdon load |
| One day in 14 is lost to a missed return | Stop visits other than the Asdon until the cause is fixed |
| Two days in 14 are lost | Stop all visits |
| Another option is *forecast* above the train set from measured parts | Try it as keeper for one day, then decide |
| Ascension is planned within the loaded days | Stop loading; let the effect run out |
| An untradeable Display Case target can be made by a visit | Value the visit at the Museum place price |
| A new workshed item, or a rule change to one of these | Redo section 3 for that option |

A return caught by the stage 3 backstop is logged but is not a lost day.

### 4.3 Who owns the slot

One module, `scripts/smmWorksheds.ash`, decides every change. The `workshed` task, the unrestricted script and the TakerSpace worker ask it. `workshed=` in `smm.daily.garboArgs` stays refused, because garbo would spend the change in the middle of the day.

If a visitor is left in, garbo fuels and drives the Asdon or takes cabinet consults by itself. That wastes little, but it hides a missed return, so the run warns before garbo when the train set is not installed.

## 5. Crimbo mining days: one test, then decide

**Why it could work.** From 2026-12-18 to 12-23 the labyrinth took 348 to 623 turns a day (veins and gem piles). On 12-20 the turn counter rose by one for each of them. So they should advance the cabinet's timer, while being no fight for either the train or the pill's record. If 11 of the last 20 paid zone fights were underground, every consult during the mining should offer Breathitin.

**Why the gain is discounted.** The 133 stored Breathitin come first in any sale queue. The market takes 24 to 60 on a usual day. Selling ten a day clears the stock around January 8 and the test's pills after that, so they are counted at 35,000 instead of 45,800.

**What stands in the way.** `crimbo.labyrinth` waits for garbo, takes veins before rooms, and does not pause for a consult. The test therefore needs a small one-off script or a session at the keyboard. It must not be run by changing the daily task.

**Day A**

1. Pull the cabinet from Hagnk's (it was there on 12-05).
2. Let garbo spend its free fights with the train set in.
3. Take 11 paid labyrinth room fights in a row. Rooms worth `smm.daily.crimboStopValue` (5,175) or more cost nothing extra; at worst this costs 50,000.
4. Install the cabinet and read the offers. If Breathitin is not there, take the best offer now and every 20 turns, and end the test after today.
5. Consult, mine 20 turns, and repeat to five consults (80 turns).
6. Finish the day as usual. Fights after the install lose their train income: about 90 on 12-23, or 22,000 cash.

**Day B**

1. If all five consults were taken on day A, the record was frozen, so consult before any fight: it should be Breathitin again. If not, take whatever is best.
2. Install the train set and play the day as usual.

**Value of a pair:** up to six Breathitins at 35,000 is 210,000, less 22,000 of train income and 0 to 50,000 for step 3. That leaves **about 140,000 to 190,000**. If day B could mine 80 turns before its free fights, four more consults would add up to 140,000. That needs a change to the task order, so it is left out of the first test.

**Four checks, in order:** the offer after 11 underground fights; the timer on mining turns; the offer staying the same during mining; the wait clearing overnight. The first three are read on the cabinet's screen on day A, and the last on the morning of day B.

**Stop date.** Start by 2026-12-30 or drop it, keeping the notes for the next event with long noncombat blocks. Running it needs Sacha's agreement, since this plan authorizes no account action.

## 6. Completionism and the Museum

### 6.1 Permanent progress and collection gaps

| Item | Missing | Route and cost |
|---|---|---|
| Train set, Asdon, cabinet, pizza cube | Nothing permanent found | n/a |
| TakerSpace: golden pet rock familiar | Yes | Buy one hatchling (19,400) and use it. Leave the 29 in the case |
| TakerSpace: Governor's Daughter's Fancy Finery tattoo | Yes | Needs the hairpin, petticoats and lace collar. The hairpin and one unopened luxury garment were held on 12-05; pieces can be zapped into one another. At least one more garment (12,500), or about 56,000 in all if pieces are random |
| The same three pieces as Display Case items | None in the case; untradeable; no rank on file | Look up the ranks, claim the tattoo first, then place them. More copies come from garments |
| Hellish Leathers: Cenobite Tattoo | Yes | KoLmafia's outfit needs the mask, harness, chaps **and face-knife**, all tradeable: about 11,400 |
| Seven Choir demons in the combat lover's locket | Yes | A photocopy first (a turn each), then the Chest Mimic if it can hold them, then wishes for all but the vibrating demon: about 300,000 for six with their turns |
| Black sunglasses | Yes | A tradeable case at 38.6 million; not worth buying now |

- `completion.fax` asks only for monsters a faxbot lists, and none lists these. A photocopy would come from a player who has fought one, with Sacha arranging it by hand. Whether the demons can be photocopied is untested.
- The locket phase values a monster at 10,000 and adds at most two a day, so the wishes need a separate yes from Sacha.

**Rules for products**

- `smmMuseumSaleQuantity` protects only the top-ten count. A visit's worker must first place or hold copies up to the #1 target, and list only what is beyond it.
- Breathitin is at 182 in the case, past the stored leader's 171, so all further copies are for sale once the rank is confirmed.
- Cheap gaps in workshed products go to the spending portfolio, not to visits: star pop, cutlass, tamale, Medical-Grade Wine, bone broth and spiced rum.
- The train set's ores and candies are checked against the case before they are autosold.
- The 16 tradeable Choir products need rank lookups before anyone sets a target. The two looked up have leaders with 1 and 4 copies, and prices are falling, so waiting costs little.

**Optional during an Asdon visit:** the Missile Launcher is one free kill a day that takes every item the monster carries (100 fuel, about 2,000–4,000 Meat). Use it when an untradeable [register target](../target-register.md) is in reach that evening.

### 6.2 The Choir decision (Sacha)

One boxed Hell's Bell Choir was in inventory on 12-05. Boxes sell for about 58.4 million.

**What opening gives:** a prepared Choir as the completionism goal words it, demons met in natural fights, seven free fights a day while it is installed, and three foods and three drinks a day.

**What it earns.** The six consumables come to about 126,000 at average prices and 73,000 at the latest sales, before about two to five fights a day to get them. Say 100,000 a visit at first. If prices halve every three weeks, all future visits together come to about 1.6 million. That does not approach the price of the box.

**What it costs:** 58.4 million Meat of buying power for the Museum, for good. The box is not likely to become cheap: it tracks a Mr. Accessory, and older workshed boxes sell for 80 to 192 million.

**Precedent:** Sacha opened three boxed IoTMs on 2026-11-28 for the completionism goal.

**Options:** (a) open it now; (b) keep it boxed as a recorded exception to the goal; (c) decide when it leaves the store, once prices have settled. **Recommendation: (c)**, since the box should hold its value, and section 6.1 gets the locket monsters and the tattoo without it.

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
| Spending cap | A 3,000-turn load costs 74,000–147,000 and counts against the day's half-of-net allowance |

## 8. Risks

| Risk | Effect | Control |
|---|---|---|
| The return is missed, or garbo is started by hand | Up to a day's train income | Run-start hook, stage 3 backstop, warning before garbo, stop rule |
| The evening install lands after rollover | Day B's change is gone and the visitor stays all day | 15-minute margin and game-day check |
| Supplies do not survive removal | Leftovers are lost | Craft in both halves of the visit; compare supplies next time |
| No delivery on a late install, or the consult wait is not cleared overnight | That visit is worth half | Read both on the first visit, then revalue it |
| Many mining or realm days follow a load | Prepaid turns burn at a loss | Load only for expected Barf days |
| 600 soda breads move the price | Dearer fuel | Name the fuel, cap its price, accept a partial load |
| Prices of Breathitin, wine or Choir goods fall | Lower return | Reprice at each decision; at most ten Breathitin and two wines a day |
| Holdings changed since 12-05 | A step finds nothing | Recheck stock before each first action |

## 9. Measuring the outcome

Keep a separate visit ledger. The daily metrics file accepts exactly its present columns, so adding to it needs a migration. Record: workshed at garbo's start, train steps, train Meat (from the session log), visitor, products and their value, cost, and Observantly turns left.

| Question | Measure | Decision |
|---|---|---|
| Is the train set earning as expected? | Train Meat per fight over five ordinary days | Under 200: check the layout and the log before anything else |
| Does Observantly work as assumed? | `meat_drop_modifier()` with and without the effect: a rise of 50 points | If not, stop loading |
| Did the load pay? | 2.5 Meat (1% of the 250 base) × the point rise × tourist fights covered, plus items, less fuel, over the load's turns. Barf Meat per fight is too noisy to show it: its daily spread is about 440 | Load again if the net is above zero and at least 40% of the turns were tourist fights |
| Does a visit cost train fights? | Fights before the return | More than 5: fix the hook |
| Cabinet or TakerSpace? | Net of one visit each, then the better one twice more | The better one becomes the default |
| Does the mining-day cabinet work? | Section 5's four checks | Any failure ends it |

No ordinary day has been logged with the train set in, because the labyrinth began the same week. Until it closes, 174,000 is an estimate from fight counts.

## 10. Follow-up issues

To be filed when the council approves:

1. **Sell surplus Breathitin from Hagnk's:** recheck the stock and rank, keep the #1 count, list at most ten a day.
2. **Crimbo mining-day cabinet test:** one-off script or keyboard session, by 2026-12-30, with Sacha's agreement.
3. **Visit scheduler:** run-start return, evening install, visit setting, stop rule and visit ledger.
4. **Asdon load:** size, Barf-day forecast, named fuel with a price cap, partial loads, modifier check.
5. **Cabinet and TakerSpace visits:** read all five offers, tie the stat buffs for the wine, craft in both halves, hold to the #1 count, record the untested rules.
6. **Workshed completion steps that need no box:** pet rock, Finery pieces and tattoo, Cenobite outfit, demon photocopies, ranks of the Choir products, audit corrections.
7. **Choir decision:** the three options in 6.2, for Sacha.
