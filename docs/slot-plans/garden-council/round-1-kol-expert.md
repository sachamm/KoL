# Round 1 review: Kingdom of Loathing expert

Score: 7.4/10

Lens: game mechanics. I checked section 2 and the schedule against KoLmafia `main` (source, data and test fixtures), garbo at `bb3bf55`, libram `main`, pricegun, the repo's planner code and the session logs of 2026-11-23 to 2026-12-23. I did not fetch wiki pages. Rules sourced only to the wiki are marked as such below.

Disclosure: one repo-wide search returned a few lines of two other round-1 papers (house-sized mushroom, Black Thorn tradeability, golem drop name). I had already seen the KoLmafia data behind all three, and did not open those papers.

The daily order (rock, mushroom, grass, garbo, rock) works in the game. The deductions are for a growth item the plan leaves out, rose facts it calls unknown that are already public, two missed unbuyable targets, and some overstated value.

## Findings

### 1. P1: homeowner's loam is missing (sections 2, 3.1, 4, 5.3, 5.4, 6)

**Evidence**

- KoLmafia `modifiers.txt` describes homeowner's loam (12309) as "Develop a day's worth of campground garden growth". `items.txt` marks it tradeable.
- `sources.md` section 5 already says loam grows the rose maze and has no effect on a day pass. The plan never mentions it.
- pricegun, 2026-12-24: 24,651 average, about 25,100 to 25,500 on the latest days, 754 sold in 14 days.
- The route already has a worker that buys loam with Interesting Coins (`smmIRGenerateMoreCoins`). The first one costs 3 coins, subject to the coin reserve.

**What it changes**

- **Rose (5.4).** The plan compares only ten day passes (about 270k over ten days) with holding the slot (1.6M). Nine loam (about 222k) should take a fresh maze from day 1 to day 10 in one day, without holding the slot overnight.
- **Rock (3.1, R3).** "At most one crop's harvest a day" may not hold with loam. A dose after the harvest should give another 26.6k set for about 24.7k. That margin is thin, but it is clearly better for loam bought with coins if the resale price is lower than the rocks.
- **Mushroom.** Whether loam raises the crop level is **unverified**. The crop does not grow by itself, so it may do nothing. If it works, about 25k buys a crop-day the plan values at 91k to 95k.

**Fix**

- Add a loam rule to section 2 with its source and the unknowns: which gardens accept it, any daily limit, and whether it works after a harvest.
- Add a loam row to section 4 and a loam option to 5.4.
- Add a trial to F2 or F5: one loam on freshly harvested rock, one on the mushroom garden, reading growth before and after.
- Add a price trigger to section 6: use loam on rock only while a small-rock set sells for more than the loam.

### 2. P2: the rose maze is better known than 5.4 and F5 say

**Evidence**

- **Point id 2 is the blood fountain.** KoLmafia's fixtures `test_campground_black_rose_garden.html` and `test_choice_rosegarden_disabled.html` both list ids 0 and 1 as fights, 2 as "Drink from the blood fountain" and 3 as an item. That matches the ids in our logs.
- **Larger mazes are shown too.** One fixture has 8 points: 4 fights, 2 fountains, 1 item, 1 chest. The other has 16: 8 fights, 1 fountain, 5 items, 2 chests. Neither records the maze's age.
- **Monsters block points.** The fixtures print "(blocked by monster at X,Y)". All three chests shown are blocked.
- **garbo loots before it fights**, and libram lists only available choices. An item behind a monster is therefore skipped for the day. On 12-20 garbo entered the maze and took nothing, which fits this.
- **The other two days without an item have a different cause.** On 11-27 and 11-30 the log says `garbo consumption held for black garden rose`: smmdaily's own Museum guard stopped it. `account-evidence.md` lists all three days together, and says no seed use was refused.

**Fix**

- Replace "the first job is to see what it is" with the fountain, citing the fixtures.
- Value the fountain, which appears to be in every day-1 maze and which nobody drinks from. A pentacle (25,653) gives Lucky! plus One Coin In a Fountain (+5 familiar weight and experience); an 11-leaf clover costs 22,700.
- Say that a chest visit must first defeat the blocking monsters.
- Use the fixtures to bound a grown maze. Eight fights and two chests make 160k a day very unlikely, so the "do not hold the slot" decision can be stated now.
- Keep the census for the one thing still missing: points by maze age.

### 3. P2: the route cannot see a day-pass maze (section 8, 5.4)

**Evidence**

- Section 8 says the route's rose workers see "a day-pass maze". `smmIotmRouteCore.ash` line 569 reads the maze only when the campground contains `black garden rose`. KoLmafia records a pass as `pressed black garden rose`.
- libram's `installed()` checks `my_garden_type()`, so garbo does not see it either.
- The day-pass fixture uses the same link as the planted garden, `campground.php?action=rosegarden`. Which maze opens when both exist is **unverified**, and garbo plants its rose every day.

**Fix:** add day-pass discovery to F5. Make the first trial check which maze the link opens before and after garbo plants the rose. Until that is known, do the pass visit before garbo.

### 4. P2: unbuyable Museum targets are missing (section 7)

**Evidence**

- `items.txt` gives no trade flag to the black thorn crown, whip, sarong and necklace, nor to the house-sized mushroom (10497). Immense free-range mushrooms have the same access and do appear in Museum rankings.
- Section 7 lists only the five mushroom sizes as unbuyable. It treats Black Thorn as a tattoo only.
- The four Black Thorn pieces are one group in KoLmafia's `zapgroups.txt`. A duplicate can be zapped into another piece, so four distinct chest drops are not needed.
- Breaking down a colossal gives the house plus 2 slabs and 9 filets (about 181k back). At 1.0M to 1.05M that prices a house at about 820k to 865k, less than one 1.79M milestone. No ranking is stored for it.

**Fix**

- Add all five items to section 7 and F4 or F5, and run `dc refresh` on each.
- Add "break down" as a colossal outcome in 5.2, compared with selling.
- Add zapping to the Black Thorn cost, with the wand's daily limit and explosion risk.

### 5. P2: "harvested today" has no signal to read (R3, 5.1 step 1, F2)

**Evidence**

- Step 1 depends on whether anything was harvested today. KoLmafia's `defaults.txt` has no garden-harvest preference.
- R3 does not say whether a mushroom pick counts as a harvest. Neither the wiki text quoted in the digest nor the code settles it.
- The route can run more than once a day (`route`, `route.paid`, `goodnight.adv`).

**Fix**

- Decide from observed growth: plant rock, read the three plots from the campground, and harvest only those showing growth.
- Record the attempt per game day, so later passes do not plant rock again just to find it empty.
- State the mushroom-pick question as unverified. Rock first makes it harmless, so make that order a requirement.

### 6. P2: the rock value rests on a five-day spike (section 4, "What the plan adds", section 9)

**Evidence**

- The plan calls gravel liquid on a 14-day volume of 9,793. pricegun's daily history puts 9,786 of those between 12-19 and 12-23. The earlier sales are 2 on each of 12-12, 12-16 and 12-18, at 23,000, 29,439 and 14,000.
- Gravel is about 65% of the 26.6k.
- Whet stone volume also climbed, from 62 on 12-11 to 1,474 on 12-23.

The cause of the spike is unknown. Selling one a day should still work, and rock stays the best daily harvest even at half the price.

**Fix:** describe the volume as recent and concentrated, drop the 9.7M-a-year figure or give it as a range, and reprice before the 14-day acceptance check.

### 7. P3: the fertilizer gain is mostly a Crimbo gain (sections 1, 4, 7)

**Evidence**

- On ordinary days garbo already gets all three drops, so the extra 15k needs paid fights after garbo. In the period studied, those are Crimbo labyrinth days.
- `daily-script.md` says the event's end date is not known. F1 is third in the build order and may ship after it ends.
- The eight days I sampled had drops only at Barf Mountain. Labyrinth turns go through `crimbo26.php`, so the plan is right to call them unverified.

**Fix:** label the 15k as event-only with no annual value, and add to R6 that the observed drops come from Barf Mountain. If the labyrinth days matter, planting grass before garbo is a small change that could ship first.

### 8. P3: F5 can state how long the locket visits will take (section 7)

**Evidence:** in 29 logged days of day-1 mazes, the golem appeared on 14, the ghost on 10 and the gnome on 6. At those rates the gnome takes about five days on average, and about 13 days for 95% confidence.

**Fix:** add these rates and an end condition to F5. Plant the rose at route time only until all three are photographed.

### 9. P3: rose by-products are incomplete (sections 4, 7)

**Evidence** (KoLmafia `concoctions.txt`, `familiars.txt`, `monsters.txt`; pricegun)

- Statuary chunks combine: 3 make a partial tombstone (an instant kill, 11 a day), 5 a giant stonefruit, 11 a bed of stone roses, 23 a wide-eyed cherub statue.
- Three chunks cost about 6.4k and a tombstone sells for 9.5k to 10.5k, so 2,138 undervalues a chunk.
- The cherub statue hatches the Weeping Cherub Statue familiar. Section 7's familiar line does not mention it.
- `monsters.txt` lists the golem's drop as "black rose key", a 2020 accessory, not "black thorn key". Code that values drops from Mafia's data will misprice the golem.

**Fix:** value chunks at their best use, add the familiar to the completionism list with its ownership checked, and note the drop-name mismatch in F5.

### 10. P3: returning from a long absence needs an order (section 6)

**Evidence:** for seven days or more the plan leaves the rose growing. On return, step 1 replaces it with rock. Today's maze survives that swap (R9), but the route's workers for the fountain and chests see the maze only while the rose is planted. garbo ignores both.

**Fix:** on the return day, run the rose workers before step 1. Also give the known alternative: seven-day rocks are worth about 30.9k, while the grown maze is unpriced.

## What holds up

- **R2, no daily limit on changing gardens.** The logs show several swaps every garbo day. The only holds I found were smmdaily's own guard, on 11-27 and 11-30.
- **R3, one day of growth on a fresh crop.** A search summary of the wiki's Garden page gives the same rule, and garbo's swap-and-harvest task relies on it. That task's author wrote that they were not confident in the mechanics, so the plan's first-run check and fallback are right.
- **R4, R5 and R7.** Rock stages, the Thanksgarden schedule and the mushroom levels match KoLmafia. The piranha plant and Thanksgolem are marked `NOCOPY`; the five rose monsters are not.
- **R9.** KoLmafia's own comment says replanting preserves today's maze and resets it at rollover.
- **Section 2.1.** The description of garbo matches the code, including the harvest of a rock garden at startup and the return to the starting garden.
- **The schedule.** Rock first avoids the harvest conflict. The mushroom visit is correctly gated on adventures and drunkenness. Replanting rock at night gives one day of growth at rollover, and the missed-step table is sound.
- **5.2.** The crop-day counts, the break-even table and the pick-or-wait rule are correct.
- **Uncertainty.** The plan is open about labyrinth drops, the thin colossal market and the unknown chest contents.
