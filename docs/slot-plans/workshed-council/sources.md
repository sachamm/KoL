# Workshed plan: source paper

The cited facts the [workshed plan](../workshed.md) and its council worked from. Compiled 2026-12-24 by a research subagent and the plan author, before the council met. Every line names its source.

- **KoL wiki** pages are written `wiki:/Page_Name`, meaning `https://wiki.kingdomofloathing.com/Page_Name`. The wiki refuses automated fetches, so they were read as raw wikitext in a browser tab on 2026-12-24. No copy was kept, so the quotations below are the record.
- **Code** was read at these heads: garbo `bb3bf55006`, libram `0f50871fd9`, KoLmafia `02f3e33b92` (2026-12-22 to 12-24).
- **KoLmafia data files** (`items.txt`, `monsters.txt`, `modifiers.txt`, `combats.txt`, `defaults.txt`) were read from `kolmafia/kolmafia` `main` on 2026-12-24.
- **Prices** are a pricegun snapshot (`https://pricegun.loathers.net/api/<ids>`) taken 2026-12-24 18:03 UTC. Only item IDs were sent.

## General workshed rules

- **One appliance, one change a day.** "The shed can contain only one installed appliance at a time. If you install another appliance while your workshed is occupied, your previously installed appliance will be returned to your inventory as an item. You may switch your installed appliance only once per day." (wiki:/Your_Workshed)
- **An empty workshed is free to fill.** "two different workshed items can be installed on the same day if the workshed is empty" (2022-12-22 change; wiki:/Your_Workshed, wiki:/Workshed_item_strategy).
- **KoLmafia** tracks the change in `_workshedItemUsed` (daily). It sets the flag only when an appliance was already installed ("an item placed in an empty workshed does not prevent replacing it") and refuses another change while it is true (`UseItemRequest.java`).
- **Ascension:** "Workshed items are automatically ejected upon Ascension" (wiki:/Your_Workshed).
- **Workshed IoTMs from 2015 to 2026:**

  | Item | Released |
  |---|---|
  | portable Mayo Clinic | May 2015 |
  | Asdon Martin | Jul 2017 |
  | diabolic pizza cube | Nov 2019 |
  | cold medicine cabinet | Dec 2021 |
  | model train set | Dec 2022 |
  | TakerSpace | Dec 2024 |
  | **Hell's Bell Choir** | **Dec 2026** |

  The snow machine and spinning wheel are not IoTMs, and the Little Geneticist DNA lab is from 2014 (wiki:/Your_Workshed).

## Model train set (December 2022)

- "The train passes one of the eight configured station at the start of a fight." Free fights advance it; noncombats do not (wiki:/Play_with_your_train).
- **Reconfiguring:** "The trainset can only be reconfigured every 40 turns." In-game: "You can rearrange your train as much as you want right now. Once you start a fight, you'll have to let the train run around the track at least 5 times." Sources:
  - same page;
  - KoLmafia `TrainsetManager.TURNS_BETWEEN_CONFIGURE = 40`;
  - libram `TrainSet.ts`: `nextConfigurable() = clamp(lastTrainsetConfiguration + 40 - trainsetPosition, 0, 40)`.
- **Stations** (Level is capped at 15):

  | Station | Gives |
  |---|---|
  | Meat Mine | 800–1,000 Meat |
  | Trackside Diner | Duplicates the last food that dropped, else cottage cheese, roll or toast |
  | Candy Factory | A random candy |
  | Grain Silo | 1–2 base booze |
  | Ore Hopper | An ore (any of nine once the Trapper quest is done) |
  | Logging Mill | Bridge parts, else substats |
  | Viewing Platform | Substats |
  | Brawn, Brain and Groin Silos | Substats |
  | Coal Hopper | Doubles the next station |
  | Effect stations | 8 turns of an effect, such as +ML or food drops |

- **Preferences:** `trainsetConfiguration`, `trainsetPosition`, `lastTrainsetConfiguration` (default −40). All three reset on ascension, none daily (`defaults.txt`).
- **Not documented:** whether removing and reinstalling the train set keeps its configuration, position or 40-turn lock.
- **Tradeability:** the installed set is notrade (`items.txt` 11045).
- **garbo** (`packages/garbo/src/resources/trainset.ts`, `tasks/post/worksheds.ts`):
  - The train set is the one workshed garbo never treats as done ("We should always get value from the trainset, so we would never switch from it", `done: () => false`).
  - It rotates to the best cycle whenever it can reconfigure.
  - Station values: Meat 900; diner = mean of cottage cheese, roll and toast; candy = mean candy value; grain silo = 2 × mean base booze; ore = mean ore; fizzy and viewing platform 0.
  - Cycle: coal hopper, then those five stations by value (so the Meat Mine is doubled), then fizzy, then viewing platform.

## Cold medicine cabinet (December 2021)

- "You can receive 5 items per day, and you must wait 20 adventures between receiving each item." (wiki:/Cold_Medicine_Cabinet)
  - garbo: done at `_coldMedicineConsults >= 5`; ready when `_nextColdMedicineConsult <= totalTurnsPlayed()`.
- **Offers:**

  | Offer | What decides it |
  |---|---|
  | Equipment | Ice crown, then frozen jeans, then ice wrap; the sequence resets at rollover |
  | Food | The phylum of monsters fought (vague) |
  | Booze | The highest buffed stat (Fortifying, Smartifying or Limbering); equal buffs give Medical-Grade (buff ≤5) or Special Reserve (≥6) |
  | Cream | The damage taken (unclear) |
  | Pill | The majority environment of the last 20 turn-taking combats (at least 11): underground → Breathitin, indoor → Extrovermectin, outdoor → Homebodyl, none or underwater → Fleshazole |

  The combat record is kept "even if the cabinet isn't installed", and stops at the day's fifth consult (wiki:/Cold_Medicine_Cabinet).
- **Pills** are 2-spleen and tradeable (`items.txt` 10828–10831):
  - Breathitin: "next 5 fights in outdoor zones will not take an adventure".
  - Homebodyl: 11 free crafts.
  - Extrovermectin: one use of Be Gregarious.
  - Fleshazole: Level×1000 ± 500 Meat (Level capped at 11).
- **Tradeability:**
  - The equipment is a quest item that disappears at rollover (`items.txt` 10816–10818).
  - The foods, wines, creams and pills are tradeable (`items.txt` 10819–10838).
  - The cabinet is notrade.
- **Preferences:** `_coldMedicineConsults`, `_nextColdMedicineConsult`, `_coldMedicineEquipmentTaken` (daily); `lastCombatEnvironments` (20 characters, reset on ascension).
- **Not documented:** whether a removal affects the consult timer or count.

## Diabolic pizza cube (November 2019)

- **Ingredients:** four, each tradeable, discardable, not NPC-sold and not a gift. "You can't make another diabolic pizza until you get rid of the last one." No daily limit is given (wiki:/Diabolic_pizza_cube).
- **The pizza** (wiki:/Diabolic_pizza, wiki:/Workshed_item_strategy):
  - 3 fullness.
  - Adventures: about the total characters of the ingredients' names ÷ 10, between 3 and 15 (15 needs 145+ characters; the wiki wording is garbled).
  - Effect: chosen from the ingredients' initials among wishable effects, lasting √(total autosell of the ingredients) turns, between 5 and 100 (100 needs 9,901+ autosell).
  - Special results: "green"/"luck" gives a disassembled clover; "star"/"space"/"dot" gives 5 stars; otherwise about 400–600 Meat.
- **Tradeability:** the pizza is a quest item (`items.txt` 10336) and disappears at rollover. The cube is notrade.
- **Preferences and garbo:** the cube has no KoLmafia preferences, and garbo does nothing with it.

## Asdon Martin (July 2017)

- **Fuel:** a tradeable, discardable, non-NPC food or booze gives "approximately equal to the number of adventures the consumable would have given". Crafted-from-NPC items such as soda bread are accepted (wiki:/Asdon_Martin; libram `AsdonMartin.ts`).
- **Driving:** each style costs 37 fuel for 30 turns. Styles are mutually exclusive and can be extended (wiki:/Asdon_Martin; libram `drive()` charges `37 * ceil(turns/30)`).
  - **Observantly:** +50% Meat, +50% Item, +50% Booze drops.
  - Other styles: Waterproofly (underwater breathing), Recklessly (+25 ML), and others.
- **Skills:**
  - Spring-Loaded Front Bumper: 50 fuel; a 30-turn banish with a 30-turn cooldown.
  - Missile Launcher: 100 fuel, once a day (`_missileLauncherUsed`); a free kill that collects all the monster's items.
- **Removal:** "Fuel level is reset to zero when ascending. Fuel level is not reset when swapping workshed appliances." "Driving effects continue after swapping… but fuel based skills cannot be used until it is reinstalled." (wiki:/Asdon_Martin)
- **Preferences:** none for fuel; scripts read it from the campground page.
- **garbo:** drives the farm's style (Observantly at Barf Mountain) for its remaining turns plus tomorrow's. It also fires the missile at the drum-machine sandworm and the bumper at the alielf.

## TakerSpace letter of Marque (December 2024)

- **Daily delivery:** 3 each of spice, rum, anchor and mast, plus 1 silk and 1 gold, on the first workshed visit of the day (wiki:/TakerSpace).
  - The supply preferences `takerSpaceSpice` … `takerSpaceGold` reset on ascension, not daily (`defaults.txt`).
  - libram's `amount()` adds a day's batch when the TakerSpace is not installed and `_workshedItemUsed` is false, which implies installing it during a day delivers that day's batch.
  - **Not documented:** whether stored supplies survive removal.
- **Recipes** (spice/rum/anchor/mast/silk/gold), as in `smmIotmRouteMore.ash` and libram:
  - anchor bomb 0/1/3/1/0/1
  - packaged luxury garment 0/0/0/0/3/2
  - golden pet rock 0/0/0/0/0/7
  - jolly roger tattoo kit 0/6/1/1/0/6
  - pirrrate's currrse 2/2/0/0/0/0
  - tankard of spiced Goldschlepper 0/2/0/0/0/1
  - others in the plan's table.
- **Tradeability** (`items.txt` 11691–11707):
  - Most products are tradeable.
  - The governor's daughter's three items are not, but the packaged luxury garment that makes them is.
  - The hook, tricorn hat and flag melt at rollover.
- **Permanent:** the jolly roger tattoo (wiki:/Jolly_roger_tattoo_kit), and the profane parrot and golden pet rock familiars.
- **garbo:** crafts only when about to swap away or with `ascend`.

## Hell's Bell Choir (December 2026)

Source: wiki:/Hell's_Bell_Choir_(Your_Workshed). The page is tagged "NeedsContent".

- **What it does:**
  - A minor per-combat buff.
  - It "Replaces a monster in the places where you adventure with one of several stat-scaling demons (up to 66 per day)".
- **Bells:** seven bells, each up or down (`/hellsbells 1101010`).
  - **Left four bells** pick the per-combat buff, from substats, HP/MP, **10 Meat**, +1 familiar experience or passive elemental damage. They also choose which monster of each zone is replaced, by an MD5 ordering of `hellsbells:zoneID:monsterID`.
  - **Right three bells** pick the demon.
- **Reconfiguring:** "Bells can only be reconfigured once every 30 turns while in-run, but you can turn them off at any time. You can reconfigure the bells as often as you want in Aftercore."
- **Demons** (`monsters.txt` 2547–2553). None carries `NOCOPY`, so all are copyable. None has a Meat drop.

  | Demon | Effect or drops |
  |---|---|
  | knife-faced | Scaling cap 10,000 instead of 250 |
  | vibrating | First 7 defeated per day are free fights (`NOWISH`) |
  | collector | Gets the drop tables of every other monster in the zone, only when it replaced one |
  | boozehound | Hades Bee's Knees, Manhabbadon, Vesperebus (each c30); at most 3 drinks a day, pickpocketed ones not counted |
  | abdominous | steak Tartarus, Sheolive bread, Discuit (each c30); at most 3 foods a day |
  | overdressed | Hellish Leathers outfit pieces and accessories (5–10% each) |
  | attentive | black sunglasses case (c0: rate unknown; the wiki says "very high rejection chance") |

- **The drops** (`modifiers.txt`):
  - The foods and drinks are size 2, awesome quality, and tradeable.
  - Hell's Bowels (from the foods): +6 familiar weight, +6 experience, +66% food drop.
  - Hell of a Hangover (from the drinks): +66 initiative, +66 pickpocket, +66% booze drop.
- **Permanent:**
  - The Hellish Leathers outfit (gimp mask, harness, chaps and, in KoLmafia's outfit list, the Hellish face-knife; all tradeable) lets you get the Cenobite Tattoo from the Pretentious Artist (wiki:/Hellish_Leathers, wiki:/Cenobite_Tattoo).
  - Black sunglasses come from the tradeable case and are notrade (−20% to "Everything Looks…" effects).
- **Preferences:** `hellsBellChoirBells` (reset on ascension), `_hellsBellChoirDemonsDefeated`, `_vibratingDemonsDefeated` (daily).
- **garbo:** generic entry only (no done, action or minTurns); it never prefers the Choir to the train set. libram has no Choir module.

## Barf Mountain

`combats.txt`: Barf Mountain holds angry tourist, garbage tourist and horrible tourist family. `monsters.txt` gives each **Meat: 250** base and `NOBANISH`. `adventures.txt` gives its environment as **indoor**, so the cabinet offers Extrovermectin there and Breathitin's free outdoor fights do not work there. The Endless Hell Labyrinth (Crimbo 2026, `adventure=602`) is **underground**.

Item drops at Barf (`monsters.txt` rates, pricegun values of 100–300 Meat each): +50% item drop adds about 39 Meat of listed items per fight, averaged over the three monsters.

## Prices (pricegun, 2026-12-24)

Value is pricegun's time-weighted average (3-day half-life, volume damped). Volume is only a rough liquidity signal. Market dates are 2026.

| Item | Value | Volume | Last |
|---|---|---|---|
| Breathitin | 45,837 | 1,404 | 12-24 |
| Extrovermectin | 8,968 | 1,387 | 12-24 |
| Fleshazole | 8,881 | 53 | 12-24 |
| Homebodyl | 2,021 | 5 | 12-14 |
| Doc's Special Reserve Wine | 23,367 | 235 | 12-23 |
| bowl of prescription candy | 5,458 | 24 | 12-21 |
| anti-freeze / anti-burn / anti-odor / anti-goosebump cream | 149,469 / 27,091 / 6,632 / 8,826 | 13 / 38 / 119 / 40 | 11-09 to 12-24 |
| star pop / frozen tofu pop / fishcake / bone broth | 1,690 / 939 / 391 / 186 | 2 / 258 / 46 / 4 | 12-03 to 12-24 |
| anchor bomb | 10,836 | 267 | 12-24 |
| packaged luxury garment | 12,456 | 17 | 12-22 |
| golden pet rock | 19,405 | 38 | 12-24 |
| jolly roger tattoo kit | 10,339 | 4 | 12-24 |
| sleeping profane parrot | 4,292 | 45 | 12-24 |
| tankard of spiced Goldschlepper | 2,845 | 151 | 12-24 |
| chili powder cutlass | 1,472 | 4 | 12-22 |
| pirrrate's currrse | 767 | 48 | 12-23 |
| loaf of soda bread (Asdon fuel, 5–7 adventures) | 240 | 3,327 | 12-24 |
| pocket wish | 45,152 | 149,174 | 12-24 |
| boxed Hell's Bell Choir | about 58.4M (sales on 12-24: 56.7M–59M) | | 12-24 |
| groggles / harpoon / silky pirate drawers / tankard of spiced rum / cursed Aztec tamale / spices | 245 / 103 / 102 / 100 / 100 / 85 | thin to 408 | 12-22 to 12-24 |
| one-day ticket to Dinseylandfill | 128,927 | 3,730 | 12-24 |
| linoleum / asbestos / chrome / teflon ore | 100 / 111 / 100 / 150 | 3k–9k | 12-23 to 12-24 |
| candies: Mr. Mediocrebar, Senior Mints, Daffy Taffy, rice candy, pile of candy, Polka Pop | 100, 100, 100, 108, 135, 1,872 | 67–4,598 | 12-13 to 12-24 |
| diner: cottage cheese, hot buttered roll, toast | 100, 100, 192 | 1–36,657 | 12-23 to 12-24 |
| grain silo: gin, vodka | 100, 104 | 112k, 132k | 12-24 |
| Choir foods: steak Tartarus, Sheolive bread, Discuit | 16,418 / 19,195 / 26,372 | 66–96 | 12-22 to 12-24 |
| Choir drinks: Hades Bee's Knees, Manhabbadon, Vesperebus | 15,196 / 26,871 / 21,844 | 61–93 | 12-22 to 12-23 |
| Hellish gimp mask / harness / chaps / face-knife | 902 / 3,902 / 1,890 / 4,670 | 103–141 | 12-24 |
| black sunglasses case | 38,593,235 | 21 | 12-23 |

Breathitin sold 8 to 101 copies a day from 12-11 to 12-24 (740 and 201 on 12-21 and 12-22), at daily means of 43,100 to 50,400. Extrovermectin sold 23 to 400 a day at 9,680 to 9,870, apart from a dip to 6,167–7,980 on 12-17 to 12-19.

Golden pet rock: five sales at about 30,650 from 12-15 to 12-24, and a run at 100 on 12-15. Black sunglasses case: sales from 14 to 85 million in two weeks (council). A Mr. Accessory sold for about 59.4 million; older boxed workshed items sell for about 80 million (TakerSpace), 97 million (cabinet) and 192 million (train set) (council, pricegun).

Anti-creep cream averages 16,759 (council).

The Choir's prices are falling. Latest sales: steak Tartarus 17,966, Sheolive bread 12,000, Discuit 17,000, Hades Bee's Knees 5,000, Manhabbadon 18,000, Vesperebus 8,000–10,000.

Doc's Special Reserve Wine sold once at 15,000 on 12-23, after two bulk purchases at 26,900 on 12-22.

Many items sit at the 100-Meat mall floor. Homebodyl, star pop, harpoon, groggles and the tattoo kit trade thinly. The Choir's drops are weeks old and probably still settling.

## Repository evidence

- **Workshed module:** `scripts/smmWorksheds.ash`.
  - **Fallback:** `smmWorkshedDefaultFallback` returns the `smm.workshed.target` item when one is set, else the model train set if the Asdon is installed, else the installed item.
  - **Values file:** `smmWorkshedTarget` uses an evidenced values file when `smm.workshed.valuesFile` is set, and none is installed.
  - **Switching:** `smmWorkshedSwitch` collects a pending TakerSpace delivery and tops up Driving Observantly to `smm.dailyGrind.asdonTurns` (600) when leaving the Asdon, then installs. It requires unchanged turns, adventures and Meat.
  - **Ownership check:** the values-file path counts only the train set, TakerSpace and Asdon; the allowed list also names the cabinet, pizza cube and Mayo Clinic.
- **Shared preferences:** `data/smm-prefs.txt` has set `smm.workshed.target = model train set` since #337 (`4292cb3`, 2026-12-14): "Collect TakerSpace daily delivery, then swap workshed to model train set for Barf Meat Mine." Since then the daily `workshed` task (`scripts/smmDailyTasks.ash`, stage 3, after the morning free fights) has kept the train set installed.
- **The workshed task:** The task has no done test in use (`smmDTWorkshedDone()` exists but nothing calls it). `scripts/smmUnrestricted.ash` calls the same switch.
- **garbo arguments:** `smmDTGarboArgsProblem` refuses `workshed=` in `smm.daily.garboArgs` ("drains TakerSpace").
- **TakerSpace worker:** `scripts/smmIotmRouteMore.ash` `smmIRGenerateTaker` collects the delivery and crafts only while the TakerSpace is installed, and saves supplies toward the best product per day of deliveries.
- **Mayo Clinic:** `scripts/smmDiet.ash` and `smmDietOptimizer.ash` know the Mayo Clinic, which is not owned. No code in this repository knows the cabinet, pizza cube or Choir. KoLUtils knows two worksheds (`scripts/smmUtils.ash`): `preAdventureChecks()` fills the Asdon to 150 fuel (line 11353), and `postAdventure()` takes a ready cabinet consult by highest `mall_price` (lines 9023 and 11461). The second hook ran 99 to 130 times a day on five sampled December days (council round 11).
- **Turn value:** `docs/resource-ledger.md`, "Measured turn value": 4,592 Meat per Barf turn and 237–371 Barf turns a day (2026-11-23 to 28, with the TakerSpace installed).
- **Metrics:** `scripts/smmDailyMetrics.ash` records `barfRawMeatPerTurn`, `barfTurns`, `turnsGarbo` and `turnsTotal` per day, with no workshed column.

## Account evidence (derived figures only)

Derived from KoLmafia session logs, preferences and the 2026-12-05 state capture in the local KoLmafia folder. The raw files stay out of the repository ([game-state.md](../../game-state.md)).

### Ownership

- **Inventory:** Asdon Martin, diabolic pizza cube, model train set. **Hagnk's storage:** cold medicine cabinet. **TakerSpace** was installed until 2026-12-17.
- **One unopened boxed Hell's Bell Choir** (2026-12-05; not checked since).
- **No Mayo Clinic.**
- **Installed since 2026-12-17:** the train set. TakerSpace deliveries stopped then. Stored supplies in the preferences: 3 spice, 4 rum, 1,824 anchors, 0 mast, 0 silk, 0 gold.
- **Genie bottle** owned (3 wishes used a day).
- **Cabinet goods in Hagnk's storage (2026-12-05):** 133 Breathitin, 48 Extrovermectin, 4 Homebodyl, 1 Fleshazole, 2 anti-freeze creams, 1 anti-burn cream, 47 anti-pain creams, 12 Medical-Grade Wines, 1 anti-creep cream, 3 chili powder cutlasses, 4 star pops, 59 tofu pops. No later pull or sale was found in the logs.
- **Held on 2026-12-05:** one governor's daughter's pearl hairpin and one unopened packaged luxury garment. The Finery outfit tattoo (`govtat`) was still missing on 2026-12-23.

### Train set, measured 2026-12-17 to 12-23

- 1,994 train steps in 7 days, 217 to 377 a day.
- The doubled Meat Mine paid on average 1,815 Meat over 269 passes, about **245 Meat per step**. Items were worth about 101 Meat per step at mall value and 20 at autosell.
- These were Crimbo labyrinth days with few fights. From 2026-11-30 to 12-15, a full day had 580 to 849 fights (council recount: about 710 on average), 495 to 666 turns (about 544 from 12-03) and 444 to 551 fights in Barf Mountain, of which about 450 were with its tourists.
- The first day started with a reinstall. The position resumed where it had been, the first step reached a station of the old layout, and garbo could change the layout at once because the last change was thousands of steps earlier. The layout therefore survives removal; whether the 40-step lock does was not tested.
- The council counted 40 to 106 fights before the `workshed` task's place in the day.
- Daily mean Meat per Barf fight varies with a standard deviation of about 440.

### TakerSpace

- 24 anchor bombs were made in about 26 days with it installed. Gold (1 a day) is the limit.
- The jolly roger tattoo is unlocked and the profane parrot familiar is owned. The golden pet rock familiar is not (29 hatchlings are in the Display Case).

### Cabinet replay

The log's paid `adventure.php` fights were replayed against the pill rule.

- **End of a full Barf day:** Extrovermectin on every day from 11-30 to 12-15.
- **Underground fights on a full Barf day:** 5 to 32, scattered, mostly 5 in The Old Rubee Mine and 4 to 6 in Cobb's Knob Treasury.
- **Five consults with the cabinet installed all day:** about 45k Meat if each waits for the best pill, 24k to 31k if taken as soon as possible.
- **2026-12-16**, with 425 paid labyrinth fights: five Breathitins were possible (229k).
- **Mining turns on labyrinth days** ("Mine the Vein (1 Adventure)", choice 1647, not fights): 6, 0, 1, 163, 354, 71 and 440 on 12-17 to 12-23. They come in unbroken blocks (163, 346, 71, 264 and 176 turns) after garbo's free fights. Paid fights on those days were 55 to 168. Gem piles also cost a turn without a fight; with them, labyrinth turns were 348 to 623 a day from 12-18 to 12-23, and on 12-20 the turn counter rose by exactly the 447 pile and vein turns.

### Museum ranks (stored lookups, mostly late November)

The case has grown since: on 2026-12-23 it held 182 Breathitin (stored leader 171), 51 anchor bombs (leader 111), 124 parrots and 73 Fleshazole.

- **TakerSpace products:** parrot #2, Goldschlepper #1, groggles #1, harpoon #3, luxury garment #4, pet rock #4, pirate drawers #4, anchor bomb #5. Outside the top ten: currrse #11, tamale #17, cutlass (none in the case). Spiced rum was #17 then; on 2026-12-23 the spending step took it to 283 (stored leader 272) and the profane eye patch to 134 (leader 123), both #1.
- **`smm.museum.placePrice`** (half of it is the milestone value): 4,100 on 12-14, 141,716 on 12-16, 2.76M on 12-21, 3.58M on 12-23.
- **Cabinet products:** Breathitin #2, Fleshazole #2, tofu pop #3, most others in the top ten. Outside it: Limbering Wine #11, star pop #13, Medical-Grade Wine #15.
- **Choir products:** in early December the Sheolive bread leader had 4 and the Manhabbadon leaders 1. On 2026-12-24 the public Museum pages (read by the round 6 Museum reviewer) showed 13 and 12, and one copy of any of the 16 products still makes the top ten.
- **Public Museum pages, 2026-12-24** (same reviewer): the pizza cube (44 holders), cabinet (31), Asdon (31) and TakerSpace (13) have one copy each at every holder. Finery leaders hold 47 collars, 43 petticoats and 51 hairpins. Two anti-freeze creams tie for #8. One boxed Choir is about #53, and nobody shows an opened one. Leaders are unchanged for Breathitin (171), anchor bomb (111), star pop (318), tofu pop (541), anti-goosebump cream (26) and anti-creep cream (19).
- **Train goods outside the case (2026-12-05 capture, council round 7):** 942 vinyl ore, 905 velcro ore, 1,086 styrofoam ore, 1,067 cardboard ore, 791 Polka Pop. None has a stored rank; the ranks in the plan come from the public pages. Quotes on 12-24: anchor bomb 11,880, tofu pop 1,219, anti-creep cream 16,861, anti-goosebump cream 36,313.
- **Creams and damage types:** `modifiers.txt` gives each cream one effect ("Anti-Freezing", "Anti-Burning" and so on), each resisting one damage type. That the last damage taken selects the cream is an inference (council round 7).
- **Sale guard:** `smmMuseumSaleQuantity` is in the KoLUtils repository, `scripts/smmUtils.ash:4981`, not in this one.
- The governor's daughter's three items are untradeable but come out of the tradeable luxury garment; 31 garments are in the case.

### Combat lover's locket

- 1,279 monsters held, 205 missing (2026-12-23). All seven Choir demons (2547–2553) are among the missing.
- `monsters.txt` marks only the vibrating demon `NOWISH`. The other six can be wished for. The OnlyFax bot lists the vibrating demon (category "Unwishable", list of 2026-12-23). No faxbot list on disk has the other six.

### Other measured values

- KoLmafia records the Pretentious Artist quest (`questM02Artist`) as unstarted since the last ascension.
- No Driving Observantly effect was gained in the logs since the train set went in.
- The metrics file has no ordinary Barf day with the train set installed, because the labyrinth started on 2026-12-16.
- **[Display Case snapshot](display-case-snapshot.md) (author, 2026-12-24):** case file of 12-23, stored ranks (mostly 11-23 to 11-28, ores 12-21 and 12-23) and pricegun on 12-24.

  | Item | Case | Tenth other / leader | Average |
  |---|---|---|---|
  | linoleum / asbestos / chrome / bubblewrap ore | 819 / 867 / 850 / 1,122 | 2,632 / 3,710 / 1,706 / 3,175 (tenth) | 100 / 111 / 100 / 100 |
  | teflon ore | 837 | 557 / 2,952 | 150 |
  | cottage cheese | 7,519 | 12,210 / 166,666 | 100 |
  | profane parrot / currrse / harpoon | 124 / 24 / 965 | leaders 140 / 148 / 2,351 | 4,292 / 767 / 103 |
  | cutlass / tamale / drawers | 1 / 11 / 153 | leaders 195 / 483 / 1,041 | 1,472 / 100 / 102 |
  | bone broth / star pop / tofu pop | 17 / 7 / 223 | leaders 70 / 318 / 541 | 186 / 1,690 / 939 |
  | Medical-Grade Wine / Homebodyl / Fleshazole | 7 / 120 / 73 | leaders 197 / 637 / 293 | 5,202 / 2,021 / 8,881 |
  | anti-pain / anti-odor / anti-burn cream | 148 / 74 / 30 | leaders 642 / 1,169 / 72 | 3,915 / 6,632 / 27,091 |

  The three single-stat wines (Fortifying, Smartifying, Limbering) cost 2.5 to 9.7 million to #1. Rolls are already in the top ten and beyond the line for #1. Toast is far outside it (tenth other 1,012,404) and fails at both.
- **Outside the case on 2026-12-05 (council round 9):** 343 linoleum, 309 asbestos, 285 chrome and 89 teflon ore in Hagnk's; 847 piles of candy.
- **Pretentious Artist's paint:** "after speaking to the Pretentious Artist, as a one-time adventure" (wiki, from a search excerpt, council round 9).
- **Train items without horseradish (council round 10):** 44 diner passes copied jumping horseradish on days when garbo fought Witchess Knights, 24,000 of the 203,000 Meat listed. Without them items are worth about 89 Meat a step, or 63,000 a day. On such days garbo values the diner at the horseradish price.
- **Choir equipment (council round 10):** each piece sells about 8 to 12 copies a day. The four Cenobite pieces sold for about 7,900 together on 12-24.
- **Candies in inventory on 2026-12-05 (council round 10):** 3,442 Senior Mints, 2,738 Daffy Taffy, 1,586 Mr. Mediocrebar.
- **Sale pace (council round 11):** 54 anti-pain creams sold from 12-11 to 12-23. A day sees about 35 Senior Mints, 3 Daffy Taffy and 100 Mr. Mediocrebar, all at the 100-Meat minimum.
- **Yellow ray (council round 11):** Everything Looks Yellow was still running at the end of all six sampled Barf days, because garbo refires the Jurassic Parka's ray. The limit of three wished fights a day is general knowledge; KoLmafia counts them in `_genieFightsUsed`.
- **Base booze in inventory on 2026-12-05 (council round 12, confirmed by the author):** 70,248 rum (94,131 more in the case), 36,117 whiskey, 34,361 gin, 16,280 vodka, 15,570 tequila, 13,441 boxed wine. Each autosells for 35 (`items.txt`). Tenth other collection on 11-23: gin 19,669, whiskey 28,828, boxed wine 12,648, vodka 26,788, tequila 27,382. The December logs show only a few bottles used, in crafting. Pricegun shows over 100,000 each of gin, vodka, rum and whiskey sold on 12-12.
- **Surplus past the #1 target on 2026-12-05 (author):** 52 groggles, 23 tankards of spiced Goldschlepper.
- **Refuelling paths (council round 12):** `asdonFuel()` in KoLUtils accepts only craftable fuel under 100 Meat an adventure. `chooseInstaKillSkill()`, `banishToUse()` and `prepForYellowRay()` there, and `buffForMeatDrop()` and `buffForItemDrop()` in `smmAutomation.ash`, also refuel an installed Asdon.
- **Choir foods and drinks (council round 12):** all six together sold 23 copies in three days.
- **Yellow ray on labyrinth days (council round 12):** on 12-21 and 12-23 one early ray was followed by 560 to 660 turns without another.
- **Base booze as fuel (council round 13):** KoLmafia's `inebriety.txt` gives exactly 3 adventures for each of the six, and none is in its NPC store list.
- **Selling at the 100-Meat minimum (council round 13):** about 2,300 rum stood in the shop at 100 from November to 12-23 without a sale, although 110,054 sold elsewhere on 12-12. Pricegun shows 3.2 million whiskey sold on 12-23.
- **Deposits (council round 13):** the route skips the booze only because `smmResourcePlanner.ash:607` refuses actions over 10,000 copies. The spending step's own deposit has no such limit. It bought top-ten gaps of 1.28 to 1.79 million from 12-20 to 12-23.
- **Item drop (council round 13):** the logs show +798% to +866% on 12-12 to 12-14, and up to +1,098% on 12-20.
- **Booze ranks on the public Museum pages, 2026-12-24 (council round 14):** tenth place is still 19,669 for gin and 12,648 for boxed wine.
- **Train booze (council round 14):** about 173 bottles a day in the logs, against 224 burned on a Barf day.
- **Free-kill Meat limit (council round 14):** a tourist beaten with a free kill pays exactly 1,000 Meat; 10 such fights on 12-07 and 13 on 12-08.
- **Train candies (council round 15, rerun by the author):** 57 kinds seen in the logs from 12-14; 39 without a stored rank, all read on the public Museum pages of 12-24. Special Reserve Wine's leader now has 290, Fortifying Wine's 800 and Limbering Wine's 1,240. Tenth place for whiskey is 30,051.
- **Train booze by kind (council round 15):** 486 bottles from 12-17 to 12-23, of which 88 were rum.
- **How the spending step sees stock (council round 16):** its top-ten gap is the tenth collection less the case and less the held copies above `keepItem`; copies in the shop do not count. It paid up to 4.88 million for one gap (12-08), and its allowance passed 2.76 million on 14 of 16 days from 12-08 to 12-23.
- **Barf tourists (council round 16):** on ten December days the most common tourist was 48% to 65% of the encounters and the family 9% to 11%. By KoLmafia's formula the Choir's left bells 0000 replace the family, 0001 the garbage tourist and 0010 the angry tourist.
- **Feel Envy (council rounds 17 and 18, confirmed by the author):** "the monster drops every item it has", three a day, from the Emotion Chip (`scripts/smmConsult.ash:26`). KoLUtils' yellow-ray helper does not check Everything Looks Yellow for it. It was rarely used in December.
- **The 4.88 million gap of 12-08 (council round 17)** was chocolate filthy lucre, 48,799 copies at 100 Meat.
- **Feel Envy in the logs (council round 18):** a sponge gave all four ordinary drops at once on 12-05, but eight casts on hostile intelligent aliens and two on moai gave none of their 0.1% drops. The scripts spent all three daily casts in the Spacegate on 12-01 and 12-03.
- **Blocking one item (council round 18, code read by the author):** `smmSpendPortfolio` skips an item while `today - entry < rankRetryDays` (`smmSpendRankDue`), for sales, gaps and listings alike, and rewrites every entry still inside that window. An entry dated far ahead therefore stays (`scripts/smmSpend.ash`, `smm.spend.portfolioMiss`). Not run.
- **The step's allowance (council round 18):** over 5 million on 10 of the 16 days from 12-08 to 12-23, and 35.5 million on 12-23.
- **Partial purchases on sale (council round 19, confirmed by the author):** `smmSpendGapOffer` buys copies at least 20% under the average, whatever the size of the gap. Rum's average on 12-24 is 158, because of single sales at 1,000 and 10,000 on 12-23, while ordinary sales are at 100. So ordinary rum counts as on sale.
- **Portfolio log line:** `Spending: portfolio selected … actions` (`scripts/smmSpend.ash:1526`). It is missing on days when the step did not run to its end, such as 12-22.
