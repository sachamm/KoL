# Garden slot plan

**Status:** Approved by the council in round 12, mean 9.91 (target 9.9), 2026-12-24. Round 12's small findings and the pre-review's fixes were applied afterwards and not scored again.
**Tracking issue:** [#549](https://github.com/sachamm/KoL/issues/549). Coordination: [#152](https://github.com/sachamm/KoL/issues/152). Sibling slot plans: workshed [#548](https://github.com/sachamm/KoL/issues/548), correspondence [#550](https://github.com/sachamm/KoL/issues/550).
**Baseline:** `main` at `2940f25` (2026-12-24).
**Serves:** [aftercore-goals.md](../aftercore-goals.md): Museum #1 (top ten accepted) for every Display Case item, and completionism.
**Council papers:** [garden-council/](garden-council/README.md).

| Round | Scores (5 reviewers) | Mean | Key findings | Dispositions |
|---|---|---|---|---|
| 1 | 6.2, 7.4, 6.8, 5.4, 6.8 | 6.52 | Outputs were booked as Meat but the route deposits them; the mushroom rule hung on one day's c\*; the schedule could not be built as a route action; Black Thorn pieces and other unlocks missing; homeowner's loam missing | [round 1](garden-council/round-1-dispositions.md) |
| 2 | 8.2, 8.0, 8.0, 8.2, 8.1 | 8.10 | Harvesting rock before the rose may shrink the maze; the colossal and #1 thresholds still used the one-day c\*; fertilizer deposited while the policy is open; task wiring, state and combat setup; eleven rose items and one Thanksgarden item untracked | [round 2](garden-council/round-2-dispositions.md) |
| 3 | 9.4, 9.1, 8.6, 8.3, 9.3 | 8.94 | The interim hold would make the spending step buy held items again; ranking lookups would deposit what the unlocks need; the grass step dug up a standing crop; steady c\* undefined; cashew shop and slab untracked | [round 3](garden-council/round-3-dispositions.md) |
| 4 | 9.3, 9.6, 9.2, 9.2, 9.8 | 9.42 | F7's test, used on purchases, could only push c\* down; shop items would be bought before the decision; pauses without an end; interrupted-route recovery; day-pass trial could spoil itself | [round 4](garden-council/round-4-dispositions.md) |
| 5 | 9.7, 8.6, 9.7, 9.6, 9.9 | 9.50 | A mushroom breaks down one size at a time, so a large one supplies any smaller size; surplus visits are worth twice as much at level 5; the archived logs settle open growth and cashew questions; one F7 sentence still limited purchases | [round 5](garden-council/round-5-dispositions.md) |
| 6 | 9.7, 9.7, 9.7, 9.0, 9.9 | 9.60 | Garden stock in storage closes several Museum places and changes F7's questions; a crop at levels 6 to 10 should be finished; the market share is now 15%; the listing step refuses rarely sold items; two dear days would flip F7's answers | [round 6](garden-council/round-6-dispositions.md) |
| 7 | 9.7, 9.3, 9.8, 9.2, 9.9 | 9.58 | Fertilizer can be used for extra grass patches, which rarely give a Mu worth tens of millions; hatchlings would have gone into the case unpriced; gravel's holiday market ends about 01-03; folded slabs were counted twice; the storage fix missed the dearest case | [round 7](garden-council/round-7-dispositions.md) |
| 8 | 9.7, 9.7, 9.8, 9.4, 10.0 | 9.72 | A pause lifted by a "sell" answer would have deposited the items; a grown cornucopia is worth its purchase price; tall grass is the better long-absence crop; F7's test ignored market depth; nine cheap food and drink places missing | [round 8](garden-council/round-8-dispositions.md) |
| 9 | 9.7, 9.85, 9.8, 9.7, 9.9 | 9.79 | Round 8's market limit in F7 would have deposited the colossal and a Mu; the first trigger gave a tall grass patch no value; shop listings were not counted; marshroom untracked | [round 9](garden-council/round-9-dispositions.md) |
| 10 | 9.7, 9.9, 9.85, 9.85, 10.0 | 9.86 | F7's rule for items without a steady market would strand cheap ones; its reach beyond the garden was not stated; tall grass as the daily crop was not carried through; a free adventure from the plant fights | [round 10](garden-council/round-10-dispositions.md) |
| 11 | 9.85, 9.8, 9.85, 9.8, 10.0 | 9.86 | No log shows the mushroom level surviving a night under another garden; F7's automatic deposits of unsold copies caused a new problem each round, so they are gone | [round 11](garden-council/round-11-dispositions.md) |
| 12 | 9.9, 9.95, 9.85, 9.85, 10.0 | **9.91** | Small gaps in F7 (buying into an item marked for sale, missing starting answers, unsold gravel) and in the loam trial | [round 12](garden-council/round-12-dispositions.md) |

This is a plan, not an implementation. No live-account action was taken to write it. Section 10 lists the implementation work, filed as separate issues.

---

## 1. The decision in brief

Stop treating the garden as one crop chosen for 14 days. Seeds come back when you switch, there is no limit on switching, and most gardens pay for a short visit rather than for being planted all day. On an aftercore day the slot does several jobs in turn:

1. **Rose visit.** Plant the black garden rose first and open its maze, so it gets its day of growth before anything is harvested. While a locket monster is missing, fight it here. garbo fights and loots the rest later, as now.
2. **Rock harvest (new).** Plant and harvest the rock garden: one groveling gravel, one milestone and one whet stone, **26.6k at market price**.
3. **Mushroom visit.** Plant mushroom spores for the free piranha plant fight and the Mushy Center choice. The crop level is kept while other gardens are planted. New rule (5.2): **close the top-ten gaps in the untradeable sizes first, then grow one colossal at a time for sale, and immense mushrooms for their slabs.**
4. **Tall grass for the day's paid fights**, before, during and after garbo. garbo's farming days already get all three Poké-Gro fertilizer. The gain is about one more on days whose paid fights run after garbo.
5. **Rock overnight**, planted once the day's fighting is over, as insurance for a missed day. Mushroom spores stay overnight, as now, until one test night has shown that the mushroom level survives under rock.

Long holds are used only for a planned absence (section 6). A full-size rose maze is grown beside the slot with day passes, never by holding the slot (5.4).

**What these outputs are worth depends on Museum policy.** Today the route deposits every ranked item until the case holds the #1 count, however far away that is. So rocks, fertilizer and colossals become Display Case copies, not Meat. F7 asks Sacha for a rule that sells copies the Museum gains little from, and whether to use the fertilizer on the grass instead. Until then the plan **pauses** the valuable ones, because the route never takes copies back out of the case. The pause is a small code change and ships first (F8). The daily schedule is the same either way.

**One-off gains, needing no garden time and almost no code (F0):**

- Deposit the owned small untradeable mushrooms that sit in storage. The route counts them as stock but never deposits them. Immense ones are held back, because each can still become a giant or a bulky.
- Deposit garden rocks and Thanksgiving shop items held in storage where they close a cheap top-ten gap.
- Ask Grandpa for the rose demon's name.
- Hatch the Weeping Cherub Statue, the one familiar still missing from the owned gardens.
- Start tracking garden items the Museum tools have never looked up: 25 garden products (section 7), of which 14 wait for the pause, and 44 Pokéfam hatchlings.

## 2. Game rules the plan depends on

Each rule comes with its source. Section 11 lists the URLs. Two premises in the current code and docs turned out to be wrong: there is no once-a-day limit on changing gardens, and the rose does produce on its first day.

| # | Rule | Source |
|---|---|---|
| R1 | There is one garden slot. Planting a crop returns the previous crop's seed packet, and the black garden rose returns as well ("the whole maze collapses into it"). No seed is used up by switching. | KoL wiki *Garden*, *Black garden rose*; session logs show `use 1 <seed>` returning the old packet |
| R2 | **No once-a-day limit on changing gardens** is documented. garbo changes the garden 7 to 11 times a day on this account, every day garbo ran from 2026-11-23 to 2026-12-23. The game refused none; smmdaily's own Museum guard held two. The planner's "one attempted change per calendar day" (`smmIRGardenMayChange`) is a self-imposed guard, not a game rule. | KoL wiki *Garden* (no such rule); session logs (not in Git) |
| R3 | **Harvests are once a day in effect.** A newly planted crop starts with one day of growth if nothing was harvested today, and with none if something was. This should apply to the **rose** too: planted after a harvest, its maze may be empty or smaller. **Unverified**, so the schedule plants the rose first. Archived logs confirm both cases for other crops. A mushroom pick is **not** a harvest: on 2023-01-03 a bulky was picked, then fresh rock gave one of each small rock; on 2022-05-23 a plump was picked, then a fresh Thanksgarden gave one cornucopia. A Thanksgarden planted after a harvest on 2018-03-21 gave three cornucopias two days later, which is two days' growth. Tall grass (patch by patch) and rock (plot by plot) are the only partial harvests. | KoL wiki *Garden*; garbo's harvest swap ("only for day 1 swapping after doing black rose"); session logs, archived logs |
| R4 | **Rock garden:** three plots grow on their own. Days 1–3 give 1–3 small rocks per plot (gravel, milestone, whet stone), days 4–6 give 1–3 medium (fruity pebble, bolder boulder, hard rock), and day 7 gives one large (lodestone, molehill mountain, strange stalagmite). The small-rock yield grows linearly, so a daily harvest loses nothing. Every rock is tradeable. | KoL wiki *Your Rock Garden*; KoLmafia `CampgroundRequest.findRockGarden`, `items.txt` |
| R5 | **Thanksgarden:** days 1–6 give 1/3/5/8/11/15 cornucopias, and day 7 and later give one megacopia. The best rate is a six-day cycle at 2.5 a day. | KoL wiki *A Thanksgarden* |
| R6 | **Tall grass:** one patch a day, up to seven. On day 8 it becomes very tall grass, which gives one of five familiar hatchlings and resets. **Poké-Gro fertilizer** drops up to 3 times a day after fights while tall grass is planted (`_pokeGrowFertilizerDrops`). The wiki says any fight. In our logs the drops track **turn-spending** fights: over about 680 days (2018–2020 and 2026) the median count before the first, second and third drop is 27, 101 and 180. About 3% of drops came on a fight that used no adventure, so this is a pattern, not a rule. Zones do not seem to matter: 31 drops came in a Crimbo zone in 2019–2020. Crimbo labyrinth fights should count too, but are untested. One fertilizer adds one growth, which is one more patch, harvested at once. This takes no turns and can be repeated on the same day (19 times on 2020-02-06), whatever else was harvested. A single patch usually gives a berry or a familiar item, and in 4 of 1,504 archived harvests the tradeable **Mu** hatchling. | KoL wiki *Tall Grass*, *Poké-Gro fertilizer*; session and archived logs ([account evidence](garden-council/account-evidence.md)) |
| R7 | **Mushroom garden:** it never grows by itself. Each day: one free piranha plant fight, which needs at least 1 adventure and fails while falling-down drunk, then fertilize (level +1, cap 11) or pick (back to level 1). Levels map to mushrooms: 1 free-range, 2 plump, 3 bulky, 4 giant, 5–10 immense, 11 colossal. Only the colossal (and the slab) is tradeable. The crop resets on ascension. **Using a mushroom breaks it down one size**: colossal → house-sized mushroom + immense; immense → slab + giant; giant → slab + bulky; bulky → 3 filets + plump; plump → 3 filets + free-range; free-range → 3 filets. So one large mushroom supplies any one smaller size. The colossal, plump and free-range steps are in our archived logs. The wiki lists all six; the other three are checked on first use. | KoL wiki *Your Mushroom Garden*; archived logs; KoLmafia `ChoiceControl` case 1410, `CampgroundRequest`, `defaults.txt` (`mushroomGardenCropLevel` is `roa`) |
| R8 | **The mushroom crop level survives other gardens being planted during the day.** The wiki is silent on this. **A night under another garden is unverified:** on every logged day garbo put the spores back before rollover, and the rose maze, for one, does reset then (R9). KoLmafia's own count would hide a reset, because it only ever goes up between picks; the page at the Mushy Center shows the real size. The evidence: garbo replanted the garden 9 to 11 times a day from 2026-12-10 to 2026-12-19, the level still rose by one a day from 2 to 11, and the pick on 2026-12-20 gave a colossal free-range mushroom. | Session logs 2026-12-10..20 (not in Git) |
| R9 | **Black Rose Garden:** a maze that grows each day to full size after 10 days. Monsters and loot reappear in the same places every day. Fights take no adventure but need at least 1 adventure and fail while falling-down drunk. **Replanting another garden keeps today's maze but resets it from scratch at rollover** (`_blackRoseGardenReset`). The black garden rose is not tradeable. | KoL wiki *The Black Rose Garden*, *Black garden rose*; KoLmafia `CampgroundRequest.parseGarden` |
| R10 | **Rose maze contents:** a day-1 maze has two fights, a blood fountain and one item point. KoLmafia's test pages show larger mazes with 4 fights, 1 item and 1 chest, and with 8 fights, 5 items and 2 chests; their age is not recorded. Monsters block the way to some points and to every chest shown. Drops: rose golem, black thorn key (effectively 5%); rose garden ghost, black rose pentacle (5%, not before day 4 of an ascension); the three statues, statuary chunk (30%). A chest needs a black thorn key and holds one Black Thorn Ensemble piece or a pressed black garden rose, at unknown odds. The four pieces zap into each other. | KoL wiki *Rose golem*, *Rose garden ghost*, *The Black Rose Garden*; KoLmafia `test_campground_black_rose_garden.html`, `test_choice_rosegarden_disabled.html`, `zapgroups.txt`; session logs |
| R11 | **Pressed black garden rose:** a tradeable day pass in its own campsite slot, one a day. It works beside any garden **except the planted rose**: the game refuses a pass while the rose is planted. Use on consecutive days adds one growth each time. **Unverified:** whether the rose can be planted while a pass is active (garbo plants it daily), which maze the shared campground link then opens, whether a skipped day loses the growth, and whether digging up a planted rose also resets the pass maze. | KoL wiki *Pressed black garden rose*; KoLmafia `CampgroundRequest` |
| R12 | **Ascension:** after an ascension the garden always has one day of growth, and the mushroom crop resets. | KoL wiki *Garden*, *Your Mushroom Garden* |
| R13 | **Homeowner's loam** (tradeable, about 24.7k; also sold for Interesting Coins at a rising price) adds a day's growth to the campground garden, including the planted rose maze. It does nothing for a day pass. **Unverified:** any daily limit, whether it works after today's harvest, and whether it raises the mushroom level. | KoLmafia `modifiers.txt`, `coinmasters.txt`; KoL wiki *The Black Rose Garden*, *Pressed black garden rose* |

### 2.1 What garbo does with the slot

From [loathers/garbage-collector @ `bb3bf55`](https://github.com/loathers/garbage-collector/tree/bb3bf55/packages/garbo/src) (`resources/garden.ts`, `tasks/freeFight/index.ts`, `tasks/dailyItems.ts`, `fights.ts`). The session logs from 2026-11-23 to 2026-12-23 match.

- `canSwapGarden()` is true unless the garden planted at garbo's start is the black garden rose (and no day pass was used, the character is not ascending and garbo has not already swapped today). **garbo never uproots a rose that was planted when it started.**
- `setupGarden()`: if the starting garden is neither tall grass nor mushroom, garbo **harvests it** (all three plots of a rock garden) and plants tall grass. A rock garden left planted at garbo's start is therefore harvested even if our route failed. This is the plan's second safety net, after `smmGardenEnsureGrass()` (5.1).
- Its mushroom task does only the free fight, and only if `_mushroomGardenFights` is 0. It never fertilizes or picks.
- "Rose Garden Items", "Plant Black Rose Garden" and "Black Rose Garden Fights" plant the rose, loot the item points, fight every monster (libram `BlackRoseGarden`) and replant tall grass. They ignore the fountain and chests.
- "Swap Garden and Harvest" plants the best day-1 garden and harvests it, relying on R3, but only when a rose is planted that will not grow. It has never fired here.
- `restoreGarden()` replants the garden that was planted when garbo started, unless that was a rose that will grow. Starting with tall grass means ending with tall grass.
- With tall grass planted at its start, garbo plants the rose itself for its rose tasks. The day's maze is kept across swaps (R9), so it should find the one `garden.open` opened.
- Observed here: usually one item point and two fights a day from the day-1 maze. Three fertilizers on ordinary farming days; one or none on Crimbo labyrinth days, when garbo restores the mushroom garden before the day's paid fights.

## 3. Options and roles

### 3.1 Roles

- **Overnight resident:** the crop planted at rollover. It gains a day of growth.
- **Harvest:** at most one crop's harvest a day (R3).
- **Visitor:** planted for an action whose state is kept elsewhere: the mushroom crop level (R8), or the day's rose maze (R9).
- **Daytime resident:** planted while the day's paid fights happen. Only tall grass gains from this (R6).

### 3.2 What each owned garden can do

Owned: mushroom, Thanksgarden, tall grass, rock and black rose. No pumpkin, peppermint, skeleton, beer or winter seeds were found ([completion audit](../iotm-completion-audit.md), 2026-12-05 capture).

| Garden | Role | Why |
|---|---|---|
| Rock | Daily harvest, overnight resident (after the test night) | Small rocks grow linearly for three days (R4), so a harvest at one to three days' growth loses nothing. Medium and large rocks are worth less per day (section 4). |
| Mushroom | Visitor | Growth comes only from the daily visit, and the level persists through the day's swaps (R7, R8). |
| Tall grass | Daytime resident | Fertilizer from paid fights (R6). Left overnight it adds one patch, which one fertilizer (14.9k) buys as well, so it loses to rock (26.6k). |
| Black rose | Visitor (day-1 maze), before the harvest | A day-1 maze costs nothing. A maze held in the slot blocks every other job for about 10 days. |
| Thanksgarden | Absence crop | Best at a six-day hold (15 cornucopias), which needs the slot left alone. |

### 3.3 Why multi-day holds are not used

garbo harvests or replaces any starting garden except tall grass, mushroom or a rose, every day (section 2.1). The planner's 14-day forecasts for holding Thanksgarden or rock describe growth the account cannot reach on a garbo day. Holds also earn less than the jobs they would block.

## 4. Value per day and over the horizon

Prices are pricegun time-weighted averages pulled 2026-12-24 (3-day half-life), during a holiday sales spike: almost all of the 14-day gravel volume fell in five days. They are a snapshot. Rock still beats a cornucopia at half this price. The planner reprices every run.

"Value" below is the market price of the output. Whether it arrives as Meat, an avoided purchase or Museum progress is in the last column.

| Option | Output | Value per day | 14 days | What it becomes |
|---|---|---|---|---|
| Rock, harvested daily | gravel 17,240 + milestone 451 + whet stone 8,935 | **26,626** | 372,764 | Museum copies or Meat, as F7 decides. Top ten takes 66 / 78 / 63 copies from zero, worth about 1.14M / 35k / 563k. Stock in storage counts toward that (F0, F7). |
| Rock, 6-day hold (medium) | 3 × (1,911 + 292 + 392) | 1,298 | 18,165 | Dominated. |
| Rock, 7-day hold (large) | lodestone 27,349 + molehill mountain 2,596 + strange stalagmite 957 | 4,415 | 61,804 | Dominated, except for a long absence. |
| Thanksgarden, harvested daily | 1 cornucopia (average 10,143, latest sales 7,500) | 7,500–10,143 | 105k–142k | Less than rock. Opened, it averages 3.43 cashews (429 opened in our archived logs; 2–5 each). At 5.2k–6.7k a cashew that is 18k–23k, in a thin market (361 cashews sold in 14 days). But a bought cornucopia opens just as well, so a **grown one is worth only its purchase price**. |
| Thanksgarden, 6-day hold | 15 cornucopias | 18,750–25,358 | 262k–355k | Less than daily rock alone, and it blocks everything else. |
| Tall grass, ordinary garbo farming day | up to 3 Poké-Gro fertilizer at 14,860 | 44,580 | 624,120 | **Already collected today.** Top ten is held, and every copy goes to a #1 gap of thousands. Paused from F8 on. |
| Fertilizer used on the grass, one patch each | berries and equipment 3.9k on average; a Mu in 4 of 1,504 patches | about 31k a patch with a Mu at 10M, 57k at 20M; 11k–18k at the low end of the 95% range | 3 patches a day: 1.3M–2.4M at the logged rate | **Likely better than selling (14.9k), but uncertain:** nearly all of it is one rare item, the four came in 2019 and 2020, and few Mu are sold for the fertilizer traded. Break-even is a Mu at about 4.1M at the logged rate, 15M at the low end. Last three sales: 45M, 20M, 10M. F7 question 5. |
| Tall grass, day with paid fights after garbo | about 1 drop, sometimes 2 | about 15k | event days only | The gain from staying in tall grass after garbo (step 5). Seasonal: in the logs only Crimbo labyrinth days qualify. |
| Mushroom, after the gaps | 1 colossal for each sale, immense picks between | **47k–53k** | 0.66M–0.74M | See below. |
| Mushroom, untradeable sizes | a size-*k* mushroom every *k* visits | Museum places | — | Not sold (5.2). |
| Mushroom, visit extras | piranha pollen 409; pristine piranha seed 31,138 at about 3% (1 in 31 logged fights); eleven Archaeologist's Spade digs for pollen | about 1.3k, plus the digs; about 2.2k more for the tearaway pants (5.1) | about 50k | Already collected, except the pants: garbo wore them for this fight on one day in December, and nothing in our code uses the skill. F1 adds both. The digs' pollen is worth little as sales (79 sold in 14 days), so it goes to the case. The digs stay with the visit (5.1). |
| Rose, day-1 maze | 1 item point (100–540), 2 fights, fountain | a few k plus free-fight value | — | Already collected by garbo, except the fountain. |
| Rose, grown maze | chests for four unbuyable Display Case items | up to 4 top-ten places | — | 5.4. |
| Homeowner's loam on rock | a second small-rock set for one loam | about +2k | — | Too thin to rely on; see section 6. |

**Colossal rate.** Colossals sold about 13 times in seven weeks: 1.5–1.74M until 12-10, then 999,900 on 12-23. Our expected share of a market is 15% (`smm.econ.marketShare`, set by Sacha on 2026-12-24), which allows one sale every 25 to 47 days, while the garden makes one every 11. A second colossal in that time is worth its breakdown: two slabs and nine filets (about 181k) and a house-sized mushroom, or 16.5k a visit. An **immense gives the same slabs and filets in five visits, 36.2k a visit**. So surplus visits go to immense picks. The next colossal is started only when the last has sold (5.2.1), so a sale comes every 36 to 58 days. At 1.0M a sale, that blends to 47k–53k a visit. **Limit:** only about ten slabs sold near 100k in 14 days (36 more were dumped near 100 Meat), so our share is one or two. Once the nine slabs we want ourselves are covered (5.2.1), only those sales take slabs. The range then falls to 27k–37k, or about 31k–50k with a spare colossal ready when one sells (5.2.1).

**Marginal cost of a visit used for something else.** A visit taken from a colossal that would sell costs about 91k. A surplus visit costs about 36k while slabs have a use or a buyer, and little after that. Between 70% and 81% of visits are surplus.

**What the plan adds over current behaviour:**

- **Rock:** 26.6k a day at today's holiday price, and about 11k–15k in a normal market.
- **Fertilizer:** about 15k on event days, nothing otherwise.
- **Museum:** the untradeable mushroom places (5.2), a costed way to four Black Thorn places (5.4), and 25 untracked items (section 7).
- **Completionism:** three locket monsters, a familiar, a demon name and two tattoos (section 7).
- **Cost:** four to six seed uses and three harvest requests a day. No turns and no Meat.

**Cost of holding the slot for a rose:** 26.6k rock + 47k–53k mushroom + 0–44.6k fertilizer, so **74k–124k a day**. The mushroom part is a delay, since the level persists.

## 5. The policy

### 5.1 Default daily schedule (aftercore, unrestricted)

The schedule is a **fixed sequence with its own tasks, not a choice made by the route's solver**. The solver picks one garden per call and orders work by value, so it cannot run a sequence. A pure function, `smmGardenNextStep(state)`, returns the next step from what is observed. A thin executor performs it and checks the result.

| Piece | When | What it does |
|---|---|---|
| Task `garden.open` | free phase, just before `route` | Steps 1–5 below, in order |
| Function `smmGardenEnsureGrass()` | called first by the functions that run `route.paid`, every garbo start and `crimbo.labyrinth` | **Harvests first, then plants.** If nothing was harvested today, it takes the best harvest there is: the standing crop (rock, tall grass or an absence crop), or else a fresh planting of section 6's daily crop (rock today). Then it plants tall grass. If the harvest cannot be confirmed, it leaves the crop for garbo's `setupGarden()`. It leaves a held rose alone. As a function it moves with its task when the day's order changes; a separate task would not |
| Task `garden.close` | repeatable, in the close phase | Plants the night's crop **only when the fighting is over**: `goodnight` is done today, or `smmDSecondsToCutoff()` says rollover or last call is here, or the run has skipped to teardown after an exhausted critical task. Otherwise it does nothing. The night's crop is the absence crop if one is due. Otherwise it is mushroom spores until the test night below has passed, and after that the daily crop chosen by section 6's first row: rock today |

**`garden.open`:**

1. **Held crop.** If `smm.IR.gardenHeld` names an absence crop or rose, use it first: harvest the crop, or work the grown maze (section 6). If a crop other than the mushroom or the rose stands with **two or more days' growth** (a missed day) and is worth more than today's fresh day-1 crop, harvest it. One day's growth is left alone, because the rose comes first and a fresh crop has the same growth. After a harvest in this step, skip step 3.
2. **Rose.** Plant the rose and open the maze. Record its points (the census). Fight a missing locket monster with the locket on (F4). Leave the rest to garbo.
3. **Rock.** Plant rock, read the plots, and harvest every plot that shows growth.
4. **Mushroom.** Plant spores, fight the piranha plant, read the size from the Mushy Center page, then fertilize or pick under 5.2, and break down what was picked at once, before `route` can deposit it. The existing gate stays (`smmIRMushroomReady`), after healing (below). Then use the Archaeologist's Spade digs here, while the mushroom garden is planted, as they always have been.
5. **Tall grass.** Plant it, whether or not steps 2 to 4 ran. If section 6's first row chose tall grass and nothing was harvested today, take its fresh patch first and record the harvest. Then, if F7's question 5 allows it and the day's harvest is settled, use the previous day's fertilizer drops here (`garden.close` saves the count in a setting that survives rollover, so older stock is left alone): one at a time, harvesting the patch after each, so the grass never reaches eight days' growth.

**The size on the page decides.** The worker stops at the choice and reads the page text itself, because KoLmafia keeps the larger of the page's level and its own count. The page tells levels 1 to 4, immense (5 to 10) and colossal apart. If it shows less than `mushroomGardenCropLevel`, correct the preference and record it. Pick a colossal only when the page shows one: on 2022-03-13 the preference said 11 and the pick gave an immense.

**Test night (F1).** Once, at level 2 or 3 just after a pick, leave rock overnight. If the page shows the same size next morning, rock stays overnight from then on. If it is smaller, spores stay overnight for good. Waiting costs nothing after a normal night, because fresh rock has the same day's growth (R3).

**First live check (F1).** After the first rock harvest, compare garbo's rose fights and items in the session log with the points step 2 recorded. They should match (R9). If garbo's later planting finds an empty maze, step 2 fights and loots the whole maze itself every day. garbo loses two free fights and we keep them.

**When no rose fight is left for garbo** (both fought here, or a day pass is active), the executor sets `_garbo_blackRoseFightsDone=true`, and `_garbo_roseGardenLooted=true` too when the items are taken. garbo then skips those tasks. Without this, garbo wastes a swap, or stops with an error if the game refuses the planting.

**Fights** need the setup the route uses: combat script, moods, recovery, no-buy settings, the `smm.IR.activeEpoch` lock and gear restore. That code sits inside `smmIRRunPlan`, and the repair of an interrupted earlier route sits in `smmIRPrepareRoute`. `garden.open` is now the day's first caller, so F1 moves both into one shared begin/end pair, and the executor's fights run through `smmIRExecute` inside it. If HP is under the gate (a third of maximum) or the character is Beaten Up, the executor **first heals without spending Meat**, with a free bat-wing rest or a healing skill from spare MP, and then checks the gate again before steps 2 and 4. The route's own healing now comes too late: about one morning in ten started below the gate. The piranha plant and the rose golem are plants, so wear the tearaway pants for them and use "Tear Away your Pants!" first: a 50% chance of one adventure on the day's first try. If a lock from the same day is found, the executor does no fights and leaves a note.

**State.**

- KoLmafia has no harvested-today preference. The executor sets `_smm.garden.harvested` before its first harvest request, and also when fresh rock shows no growth, which means something else was harvested.
- `smm.IR.gardenHeld=<crop>|<reason>|<until>` is written when a crop is left planted on purpose (absence or campaign) and cleared after `garden.open` has used it. A rose without that record is left over from an interrupted run, and is simply replaced.
- At most **ten verified swaps a day** (garbo's own are not counted). A swap counts only when `my_garden_type()` changes. After one unconfirmed swap, garden work stops for the day.
- **Done** means: the harvest is settled and tall grass is planted, or garden work has stopped. A failed gate, an owed mushroom visit or an unconfirmed swap is a journal note. It never fails the task or the day.
- Later passes the same day never harvest again. If the mushroom visit is still owed and the gate passes, `nightcap.before` retries steps 4 and 5.
- Overdrunk passes of `garden.open` change nothing. `garden.close` still runs, and `smmGardenEnsureGrass()` still runs before an overdrunk garbo.
- `garden.close` joins two allow lists: the teardown tasks, and the tasks permitted while the diet's capacity lock is on.
- `iotmroute run` outside smmdaily calls the same executor.

**When a step is missed:**

| Missed | What happens |
|---|---|
| `garden.close` (tall grass stays overnight) | Nothing changes for the harvest: fresh rock has a day's growth in step 3 (R3). Until the test night has passed, the mushroom level is at risk for that night. |
| `garden.open`, after a normal close | `smmGardenEnsureGrass()` harvests the standing crop, or fresh rock, before the first paid fight and plants tall grass. The rose maze that day may be smaller (R3). |
| One or two whole days | With rock overnight, it waits at two or three days' growth. Step 1 harvests two or three of each, and the rose maze may be smaller that day. With spores overnight, those days' rock is lost. |

### 5.2 Mushroom rule

**Principle.** The five sizes from free-range to immense are not sold. (Meat can get one, by breaking down a bought colossal, but at about 1M each a garden visit is far better.) [target-register.md](../target-register.md) makes top ten in unbuyable items the first claim on each day's resources. So their top-ten gaps come before colossals, without a price test. The price only decides what comes after.

A size-*k* mushroom costs *k* visits, or comes from a larger one (R7). Thresholds are the public rankings (stored 2026-11-23..27, leaders rechecked 12-24), counted as copies needed in the case to beat tenth place:

| Size | Visits each | Top ten, from zero | Visits, from zero | #1, from zero |
|---|---|---|---|---|
| Plump | 2 | 6 | 12 | 323 |
| Bulky | 3 | 5 | 15 | 17 |
| Giant | 4 | 4 | 16 | 42 |
| Free-range | 1 | 33 | 33 | 1,207 |
| Immense | 5 | held | — | 129 |

From zero that is 76 visits for four top-ten places, and owned copies cut it sharply. Each visit costs 36k to 91k of colossal and slab value (section 4), so the whole campaign gives up at most a few colossal sales. That is the price of the first-claim rule. The visits run in one block: colossal demand is weak now, and mixing them would only delay the places.

**Order of work**

1. **Refresh** the rankings of the six sizes and the house-sized mushroom (`dc refresh <item>`).
2. **Deposit what is owned.** Set `smm.IR.keepItem.<id>=0` for free-range, plump, bulky, giant and the house-sized mushroom, because the default keeps one copy back. **Not immense:** its top ten is held, #1 is far off, a deposit is never taken back, and each copy can become a giant or a bulky. Immense copies stay out of the case (paused, section 7) until F7's question 3 is answered. Then `dc --dry-run addall <item>` and `dc addall <item>` for each: `dc` already moves copies from storage and the closet. This needs no code (F0).
3. **Break down held immense mushrooms** for open gaps, once breakdowns are on. This costs no visits.
4. **Pick for the open top-ten gap that needs the fewest visits**, then the next.
5. **Then colossals and immense picks** (5.2.1).
6. **Reopen** steps 3 and 4 when a refresh shows a place was lost.

**What to do at today's level *L*.** Let *T* be the level of the size chosen in step 4, or of the 5.2.1 crop if no gap is open. **Breakdowns are on** when one setting, `smm.IR.mushroomBreakdown`, is true. It is set only when Sacha has approved F7's question 3 and F3's worker is live.

*Breakdowns off:*

- *L* < *T*: fertilize.
- *L* = *T*: pick.
- *L* > *T*: if *L* itself is a size with an open gap, pick. Otherwise fertilize to the next larger size with an open gap, or to colossal if none, and pick there.

*Breakdowns on, first match:*

1. ***L* is 11:** pick the colossal. Keep it for sale if we have none, or as the one spare if the slabs are covered and there is no spare. Otherwise break it down. Copies listed in our mall shop count as ours here.
2. ***L* is 6 to 10:** fertilize to 11, whatever *T* is. An immense gains nothing from these levels, but a colossal adds at least a house for one to five visits.
3. **The slabs of 5.2.1 are not covered and *T* is below 5:** grow to 5, pick the immense and break it down to *T*. While this rule applies, choose *T* in the order bulky, plump, giant, free-range. An immense gives two slabs and one of the others in five visits, which take six to eight when grown separately. For a giant it gives one slab, and saves less.
4. ***L* < *T*:** fertilize. ***L* = *T*:** pick.
5. ***L* > *T*:** pick, and stop at the **largest** size with an open gap that the crop can supply.

Outside rule 3, a breakdown stops at the largest open gap, so no growth fills a smaller gap than it could. Held immense mushrooms follow the same two rules. **Slabs covered:** two needs are counted apart, because a displayed slab does not come back and a folded one cannot turn back into a slab. The tattoo needs four, less the different pieces already folded, until Mushroom Masquerade is claimed or declined. The slab's top ten needs its threshold (five), less the slabs displayed, unless F7's question 1 gives it up. Slabs are covered when the loose ones, plus those inside held immense mushrooms, meet both needs together.

**5.2.1 After the top-ten gaps**

These steps wait for Sacha's answer to F7. Until then the crop is always colossal, and each new one is paused (F8).

- **One colossal for sale at a time.** Keep one listed at the recent sale price. While slabs are wanted, grow the next only when none is held or listed in our shop. Once they are covered, keep **one spare** ready as well: surplus visits are then worth little, and a spare saves 11 empty days a sale. The portfolio's listing skips any item that sold fewer than five copies in 14 days, so the colossal needs its own rule (F3).
- **Immense picks in between,** while the slabs below are not covered or slabs sell. Break each down and **stop at bulky** until bulky's #1 is held (17 copies). That gives up nine filets, about 1.2k, so bulky #1 needs no campaign of its own. After that, break down fully. When slabs have neither use nor buyer, grow colossals.
- **Houses are not free.** A colossal grown only for its **house-sized mushroom** costs about 217k of slab value (11 visits at 36.2k, less the 181k breakdown) while slabs have a use. Four houses beat tenth place, so about 870k from zero. F7's question 3 asks about them. A colossal broken down for any other reason gives one anyway.
- **Slabs have an order:** four for the Mushroom Masquerade tattoo, then five for their own top ten (about 450k from zero, F7 question 1), then as F7 decides.
- **Steady c\*.** The stored c\* moved by more than a hundred times within two weeks of December, because each day's portfolio sets it from the dearest gap bought. The approved [daily plan](../maximize-daily-goals-plan.md) already calls for a smoothed value written by the spending step, but leaves the method open ("7-day EMA/median"). This plan fixes it as the **median of the last seven buying days, with at least five**. An average would follow one or two dear days, which is the swing to avoid. The portfolio's own purchases set it, so nothing here may limit those purchases by it, or it could only fall. F7 includes it, and nothing here acts on c\* before it exists. Built (#599): from five buying days on, `smm.museum.placePrice` holds this median.
- **If Sacha rejects F7,** colossals and immense mushrooms are deposited and are worth only their progress toward a far-off #1. Visits then go to the small sizes' #1 gaps, bulky first (12 more after top ten, 36 visits).
- **Scarce hold.** Untradeable sizes stay in the case until the larger of 1.5× first place and first place plus the buffer (Sacha, 2026-12-15).

**Before ascending**, pick at any level: the crop resets (R7, R12).

### 5.3 Rock and tall grass

- **Rock:** harvested at whatever growth it has, without `smmIRGardenShouldPick`, which would wait for larger, cheaper rocks whenever a rock has Museum value.
- **Tall grass:** not harvested by growth, because the day's harvest goes to rock. Using the day's fertilizer on it takes no turns and nothing from the rock, and is probably worth more than selling it (section 4). Sacha decides, because the result varies so much (F7 question 5). **None is ever bought** for this, and none is saved for very tall grass, where eight (119k) give one random hatchling worth about 113k–160k.

### 5.4 The rose maze and the Black Thorn Ensemble

The black thorn crown, whip, sarong and necklace come only from locked chests. They are untradeable, displayable and new, so few people hold many.

| Piece | Copies to beat tenth place (2026-12-24) | Largest collection |
|---|---|---|
| Crown | 3 | 29 |
| Whip | 3 | 40 |
| Necklace | 2 | 33 |
| Sarong | 2 | 25 |

Ten pieces hold top ten in all four, and four different ones give the outfit tattoo on the way.

**Estimated cost.** Assume each of the five chest results is equally likely, and one safe zap a day gives a random other piece of the set (**both assumptions**). Then ten pieces need 14–16 chests: 560k–640k in keys at 40k. The larger test mazes hold one or two chests (R10), so that is 8 to 14 days with a grown maze, plus up to 10 days of growth: 0.5M–0.65M in day passes. **About 1.05M–1.3M for two Museum points and a tattoo:** 0.26M–0.32M a place, or 0.5M–0.65M a point. The campaign takes over the daily zap while it runs. Uncertainty is large: chests per maze and chest odds are both unmeasured.

**Three ways to grow the maze**

| Way | Cost to full size | Notes |
|---|---|---|
| Day passes | about 27k a day, 10 days | Blocks nothing. Growth on consecutive days (R11). |
| Loam on a planted rose | about 25k a dose, 9 doses in one day (10 if something was harvested first) | Gives one grown day only: the maze resets when another garden is planted (R9). Good for a single census of a full maze. |
| Holding the slot | 74k–124k a day | Not used. |

**Built, trial under way (#597).** The code for steps 1 to 3 is in `smmGarden.ash`, off until Sacha sets `smm.IR.gardenRosePasses` ([settings](../iotm-route.md)). It buys nothing. Days 1 and 2 (2026-12-26 and 12-27) confirmed that a day-pass maze grows: from 4 points and 2 fights at age 1 to 6 points and 3 fights at age 2. A PM decision of 2026-12-29 approved continuing up to day 10 on the next live operator session, stopping at day 5 if a maze with 4 or more fights has no chest. Chests per maze and chest odds are still unmeasured.

**Steps (F5)**

1. **Teach the code to see a day-pass maze.** The route and libram both look only for a planted rose, so a pass would be invisible today.
2. **Trial, two days, two passes (about 54k).** On every day with a pass, now and later in the campaign: use the pass before `garden.open` and while another crop is planted, skip step 2 of `garden.open`, and set both garbo rose settings (5.1). So no rose is planted or dug up that day, which could reset the growth. Read the pass maze and fight its two monsters with the locket on. Confirm growth on day two. Before the first pass is bought, set its pause to `all` (F8), or the route would deposit the second pass overnight.
3. **Continue, recording fights, items and chests by age.** At day 5, compare with KoLmafia's 4-fight test maze, which has one chest. Stop if ours is that large with no chest. Otherwise go on, to at most ten passes (about 270k). If a key is already held and a chest is reached, open it and record the contents. A missed day counts as a restart until shown otherwise.
4. **Proposal to Sacha** with measured chests per day, keys per piece (an estimate, from the few chests opened so far), refreshed thresholds, **the cost per Museum point beside the steady c\***, and a total budget (`smm.IR.collectionBudget`, `smm.IR.thornOutfitValue`). The trial itself also needs that budget, since it spends Meat. Buy keys only after approval, with the key's pause set to `all` first.
5. **Run it** until the four places and the tattoo are done, or the cost per piece passes twice the estimate.

The chest visit must first defeat the monster blocking it. Keep one of each piece out of the case until the tattoo is claimed, and set `keepItem` to 0 for the pieces afterwards (equipment keeps three back by default). F5 also adds the pieces' Museum progress to the chest's value in the route, which ignores it today.

### 5.5 What happens to the existing planner

It keeps the daily evaluation and printout, its ownership of the breakfast harvest (native Softcore harvesting stays off), and its Hardcore, Ronin and path exemptions.

It loses all three route actions (`garden.switch`, `garden.harvest`, `garden.mushroom`), which only the executor may perform, the 14-day hold, the plan lock for the day (`gardenPlanEpoch`), the external-change check that treats garbo's swaps as a manual change, and the one-change-per-day guard (`gardenAttemptDate`, `gardenChangeDate`, `gardenHold*`).

## 6. Triggers that change the default

| Trigger | Change |
|---|---|
| Rock's daily harvest falls below one cornucopia, or another owned day-1 crop | Harvest that crop in step 3 instead. **Count every output the same way:** its price times the smaller of the copies harvested and our share of its daily sales. A rock that still fills a place we chose to keep counts in full. This matters for gravel: six copies sold in the nine days before the holiday rush, and at that pace a rock set brings in only about 11k. **A tall grass patch counts at the price of one fertilizer** (14.9k), which buys the same patch, or at its berries (3.9k) if F7's question 5 is refused or the use has stopped. So with question 5 approved, grass may win from January. Then skip step 3, take the fresh patch in step 5 before using any fertilizer, and leave the grass overnight. A cornucopia counts at its purchase price (7.5k–10k now), or at its opened value if that is lower. The higher opened value does not count, because we can buy and open cornucopias with rock planted. |
| Two days with 60 or more paid event fights in tall grass each give no fertilizer | Drop the event-day estimate. Keep the schedule, which costs nothing. |
| A colossal sells for less than about 400k (11 surplus visits) | Grow only immense while slabs have a use or a buyer. Break down a held colossal only if it sells for less than its breakdown (about 181k). |
| The first immense, giant or bulky breakdown gives something other than R7's table | Stop breaking down, and set `smm.IR.mushroomBreakdown` to false. |
| A Mu sells for less than about 4M, or the approved number of patches (400 recommended, F7 question 5) brings none | Stop using fertilizer on the grass, and sell it. |
| The Stoopers already held are sold, and new ones still sell above about 600k | Compare very tall grass again with the use fertilizer then has: eight sold, or eight single patches. |
| A ranking refresh shows a lost place, or a new item enters the rankings | Reopen its gap. |
| A small-rock set sells for at least 20% more than a loam, and the F5 trial shows loam grows rock (it does: on 2026-12-30 one homeowner's loam grew fresh rock from 1 to 2 days' growth, `rock:20261230:1:2`, [#597](https://github.com/sachamm/KoL/issues/597)) | One loam a day on fresh rock, **before** the harvest: two of each rock instead of one (R4). |
| F3's trial shows that loam raises the mushroom level | Use a dose only when the visit it saves is worth more than the dose (about 25k against 36k–91k while top-ten gaps are open or slabs are wanted). |
| Planned absence, 1–2 missed days | Rock, the default: two or three of each on return (53k or 80k, against 22k–51k of cornucopias and 30k–45k of grass patches). |
| 3–5 missed days | Thanksgarden: 8, 11 or 15 cornucopias, 60k–152k. Rock has turned medium by then (3k–8k). Reprice both rows when the absence is declared. |
| 6 or more missed days | **Tall grass.** Seven patches after six days (about 27k from berries alone, 77k–126k at the low end of the Mu rate), or one hatchling after seven or more (34k without Stoopers, about 105k–150k with them). Rock gives its large rocks, about 31k, and Thanksgarden one megacopia. Plant the rose instead if the Black Thorn campaign is approved and keys are held. |
| Return from an absence | `garden.open` step 1 uses the held crop first. For tall grass: every patch, or the one very tall grass. For a rose: census, fights, items, fountain and chests before any other planting. After Thanksgarden, put its seed packet back in the case by hand; `garden.open` leaves a note. |
| garbo changes `canSwapGarden`, `setupGarden` or `restoreGarden` | Recheck sections 2.1 and 5.1 before the next run. |
| An unowned seed is acquired | Compare it as a day-1 crop: 1 pumpkin; 3 sprouts; 5 skeletons; 3 barley + 3 hops; 3 snow berries + 3 ice harvest. Its one-time unlocks come first: the skeleton garden's Mini-Skulldozer (the egg also sells for about 43k) and the beer garden's Bronzed Tin Can trophy. |
| A snow machine is installed in the workshed ([#548](https://github.com/sachamm/KoL/issues/548)) | It gives nothing for a rock harvest. Any other harvest also gives a snow berry and an ice harvest (about 7.9k), so add that to the other crop's side in the first row. Whether it pays again for every grass patch is unknown. If it does, three fertilized patches a day would be worth about 24k more to the workshed plan. |
| Ascension planned | Set `smm.IR.gardenAscend=<date>` before that day's first run. On that date `garden.open` picks the mushroom at any level and harvests rock (R7, R12); a morning fertilize would block the pick. Claim any tattoo whose pieces are held: the Mushroom Masquerade pieces are quest items and are lost, and the artist quest resets. In the run, the run's own script owns the slot. |

**Before the test night has passed, or if it fails,** an absence crop may cost the standing mushroom. Pick it on the last day before leaving, and count the lost levels against the absence crop.

An absence is declared with `smm.IR.gardenAbsence=<return date>`, set by Sacha. `garden.close` reads it, plants the crop and records it in `smm.IR.gardenHeld`. The date can then expire. No owned crop has a seasonal yield.

## 7. Goals served

**Goal 1, Museum**

- **Unbuyable, first claim:** plump, bulky, giant and free-range mushrooms (5.2).
- **Not sold, but Meat can get them:** the house-sized mushroom, from surplus colossals (5.2.1); four Black Thorn pieces (5.4); and the **bomb of unknown origin**, pasted from a bread mold and a fire of unknown origin (100 Meat).
- **Register.** The target register misses the mushroom sizes, the house and the Black Thorn pieces, because it treats an IoTM's untradeable products as buyable when the IoTM is tradeable. F1 and F5 add them to `data/smm-target-sources.txt`.
- **Thanksgiving shop.** Cornucopias hold cashews, and the travelling salesman sells nine things for one to three cashews each: can opener (7 copies beat tenth place), glass casserole dish (8), potato masher (11), glass pie plate (8), mini-marshmallow dispenser (12), gravy boat (8), turkey blaster (11), stuffing fluffer (29) and bread mold (for six bombs). **Stock comes first:** shop items and cashews already in storage close or shorten some of these gaps (F8, F7 question 2). From zero, the seven unranked items other than the fluffer, plus the bomb, are eight places for about 0.9M at 6.7k a cashew, about 0.23M a point. The mall alone will not do: only two bread molds sold in 14 days. Through cornucopias it costs a third to a half of that: at 7.5k–10k each and 3.43 cashews (section 4), the can opener place is 15k–20k, the bomb 26k–35k and the turkey blaster 72k–96k. Buying waits for F7's question 2, with a price per place. Cornucopias meant for opening are bought and opened in one sitting, before a route pass can deposit them.
- **Cornucopia itself.** It has its own open top-ten place. 797 copies beat tenth place, counted from zero, and our case already holds part of that. The route deposits every cornucopia toward it. Whether to finish the place or sell and open them is part of F7's question 1, so it is paused until then.
- **Rocks.** All nine have a top-ten place. The medium and large ones need 21 / 32 / 43 copies (fruity pebble, bolder boulder, hard rock) and 13 / 19 / 13 (lodestone, molehill mountain, strange stalagmite), from zero. Stock in storage closes much of this. F0 places the cheap ones, and the dearer ones wait for question 1.
- **Buyable but never looked up.** An item with no stored ranking is invisible to the spending portfolio. The gardens have 25:
  - *Rose (11):* black thorn key, black rose pentacle, pressed black garden rose, bed of stone roses, black rose hips extract, wide-eyed cherub statue, giant stonefruit, partial tombstone, black rose pastille, tiny stone harp, statuary chunk. Tenth place is 1 to 11 copies, and all eleven places cost about 0.5M from zero, under 0.1M a point. The portfolio can buy them under its own caps.
  - *Others (14):* marshroom (16 copies beat tenth place, at about 100 Meat each; the Mushroom Masquerade's Halloween drop), house-sized mushroom, mushroom slab (5 copies beat tenth place), homeowner's loam (4), bomb of unknown origin (6), cashew, and the eight unranked shop items.
  - *Pokéfam hatchlings (44, not from the gardens in aftercore):* they belong to the tall grass IoTM. Three or four copies beat tenth place, but most cost 1M or more a place. Look them up. Owned copies follow the rocks' rule (F0 step 5), because most sell for hundreds of thousands. The portfolio treats them like any other item.
  - *Tall grass's own hatchlings (Unspeakachu, Stooper, Disgeist, Bowlet, Cornbeefadon and Mu)* are ranked already. Disgeist, Bowlet and Cornbeefadon hold their top ten. Stooper (15 copies), Unspeakachu (30) and Mu (2) are part of F7's question 1.
- **Looking an item up has a side effect.** Once ranked, the route deposits every copy above the default keep, and never takes one back; the portfolio may also buy it. So hatch the cherub statue **before** its lookup, and set these pauses (F8) **before** theirs:

**Built (#599).** Sacha answered all five questions on 2026-12-25, and the test is in [`smmMuseumPolicy.ash`](../../scripts/smmMuseumPolicy.ash) and `smmSpend.ash`, off until `smm.IR.keepOrSell=true` ([how it works](../collection-objective.md#keep-or-sell-garden-goods)). A pause set by hand still wins, so "takes over" below means: clear the pause. The table's items the questions do not name start as "sell" for both steps.

**When "F7's answer" ends a pause.** Until F7's shared test is live, the route deposits every unpaused copy, past top ten and on toward #1. So before then a "keep" for top ten lowers a full pause to `top10`, followed by F0 step 5's exact deposit, and a "sell" changes nothing. Once the test is live and holds Sacha's starting answers, it takes over from these pauses. An approved shop item keeps its full pause, and so does the cashew, until question 2's purchases are made and the exact count is deposited. Otherwise the portfolio could buy it in the mall at two to three times the price. A paused item can still be sold by hand.

| Item | Pause | Ends |
|---|---|---|
| Groveling gravel, whet stone | full | F7's answer |
| Cashew and the eight unranked shop items (all but bread mold, which is ranked with its top ten held) | full | F7's answer |
| Mushroom slab | full | Mushroom Masquerade claimed or declined; then as F7's question 1 decides |
| Poké-Gro fertilizer | after top ten | F7's answer. If question 5 approves its use, the pause stays for as long as step 5 uses it, or the evening listing would take the drops first |
| Colossal mushroom, Egnaro berry | after top ten | F7's answer |
| Cornucopia | full | F7's answer |
| Immense mushroom | after top ten | Only if F7's question 3 is refused. If it is approved, the pause stays, and F3 uses the copies |
| Lodestone, thanksgiving turkey, Stooper, Unspeakachu, Mu | full | F7's answer |
| Disgeist, Bowlet and Cornbeefadon hatchlings | after top ten | F7's answer |
| The six other rocks (milestone, fruity pebble, bolder boulder, hard rock, molehill mountain, strange stalagmite) | after top ten | F7's answer |
| Statuary chunk | **full** until the cherub statue is hatched, then after top ten | F7's answer |
| Black rose pentacle, pristine piranha seed | after top ten | F7's answer |
| Black thorn key | full | The end of the Black Thorn trial, or of the campaign if it is approved; then after top ten, until F7's answer |
| Pressed black garden rose | after top ten; **full** during the trial and the campaign | F7's answer, or the end of the trial or campaign if one is running |

- **Rocks, fertilizer, colossals:** as F7 decides.
- **Seeds:** each seed packet is displayable, and one copy ties for first in most cases. F1 excludes every seed packet and the rose from the route's deposits, whatever `keepItem` says. The Thanksgarden packet goes into the case by hand (F0) and is taken out by hand when an absence is declared. If it is missing at close, `garden.close` plants rock and leaves a note.

**Goal 2, completionism**

- **Locket.** All five rose monsters can be copied. The hollow-eyed angel statue and giant flamingo statue were photographed on 2026-12-23. The **rose golem, rose garden ghost and rose garden gnome** are missing. In 29 logged day-1 mazes they appeared on 14, 10 and 6 days, so expect about 2, 3 and 5 days. `garden.open` fights them itself until all three are done, and checks `get_locket_monsters()` after each fight. (The piranha plant, moleman and Thanksgolem cannot be copied. "Tall Grass" bugs in the locket list belong to the Shrunken Adventurer path.)
- **Familiar.** The Weeping Cherub Statue hatches from a wide-eyed cherub statue. **Combine 23 statuary chunks when they are on hand**: they would sell for about 49k, but no Meat is spent. Otherwise buy one, which needs a one-time exception from Sacha: its 12.6k average mixes a few dumped lots with ordinary sales at 35k–49k, so the standing ceiling (average plus 10%, about 13.8k) refuses a fair price. Ask for up to 45k. Without an answer, wait for garbo's rose fights to bring the chunks. Its equipment, the tiny stone harp, is about 400 Meat. Every other familiar from the gardens we own is owned.
- **Rose demon.** Grandpa is already rescued (`questS02Monkees=step7`). With breathing gear on, KoLmafia's `grandpa Gulrosa the Black` asks him and stores `demonName15` (F0). Our worker never does it, because it wants step 9 or later and does not put the gear on. F4 fixes that only if the command fails.
- **Tattoos.** All need the Pretentious Artist quest finished, and it is not started. It takes about 11 turns (5 to 16 in six archived ascensions), or some 50k of farming time. Do it soon: it unlocks the Scorched Skeleton tattoo, whose outfit is already owned, and proves the claiming worker. Mushroom Masquerade needs four slabs folded into cap, shield, pants and badge. Immense mushrooms and the giant and bulky picks of 5.2 supply them; bought, four cost about 360k–400k. Fold only when all four slabs are held and the quest is done, then claim at once. The Black Thorn tattoo comes from 5.4.

## 8. Interaction with other slots and selectors

- **IoTM route** ([`smmGardenPlanner.ash`](../../scripts/smmGardenPlanner.ash), [iotm-route.md](../iotm-route.md#one-shared-garden-slot)): the garden executor becomes the only planting owner outside garbo. F1 updates the one-change-per-day statements in iotm-route.md and [collection-objective.md](../collection-objective.md).
- **Rose workers in the route** (`smmIRGenerateMoreGarden`, the Maiden blessing carriers) see a maze only while the rose itself is planted. By default that is never during the route, so `garden.open` calls what it needs directly. They do not see a day pass until F5.
- **garbo:** no change. smmdaily's own Museum guard has twice held a rose planting. If `garboGuarded` is turned on again, it must exempt all garden seeds: it would otherwise refuse them as reserved copies, and five refusals stop garbo.
- **smmdaily** ([daily-script.md](../daily-script.md)): two new tasks and one function (5.1). `garden.close` needs its own condition because the close phase also runs after unfinished runs, sometimes before the day's garbo. The runner's emergency block needs no garden step.
- **Legacy helpers:** `grindMushroomGarden`, `grind_poke_familiar_items` and `dailyDeedsAdv` already defer to the route in unrestricted aftercore.
- **Museum step, `dc` and target register:** as in 5.2 and section 7. F7 changes the shared deposit rule and belongs to the Museum lane. Its sale and spending guards live in the KoLUtils repository.
- **Diet:** no change.
- **Workshed (#548) and correspondence (#550):** no shared mechanics beyond the snow machine row in section 6.

## 9. Risks and how to measure the outcome

| Risk | Mitigation |
|---|---|
| A fresh crop does not start with a day of growth here (R3) | Step 3 reads the plots before harvesting. If a fresh rock garden shows none on a day with no harvest, the sequence harvests the overnight rock first instead, and the rose visit is reviewed. |
| garbo finds an empty maze after our harvest (R3, R9) | The first live check in 5.1. The fallback is that `garden.open` works the whole maze. |
| The mushroom level resets after some swap pattern or overnight (R8) | Spores stay overnight until the test night has passed. The ledger records the size on the page around each visit, not only the preference. One unexplained reset stops the swap, and mushroom stays planted for the route until reviewed. |
| Sacha rejects or delays F7 | Paused copies wait. What can be lost is the holiday market: almost all of gravel's 14-day sales fell on 12-20 and 12-21, and the last sale seen was on 12-23. From about 01-04 our share of its sales may be one copy at a time. F7 therefore asks about gravel and whet stone first. The schedule and the top-ten work do not depend on it. |
| Chest odds or chests per maze are poor | Two passes, a check at day 5, and at most ten passes: 54k, 135k and 270k at risk before any key is bought. |
| Stale rankings | 5.2 refreshes them first, and again before each new gap. |
| garbo changes its garden code | Pinned in section 2.1; the ledger shows a change in rose fights or fertilizer. |
| A run stops halfway | 5.1's table: every case recovers on the next run. |

**Measurement (F2).** A separate garden ledger file, one row per game day, written from `close.report`, which also runs in teardown, by a parser that reads the day's session log (planting lines, zone headers, item lines) and takes sales from the store log, as `smmDailyIncome.ash` does. smmdaily cannot see fights inside garbo any other way. A ledger error is only a note, because `close.report` is a critical task. `garden.close` is registered before `close.spend`. If yesterday has no complete row, the next run rebuilds it from that day's log. Each row has: rocks harvested; fertilizer drops and uses, patches, berries and Mu; and paid fights in tall grass, split at the end of garbo's main run; mushroom action, and size on the page and in the preference before and after; rose monsters offered, fought and photographed, and points by maze age; own swaps and refusals; garden at rollover; c\* and whether a gap was bought that day; and for each output, copies deposited, sold, paused or used, Meat received and, separately, the day's pricegun value.

**Baseline.** The same parser runs over the logs of 2026-11-23..12-23, one day at a time, before F1 goes live. Known from that period: no rock harvests; no fertilizer from fights after garbo on 12-19..12-23.

**Acceptance after 14 live days:**

- The crop chosen by section 6's first row harvested on at least 13 days. For rock, that means one of each small rock each time.
- Every paid fight after `garden.open` fought in tall grass, except during rose or mushroom visits.
- On each day with at least 60 paid event fights in tall grass, one fertilizer or more. Two such days without one withdraw the estimate.
- The mushroom visited every day with no unexplained level reset. A day whose gate failed counts as a miss, with its reason.
- Every pick follows 5.2's level table for that day's gaps and slab count. Every open-gap size picked or reached by a breakdown went into the case. Each colossal and immense is accounted for as held, sold, broken down or deposited.
- The day's rose fights did not fall below the baseline of two a day.
- Deposits, sales and Meat are reported separately, and no value is called Meat unless it was received.

**Completionism acceptance:** all three rose monsters photographed within 14 rose visits (the gnome alone has about a 96% chance), otherwise review; the Weeping Cherub Statue and its harp owned; `demonName15` set, or Grandpa's reply recorded; Scorched Skeleton, then Mushroom Masquerade, on the tattoo page.

## 10. Follow-up implementation issues

Each is filed as its own issue and linked from #549. Live runs need the usual account ownership.

- **F8** ([#590](https://github.com/sachamm/KoL/issues/590)). **Museum pause (first, small).** `smm.IR.museumPause.<item ID>` with two levels. [#579](https://github.com/sachamm/KoL/issues/579) wants a setting for items the spending step must not buy. Build one setting for both, with `buy` as a third level that blocks purchases only. `all`: the route and the spending step do not deposit the item, and the portfolio neither buys nor lists it. `top10`: the same, but only once the case holds top ten. Owned copies still count as stock and can still be used. `keepItem` cannot do this job: it hides held copies, so the portfolio would buy the same gap again and again. Set the pauses in section 7's table, with `keepItem` 0 for the consumed ones (the default keep of 1 would refuse the last key), then look those items up. Take down our own shop's listings of a fully paused item (`shop take all <item>`), unless Sacha listed them by hand. Shop items in storage then follow F0 step 5's rule. Tests: a fully paused item with stock and an open gap gives no deposit, purchase or listing; a `top10` item stops at top ten; a paused item can still be listed by hand and is not deposited while `museumSell` is set; a "keep" answer before F7's test is live stops at top ten; a chest worker can use a paused key when exactly one is held.
- **F9** ([#591](https://github.com/sachamm/KoL/issues/591)). *Closed 2026-12-29: code merged (#658), repair Lists 1–3a completed 2026-12-25, optional List 3b bulk deposit declined.* **Count only what is in the case (small, after F8).** The Museum stock count includes the closet and storage, but the deposit and listing steps move only what is in the inventory. So the spending step buys what is missing after counting stored copies, deposits only what it bought, and leaves the place open. That happened with bolder boulders on 2026-12-23. State the fix by its result: **after a whole gap is bought, the case itself holds the milestone.** The operating keep is met from closet and storage copies first, and c\* is recorded only once the case has the place. (A single stored copy counts as nothing today, yet the deposit still holds one back. That fits the purchase of 12-23 that set c\* to 3.58M and ended one copy short.) Listings may use stored surplus. This is not a sweep of storage into the case.

  Then repair the past once: 20 of the 64 purchases that set c\* from 12-10 to 12-23 left the case short, and the portfolio no longer sees those gaps. List the ranked, unpaused items it bought whose case plus loose copies would reach the milestone, and close them with exact counts. Items whose stored copies alone reach a place, outside the garden, need a separate look.

  The `dc` transfer helper must first move to a shared file, because `dc.ash` imports `smmSpend.ash`. Tests: a gap covered partly from storage is closed in the case; with a keep of 1 and one copy in storage, a bought gap reaches top ten; a paused item stays in storage.
- **F0** ([#592](https://github.com/sachamm/KoL/issues/592)). **One-off account steps, no code.** In this order:
  1. `grandpa Gulrosa the Black` with breathing gear on.
  2. The cherub statue: combine 23 chunks if on hand, otherwise ask Sacha for the one-time price exception (section 7). Hatch it at once. Buy its harp.
  3. `dc refresh` for the six mushroom sizes, the house, the bomb, loam, the marshroom, the 44 hatchlings, and the seven rose products without a pause. First move spare hatchlings from the inventory to storage, or the route would deposit them once they are ranked. The paused items wait for F8.
  4. `keepItem` 0 and `dc addall` for free-range, plump, bulky and giant mushrooms, the house and the Thanksgarden packet, but **no hatchlings**. **Not immense mushrooms** (5.2): leave them in storage, where the route does not deposit them.
  5. **Garden products in storage.** For every displayable product of the five gardens, the 44 hatchlings included, compare the case plus loose copies with a fresh top-ten threshold. Where they reach it, and the copies missing from the case are worth less than about 44k (half the steady c\*), pull and deposit **exactly** that many (`pull <n> <item>`, then `display put <n> <item>`). `dc addall` would lock up spare copies for good. Set `keepItem` 0 where the threshold is only just reached. Besides the rocks, check the marshroom (16), mushroom whiskey (12 copies beat tenth place), candied sweet potatoes (12), green bean casserole (12), leftovers (240), leftovers sandwich (92), and raw green beans (193), turkey (333), mincemeat (324) and bread (229). The last nine places are worth about 0.12M together. An item with a pause waits for F8. Leave gravel, whet stone and any dearer one for F7's question 1.
  6. Until F8 ships, `keepItem` 9999 for the colossal only. It sells too rarely for the portfolio to buy, so the hold is safe there.
  7. Check that the Thanksgiving shop opens, with a cashew already held. Buy nothing yet.
- **F1** ([#593](https://github.com/sachamm/KoL/issues/593)). **Garden schedule.** `smmGardenNextStep`, the executor, the two tasks and `smmGardenEnsureGrass()`, the shared combat setup with interrupted-route repair, a small maze census in one daily property, state and swap cap (5.1), garbo's two rose settings, rock harvest without `smmIRGardenShouldPick`, absence and ascension settings, seeds excluded from route deposits, planner changes (5.5), doc updates. It includes **5.2's level rule** as a pure function of level and open gaps, because the old rule reads a horizon that is not set before the route runs and would pick every day. New `tests/ash/smmGardenPlannerTest.ash`, added to `ASH_TESTS` in `tests/smmdaily-tests.sh`, with a seam for planting and reading the garden. Cases: rock planted or not; already harvested; ages 1, 2, 3, 4 and 7 with a Museum gap; gate failed; low HP with healing available, and without; garbo left another garden; cap reached; unconfirmed swap leaves the day complete; a rock set worth less than one fertilizer, with question 5 approved, refused and stopped; standing grass with one patch (left for step 5, after the rose), two and three patches, with `garden.open` run and missed; the plant fights with tearaway pants owned and not owned; held crop, held tall grass (seven patches, and very tall), held rose and leftover rose; `garden.open` missed with rock planted, and with a held Thanksgarden; every line of 5.2's level rules, with breakdowns off and on, at levels 3, 4, 5, 6, 10 and 11, with plump and bulky both open (breakdowns off, level 3: pick), with the only colossal listed in our shop, with the slab count just below and at the number wanted, with the tattoo claimed, four pieces folded and one slab held (not covered), with the tattoo unclaimed, the slab's top ten given up, some slabs displayed and fewer than four loose (not covered), and with a colossal and a spare held or not, run before any route pass; a stale route lock with saved settings (the user's settings come back); spores planted with the visit owed (the route offers no garden action); preference 4 with a page showing level 1; preference 11 with a page showing immense (fertilize, no pick); test night not yet passed (close plants spores), passed and failed, compared with the level after the previous day's visit and stored in a setting that survives rollover; close phase with garbo unfinished, with `goodnight` done, past last call, after an exhausted critical task, and under the capacity lock. Task order and mapping tests and the task table in daily-script.md change too. Includes the first live check and the register lines for the mushroom sizes and the house.
- **F2** ([#594](https://github.com/sachamm/KoL/issues/594)). **Garden ledger.** The parser, ledger file, baseline and 14-day report (section 9), tested on a trimmed, anonymised log. Ships with F1, so the first change is measured.
- **F3** ([#595](https://github.com/sachamm/KoL/issues/595)). **Mushroom stock.** First, one homeowner's loam dose at level 1 to 3, with the size read from the page before and after, because KoLmafia's count does not include loam. Ranking refresh before each gap, deposits from storage and closet through the shared transfer helper (F9), and, once F7 is decided, the 5.2.1 listing rule (one colossal at the recent sale price, without the portfolio's steady-market check), the slab order and a breakdown worker that uses one mushroom at a time and stops at the wanted size. It runs inside step 4 of `garden.open`, right after the pick, and switches on through `smm.IR.mushroomBreakdown`. Tests: with giant and bulky both open, an immense stops at bulky while slabs are wanted and at giant once they are covered; with no gap open it stops at bulky while bulky's #1 is open; a colossal is listed with two sales in 14 days; a breakdown with an unexpected result stops the worker; nothing is broken down before question 3 is approved.
- **F4** ([#596](https://github.com/sachamm/KoL/issues/596)). **Rose locket visits.** Wear the locket for step 2's fight and confirm the photograph (the ghost is immune to physical damage, so use spells or elemental damage); the Grandpa worker fix if F0's command fails; the golem's drop, which KoLmafia's data names as the wrong key, so our valuation prices it at nothing; the garden rows in [iotm-completion-audit.md](../iotm-completion-audit.md), which now lists the garden as done. Needs F8, because a new drop triggers its own ranking lookup.
- **F5** ([#597](https://github.com/sachamm/KoL/issues/597)). **Grown rose maze.** Day-pass detection, census history by age, trial and proposal (5.4); chest value with Museum progress; working an absence rose; register lines for the Black Thorn pieces; loam trials, one dose each, bought just before use, on fresh rock before the harvest; statuary chunks valued at their best use (three make a partial tombstone worth more than the chunks). Check: the trial's second pass and any held key are still there on day two, and the campaign's keys and passes when a chest opens. *2026-12-30: the rock loam trial passed (`1 -> 2`); the continued day-pass maze trial is under way.*
- **F6** ([#598](https://github.com/sachamm/KoL/issues/598)). *Closed 2026-12-29: both the Scorched Skeleton and Mushroom Masquerade tattoos completed and verified.* **Tattoos.** (a) Soon: the Pretentious Artist quest and the Scorched Skeleton tattoo. (b) Later: four slabs, from breakdowns first, the rest under a budget Sacha sets and bought over several weeks because few sell; then fold and claim in one sitting.
- **F7** ([#599](https://github.com/sachamm/KoL/issues/599)). *Closed 2026-12-29: all five questions answered 2026-12-25; keep-or-sell policy merged (#687, #693) and live-verified.* **Museum policy decision (Sacha).** Answered 2026-12-25: (1) top ten kept at any price, except Mu and Stooper; gravel and whet stone displayed; (2) shop places from owned stock only; (3) breakdowns yes, colossals for the house no; (4) yes; (5) yes, 400 patches. Built as described in section 7. As proposed: a **keep-or-sell** test for **the items in section 7's pause table only**. Every other item keeps today's rule. Extending the test needs its own dry run and approval.
  - **Test.** Keep an item only while its next step (top ten or #1) costs no more than half the steady c\*. The cost is every copy still missing from the case at its sale price, copies we already hold included, since those could be sold instead.
  - **Starting answer:** Sacha's answers to the questions below. After that, an answer changes only when the test has given the new result on **three buying days in a row**. A shop place approved under question 2 is a keep, whatever the test says. Every step toward #1, and every paused item the questions do not name, starts as "sell". An untradeable item is always a keep, **except immense mushrooms while question 3 is open or approved**: they stay paused, because a deposit would use up the stock for breakdowns.
  - **Keep:** deposit up to that step and no further. For copies in storage or the closet, repeat F0 step 5's exact deposit.
  - **Sell:** **never deposited automatically**, because a deposit cannot be undone. The portfolio lists copies within our market share (`smmListingQuantity`, as reworked in [#546](https://github.com/sachamm/KoL/issues/546)), and the item has no Museum hold (`smm.IR.museumHold.<id>`), which would block the listing. Copies that do not sell stay loose. The day's report names every item with more than 180 days of expected sales on hand, or with copies too rarely sold to list, so that Sacha can list or place them by hand.
  - **The portfolio's purchases do not use the test.** It keeps its order, budget and caps, never skips a gap for its cost, and deposits what it buys in the same pass. The one exception is an item marked "sell" while we hold loose copies, have some listed or sold some in the last 14 days. With none of these, it may buy the whole gap, and it deposits exactly the copies it bought.
  - **Paired change in KoLUtils:** the sale and spending guards (`smmMuseumSaleQuantity`, `smmMuseumReservedCopies`).
  - **Tests:** an item outside the table behaves as today; a gap above half the steady c\* is bought and deposited in the same pass, and the steady c\* can rise; a "sell" item is never deposited, whether its sales are steady, bunched on one day, rare or unknown; it is listed when the market is steady, even if its hold was set, and named in the report when not; one dear buying day changes no answer; a "keep" stops at the kept step; with question 3 approved, no immense mushroom is deposited past top ten; a "sell" item with loose copies is not bought, and one without any is bought and deposited in full; an item no question names starts as "sell"; an approved shop item is deposited, not listed; fertilizer in use on the grass is neither listed nor deposited.

  Questions:
  1. Does the test also cover **top ten**, or is top ten kept at any price? The answer applies only to the items below. (Extended to every item, it would change more than half of the item types the route deposited from 12-10 to 12-23, so that would be a separate decision.) From the logged values of 12-10 to 12-23 the steady c\* is about **87k**, so the test keeps a copy only if the next step costs under about 44k. **That can flip:** two more buying days like 12-21 and 12-23 would lift the median to about 2.8M, and the limit to 1.4M.

     | Top-ten place | From zero | At 87k | At 2.8M |
     |---|---|---|---|
     | Gravel | 1.14M at the holiday price | sell while the market takes it | keep |
     | Whet stone | 563k | sell | keep |
     | Lodestone | 356k | sell unless the case is nearly there | keep |
     | Cornucopia | 797 copies; our gap is smaller | sell or open | keep if the gap is under 1.4M |
     | Mushroom slab | about 450k | sell (four are still used for the tattoo) | keep |
     | Unspeakachu | about 230k | sell | keep |
     | Stooper | 8M–15M | sell | sell |
     | Mu | tens of millions | sell | sell |
     | Cashew | 148 copies, 0.8M–1.0M | spend (question 2) or sell | keep, after question 2's purchases |
     | Thanksgiving turkey | about 170k | sell | keep |
     | The six other rocks | under 50k each | keep | keep |

     Stock in storage counts, so for gravel and whet stone this is mostly a **one-time choice: display the copies we hold, or sell them**. Once those places are filled, or given up, the daily rocks are sold on either answer, because #1 is thousands of gravel away. Colossals are sold on either answer too, and so is fertilizer unless question 5 puts it to use. If top ten is kept at any price, Mu is by far the largest bill, then Stooper. Sacha gets the counts privately.

     **Please answer for gravel and whet stone first, as soon as possible.** They can be answered alone. Gravel's rush may already be over, so a sale is no longer sure.
     - "Sell": once F8's pause is live for the rock (without it, the spending step could buy the listed copies back), Sacha lists copies by hand (`shop put using storage <n> <item> @ <price>`), and the pause stays. Gravel that has not sold by about 2027-01-04 goes to the top-ten place, but **only if the case plus the unsold copies still reach it**. Otherwise the pause stays and Sacha is asked again. The private note says how many of each he can sell before the place is lost. Whet stone sold steadily before the rush, so it can wait.
     - "Display": deposit the exact count as in F0 step 5, then set the pause to `top10`.
  2. Which **Thanksgiving shop** places to fill? Use owned shop items and cashews first, copies listed in our own mall shop included, then buy the rest from a per-item price table at 3.43 cashews a cornucopia, with an owned cashew priced at its sale value. Set `keepItem` 0 for those approved, since six are equipment and the bomb keeps one back too.
  3. May larger mushrooms be **used up** (broken down one size at a time), stopping at a size we want? This covers held immense mushrooms, giant and bulky grown through immense, surplus immense picks, and colossals that do not sell. The Museum guard refuses today. Also: should colossals be grown for the house's top ten (about 217k a house, 870k for the place)? Recommended: yes to the first, no to the second (it would pass only at a steady c\* above 1.74M). Record the approval with `smm.IR.museumSpend.<id>` for the larger sizes.
  4. May the spending step own the steady c\*, as the median of the last seven buying days?
  5. May the daily **fertilizer be used on the grass** instead of sold (section 4)? It gives up about 45k a day in sure sales for a likely higher but very uneven return: at the logged rate, a Mu about every four months. **What a bad result costs:** each patch without a Mu gives up about 11k. Recommended: yes for the three daily drops, buying none, with a stake of **400 patches** (about 4.4M over four to five months, and a 35% chance of no Mu even at the logged rate). A full test would take about 1,100 patches, a year and 12M. And is the first Mu sold or displayed? Recommended: sold, by hand, with Sacha choosing the price, because recent sales ran from 10M to 45M and the portfolio lists nothing that sells so rarely. The ledger reports a Mu when one drops. Approval is recorded with `smm.IR.museumSpend.<id>`, and F1's step 5 gains the use once it is given.

  Section 7 says when each answer ends a pause. If selling is approved, also lower the buy map's keep for fertilizer (200, unless question 5 puts it to use), and cornucopia (100), which would otherwise block every listing below that number.

**Order:** F0, F8 and F7's questions now, with F9 and F6(a). Then F1 with F2, F4, F3, F5, F6(b). Steps that need Sacha's money or policy: F0's statue, if it must be bought (up to 45k, a price exception), F5's trial and proposal, F6(b)'s budget and F7.

## 11. Sources

KoL wiki (wiki.kingdomofloathing.com; kol.coldfront.net now redirects there), read 2026-12-24:

- [Garden](https://wiki.kingdomofloathing.com/Garden)
- [Your Mushroom Garden](https://wiki.kingdomofloathing.com/Your_Mushroom_Garden), [The Mushy Center](https://wiki.kingdomofloathing.com/The_Mushy_Center), [Piranha plant](https://wiki.kingdomofloathing.com/Piranha_plant), [Colossal free-range mushroom](https://wiki.kingdomofloathing.com/Colossal_free-range_mushroom), [Mushroom slab](https://wiki.kingdomofloathing.com/Mushroom_slab)
- [A Thanksgarden](https://wiki.kingdomofloathing.com/A_Thanksgarden), [Cornucopia](https://wiki.kingdomofloathing.com/Cornucopia), [Megacopia](https://wiki.kingdomofloathing.com/Megacopia)
- [Tall Grass](https://wiki.kingdomofloathing.com/Tall_Grass), [Poké-Gro fertilizer](https://wiki.kingdomofloathing.com/Pok%C3%A9-Gro_fertilizer)
- [Your Rock Garden](https://wiki.kingdomofloathing.com/Your_Rock_Garden), [Groveling gravel](https://wiki.kingdomofloathing.com/Groveling_gravel), [Molehill mountain](https://wiki.kingdomofloathing.com/Molehill_mountain), [Lodestone](https://wiki.kingdomofloathing.com/Lodestone)
- [Black rosebud](https://wiki.kingdomofloathing.com/Black_rosebud), [Black garden rose](https://wiki.kingdomofloathing.com/Black_garden_rose), [The Black Rose Garden](https://wiki.kingdomofloathing.com/The_Black_Rose_Garden), [Rose golem](https://wiki.kingdomofloathing.com/Rose_golem), [Rose garden ghost](https://wiki.kingdomofloathing.com/Rose_garden_ghost), [Pressed black garden rose](https://wiki.kingdomofloathing.com/Pressed_black_garden_rose), [Black Rose Garden Puzzle](https://wiki.kingdomofloathing.com/Black_Rose_Garden_Puzzle)

KoLmafia source and data (kolmafia/kolmafia `main`; the installed r29557 jar matches for the data files):

- [CampgroundRequest.java](https://github.com/kolmafia/kolmafia/blob/main/src/main/java/net/sourceforge/kolmafia/request/CampgroundRequest.java)
- [ChoiceControl.java](https://github.com/kolmafia/kolmafia/blob/main/src/main/java/net/sourceforge/kolmafia/session/ChoiceControl.java)
- [test_campground_black_rose_garden.html](https://github.com/kolmafia/kolmafia/blob/main/src/test/root/request/test_campground_black_rose_garden.html), [test_choice_rosegarden_disabled.html](https://github.com/kolmafia/kolmafia/blob/main/src/test/root/request/test_choice_rosegarden_disabled.html)
- [items.txt](https://github.com/kolmafia/kolmafia/blob/main/src/main/resources/data/items.txt), [defaults.txt](https://github.com/kolmafia/kolmafia/blob/main/src/main/resources/data/defaults.txt), [monsters.txt](https://github.com/kolmafia/kolmafia/blob/main/src/main/resources/data/monsters.txt), [outfits.txt](https://github.com/kolmafia/kolmafia/blob/main/src/main/resources/data/outfits.txt)

garbo (loathers/garbage-collector @ `bb3bf55`, 2026-12-24):

- [resources/garden.ts](https://github.com/loathers/garbage-collector/blob/bb3bf55/packages/garbo/src/resources/garden.ts)
- [tasks/freeFight/index.ts](https://github.com/loathers/garbage-collector/blob/bb3bf55/packages/garbo/src/tasks/freeFight/index.ts)
- [tasks/dailyItems.ts](https://github.com/loathers/garbage-collector/blob/bb3bf55/packages/garbo/src/tasks/dailyItems.ts)
- [fights.ts](https://github.com/loathers/garbage-collector/blob/bb3bf55/packages/garbo/src/fights.ts)

Prices and Museum data:

- Prices: [pricegun](https://pricegun.loathers.net) (`/api/<item id>`), pulled 2026-12-24. The time-weighted average method is described in [loathers/pricegun](https://github.com/loathers/pricegun).
- Museum thresholds: the shared ranking store (`data/smm-museum-ranks-<player id>.txt`), entries dated 2026-11-23..27, and [museum.loathers.net](https://museum.loathers.net) item pages read 2026-12-24 for the leaders, the Black Thorn pieces and the house-sized mushroom. Refresh before acting.

Account evidence: KoLmafia session logs 2026-11-23..12-23, the archived session logs of 2016 to 2026-11-19, the 2026-12-05 state capture, the 2026-12-23 completion read and the current preferences. All stay outside Git (see [game-state.md](../game-state.md)); the plan quotes only behaviour, never holdings.

The research digest with every fact and URL is [garden-council/sources.md](garden-council/sources.md).
