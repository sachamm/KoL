# Amendment round 2: KoL game rules

**Score: 9.7 / 10.** I would approve after one minor fix. The round 1 game-rule findings are all applied correctly. One safety gap remains: the block checks maximum HP, but Tquilla's mornings start with very little current HP, and KoLmafia's HP recovery is turned off.

## What I checked

- KoLmafia `main`: `HellsBellChoirManager`, `HellsBellsCommand`, `LocketManager`, `FightRequest` (demon counters, locket "warm light" and "too painful"), `CampgroundRequest.workshedItems`, `ItemPool`, and the data files `monsters.txt`, `combats.txt`, `adventures.txt`, `items.txt` and `outfits.txt`.
- loathers.net's Choir analysis, read again on 12-25.
- Read-only: Tquilla's preferences and the session logs of 12-22 to 12-24. Only derived figures are used here.
- I recomputed the MD5 order at Barf (zone 442). It is family, garbage, angry, so 1001 picks the family and 1000 the angry tourist, as the plan says.
- Round 1 dispositions 14 to 17 and 26 are in sections 2, 3.4 and 8, and they are right.

| Item | Plan | My check |
|---|---|---|
| Workshed list | 16, six owned IoTMs | 16 in `workshedItems`; item numbers match |
| Opened Choir tradeable | no | 12397 has no `t` flag; the box 12396 has one |
| Demon caps and drops | as table | matches `monsters.txt` 2547 to 2553 |
| Only one NOWISH demon | vibrating | yes; the crate is NOWISH too |
| Noob Cave | one monster, wanderers allowed | `combats.txt` crate at 100; no `nowander` |
| Ice house | fluffy bunny | `banishedMonsters` holds only that |
| Hellish Leathers | four pieces with the face-knife | outfit 192, yes |
| Six wishes plus fax turn | about 290,000 | 289,876 |
| Block net of costs | +40,000 to +50,000 | +38,000 to +49,000 |
| Sunglasses rate at 38.6M | 1 in 4,710 to 5,180 | 1 in 4,709 to 5,178 |
| Current HP on the morning of 12-24 | not stated | 2,337 of 59,030 |

## Findings

1. **Minor (safety), sections 3.4 *Safety* and *Dress*.** The check is on maximum HP. The danger is current HP. On the morning of 12-24, `status` showed HP 2,337 of 59,030, buffed Moxie 826 and MP 588. `hpAutoRecovery` is −0.05 and `hpAutoRecoveryTarget` is 0, so KoLmafia will not heal before a fight. The knife-faced demon answers Sing Along for about 10,000. At that HP it would beat Tquilla up: the paid turn is lost, there are no drops, Beaten Up follows, and the locket entry may be missed. The "about 81,000" figure is also out of date. The logs show maximums from 31,725 to 95,983, depending on the outfit. *Fix:* in *Safety*, write: "Before the knife-faced fight, check that current HP (`my_hp()`) is above 25,000, and restore by hand if it is not, because KoLmafia's HP recovery is off for Tquilla (`hpAutoRecovery` −0.05). Maximum HP varies from about 32,000 to 96,000 with the outfit." In *Dress*, change "maximum HP above 25,000" to "current HP above 25,000". Add the same check to follow-up 8.

2. **Nit, section 3.4 *Dress*.** Section 2 says Peridot and Map the Monsters picks are not replaced. The dress step does not exclude them. If the Peridot of Peril is worn, or Map the Monsters is active, the first Noob Cave adventure of the day is a chosen crate. That costs a paid turn and counts toward the two-crate stop. *Fix:* add "Do not wear the Peridot of Peril, and do not have Map the Monsters active."

3. **Nit, section 8, row "The block's zone gives another monster".** The control still says "check the zone with `hells_bells_demon_replacement()`". Disposition 22 found that this returns the crate at Noob Cave for every setting, and 3.4 now checks `get_location_monsters()` instead. *Fix:* "Check `can_adventure()` and that `get_location_monsters()` holds one monster; count only crates as misses; after two crates in a row stop and put the train set back."

4. **Nit, section 3.4 *Then*.** Only the vibrating fight is checked for the locket. After the other fights only `last_monster()` is checked, so one refused demon would go unrecorded. *Fix:* after each fight, also check for "warm light" (or "too painful") and `get_locket_monsters()`, and record a refusal in the visit ledger, so rule 0 does not count that demon as missing.

## Not verified

- Whether every natural encounter of the picked monster is replaced, and whether replacement is certain on each fight. No source says so. The plan labels this untested and limits the loss to two crates.
- Whether the locket accepts the demons, and whether locket, wished or faxed demons drop the conditional foods and drinks. The plan labels both untested.
- Whether rollover ever restores HP. The 12-24 log suggests it does not.
- That OnlyFax lists the vibrating demon. No sunglasses rate is published. The KoL wiki was not read.
