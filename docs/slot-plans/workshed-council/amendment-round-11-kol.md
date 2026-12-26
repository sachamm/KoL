# Amendment round 11: KoL game rules

**Score: 9.9 / 10.** I would approve with two nits. Every game rule the amendment relies on matches KoLmafia's code and data and the loathers.net analysis, and the round 10 fixes are in the plan as worded.

## What I checked

- **KoLmafia `main`, read today.** The head is still `02f3e33b92`. `HellsBellChoirManager` is unchanged: it sorts a zone's monsters by the MD5 of `hellsbells:<zone>:<monster>`, then takes the left four bits `mod` the count, so a one-monster zone always gives its one monster. `HellsBellsCommand` accepts `familiar vibrating`, `overdressed` and `none`. If the setting already matches, it sends nothing. It reports an error if the setting does not change. `CampgroundRequest.workshedItems` has 16 entries, as 2.1 says.
- **Barf order.** I recomputed the MD5 order for zone 442: family (1759), garbage (1760), angry (1758). So 1000 picks the angry tourist and 1001 and 0000 pick the family, as 3.4 says.
- **Data.** In `monsters.txt` the seven demons have `Scale: 0`, `Init: -10000`, phylum demon and no Meat. The caps are 10,000 for the knife-faced demon and 250 for the rest. Only the vibrating demon is `NOWISH`. The foods and drinks are c30, the equipment 10 and 5, the case c0. In `combats.txt`, Noob Cave has only the crate and The Dire Warren only the bunny, both at 100. Noob Cave has no `nowander` flag. In `items.txt`, the Choir and the sunglasses cannot be traded, but the box and the case can. In `modifiers.txt`, Driving Observantly gives +50 Meat, +50 item and +50 booze drop.
- **Scaling.** In `MonsterData.getHP`, a scaling monster's HP is 0.75 × (min(Muscle, cap) + ML). The six capped demons therefore attack at most 250 + ML, so only the knife-faced demon matters. At full HP, the abort line (20% to 25% of 59,030) cannot be reached in a few rounds.
- **loathers.net, read today.** It confirms natural encounters only (not Peridot or Map picks), the 66 cap, 7 free vibrating demons, three foods and three drinks a day, and that the overdressed demon can be yellow-rayed. It also says the base monster cannot be banished. Nothing contradicts the plan.
- **Read-only state.** Bells `0000000`, `_workshedItemUsed` false, `_feelEnvyUsed` and `_genieFightsUsed` 0. Only the bunny is banished (ice house), and `banishedPhyla` is empty. `hpAutoRecovery` is −0.05.
- **Round 10 dispositions 5, 7 and 8.** The holster ban, the free kill counted as paid, section 9's "not a free demon", the dress string, "30 to 59" and the "I Voted!" sticker are all applied.

| Figure | Plan | Mine |
|---|---|---|
| c30 certain at | +234% | 30% × 3.34 = 100.2% |
| Overdressed with Feel Envy | about 30,900 | 30,934 |
| Wishes against the block | at least 225,000 | 290,000 − 62,000 = 228,000 |
| Case rate, morning, 38.6M | 1 in 7,100 to 7,200 | 1 in 7,116 to 7,217 |
| Case rate, keeper, 15M | 1 in 1,830 to 2,010 | 1 in 1,830 to 2,012 |

## Findings

1. **Nit, 3.4 *The free test first* and *Extra overdressed fights*.** The extra fights run only "if all seven fights behaved as section 2 expects". If the locket refuses all four of the first demons, the block stops after four fights, so the extra fights never run. Their value is equipment, though, and does not need the locket. The four fights already test what the condition protects: each was a demon, the vibrating demon was free and the paid ones took a turn. The chance is small, because no demon is `NOCOPY`, but the plan would give up about +175,000 for no reason. *Fix:* in the extra-fight condition, after "if all seven fights behaved as section 2 expects", add "(or, if the locket refused all four, the four fought)". Make the same change in follow-up 8.

2. **Nit, 3.4 *Safety*.** The text says that each figure is "capped at 250 (the knife-faced demon at 10,000) and monster level is then added". For HP, KoLmafia adds ML before taking three quarters. The plan's ML ban makes this harmless. *Fix:* "its HP three quarters of its Muscle figure plus monster level, where the Muscle figure is capped at 250 (the knife-faced demon at 10,000)".

## Not verified

- These are labelled untested, and the block settles them: the locket accepting the demons; every encounter in a one-monster zone becoming the demon; locket repeats dropping the conditional foods and drinks; the bells surviving removal; setting the bells after the nightcap.
- Whether the 10-Meat bell gives a flat 10 Meat or is raised by Meat drop. The plan counts it as flat. If it is raised (about ×18), the keeper figure would go up to about 128,000 of Meat. That is still below the train set with its items, so "never the keeper" stands either way.
- Whether a banish of the demon phylum (Patriotic Screech) would block a replacement. `banishedPhyla` is empty today, and the two-crate stop would cap the cost at about 9,200.
- Whether the game's 66 cap counts locket or wished demons, and whether a free kill works on a demon.
- KoL's real chance to hit the knife-faced demon, beyond KoLmafia's model. OnlyFax's lists.
