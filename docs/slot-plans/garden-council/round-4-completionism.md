# Round 4: IoTM completionism expert

Score: 9.8/10

The unlock list is complete, in a sensible order, and each unlock has a check. All three round 3 completionism findings are in the plan. Two small gaps are left. Both concern collectible items, not unlocks.

Evidence, read 2026-12-24: KoLmafia `main` data files, this repo's code and IoTM item lists, the ranking store, the session logs of 2026-11-23..12-24, the 2026-12-05 capture, the current preferences, pricegun and museum.loathers.net. The KoL wiki was not contacted.

## Findings

### 1. P3 (-0.1): three of the six pauses may never end (section 7, F8, 5.4)

Section 7 says "Each pause ends when its unlock is done." That works for the statuary chunk (cherub statue) and the slab (tattoo), and the cashew ends with the shop purchases. It does not work for the other three:

- **Black rose pentacle.** The plan calls it an item it consumes, but no step uses it and no unlock needs it. Only the route's existing fountain worker does, for Lucky!.
- **Black thorn key and pressed black garden rose.** Their unlock is the Black Thorn campaign. If the trial stops at day 5 or Sacha declines the proposal, that unlock is never done.

A paused item is neither deposited nor bought, so its top-ten place stays open with nothing to flag it. F7 ends the pauses on fertilizer, colossals and rocks only.

**Fix:** drop the pentacle from F8's list, or give it a small `keepItem` for the fountain, and look it up in F0 with the other rose products. For keys and passes, add: "the pause ends when the campaign finishes, is stopped or is declined."

### 2. P3 (-0.1): the "24 untracked items" leave out the Pokéfam hatchlings (sections 1, 4, 7, F0)

The repo's own list for the tall grass IoTM (`smmIotmItems.ash`, Pokéfam Guide) also names 45 Pocket Familiars hatchlings, Globmule to Glamare. All are tradeable and displayable. Only the Wullabye has a stored ranking, so the other 44 are as invisible to the portfolio as the plan's 24.

- They do not come from the garden in aftercore, so they change nothing in the schedule.
- The thresholds are low: tenth place holds 2 copies of most and 3 of some, so 3 or 4 beat it.
- Most are dear. The cheapest at pricegun's average are Faux (about 111k each; the last sale was 100,000, the three before it 300,000), Shudder and Pimpsqueak (about 196k and 198k each). That is about 0.33M to 0.6M a place. Most of the rest cost 1M or more a place. Few sell.
- Some copies already sit in storage, which the route never deposits (F0 handles the mushrooms for the same reason).

**Fix:** add one line to section 7 and F0 step 3: look up the 44 hatchlings, `dc addall` any owned copies (all of these familiars are already hatched), and leave buying to F7's test. Then change "24", or say that it covers only what the gardens yield.

## What holds up

- **Round 3 dispositions.** F0 now hatches the cherub statue before any lookup, and the consumed items wait for the pause. The slab is tracked with an order for its copies. The bombs wait for F7, which sets their keep to 0.
- **Lookup side effect.** The harp is safe when it is looked up in F0 step 3: `saveAmount` keeps three of any equipment, and familiar equipment counts.
- **The other 24.** I compared the repo's item lists for all five garden IoTMs with the ranking store. Apart from finding 2, the Mr. Store items themselves, the seed packets and the four Black Thorn pieces (both covered elsewhere in the plan), the plan's list is exact.
- **Locket.** The rose golem, gnome and ghost are still the only garden monsters missing. 14 visits give the gnome a 96% chance (6 of 29 days). The seven demons listed next to them in the locket file are not garden monsters.
- **Familiars.** Every familiar in the tall grass list is owned, as are the Piranha Plant and its pot. The Weeping Cherub Statue is the only one missing. Training is rightly left out: the completion audit excludes familiar weight by Sacha's ruling, because it resets on ascension.
- **Cherub price.** The average is still 12,571, so the explicit 45k limit is needed. The plan lists that purchase among the steps that need Sacha's money.
- **Rose demon.** `demonName15` is still empty, and the quest is at step7. The KoLmafia command stores the name from Grandpa's reply. The route's worker still wants step9, so running the command first and fixing the worker only if it fails is right.
- **Tattoos.** `mushtat`, `rosetat` and `sskeltat` are the right images. The claiming worker needs `questM02Artist=finished`, which is still `unstarted`, so F6(a) comes first. It also checks a fresh tattoo page, so section 9's check is real.
- **Ascension.** The row covers what would be lost: the mushroom crop, the folded slab pieces and the artist quest.
- **Unowned gardens.** The Mini-Skulldozer and the Bronzed Tin Can trophy are tied to buying those seeds, which fits the goal's scope.
- **Outside the goal as written.** Crafting discoveries (mushroom tea and whiskey, the Thanksgiving dishes, the bomb) are not in Sacha's definition or the completion audit, so leaving them out is not a gap.
- **Order and cost.** Free and nearly free unlocks come first (F0, F6(a)). The locket photos ride on the daily schedule. The grown maze and the slabs wait for a budget.
