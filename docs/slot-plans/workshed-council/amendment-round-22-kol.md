# Amendment round 22: KoL game rules

**Score: 9.9 / 10.** I would approve with one nit. Every game rule the amendment relies on matches KoLmafia's code and data, the loathers.net analysis and Tquilla's own settings. Round 21's fixes are in the plan.

## What I checked

- **KoLmafia `main` is still `02f3e33b92`.** I read `HellsBellChoirManager`, `HellsBellsCommand`, `ChoiceControl` (choice 1643), `ApiRequest` (the status copies `hellsbells` unchecked), `CampgroundRequest.workshedItems` (16 entries, six owned IoTMs, IDs as in 2.1), the locket handling in `FightRequest`, `MonsterData` scaling and `RuntimeLibrary.hells_bells_demon_replacement`.
- **Bell order at Barf.** I recomputed the MD5 sort for location 442. It gives family, then garbage, then angry tourist, so 0000 is the family, 0010 the angry tourist, 1000 the angry tourist and 1001 the family. The plan is right. A one-monster zone always gives its one monster.
- **Commands.** `hellsbells familiar vibrating` gives 1001010. A single demon name keeps the left bells. `hellsbells none` sends nothing when the setting is not seven binary digits, and the ASH function throws on `unread`. The plan says both.
- **Demons (`monsters.txt`).** All seven are `Scale: 0`, `Init: -10000`, with no Meat and no `NOCOPY`. The cap is 250, or 10,000 for the knife-faced demon. Only the vibrating demon is `NOWISH`. Foods and drinks are c30, base pieces 10, accessories 5, and the case c0. 30% × 3.34 = 100.2%, so +234% is right. The crate has HP 1 and no drops, so the collector demon gets nothing in Noob Cave. Noob Cave is 100% crate.
- **Locket text.** `FightRequest` reads "warm light" (added), "already a photo" (known) and "too painful" (refused). It logs only the first and third, as follow-up 8 says. `_hellsBellChoirDemonsDefeated` counts every demon win from any source, as section 9 says.
- **Tquilla's settings (read only).** The ice house holds the fluffy bunny. The bells are `0000000`, and no Choir demon has been fought. `hpAutoRecovery` is −0.05. The Habitats, Gregarious and VHS counters are clear, and `mappingMonsters` is false. The Sword's target is urchin urchin, and `_swordOfSWordsKills` is capped at 100. The consult macro allows Turtle Tamers 8 misses.
- **loathers.net, read again.** It confirms the rules the plan cites: natural encounters only, no Peridot or Map picks, the 66 cap, 7 free vibrating demons, three consumables a day at over +234%, the yellow ray, "can't banish the base monster" and bells changeable at any time in aftercore.

| Figure | Plan | Mine |
|---|---|---|
| Overdressed at +800%, base / accessories | 2,600 / 12,600 | 2,606 / 12,613 |
| All ten pieces (Feel Envy) | 30,900 | 30,924 |
| Foods / drinks, latest sales | 47,000 / 33,000 | 46,966 / 33,000 |
| Sunglasses rate, visit at 38.6M | 1 in 7,100 to 7,200 | 1 in 7,116 to 7,217 |
| 10-Meat bell at +1,700% | about 128,000 | 127,800 |
| Sword at +520%, 100 kills | 31 accessory copies | 31 |

## Findings

1. **Nit. Section 3.4 *Safety*: the knife-faced demon's HP formula is ambiguous, and its miss risk is overstated.** `MonsterData.getHP` computes 0.75 × (the capped Muscle figure + monster level). The plan's "three quarters of its Muscle figure plus monster level" can be read as 0.75 × Muscle + ML. The 7,500 ceiling at ML 0 is right. Tquilla is a Turtle Tamer with a melee whip, so the hit stat is Muscle. Base Muscle alone was 10,991 on 12-05, above the 10,000 cap on the demon's defence, and buffed Muscle was about 46,000. So with no +ML, a melee hit cannot miss. The demon's attack is Tquilla's Moxie, about 1,200 buffed, so its hits are small. The advice is safe as it stands. *Fix:* replace "its HP three quarters of its Muscle figure plus monster level" with "its HP three quarters of (its Muscle figure plus monster level)". Replace "but a melee attack may miss it (the consult macro aborts after eight misses)" with "and with no +monster level Tquilla's Muscle (base about 11,000) is above its defence cap, so a melee hit should not miss (the consult macro aborts after eight misses)".

Nothing else needs correcting. The replacement rule, free and paid demons, caps, drops, item drop floors, the zone choice and ice house, the wanderer checks, the locket rules, the workshed change and visit structure, and the safety stops all hold.

## Not verified

- The rules the plan marks untested: locket acceptance, every encounter becoming the demon, drops on locket repeats, the bells surviving removal, steps after the nightcap, and the Sword carrying the demon's drops at Tquilla's item drop.
- What happens if a demon, or its phylum, is banished when it would replace a crate. The two-crate stop limits the loss.
- Crimbo 2026 holiday wanderers in Noob Cave, OnlyFax's lists and the KoL wiki (it refuses automated fetches).
