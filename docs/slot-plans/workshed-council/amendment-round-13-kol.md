# Amendment round 13: KoL game rules

**Score: 9.9 / 10.** I would approve with one nit. Every game rule the amendment relies on matches KoLmafia's code and data and the loathers.net analysis. The round 12 fixes are in the plan as the dispositions say.

## What I checked

- **KoLmafia `main`, read today.** The head is still `02f3e33b92`. `HellsBellChoirManager` sorts a zone's monsters by the MD5 of `hellsbells:<zone>:<monster>` and takes the left four bits `mod` the count, so a one-monster zone always gives its one monster. `FightRequest` counts `_hellsBellChoirDemonsDefeated` for all seven demons by name, whatever the source. It reads the locket's "warm light", "already a photo" and "too painful" as the plan says. `KoLAdventure` always allows Noob Cave and The Dire Warren.
- **Data.** `combats.txt`: Noob Cave has only the crate, at 100. `adventures.txt`: Noob Cave has no `nowander` flag. `monsters.txt`: all seven demons have `Scale: 0`, `Init: -10000` and no Meat. The knife-faced demon's cap is 10,000 and the others' 250. Only the vibrating demon is `NOWISH`. Foods and drinks are c30, equipment 10 and 5, the case c0. `items.txt`: the 16 products are 12398 to 12413, all tradeable. The Choir (12397) and the sunglasses (12414) cannot be traded. The box and the case can. Hellish Leathers is the mask, harness, chaps and face-knife.
- **loathers.net, read in full today.** It confirms natural encounters only (not Peridot or Map picks), the 66 cap, 7 free vibrating demons, three foods and three drinks a day (all three at more than +234%), yellow rays on the overdressed demon, and the banish caveat.
- **Read-only state.** Bells `0000000`, `_workshedItemUsed` false, `_feelEnvyUsed` and `_genieFightsUsed` 0. Only the bunny is banished (ice house). No habitat, back-up, Enamorang or Digitize use is pending.
- **Knife-faced safety.** Tquilla is a Turtle Tamer, with buffed Muscle about 46,000 and Moxie about 1,175 in the 12-05 capture. The demon's defence is 10,000 plus ML, so a melee hit should land and kill. Its attack is only Tquilla's Moxie. The plan's caution (no +ML, full HP, abort handling) is more than enough.
- **Round 12 dispositions.** 7,500 HP "by KoLmafia's model", "each other one a paid turn", "62 after four", "goods of about 6,500", a single "as in 6.2", and +330% are all in the plan.

| Figure | Plan | Mine |
|---|---|---|
| Barf picks: 1000 / 1001 | angry / family | MD5 order family, garbage, angry: 8 mod 3 = 2, 9 mod 3 = 0 |
| c30 certain at | +234% | 30% × 3.34 = 100.2% |
| Block goods | about 111,000 | 46,966 + 33,000 + 30,934 = 110,900 |
| Stop at +330% | goods about 6,500, about 4,900 after 25% | 7,275 × 0.9 = 6,548; × 0.75 = 4,911 |
| 20 extra fights | +110,000 to +175,000 | 107,500 to 176,000 |
| Feel Envy on an extra fight | +10,600 to +14,000 | 10,601 to 14,135 |
| Wishes against the block | about 225,000 | 289,876 − 62,000 = 227,900 |
| Case rate, morning, 38.6M | 1 in 7,100 to 7,200 | 1 in 7,116 to 7,217 |

## Findings

1. **Nit, 3.4 *Safety*.** The plan says "Tquilla's combat opens with Sing Along, so a demon still answers once". In `smmConsult.ash`, Sing Along comes after Feel Envy and the Heartstone steal, and it depends on the BoomBox song. With Total Eclipse of Your Meat it needs `min_meat > 0`, and demons have no Meat. With Food Vibrations (today's song) it needs the default attack to be a skill, but a Turtle Tamer attacks with a weapon. So against a demon, Sing Along will usually not be cast. The conclusion is still safe, because the plan heals to full whatever happens. *Fix:* "Tquilla's combat script may spend rounds before it attacks (Feel Envy, the Heartstone steal, debuffs, and Sing Along with some BoomBox songs), so a demon may answer once or more".

## Not verified

- These are labelled untested, and the block settles them: whether the locket accepts the demons, whether every encounter in a one-monster zone becomes the demon, whether locket repeats drop the conditional foods and drinks, whether the bells survive removal, and whether installing, driving and setting the bells work after the nightcap.
- Whether the game's 66 cap counts the free vibrating demon. If it does not, the cap leaves 60 extra fights, not 59, so the plan's figure is the cautious one.
- Whether the 10-Meat bell is raised by Meat drop. "Never the keeper" holds either way.
- Whether Crimbo 2026 adds wanderers in ordinary zones. A wanderer is not counted as a miss, so each one only costs a paid turn.
- KoL's exact formulas for hit chance and melee damage, checked only against KoLmafia's model. OnlyFax's lists, and the wiki, which refuses automated fetches.
