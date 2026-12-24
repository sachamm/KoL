# Round 1: IoTM completionism expert

Score: 6.8/10

The locket work is right. The rest of section 7's completionism list has one missing unlock, one wrong blocker and one missing prerequisite. As written, the plan would leave a cheap familiar unowned, wait on a quest step that is already done, and spend about 360k on a tattoo that cannot be claimed yet.

Evidence is the KoLmafia `main` data files and source (read 2026-12-24), libram `BlackRoseGarden.ts`, this repo's code, the session logs of 2026-11-23..12-23, the 2026-12-05 state capture and the current preferences. The KoL wiki was not contacted.

## Findings

### 1. P1: the Weeping Cherub Statue familiar is missing, and the plan says familiars are done (section 7 "Familiars", F5)

- `familiars.txt` 333: Weeping Cherub Statue, hatchling **wide-eyed cherub statue**, equipment tiny stone harp. `concoctions.txt`: the hatchling is 23 statuary chunks, multi-used.
- It belongs to the black rosebud (`smmIotmItems.ash`, the `$item[black rosebud]` entry), so it is in the completionism scope.
- The 2026-12-05 capture's familiar list does not have it, and no later session log shows a cherub statue acquired or used.
- The plan says only "The tall grass hatchlings and the Piranha Plant are owned." `sources.md` section 5 also omits everything made from chunks.
- pricegun, 2026-12-24: the hatchling is about 12.6k; 23 chunks at 2,142 are about 49k. Buying is about a quarter of the cost of crafting.

**Fix:** add it to section 7 and F5: check ownership live, buy one hatchling, use it. Do not combine chunks for it at these prices. It needs no garden time, so list it with the one-off gains in section 1.

### 2. P1: the rose demon is not blocked by the Sea Monkee quest; the worker's gate is wrong (section 7 "Rose demon", F5)

- The plan says the worker "waits for the Sea Monkee quest to reach Grandpa, which is outside this slot". The account is at `questS02Monkees=step7`.
- `questslog.txt`: step4 is "Find Grandpa", step5 "Have a chat with Grandpa", step7 "Figure out what to do with Grandma's note... Perhaps Grandpa will have some ideas?". Grandpa is already rescued. `smmSeaFamily.ash` says the same (step7: ask Grandpa).
- `smmIRGenerateMoreGarden` (`smmIotmRouteExtras.ash` 180-182) accepts only step9 to step12 and finished. So it refuses a visit that should work now.
- It also requires `boolean_modifier("Adventure Underwater")` at planning time and never equips breathing gear, so it would rarely fire even at step9.
- KoLmafia's `GrandpaRequest` sets `demonName15` from the reply to topic "Gulrosa the Black". It checks no quest step.

**Fix:** make this an F5 code change, not a recorded dependency. Gate on `questStage("questS02Monkees") >= 5`, and put on owned breathing gear with `smmSeaPrepareCastle()`, restoring the outfit after. Cost: no turns, no Meat, no garden slot. If Grandpa gives no name at step7, log the reply and only then record a dependency.

### 3. P1: Mushroom Masquerade cannot be claimed until the artist quest is finished (section 7 "Tattoos", F6)

- F6 is "buy four slabs, fold them, and let the existing outfit-tattoo worker claim `mushtat`".
- `questM02Artist` is `unstarted`, in both the 12-05 capture and the current preferences. The worker generates and dispatches only when it is `finished` (`smmIotmTattoos.ash` 70 and 137).
- The four pieces are quest items (`items.txt` access `q`), so they cannot be sold or displayed. About 360k would sit idle.
- The same quest blocks a free tattoo today: the completion read says of `sskeltat`, "owned wearable outfit: route can claim after artist quest is finished".
- The Black Thorn tattoo has the same prerequisite.
- `smm.IR.collectionBudget` is unset, so F6 also has no budget. Section 5.4 says this for the thorn campaign; F6 does not.

**Fix:** make F6 step 1 the Pretentious Artist quest (palette, brush and paint from the Haunted Pantry, Outskirts and Sleazy Back Alley; a few turns, once per ascension). Step 2 claims `sskeltat`, which proves the worker. Step 3 buys the slabs after Sacha sets a budget. State that prerequisite for `rosetat` in 5.4 too.

### 4. P2: nothing can read a day-pass maze, so section 8 is wrong and the 5.4 trial would record nothing (sections 5.4, 8, F5)

- Section 8 says the rose workers see a maze in "the F5 locket visit or a day-pass maze".
- The route reads a maze only if `get_campground()` contains `black garden rose` (`smmIotmRouteCore.ash` 569). A pass sets a different item, `PRESSED_BLACK_GARDEN_ROSE` (`CampgroundRequest.java` 1366).
- The workers also return early when `smmIRChosenGarden != my_garden_type()`. libram's `installed()`, which guards garbo's rose functions, is `myGardenType() === "black_rose"`.

**Fix:** correct section 8. Add to F5: detect the pass item, find and record the pass maze's own URL, and parse, fight, loot and open chests there without a planted rose. Do this before buying the first pass.

### 5. P2: the census stops before it can answer its question, and an absence-grown maze is thrown away (sections 5.1, 5.4, 6)

- The census runs "on each day the route plants the rose". The route does that only while a locket monster is missing, which should be about a week (finding 7). All of those are day-1 mazes. Yet 5.4 step 5 holds the slot "only if the census shows a full maze worth more".
- Section 6 plants the rose for an absence of 7 days or more, which is the one free way to see a large maze. But 5.4 ends "A rose left planted by an interrupted run is not a campaign. Step 1 of the next route replaces it." Nothing says to read or loot the grown maze first, and it resets at rollover after the swap.

**Fix:** treat an absence rose as a campaign with an end date. On return: census, locket fights, items, fountain, chests with owned keys, and only then step 1. Also make a read-only census visit on every garbo day, not only on locket days.

### 6. P2: the Black Thorn campaign is not costed, and its Museum value is left out (sections 5.4, 7 "Unbuyable targets")

- The cost given is 270k of passes plus "a black thorn key (about 40k) per chest", with no estimate of chests. A chest gives one of four pieces or a pressed rose. If the five were equally likely (**an assumption; the odds are unknown**), four distinct pieces take about 10.4 chests, or about 420k in keys. The number of chests per maze is unknown too, so ten days may not be enough.
- The four pieces have no `t`, `q` or `g` access flag, so they are displayable and cannot be bought. They are unbuyable Museum targets, but section 7 says those are the five mushroom sizes only. The stored rankings have no entry for them. For an October 2026 item, a top-ten place may need one or two copies.
- `smmIRMissingThorns` counts Museum need when the Museum is on, not whether the outfit is complete. A deposited piece fails `smmTattooOutfitOwned`, which reads inventory and equipment only.

**Fix:** refresh the four rankings (free) and put both values in the proposal: the tattoo and up to eight milestones. Give the chest-count formula and a stop rule. Hold one of each piece until `rosetat` is claimed, then deposit.

### 7. P2: no acceptance test for any completionism result (section 9)

All six acceptance lines are about rock, fertilizer and mushrooms. The logs give a usable rate for the locket. Over 29 days with a day-1 maze (two fights each):

| Missing monster | Days seen, of 29 | Mean wait |
|---|---|---|
| Rose golem | 14 | about 2 days |
| Rose garden ghost | 10 | about 3 days |
| Rose garden gnome | 6 | about 5 days |

The gnome has about a 90% chance of appearing within 10 visits.

**Fix:** add acceptance lines: all three photographed within 14 visits, else review; the cherub familiar owned; `demonName15` set; `sskeltat` then `mushtat` on the tattoo page. Add the monsters offered and photographed to the F3 row.

### 8. P3: the order puts free unlocks last (section 10)

F5 is sixth of seven steps, though section 1 says the locket photos "come first". The photos, the demon name and the cherub statue need neither F1 nor F3.

**Fix:** split F5. **F5a** (now, beside F4's deposit and F2): locket visits, cherub statue, demon name. **F5b** (later, needs Sacha's budget): census, day passes, Black Thorn.

### 9. P3: section 6 treats the unowned gardens as yield only

They are out of scope until bought, but the row should name their one-time unlocks:

- **Skeleton:** the skulldozer drops a skulldozer egg (5%), which grows the Mini-Skulldozer. The account lacks it. The egg is tradeable, about 43k, so seeds are not needed.
- **Beer:** the Bronzed Tin Can trophy, for drinking all the beer garden beers in one day (av-snapshot trophy list).
- **Pumpkin, peppermint, winter:** I found no familiar, outfit or copyable monster in the data files.

**Fix:** add one sentence to that row.

### 10. P3: a KoLmafia data slip undervalues the rose golem

`monsters.txt` lists the golem's drop as "black rose key", a 2020 quest accessory, not "black thorn key". Code that values drops from `item_drops` prices it at nothing.

**Fix:** note it in F5, override the drop in the route's valuation, and report it upstream.

## What holds up

- **Locket.** The current completion file lists exactly the rose golem, gnome and ghost as the missing garden monsters. None of the five has a `NOCOPY` flag. The piranha plant, Thanksgolem and moleman are all `NOCOPY`. Riding on day-1 mazes is the cheapest route.
- **"Tall Grass" monsters are rightly left out.** The locket also lacks six bugs listed under "Fight in the Tall Grass" and "Very Tall Grass". Those zones belong to the Shrunken Adventurer path, not this garden. A sentence saying so would prevent confusion.
- **Buying slabs is right.** Growing four takes about 10 crop-days, worth over 900k at the plan's colossal rate, against about 360k.
- **Four slabs are needed.** The pieces fold into each other, but the outfit needs all four at once.
- **Thanksgarden, tall grass and rock have nothing left to unlock.** I found no outfit, skill or copyable monster for them. The six hatchlings are owned, and the three day-7 rocks are owned.
- **Passes over holding the slot** is the right default for a grown maze, once finding 4 is fixed.
- **Stopping for Sacha's budget** before the Black Thorn campaign is right.
