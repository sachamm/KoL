# Amendment round 20: KoL game rules

**Score: 9.8 / 10.** I would approve after two small fixes. The game rules the amendment relies on still match KoLmafia's code and data. Round 19's KoL nit is applied with the right preference names. One earlier fix reached only part of the text, and the worker's dress string is missing an exclusion.

## What I checked

- **KoLmafia `main` is still `02f3e33b92`.** I re-read `HellsBellsCommand`. A demon-only argument keeps the current left four bits, so "set the right bells" leaves 1001 in place, as *Dress* wants. The command sends nothing when the setting already matches, and it reads a non-binary setting as `0000000`. Both facts support section 4.1's order. `HellsBellChoirManager` still sorts the zone's encounterable monsters by MD5 and picks one with the left four bits, modulo the count. In a one-monster zone it always picks that monster.
- **Locket text (`FightRequest`).** "warm light" and "already a photo" add the monster, and "too painful" is logged. Only "warm light" and "too painful" are logged, so section 3.4 is right to read "already a photo" from the page.
- **Demon counters.** `_vibratingDemonsDefeated` counts only vibrating demons. `_hellsBellChoirDemonsDefeated` counts all seven. That matches section 9.
- **Data.** The demons are `Scale: 0` and `Init: -10000`, with the caps the plan gives. The foods and drinks drop at c30, the base pieces at 10, the accessories at 5 and the case at c0. Only the vibrating demon is `NOWISH`. Autosell is 6 for the consumables and accessories and 66 for the base pieces. Hellish Leathers (outfit 192) is the mask, harness, chaps and face-knife. Driving Observantly is +50% Meat, item and booze drop.
- **Preferences** (read-only, written 12-24 22:24). `_monsterHabitatsFightsLeft` is 0 and `spookyVHSTapeMonsterTurn` is -1. Both names match `defaults.txt`. `banishedMonsters` holds only the fluffy bunny (ice house). `_workshedItemUsed` is false, the bells read `0000000` and `mappingMonsters` is false. `swordOfSWordsMonster` is urchin urchin. KoLmafia's daily limit on Sword target changes is 3, so moving the Sword on and off is within it.
- **Prices** (pricegun, read about 05:00 UTC on 12-25):

| Figure | Plan | Now |
|---|---|---|
| Box, average and latest sale | 58.5M, 59M | 58.5M, 59.0M |
| Pocket wish, latest sales | 49,000 to 49,950 | 48,990 to 49,500 |
| Harness, latest sale | 1,994 | 1,994 |
| Lip coil, latest sale | 3,500 | 3,500 |
| Sunglasses case, average | 38.6M | 36.9M (one sale at 33M on 12-25) |

The fall in the case price changes no decision. The case still fails the 700,000 rule by far, and section 6.1's 90% floor reads the live average.

## Findings

1. **Minor. Follow-up 8 (the dress string) and section 3.4 *Dress*: the Peridot of Peril is not excluded in the string.** *Dress* says not to wear it, but follow-up 8's string excludes only the Everfull Dart Holster and wanderer gear. The Peridot gives +15% item drop as a single-equip accessory, and it is owned and used daily (`_perilLocations` is set). An item-drop maximize can therefore put it on. Noob Cave allows wanderers and has fights, which `smmCPeridotZone` treats as a zone where the Peridot can pick. Its first adventure there would then offer the pick. A chosen crate is not replaced and costs a paid turn, or the adventure stops in the pick. *Fix:* in follow-up 8, change the parenthesis to "(with `-equip Everfull Dart Holster, -equip Peridot of Peril` and no wanderer gear in the dress string, and `mappingMonsters` checked false before the first fight)".

2. **Nit. Section 3.4 *The free test first* and *Extra overdressed fights*: round 19's fix for choice 1643 reached only *Then*.** Round 19's mafia finding named *The free test first* as well. The free test still reads "`hellsbells familiar vibrating`, then one fight". The extra fights say only "set the right bells to overdressed again and fight on". Both are `hellsbells` changes that leave choice 1643 open. While it is open, the pre-adventure preparation does nothing. Follow-up 8 already covers the worker, so this matters only for the block by hand. *Fix:* in the free test, write "`hellsbells familiar vibrating`, leave choice 1643, restore HP, then one fight"; in the extra fights, write "set the right bells to overdressed again, leave choice 1643, and fight on".

Nothing else needs correcting. These are all right: the replacement rule, the free vibrating fights and the turn cost of the others, the c30 caps and the +234% floor, the one-monster zone and the ice-house exclusion, the locket rules, the one change a day with its evening and morning steps, and the HP and knife-faced safety rules.

## Not verified

- Whether the Peridot pick appears in a zone with only one monster. The repository's rule assumes it can.
- Whether Hell's Bowels (+66% food drop) or Driving Observantly's booze drop add to item drop for the c30 drops. The block does not rely on either.
- Crimbo 2026 holiday wanderers in Noob Cave. The plan already treats a wanderer as not a miss.
- The rules the plan itself marks untested: whether the locket takes the demons, whether every encounter becomes a demon, conditional drops on locket repeats, whether the bells survive removal, and whether the steps work after the nightcap.
- The KoL wiki, which refuses automated fetches, and OnlyFax's lists.
