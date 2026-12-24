# Garden slot: research digest (2026-12-24)

These are the sourced facts behind [the garden slot plan](../garden.md). A research subagent gathered them on 2026-12-24. Corrections made since then are included.

- **Wiki pages** were read through `api.php` on wiki.kingdomofloathing.com. The site refused later automated requests (403), so facts found missing afterwards were checked in KoLmafia, garbo and libram source instead. kol.coldfront.net now redirects there.
- **Game code** is kolmafia/kolmafia `main`. **garbo** is loathers/garbage-collector at `bb3bf55`.
- **Prices** are from pricegun.loathers.net, pulled 2026-12-24.
- Tradeability comes from KoLmafia [items.txt](https://github.com/kolmafia/kolmafia/blob/main/src/main/resources/data/items.txt), where the access field `t` means tradeable.
- **UNVERIFIED** marks a claim no source settles.

The account evidence (session logs, state capture, completion read) is summarised separately in [account-evidence.md](account-evidence.md).

## 1. Mushroom garden (Better Shrooms and Gardens catalog, March 2020 IoTM)

**Growth.** The garden does not grow on its own. Each day you fight a piranha plant, then fertilize or pick. Picking restarts growth at stage 1.
- If you never visit, it never grows. Fertilizing and picking are mutually exclusive, and you get one interaction a day ("No More Shroom at the Inn").
- [Your_Mushroom_Garden](https://wiki.kingdomofloathing.com/Your_Mushroom_Garden)

**The piranha plant**
- Free fight in an adv.php zone. It needs at least 1 adventure, cannot be fought while falling-down drunk, and a wanderer can show up first. Non-Plumbers get 1 fight a day, Plumbers 5. [Your_Mushroom_Garden](https://wiki.kingdomofloathing.com/Your_Mushroom_Garden)
- It cannot miss, takes no adventure, and always triggers Secret Eye. [Piranha_plant](https://wiki.kingdomofloathing.com/Piranha_plant)
- **Piranha pollen** drops 100% and gives 20 turns of Piranha Power. [Piranha_pollen](https://wiki.kingdomofloathing.com/Piranha_pollen)
- **Pristine piranha seed** drops at an unknown rate and grows the Piranha Plant familiar. [Pristine_piranha_seed](https://wiki.kingdomofloathing.com/Pristine_piranha_seed)
- KoLmafia's `monsters.txt` marks the piranha plant `NOCOPY`.

**The Mushy Center (choice 1410):** option 1 fertilizes, option 2 picks. [The_Mushy_Center](https://wiki.kingdomofloathing.com/The_Mushy_Center)

**Crop levels.** KoLmafia caps the level at 11: fertilize does `increment("mushroomGardenCropLevel",1,11)` and pick sets it back to 1 ([ChoiceControl.java, case 1410](https://github.com/kolmafia/kolmafia/blob/main/src/main/java/net/sourceforge/kolmafia/session/ChoiceControl.java)). The mapping is in `Mushroom.toString` in [CampgroundRequest.java](https://github.com/kolmafia/kolmafia/blob/main/src/main/java/net/sourceforge/kolmafia/request/CampgroundRequest.java). The breakdown column is from [Your_Mushroom_Garden](https://wiki.kingdomofloathing.com/Your_Mushroom_Garden), and the colossal page itself says "eleventh(?) day" ([Colossal_free-range_mushroom](https://wiki.kingdomofloathing.com/Colossal_free-range_mushroom)).

| Level | Mushroom | Fully broken down |
|---|---|---|
| 1 | free-range | 3 filet |
| 2 | plump | 6 filet |
| 3 | bulky | 9 filet |
| 4 | giant | 9 filet + 1 slab |
| 5–10 | immense | 9 filet + 2 slab |
| 11+ | colossal | 9 filet + 2 slab + house-sized mushroom |

**Breaking down one use at a time.** Each use goes down one size. The steps add up to the last column above.

| Use one | You get | Source |
|---|---|---|
| Colossal | house-sized mushroom + immense | archived session log, 2022-06-10 |
| Immense | slab + giant | wiki *Campground patch strategy* (saved copy); check on first use |
| Giant | slab + bulky | the same |
| Bulky | 3 filets + plump | the same |
| Plump | 3 filets + free-range | archived session logs, 2020 to 2022 |
| Free-range | 3 filets | archived session logs |

**What the products do**
- **Mushroom filet:** food worth 2–3 adventures. It also makes mushroom tea and whiskey. [Mushroom_filet](https://wiki.kingdomofloathing.com/Mushroom_filet)
- **Mushroom slab:** folds into the mushroom cap (+5 adv, +5 PvP fights, +25 ML), shield, pants or badge. [Mushroom_slab](https://wiki.kingdomofloathing.com/Mushroom_slab)
- **House-sized mushroom:** campground housing, base 140 HP / 70 MP. [House-sized_mushroom](https://wiki.kingdomofloathing.com/House-sized_mushroom)

**Tradeability.** Only the colossal mushroom and the slab are tradeable. Free-range to immense mushrooms and the house are not. Colossals were untradeable before 2020-04-05. [items.txt](https://github.com/kolmafia/kolmafia/blob/main/src/main/resources/data/items.txt)

**Persistence**
- Fertile, unpicked mushrooms reset on ascension. [Your_Mushroom_Garden](https://wiki.kingdomofloathing.com/Your_Mushroom_Garden)
- KoLmafia marks `mushroomGardenCropLevel` as `roa`. [defaults.txt](https://github.com/kolmafia/kolmafia/blob/main/src/main/resources/data/defaults.txt)
- **UNVERIFIED:** no wiki source says whether the crop level survives planting another garden and replanting spores. (Account evidence says it does; see account-evidence.md.)

**garbo**
- Its "Mushroom garden" free-fight task plants spores if held, fights the piranha plant, and replants tall grass. [freeFight/index.ts ~L333](https://github.com/loathers/garbage-collector/blob/bb3bf55/packages/garbo/src/tasks/freeFight/index.ts)
- A second task uses the piranha plant for Portscan + Macrometeorite.

## 2. Thanksgarden

**Yield.** Days 1–6 give 1 / 3 / 5 / 8 / 11 / 15 cornucopias, and day 7 and later give 1 megacopia. [A_Thanksgarden](https://wiki.kingdomofloathing.com/A_Thanksgarden); KoLmafia crop list in [CampgroundRequest.java](https://github.com/kolmafia/kolmafia/blob/main/src/main/java/net/sourceforge/kolmafia/request/CampgroundRequest.java).
- **Cornucopia:** 7 items, 2–5 of them cashews, the rest raw Thanksgiving foods. In our archived logs 429 opened gave 3.43 cashews each. [Cornucopia](https://wiki.kingdomofloathing.com/Cornucopia)
- **Megacopia:** using it starts a Thanksgolem fight. [Megacopia](https://wiki.kingdomofloathing.com/Megacopia)
- **Thanksgolem:** a boss, scaling. It drops 6 leftovers and a giant pilgrim hat. Whether the fight is free is UNVERIFIED. `monsters.txt` marks it `BOSS NOCOPY`. [Thanksgolem](https://wiki.kingdomofloathing.com/Thanksgolem)
- **Tradeability:** cornucopias and megacopias are tradeable; the seed packet is not.
- **Cashew shop** (KoLmafia `shoprows.txt` 899–907, prices in cashews): can opener 1, glass casserole dish 1, potato masher 1, glass pie plate 2, mini-marshmallow dispenser 2, bread mold 2, gravy boat 3, turkey blaster 3, stuffing fluffer 3. The cashew averages 5,246 on pricegun (2026-12-24), latest sales 6,666.
- **Bomb of unknown origin** (9188, untradeable): bread mold pasted to a fire of unknown origin (`concoctions.txt`). Six beat tenth place on museum.loathers.net.

## 3. Tall grass (Pokéfam Guide, March 2018 IoTM)

**Growth.** One patch a day, up to 7, harvested one at a time. On day 8 the patch becomes Very Tall Grass and stops growing. [Tall_Grass](https://wiki.kingdomofloathing.com/Tall_Grass)

**Patches outside Pocket Familiars** give one of:
- amulet coin, luck incense, muscle band, razor fang, shell bell or smoke ball (quest items);
- one of 8 Pokéberries;
- very rarely, the Mu hatchling. [Tall_Grass](https://wiki.kingdomofloathing.com/Tall_Grass), [Mu](https://wiki.kingdomofloathing.com/Mu)

**Very tall grass** gives one of the Unspeakachu, Stooper, Disgeist, Bowlet or Cornbeefadon hatchlings, which resets growth to 0. A Mu found there costs only 1 growth.

**Poké-Gro fertilizer** [Poké-Gro_fertilizer](https://wiki.kingdomofloathing.com/Pok%C3%A9-Gro_fertilizer)
- Drops up to 3 times a day after any combat while Tall Grass is installed, even a lost one. (Our logs show drops only against turn-spending fights; see account-evidence.md.)
- Using one adds 1 growth. It is not used up on Very Tall Grass or on another garden.
- One growth is one patch, and use and harvest can be repeated on the same day (archived logs; see account-evidence.md).
- It is tradeable.

**garbo** ([resources/garden.ts](https://github.com/loathers/garbage-collector/blob/bb3bf55/packages/garbo/src/resources/garden.ts))
- `setupGarden` harvests a starting garden that is neither grass nor mushroom, then plants tall grass.
- It replants grass after its mushroom and rose tasks.

**Not found.** KoLmafia's Daily Deeds has no "garden familiar item" deed. The only garden entry is the piranha plant counter. [DailyDeedsPanel.java](https://github.com/kolmafia/kolmafia/blob/main/src/main/java/net/sourceforge/kolmafia/swingui/panel/DailyDeedsPanel.java). (The repo's `deeds` task names its own check after the tall grass familiar items.)

## 4. Rock garden (Rock Garden Guide, January 2023 IoTM)

**Plots.** Three plots grow on their own, each harvested separately (`rgarden1`/`rgarden2`/`rgarden3`). [Your_Rock_Garden](https://wiki.kingdomofloathing.com/Your_Rock_Garden), [CampgroundRequest.java findRockGarden](https://github.com/kolmafia/kolmafia/blob/main/src/main/java/net/sourceforge/kolmafia/request/CampgroundRequest.java)

| Days | Plot 1 | Plot 2 | Plot 3 |
|---|---|---|---|
| 1–3 | 1–3 groveling gravel | 1–3 milestone | 1–3 whet stone |
| 4–6 | 1–3 fruity pebble | 1–3 bolder boulder | 1–3 hard rock |
| 7 (max) | lodestone | molehill mountain | strange stalagmite |

**What each rock does**
- **Groveling gravel:** combat item; insta-kill, free fight, not on bosses. [Groveling_gravel](https://wiki.kingdomofloathing.com/Groveling_gravel)
- **Milestone:** +5% desert exploration, or stats once the desert is done. [Milestone](https://wiki.kingdomofloathing.com/Milestone)
- **Whet stone:** +1 adventure from your next food. [Whet_stone](https://wiki.kingdomofloathing.com/Whet_stone)
- **Fruity pebble:** spleen item, 30 turns of All Rainbow-y. [Fruity_pebble](https://wiki.kingdomofloathing.com/Fruity_pebble)
- **Bolder boulder:** delevels the next enemies. [Bolder_boulder](https://wiki.kingdomofloathing.com/Bolder_boulder)
- **Hard rock:** doubles stats from your next booze. [Hard_rock](https://wiki.kingdomofloathing.com/Hard_rock)
- **Lodestone:** reusable; once a day, 5 turns of Loded. [Lodestone](https://wiki.kingdomofloathing.com/Lodestone)
- **Molehill mountain:** reusable; once a day, a free moleman fight. It works drunk or at 0 adventures, the moleman cannot be copied, and a second mountain gives no second fight. [Molehill_mountain](https://wiki.kingdomofloathing.com/Molehill_mountain), [Moleman](https://wiki.kingdomofloathing.com/Moleman)
- **Strange stalagmite:** reusable; once a day, substats. [Strange_Stalagmite(s)](https://wiki.kingdomofloathing.com/Strange_Stalagmite(s))

**Notes**
- The day-7 rocks are reusable, so one of each is enough.
- Every rock is tradeable.
- garbo uses the lodestone and molehill daily. [dailyItems.ts L590](https://github.com/loathers/garbage-collector/blob/bb3bf55/packages/garbo/src/tasks/dailyItems.ts), [freeFight/index.ts L632](https://github.com/loathers/garbage-collector/blob/bb3bf55/packages/garbo/src/tasks/freeFight/index.ts)

## 5. Black Rose Garden (black rosebud, October 2026 IoTM)

**Items**
- The black rosebud was sold in Mr. Store from 2026-10-01 to 11-03. Using it gives the black garden rose. [Black_rosebud](https://wiki.kingdomofloathing.com/Black_rosebud)
- The black garden rose is not tradeable. The rosebud and the pressed rose are.

**Planting and replanting.** Planting the rose fills the garden slot and returns the previous seed packet. Replanting another garden returns the rose ("the whole maze collapses into it"), so the rose is not used up. [Black_garden_rose](https://wiki.kingdomofloathing.com/Black_garden_rose)

**The maze** ([The_Black_Rose_Garden](https://wiki.kingdomofloathing.com/The_Black_Rose_Garden))
- A first-person maze that grows each day (or with homeowner's loam) and reaches maximum size after 10 days.
- Contents:
  - five monster types: rose golem, giant flamingo statue, rose garden gnome, hollow-eyed angel statue, rose garden ghost;
  - the black rose bowl, black garden rosé and clove incense;
  - the Blood Fountain;
  - a locked chest opened by a black thorn key, holding a Black Thorn Ensemble piece or a pressed black garden rose;
  - plaques for the puzzle.
- Monsters and loot reappear in the same places every day.
- Fights take no adventure but cannot start at 0 adventures or while falling-down drunk. The maze is a noncombat page, not a zone, so chaining effects fail.

**Drops**
- Rose golem: black thorn key, effectively 5%; item drop does not help. [Rose_golem](https://wiki.kingdomofloathing.com/Rose_golem)
- Rose garden ghost: black rose pentacle, 5%, not before day 4 of an ascension. [Rose_garden_ghost](https://wiki.kingdomofloathing.com/Rose_garden_ghost)
- The three statues: statuary chunk, 30%. [Giant_flamingo_statue](https://wiki.kingdomofloathing.com/Giant_flamingo_statue)
- KoLmafia's `monsters.txt` gives none of the five a `NOCOPY` flag.

**Loot**
- Black rose bowl: food worth 8–10 adventures. [Black_rose_bowl](https://wiki.kingdomofloathing.com/Black_rose_bowl)
- Black garden rosé: booze worth 8–10 adventures. [Black_garden_rosé](https://wiki.kingdomofloathing.com/Black_garden_ros%C3%A9)
- Clove incense: spleen item, 50 turns of Cloven Mind. [Clove_incense](https://wiki.kingdomofloathing.com/Clove_incense)

**The Blood Fountain.** 1 Meat gives Black Rosacea, 1,000 Meat gives Black Rose Guardin' (each 50 turns), and a pentacle gives Lucky! plus One Coin In a Fountain. It crumbles after use. [The_Blood_Fountain](https://wiki.kingdomofloathing.com/The_Blood_Fountain)

**The puzzle.** A Rozier cipher with key BLACK decodes to "Gulrosa the Black". Grandpa gives the demon name, and summoning the demon gives 50 turns of The Rose That Is Not. [Black_Rose_Garden_Puzzle](https://wiki.kingdomofloathing.com/Black_Rose_Garden_Puzzle)

**Replanting another garden.** The maze stays the same for the rest of that day, then resets from scratch at rollover. KoLmafia sets `_blackRoseGardenReset` ([CampgroundRequest.java parseGarden](https://github.com/kolmafia/kolmafia/blob/main/src/main/java/net/sourceforge/kolmafia/request/CampgroundRequest.java)).

**Pressed black garden rose.** A day pass in a separate campsite slot, so it works alongside another garden. Homeowner's loam has no effect on it, and using it on consecutive days adds one growth each time. [Pressed_black_garden_rose](https://wiki.kingdomofloathing.com/Pressed_black_garden_rose)

**Homeowner's loam** costs 3^(n+1) Interesting Coins, rising with each purchase. KoLmafia's `modifiers.txt` describes it as "Develop a day's worth of campground garden growth", and `items.txt` marks it tradeable (24,651 on pricegun, 754 sold in 14 days). [Homeowner's_loam](https://wiki.kingdomofloathing.com/Homeowner%27s_loam)

**Maze sizes.** KoLmafia's test pages [test_choice_rosegarden_disabled.html](https://github.com/kolmafia/kolmafia/blob/main/src/test/root/request/test_choice_rosegarden_disabled.html) (4 fights, 1 chest) and [test_campground_black_rose_garden.html](https://github.com/kolmafia/kolmafia/blob/main/src/test/root/request/test_campground_black_rose_garden.html) (8 fights, 2 chests) both show the blood fountain. Every chest is "blocked by monster". The mazes' ages are not recorded.

**Statuary chunks** combine (`concoctions.txt`): 3 make a partial tombstone, 5 a giant stonefruit, 11 a bed of stone roses, 23 a wide-eyed cherub statue. The last hatches the Weeping Cherub Statue familiar (`familiars.txt` 333).

**Black Thorn Ensemble** (crown, whip, sarong, necklace): no trade flag in `items.txt`, and one group in `zapgroups.txt`. Copies to beat tenth place on [museum.loathers.net](https://museum.loathers.net), 2026-12-24: crown 3, whip 3, necklace 2, sarong 2. House-sized mushroom: 4.

**Data slip.** `monsters.txt` lists the golem's drop as "black rose key", a different item.

**garbo** ([freeFight/index.ts L1232–1262](https://github.com/loathers/garbage-collector/blob/bb3bf55/packages/garbo/src/tasks/freeFight/index.ts), [resources/garden.ts](https://github.com/loathers/garbage-collector/blob/bb3bf55/packages/garbo/src/resources/garden.ts), [dailyItems.ts L830–867](https://github.com/loathers/garbage-collector/blob/bb3bf55/packages/garbo/src/tasks/dailyItems.ts), [fights.ts L1165](https://github.com/loathers/garbage-collector/blob/bb3bf55/packages/garbo/src/fights.ts))

When garbo may swap:
- `canSwapGarden()` is true if a day pass was used today, the character is ascending, garbo already swapped today, or the starting garden is not the black garden rose. **garbo never uproots a growing, installed rose garden on an ordinary day.**

The tasks:
- **"Plant Black Rose Garden"** uses the rose if garbo may swap and holds one.
- **"Black Rose Garden Fights"** fights every available maze monster (libram `BlackRoseGarden.fightMonster`), sets `_garbo_blackRoseFightsDone`, and replants tall grass if allowed.
- **`refreshBlackRoseGardenMonsters()`** briefly plants the rose to list monsters, then puts the previous garden back.
- **"Rose Garden Items"** runs libram `obtainItems()` to loot every item point, then replants tall grass.
- **"Swap Garden and Harvest"** applies when a rose is installed but will not grow. It plants the most valuable owned day-1 garden (rock, pumpkin, peppermint, bone, beer, winter or Thanks) and harvests it, relying on the day-1 growth rule.
- **`restoreGarden()`** replants the starting garden at the end, unless that is a rose that will grow.

## 6. General garden rules ([Garden](https://wiki.kingdomofloathing.com/Garden))

**Replanting.** One slot. Planting a new crop always returns the old crop's seed packet. The new crop starts with one day of growth if nothing was harvested today, otherwise none.

**Harvesting** takes the whole crop, except tall grass (one patch at a time) and the rock garden (plot by plot).

**Ascension and Bad Moon.** After ascension the garden always has one day of growth. In Bad Moon it grows hidden until the king is freed.

**Once per day?** No wiki source states a once-per-day limit on changing gardens. garbo swaps several times in one day. As a stated rule this is UNVERIFIED. The real daily limits are harvesting once, the mushroom interaction, and the rose reset after a swap.

**Snow machine:** with one in the workshed, harvesting any garden **except rock** also gives a snow berry and an ice harvest (wiki *Snow machine*).

## 7. Older seeds

| Garden | Yield | Max stage | Source |
|---|---|---|---|
| Pumpkin | 1–4 pumpkins on days 1–4 | Day 5: huge pumpkin; day 11: ginormous pumpkin | [A_Pumpkin_Patch](https://wiki.kingdomofloathing.com/A_Pumpkin_Patch) |
| Peppermint | 3 / 6 / 9 / 12 sprouts on days 1–4 | Day 5: giant candy cane | [A_Peppermint_Patch](https://wiki.kingdomofloathing.com/A_Peppermint_Patch) |
| Skeleton | 5 skeletons a day, up to 25 | Day 6: skulldozer boss fight | [A_Bone_Garden](https://wiki.kingdomofloathing.com/A_Bone_Garden), [Skulldozer](https://wiki.kingdomofloathing.com/Skulldozer) |
| Beer | 3n barley + 3n hops | Day 7: 21 + 21 + 3 bottles + 3 labels | [A_Beer_Garden](https://wiki.kingdomofloathing.com/A_Beer_Garden) |
| Winter | 3n snow berries + 3n ice harvest, + 1 frost flower from day 3 | Day 7 | [A_Winter_Garden](https://wiki.kingdomofloathing.com/A_Winter_Garden) |

## 8. Prices (pricegun, pulled 2026-12-24)

`value` is a time-weighted average with a 3-day half-life ([loathers/pricegun](https://github.com/loathers/pricegun)). Median20 is the median of the last 20 sales. API: `https://pricegun.loathers.net/api/<id>`, or several ids comma-separated.

| Item (id) | Value (TWAP) | Median20 | Notes |
|---|---|---|---|
| cornucopia (9183) | 10,143 | 10,000 | falling: 7,450–7,500 on 12-23/24 |
| megacopia (9184) | 6,827 | 7,725 | |
| colossal free-range mushroom (10488) | 1,045,453 | 1,700,000 | 14-day volume 2. The sales history shows about 13 real sales from 11-06, at 1.5–1.74M until 12-10 and 999,900 on 12-23. A dozen sales at 100 Meat on 10-12 are outliers |
| mushroom slab (10490) | 89,988 | 100,000 | volume 46, of which 36 dumped near 100 Meat and about ten near 100k |
| mushroom filet (10489) | 138 | 150 | |
| piranha pollen (10500) | 409 | 400 | |
| pristine piranha seed (10498) | 31,138 | 40,000 | |
| groveling gravel (11101) | 17,240 | 18,950 | volume 9,793 |
| milestone (11104) | 451 | 484 | |
| whet stone (11107) | 8,935 | 8,399 | volume 6,492 |
| fruity pebble (11102) | 1,911 | 1,987 | |
| bolder boulder (11105) | 292 | 483 | |
| hard rock (11108) | 392 | 401 | |
| lodestone (11103) | 27,349 | 30,000 | |
| molehill mountain (11106) | 2,596 | 3,700 | |
| strange stalagmite (11109) | 957 | 5,037 | volume 4 |
| Poké-Gro fertilizer (9761) | 14,860 | 15,999 | volume 9,395 |
| Mu hatchling | 31.5M | | last three sales 45M, 20M and 10M (12-16 to 12-22); about 20 sales in four and a half months |
| Stooper hatchling | 539k | | 14 sold at 1.0M–1.1M on 12-11 to 12-17; the average is pulled down by a dump near 100 Meat on 12-18 |
| black rosebud (12325) | 57,078,568 | 60,000,000 | |
| pressed black garden rose (12327) | 26,957 | 31,000 | |
| black rose bowl (12324) | 116 | 140 | |
| black garden rosé (12328) | 107 | 100 | |
| clove incense (12329) | 537 | 663 | |
| black thorn key (12331) | 40,077 | 43,998 | |
| black rose pentacle (12332) | 25,653 | 27,000 | |
| statuary chunk (12333) | 2,138 | 2,285 | |

**No price because untradeable:** free-range to immense mushrooms, the house-sized mushroom, the black garden rose, and the four seed packets.

**Still unverified:** whether the Thanksgolem fight is free, the piranha seed drop rate, and how many monsters and items the rose maze has at each growth day.
