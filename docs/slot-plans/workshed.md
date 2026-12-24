# Workshed usage plan

**Status:** in council review (2026-12-24). Round 1: mean 7.50. Round 2: mean 8.70. Scores, findings and what was done: [dispositions](workshed-council/dispositions.md).
**Tracking issue:** [#548](https://github.com/sachamm/KoL/issues/548)
**Serves:** [aftercore goals](../aftercore-goals.md).
**Evidence:** the [source paper](workshed-council/sources.md) cites every mechanic, price and measurement used here. Labels: **measured** (Tquilla's own logs), **documented** (wiki, KoLmafia or library code), **estimate** (arithmetic on those), **untested** (needs a live check before anything relies on it).

## 1. The plan in brief

1. **On an ordinary Barf day, keep the model train set installed for every fight.** It pays about 174,000 Meat in cash a day, and no other owned workshed comes close.
2. **Use the daily change for visits.** The rule is one change a game day, so install a visitor at the end of day A and put the train set back before the first fight of day B. The visitor can be harvested on both days and the train set misses almost no fights. One visit uses two days' changes.
3. **First visitor: the Asdon Martin**, to load several days of Driving Observantly. The effect outlasts the swap, so one visit pays on every following Barf turn.
4. **Other visits:** try the cold medicine cabinet, then the TakerSpace, and keep whichever measures better.
5. **Crimbo exception, only until the labyrinth closes (about January 2):** labyrinth mining turns are not fights, so the train set earns nothing on them, but they should count toward the cabinet's timer. One two-day test decides whether to go on.
6. **Before any of that, use the workshed goods already in Hagnk's storage** (section 6.2): 133 surplus Breathitin worth about 5.5 million Meat, and copies that would fill Display Case gaps for nothing. This needs no workshed change.
7. **The boxed Hell's Bell Choir is Sacha's decision** (section 6.4). It stays boxed until answered, and nothing else waits for it.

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
| Labyrinth room fights count as underground zone fights for the pill | untested (`crimbo26.php`, not an ordinary zone) | Set the record in an ordinary underground zone instead |
| KoLmafia records those fights only while the cabinet is installed | documented | Its own prediction is wrong after an install. Read the live offer |
| Ascension ejects the workshed and clears fuel, effects, supplies and layout | documented | No large prepaid load before an ascension |

## 3. What each option is worth

An ordinary Barf day has about 710 fights and 544 turns, 450 of them fights with Barf tourists (measured, 2026-12-03 to 12-15). Prices are 2026-12-24 averages.

| Option | As the daily keeper | As a two-day visit | Basis |
|---|---|---|---|
| **Model train set** | **about 174,000 cash**, plus 14,000 (autosell) to 72,000 (listed) in items | n/a | measured 245 Meat and 20–101 of items per fight |
| **Asdon Martin** | 35,000–60,000 | **35,000–60,000 for each Barf day loaded** | section 3.1 |
| **TakerSpace** | 11,000–12,000 | 22,000–24,000 | one anchor bomb (10,800) a delivery; gold is the limit |
| **Cold medicine cabinet** | 24,000–45,000 | **about 18,000** from pills; perhaps more, section 3.2 | replay of logged fights |
| **Hell's Bell Choir** (unopened) | unknown: depends on one drop rate | needs a block of fights, section 6.4 | |
| **Diabolic pizza cube** | about zero | about zero | section 3.3 |

These are alternatives for one slot. A keeper's value and a visit's value can be added; two keepers' values cannot.

**Cash and avoided cost.** Until the case holds 112 anchor bombs (51 on 12-23), a TakerSpace visit fills a gap the Museum goal would otherwise pay for. That is worth the same to the goal but adds no cash.

**Check on the last change.** Until 12-17 the TakerSpace was the keeper, at about 11,500 a day. Replacing it (#337) was right by more than ten to one on ordinary days.

### 3.1 Asdon Martin

- **Gain:** Driving Observantly gives +50% Meat and +50% item drop. A Barf tourist has 250 base Meat, so +125 a fight, plus 13–39 of listed items.
- **Share:** 450 tourist fights in 544 turns, and the effect burns on every turn: 103 cash and 11–32 of items per effect turn.
- **Cost:** 37 fuel for 30 turns. Soda bread gives about 6 fuel and costs 240 Meat in the mall or about 120 made from NPC ingredients: 25–49 Meat a turn. The train set's own base booze is cheaper, at about 12 Meat of autosell a fuel (15 a turn). A day's drops cover about 320 turns, so burn those first. They are then not counted as train items.
- **Net:** 65–110 a turn, or **35,000–60,000 per ordinary day** (45,000 used below).
- **It loses money** when Barf fights are under roughly 20% to 40% of the turns, so it is not loaded for mining days.

### 3.2 What the cabinet might add

Two consults of the same kind make a visit. All four rows after the first are **untested**, and none is counted in the horizon below.

| Offer | Two copies, at recent sales less 10% | What decides it |
|---|---|---|
| Extrovermectin | about 18,000 | the default after a Barf day |
| Special Reserve Wine | 27,000–48,000, less the cost of the buffs | the two highest stat buffs equal, at 6 or more. Thin market: one sale at 15,000 on 12-23 |
| Anti-freeze cream | up to 270,000, but only one or two sell a week | the damage taken; how is not known |
| Anti-burn cream | about 50,000, also thin | the same |
| Breathitin | 70,000, less about 28,000 for six more underground turns, or 50,000 for eleven | 11 of the last 20 paid fights underground. Five Old Rubee Mine fights already happen on most days, if they can go last |

The first cabinet visit therefore records all five offers, the stat buffs and the last damage taken, before any of this is pursued.

### 3.3 The pizza cube

A pizza could give at best 100 turns of a +200% Meat effect, about 41,000 at Barf. That needs ingredients with about 9,900 Meat of autosell, which cost about twice that or more, and 3 fullness that the diet already uses well. The rest of its products expire at rollover. It is not scheduled.

### 3.4 Horizon

| Horizon | Train set alone | With this plan | Difference |
|---|---|---|---|
| Ordinary day | 174,000 | about 219,000 | +45,000: Asdon 45,000, other visits 4,000, less 4,000 for risk |
| 30 ordinary days | 5.2M | 6.6M | +1.4M |
| Crimbo, one two-day test | | | +110,000 to +160,000 if section 5 holds |

- Train figures are cash only. The Asdon figure is about 85% cash and 15% listed items.
- In December the evening conditions of section 4.1 held on 12 of 23 days, which allows about four visits in ten days: two Asdon loads and two others at about 22,000.
- The risk charge is 10,000 a visit (section 4.1).

## 4. Default schedule and triggers

### 4.1 Ordinary days (from the end of the labyrinth)

**Morning return.** At the start of any `smmdaily` run, before the first task: if a visitor is installed and today's change is unused,

1. harvest it, if that takes no turn: craft, consult or deliver;
2. leave any open workshed choice;
3. install the train set, whether or not the harvest worked.

If today's change is already used, do nothing: the visitor is tonight's, not a missed return.

The return never buys fuel, never drives and never aborts the run. The current `smmWorkshedSwitch` does all three when it leaves the Asdon, so the return needs its own path, and the stage 3 `workshed` task and `smmUnrestricted.ash` must use that path too. It belongs in the run-start hook (`smmDTRunStart`), so `smmdaily run garbo` also triggers it. Stage 3 stays as the backstop, but 40 to 106 fights come before it.

**All day.** The train set stays in. garbo manages its layout.

**Evening install.** From the closing phase, once the nightcap is in and `goodnight` has finished or failed for the day, because it still fights after dressing for rollover. All of these must hold:

- today's change is unused and the train set is installed;
- the game day is still the one the run began on, with at least 15 minutes to rollover;
- no fight or choice is open.

Otherwise there is no visit that day.

**Which visitor:**

1. **Asdon**, when all of these hold: fewer than 1,200 turns of Driving Observantly remain (two days, because the next chance is two evenings away); the days covered are expected to be Barf days; and the day's remaining allowance covers at least 1,200 turns of fuel at the quoted price. Add 3,000 turns, or what the allowance covers. Go to 6,000 if the first load runs as expected.
2. **The other visitor with the best measured net.** Until both are measured: a cabinet visit first, to read all five offers, then a TakerSpace visit. Value them by completed sales, not listings.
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

A return caught by the stage 3 backstop is not a lost day, but the train fights it missed are charged to the visit at 245 Meat each.

### 4.3 Who owns the slot

One module, `scripts/smmWorksheds.ash`, decides every change. The `workshed` task, the unrestricted script and the TakerSpace worker ask it. `workshed=` in `smm.daily.garboArgs` stays refused, because garbo would spend the change in the middle of the day.

If a visitor is left in, garbo fuels and drives the Asdon or takes cabinet consults by itself. That wastes little, but it hides a missed return, so the run warns before garbo when the train set is not installed.

## 5. Crimbo mining days: one test, then decide

**Why it could work.** From 2026-12-18 to 12-23 the labyrinth took 348 to 623 turns a day (veins and gem piles). On 12-20 the turn counter rose by one for each of them. So they should advance the cabinet's timer, while being no fight for either the train or the pill's record. If 11 of the last 20 paid zone fights were underground, every consult during the mining should offer Breathitin.

**Why the gain is discounted.** The 133 stored Breathitin come first in any sale queue. The market takes 24 to 60 on a usual day. Selling ten a day clears the stock around January 8 and the test's pills after that, so they are counted at 35,000 instead of 45,800.

**What stands in the way.** `crimbo.labyrinth` waits for garbo, takes veins before rooms, and does not pause for a consult. The test therefore needs a small one-off script or a session at the keyboard. It must not be run by changing the daily task.

**Day A**

1. Pull the cabinet from Hagnk's (it was there on 12-05).
2. Set `smm.daily.halt = garbo` and run the day. It stops after garbo has spent its free fights with the train set in.
3. Take 11 paid fights in a row in an ordinary underground zone, such as Cobb's Knob Treasury. Labyrinth rooms might not count. This costs up to 50,000 in turn value.
4. Install the cabinet and read the offers. If Breathitin is not there, take the best offer now and every 20 turns, and end the test after today.
5. Consult, mine 20 turns, and repeat to five consults (80 turns).
6. Finish the day as usual. Fights after the install lose their train income: 2 to 191 fights from 12-20 to 12-23, or up to 47,000 cash.

**Day B**

1. Start no `smmdaily` run until this is done: today's run would fight first and then remove the cabinet unread.
2. If all five consults were taken on day A, the record was frozen, so the offer should be Breathitin again. If not, take whatever is best.
3. Install the train set and play the day as usual.

**Value of the test:** six Breathitins at 35,000 are 210,000, less 50,000 for step 3 and 0 to 47,000 of train income. That leaves **about 110,000 to 160,000**. If day B could mine 80 turns before its free fights, four more consults would add up to 140,000. That needs a change to the task order, so it is left out of the first test.

**Four checks, in order:** the offer after 11 underground fights; the timer on mining turns; the offer staying the same during mining; the wait clearing overnight. The first three are read on the cabinet's screen on day A, and the last on the morning of day B.

**Stop date.** Start by 2026-12-30 or drop it, keeping the notes for the next event with long noncombat blocks. Running it needs Sacha's agreement, since this plan authorizes no account action.

## 6. Completionism and the Museum

### 6.1 Permanent progress

| Item | Route and cost |
|---|---|
| Train set, Asdon, cabinet, pizza cube | Nothing permanent found |
| Golden pet rock familiar (TakerSpace) | Buy one hatchling when the price cap allows. Recent sales are at 30,650, but the average (19,400) is held down by a run of 100-Meat sales on 12-15, so the cap refuses it today. Seven deliveries of gold make one instead. The 29 in the case stay there |
| Governor's Daughter's Fancy Finery tattoo (TakerSpace) | Needs the hairpin, petticoats and lace collar. The hairpin, one unopened luxury garment and a zap wand were held on 12-05, and the pieces zap into one another: about 12,500 for one more garment, or 44,000 without zapping |
| Cenobite Tattoo (Choir) | KoLmafia's Hellish Leathers outfit needs the mask, harness, chaps **and face-knife**, all tradeable: about 11,400 |
| Seven Choir demons in the locket | See 6.3 |
| Black sunglasses (Choir) | A tradeable case at about 38.6 million; not worth buying now |

### 6.2 Display Case

**First, use what is in storage.** These were in Hagnk's on 2026-12-05 and need no workshed change. Recheck stock and ranks first.

| Goods | Use |
|---|---|
| 133 Breathitin | The case holds 182, past the stored leader's 171, so all are surplus. Sell at most ten a day: about 5.5 million |
| 48 Extrovermectin | The case is #6 with 97; #1 would take over 1,100 more. Sell: about 430,000 |
| 2 anti-freeze creams | None in the case, no rank on file. Look it up and place them |
| 12 Medical-Grade Wine, 4 star pops | Placing them should lift both from outside the top ten to about #6 |

**What to keep from new visits.** Keep a copy when finishing its #1 gap costs less than the milestone is worth (`smmMuseumRankValue`), and place it. Today that means anchor bombs (51 held, leader 111) and anti-burn cream. Otherwise protect the top-ten count, as `smmMuseumSaleQuantity` does, and sell the rest: Extrovermectin and Special Reserve Wine are worth more sold.

**Untradeable.** The three Finery pieces are the only untradeable workshed products that last. None is in the case and no rank is on file. Claim the tattoo first, then place them; more copies come from garments. `smmTargets.ash` classes them as bought with the package, which hides them, so `data/smm-target-sources.txt` needs a line for them.

**Cheap gaps for the spending portfolio**, not for visits: jolly roger tattoo kit (10,300, none held), cutlass, tamale, bone broth, spiced rum, profane parrot and anti-creep cream.

**Choir products.** Sixteen are tradeable and two have been looked up, with 7 and 11 holders. One of each costs about 116,000 at the latest sales. Look up the ranks now and buy one wherever a single copy makes the top ten. Wait for prices to fall before going for #1.

The train set's ores and candies are checked against the case before they are autosold.

### 6.3 The Choir's demons without the box

- **Photocopies** cost a turn each, if the demons can be photocopied (untested). The limit is one a day, and garbo uses it for a Witchess fight, which each demon would displace. `completion.fax` asks only for monsters a faxbot lists, and none lists these, so Sacha would have to arrange the copy by hand. Start with the vibrating demon, because it cannot be wished for.
- **The Chest Mimic**, if it can hold them (untested).
- **Wishes** for the other six: about 300,000 with their turns. The locket phase values a monster at 10,000 and adds at most two a day, so this needs a separate yes from Sacha.

### 6.4 The Choir box (Sacha's decision)

One boxed Hell's Bell Choir was in inventory on 12-05. Boxes sell for about 58.4 million.

**What opening gives:** a prepared Choir, as the completionism goal words it, and all seven demons for the locket from one block of fights.

**What it earns**

- *Foods and drinks:* three of each a day, 78,000–80,000 at the latest sales, and falling. They need the Choir in during two to five fights a day, so a visit must begin before the day's last fights and give up their train income. At 160,000 a visit with prices halving every three weeks, all future visits come to about 2.5 million.
- *Black sunglasses case:* about 38.6 million, drop rate unknown ("very rarely"). With 66 demons a day, the Choir would beat the train set as keeper if the case drops more often than about once in 14,600 fights, or once in 5,300 if each demon also costs a paid turn. **Look up a measured rate before deciding.** It is the only thing that could make the box pay.

**What it costs:** the 58.4 million Meat that selling the box would bring. The box is unlikely to become cheap: it tracks a Mr. Accessory, and older workshed boxes sell for 80 to 192 million.

**Precedent:** Sacha opened three boxed IoTMs on 2026-11-28 for the completionism goal.

**Options:** (a) open it now; (b) keep it boxed as a recorded exception to the goal; (c) keep it boxed and decide by 2027-01-31, with a measured sunglasses rate and settled prices; (d) sell it for the Museum. **Recommendation: (c).** The tattoo and six of the seven demons can be had without it; the vibrating demon only if a photocopy or the Mimic works.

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
| 600 soda breads move the price, or the allowance is spent | Dearer fuel, or none | Burn train booze first; quote fuel before choosing the Asdon; cap its price; accept a partial load |
| Prices of Breathitin, wine or Choir goods fall | Lower return | Reprice at each decision; at most ten Breathitin, two wines and one anti-freeze cream a day |
| Holdings changed since 12-05 | A step finds nothing | Recheck stock before each first action |

## 9. Measuring the outcome

Keep a separate visit ledger. The daily metrics file accepts exactly its present columns, so adding to it needs a migration. Record: workshed at garbo's start, train steps, train Meat (from the session log), visitor, products and their value, cost, and Observantly turns left.

| Question | Measure | Decision |
|---|---|---|
| Is the train set earning as expected? | Train Meat per fight over five ordinary days | Under 200: check the layout and the log before anything else |
| Is Observantly active? | `meat_drop_modifier()` rises by 50 points. This shows presence only, since it reads KoLmafia's own data | If not, stop loading |
| Does the game pay it? | The tourists' own Meat-drop line divided by (1 + Meat bonus), with and without the effect: both should be near 250. Whole-fight Meat is too noisy, with a daily spread of about 440 | If the ratio is off by more than 10%, revalue section 3.1 |
| Did the load pay? | 125 Meat × tourist fights covered, plus items, less fuel | Load again if the net is above zero and at least 40% of the turns were tourist fights |
| Does a visit cost train fights? | Fights before the return | More than 5: fix the hook |
| Cabinet or TakerSpace? | Completed sales less costs, including buffs and missed train fights: one visit each, then the better one twice more | The better one becomes the default |
| Does the mining-day cabinet work? | Section 5's four checks | Any failure ends it |

No ordinary day has been logged with the train set in, because the labyrinth began the same week. Until it closes, 174,000 is an estimate from fight counts.

## 10. Follow-up issues

To be filed when the council approves:

1. **Workshed goods in Hagnk's:** recheck stock and ranks, place the gap-fillers, sell the surplus Breathitin and Extrovermectin at a steady pace.
2. **Crimbo mining-day cabinet test:** one-off script or keyboard session, by 2026-12-30, with Sacha's agreement.
3. **Visit scheduler:** one safe return for all callers, evening install, visit setting, stop rule and visit ledger.
4. **Asdon load:** size, Barf-day forecast, train booze then a named fuel with a price cap, allowance check, partial loads, payment check.
5. **Cabinet and TakerSpace visits:** read and record all five offers, then try the wine tie, creams and staged Breathitin; craft in both halves; apply the keep rule; settle the untested rules.
6. **Workshed completion steps that need no box:** pet rock, Finery pieces, tattoo and register line, Cenobite outfit, demons, ranks of the Choir products, audit corrections.
7. **Choir decision:** the four options in 6.4, for Sacha, after looking up the sunglasses rate.
