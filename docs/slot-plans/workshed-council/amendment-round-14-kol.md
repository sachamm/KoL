# Amendment round 14: KoL game rules

**Score: 10 / 10.** I would approve as is. Every game rule the amendment relies on matches KoLmafia's code and data, the loathers.net analysis and Tquilla's read-only state. The round 13 fix (Sing Along) is in the plan as the dispositions say, and I found no new error.

## What I checked

- **KoLmafia `main`, read today.** The head is still `02f3e33b92`. `HellsBellChoirManager` sorts a zone's encounterable monsters by the MD5 of `hellsbells:<zone>:<monster>` and takes the left four bits `mod` the count, so a one-monster zone always gives its one monster. `HellsBellsCommand` maps 1000 to 10 Meat and 1001 to familiar experience. It accepts `familiar vibrating`, keeps the passive when given only a demon, sends nothing when the setting already matches, and reads a non-binary setting as `0000000`. The ASH function `hells_bells_demon_replacement` passes the setting to `substring(0, 4)` and `parseInt`, so it throws on `unread`, as follow-up 9 says.
- **Fight parsing.** `FightRequest` counts `_hellsBellChoirDemonsDefeated` for all seven demons by name, whatever the source, and `_vibratingDemonsDefeated` for the vibrating one. For the locket, "warm light" and "already a photo" record the monster. Only "warm light" and "too painful" are logged. This matches 3.4, section 9 and follow-up 8.
- **Data.** `monsters.txt`: all seven demons have `Scale: 0`, `Init: -10000`, phylum demon and no Meat. The knife-faced demon's cap is 10,000 and the others' 250. Only the vibrating demon is `NOWISH`. Foods and drinks are c30, the mask, harness and chaps 10, the seven accessories (face-knife included) 5, and the case c0. `items.txt` and `modifiers.txt`: the face-knife is an accessory, and all seven accessories only change the avatar. `combats.txt`: Noob Cave has only the crate, and The Dire Warren only the bunny, both at 100. `adventures.txt`: Noob Cave (240) has no `nowander` flag. Driving Observantly also gives +50% booze drop, which only helps the drinks.
- **Read-only state.** Bells `0000000`. `_workshedItemUsed` false. `_feelEnvyUsed`, `_genieFightsUsed` and both demon counters 0. Only the bunny is banished (ice house). `hpAutoRecovery` −0.05. On the morning of 12-24, before the diet, Tquilla had 153 adventures, so a 66-fight block fits before `smmdaily`.
- **HP healing.** `smmSpendRestoreOwnedHP` turns off mall, NPC and coinmaster buying and takes rests out of the recovery lists, so follow-up 8's heal spends no turn.

| Figure | Plan | Mine |
|---|---|---|
| Barf picks: 1000 / 1001 | angry / family | MD5 order family, garbage, angry: 8 mod 3 = 2, 9 mod 3 = 0 |
| c30 certain at | +234% | 30% × 3.34 = 100.2% |
| Overdressed at +800% | 0.9 and 0.45 a piece | 10% × 9, 5% × 9 |
| Block goods | about 111,000 | 47,000 + 33,000 + 30,900 = 110,900 |
| Wishes against the block | about 225,000 | 6 × (42,946 + 4,600) + 4,600 − 62,000 = 227,900 |
| Case rate, keeper day, 38.6M | 1 in 4,710 to 5,180 | 1 in 4,709 to 5,178 |
| Case rate, morning, 38.6M | 1 in 7,100 to 7,200 | 1 in 7,116 to 7,217 |
| Later morning, 20 fights | +75,000 to +144,000 | 273,600 or 205,200, less 130,000 |

## Findings

None. The game rules, caps, drop rates, turn costs, locket rules, workshed change rules and the safety steps are right. Each rule that no source settles is labelled untested, and the block tests it before it costs much.

## Not verified

- These are labelled untested, and the block settles them: whether the locket accepts the demons; whether every encounter in a one-monster zone becomes the demon; whether locket repeats drop the conditional foods and drinks; whether the bells survive removal; and whether installing, driving and setting the bells work after the nightcap. I found no KoLmafia text that refuses Asdon driving while overdrunk.
- Whether the game's 66 cap counts the free vibrating demon. If it does not, the plan's 59 is the cautious figure.
- The knife-faced demon's damage. Tquilla's logged hits (33,000 to 39,000) were on tourists. If KoL takes the monster's defence off melee damage, a hit on this demon (defence 10,000 plus ML) would be up to about 10,000 lower. It would still be well above its 7,500 to 10,000 HP. The plan already allows for a few rounds.
- Whether the 10-Meat bell is raised by Meat drop. "Never the keeper" holds either way.
- Whether Crimbo 2026 adds wanderers in ordinary zones. A wanderer is not a miss, so each one costs only a paid turn.
- OnlyFax's lists, and the wiki, which refuses automated fetches.
