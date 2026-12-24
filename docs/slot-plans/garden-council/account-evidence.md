# Garden slot: account evidence (2026-12-24)

This page sums up what Tquilla's own KoLmafia files show about the garden slot. The files themselves stay outside Git ([game-state.md](../../game-state.md)). The summary keeps only behaviour and mechanics, never holdings or Meat.

## Session logs, 2026-11-23 to 2026-12-23

The Windows runtime keeps logs from 2026-11-21 onward. Earlier days, from 2016 to 2026-11-19, are in a separate archive outside Git (last section).

### garbo changes the garden many times a day

Every day with a garbo run shows 7 to 11 `use 1 <seed>` lines. Each returns the previous seed packet, and the game refused none. The 2026-12-23 sequence is typical:

1. The IoTM route planner: `Shared garden slot: mushroom -> mushroom`. It forecast 14 days for black_rose as unpriced, grass 11,197, mushroom 2,421,480 [installed], rock 1,002,469 and thanksgarden 507,944.
2. The route's mushroom worker: free piranha plant fight, then `Took choice 1410/1: Fertilize the mushroom`, level 3 to 4.
3. garbo "Rose Garden Items": `use 1 black garden rose` (returned packet of mushroom spores), took one bowl, then `use 1 packet of tall grass seeds` (returned black garden rose). `_blackRoseGardenReset` became true.
4. garbo's monster refresh: rose planted, then tall grass back.
5. garbo "Plant Black Rose Garden" and "Black Rose Garden Fights" twice, one fight each (hollow-eyed angel statue, giant flamingo statue). Tall grass was replanted after each.
6. When garbo finished: `use 1 packet of mushroom spores` (returned tall grass seeds), which is `restoreGarden()`.

Rose activity per day from 2026-11-23 to 12-23: two fights every day, and one item point on most days (none on 11-27, 11-30 and 12-20; on the first two, smmdaily's own Museum guard held the rose). The maze's point ids used were always 0 and 1 (fights) and 3 (item). **Id 2 was never used.** KoLmafia's two test pages show id 2 as the blood fountain, which garbo ignores. All five monsters appeared in day-1 mazes over the month. Of 29 logged days, the rose golem appeared on 14, the rose garden ghost on 10 and the rose garden gnome on 6.

### The mushroom crop level survives the swaps

| Day | Choice | `mushroomGardenCropLevel` |
|---|---|---|
| 12-10 | fertilize | 2 → 3 |
| 12-11 | fertilize | 3 → 4 |
| 12-12 | fertilize | 4 → 5 |
| 12-13 | fertilize | 5 → 6 |
| 12-14 | fertilize | 6 → 7 |
| 12-15 | fertilize | 7 → 8 |
| 12-16 | piranha plant fought, but neither fertilized nor picked (no garbo run) | — |
| 12-17 | fertilize | 8 → 9 |
| 12-18 | fertilize | 9 → 10 |
| 12-19 | fertilize | 10 → 11 |
| 12-20 | pick | 11 → 1; `You acquire an item: colossal free-range mushroom` |
| 12-21 | fertilize | 1 → 2 |
| 12-22 | fertilize | 2 → 3 |
| 12-23 | fertilize | 3 → 4 |

Each of those days with a garbo run also shows 9 to 11 garden swaps. On each, the last garden planted was mushroom spores, so the logs say nothing about a night under another garden. KoLmafia's count cannot show a reset either: on 2022-03-13 it said 11, and the pick gave an immense mushroom.

### Fertilizer drops track paid fights in tall grass

For each of 24 garbo days, a script counted the fights fought while tall grass was planted, split them into free and turn-spending fights, and noted the count at each `You acquire an item: Poké-Gro fertilizer`.

| Drop | Paid tall-grass fights so far that day (range) | Mean |
|---|---|---|
| 1st | 7–48 | 29 |
| 2nd | 103–134 | 116 |
| 3rd | 194–217 | 205 |

- More than 100 free fights in tall grass never gave a drop in this period. The archive has a few exceptions.
- 11-30 had 204 paid tall-grass fights and two drops. 12-17 had 48 and one drop, 12-18 had 94 and one drop.
- 12-19 to 12-23 had at most one paid fight in tall grass a day, and no drops.
- On ordinary farming days the drops came during garbo's paid turns with tall grass planted: at Barf Mountain, except the second drop on 12-03, which came at South of the Border.

From 12-19 the day's paid fights ran after garbo's main run. `restoreGarden()` had already replanted the mushroom garden. Paid fights with the mushroom garden planted were 80, 64, 49, 132 and 59 on 12-19..12-23, some of them before garbo. That supports about one extra drop on such a day, two on a few. No labyrinth fight has yet been fought with tall grass planted, so whether they count is untested. The archive's Crimbo drops (last section) suggest they do.

### The route deposits garden outputs

From 11-29 to 12-18 the route put the day's Poké-Gro fertilizer in the Display Case, and it deposited the 12-20 colossal. The top ten was already held for both, and #1 is far away. No script sells them.

### c\* moves a lot

`smm.museum.placePrice` is reset each day to the dearest whole gap the portfolio bought. Its end-of-day value moved by more than a hundred times between 12-12 and 12-23.

### No rock harvest happens

No `campground.php?action=rgarden` or `action=garden` harvest appears from 2026-12-01 to 12-23. The planner never selected rock or a harvestable crop, and garbo's "Swap Garden and Harvest" only applies when a rose is planted.

## Archived session logs, 2016 to 2026-11-19

The round 5 KoL reviewer found these. They settle several points the recent logs leave open.

| Date | What the log shows | What it settles |
|---|---|---|
| 2023-01-03 | Bulky mushroom picked, then rock planted: one gravel, one milestone and one whet stone at once | A fresh rock garden has a day's growth, and a pick is not a harvest |
| 2022-05-23 | Plump picked, then a fresh Thanksgarden gave one cornucopia | The same for Thanksgarden |
| 2018-03-21 | Thanksgarden planted after a harvest gave three cornucopias two days later | Planted after a harvest, a crop starts at zero |
| 2022-06-14 to 06-19 | Thanksgarden gave 15 cornucopias | The six-day yield |
| 2022-06-10 | `use 1 colossal free-range mushroom`: a house-sized mushroom and an immense free-range mushroom | Mushrooms break down one size per use |
| 2020 to 2022 | Plump used: 3 filets and a free-range. Free-range used: 3 filets | The same |
| 2019-12-19 to 2020-01-06 | 31 Poké-Gro fertilizer drops at The Wreck of the H. M. S. Kringle | Event zones drop it |

- **Fertilizer timing.** Over about 680 days (2018–2020 and 2026), the median number of paid fights before the first, second and third drop is 27, 101 and 180 (means 29, 103, 181). About 3% of drops came on a fight that left the adventure count unchanged.
- **Tall grass patches.** 1,504 single-patch harvests from 2018 to 2020: 4 Mu (on 2019-02-11, 2019-02-19, 2019-03-15 and 2020-03-01), 135 Egnaro berries (about 37k each today), 844 other berries (0.2k–2.4k), and familiar equipment for the rest. Berries average 3.9k a patch. Fertilizer and harvest were repeated up to 19 times in one day (2020-02-06), at no turns.
- **Very tall grass.** 81 hatchlings, 12 of them Stoopers. One made with fertilizer alone took 8 to 11, most often 8.
- **Cornucopias.** 429 opened gave 1,470 cashews: 3.43 each, always between 2 and 5.

## Preferences (2026-12-24)

- Garden plan: `smm.IR.gardenPlan=mushroom`. The last planner change was `smm.IR.gardenChangeDate=20261115`, after which the 14-day hold expired.
- Breakfast harvest: `harvestGardenSoftcore=none`, set by the planner (`smm.IR.gardenBreakfastManaged=true`).
- Rose: `demonName15` (the rose puzzle demon) is unset, and `questS02Monkees=step7`.
- Museum: `smm.museum.placePrice=3580000` (c\*). `smm.IR.museumRankValue` is unset, so a milestone is worth half of c\*, 1.79M.

## Completion read (2026-12-23, `smm-completion-live`)

The read listed all five Black Rose Garden monsters as missing from the combat lover's locket. It ran before that day's garbo rose fights. In those fights garbo's outfit happened to include the locket, and both foes, the hollow-eyed angel statue and the giant flamingo statue, gave "Your lover's locket emits a brief pulse of warm light as a photo of your foe appears inside it". So rose fights do register. The rose golem, rose garden gnome and rose garden ghost remain missing. Rose fights from 11-23 to 12-22 were fought without the locket.

The route's tattoo worker reported on 2026-12-23: `outfit tattoo mushtat: Mushroom Masquerade - pieces not all in inventory/equipped and wearable`.

## State capture (2026-12-05)

- Garden: mushroom installed.
- Seeds owned: tall grass, rock, Thanksgarden and the black garden rose. No pumpkin, peppermint, skeleton (dragon's teeth), beer or winter seeds.
- Familiars owned: all tall grass hatchlings (Unspeakachu, Stooper, Disgeist, Bowlet, Cornbeefadon, Mu) and the Piranha Plant.
