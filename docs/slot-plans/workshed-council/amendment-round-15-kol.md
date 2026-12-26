# Amendment round 15: KoL game rules

**Score: 10 / 10.** I approve as is. I checked every game rule the amendment uses against KoLmafia's code and data, the loathers.net analysis and Tquilla's read-only state, and all of them hold. The round 14 dispositions are in the plan as recorded, and I found no new error.

## What I checked

- **KoLmafia `main`, read today.** The head is still `02f3e33b92` (2026-12-24). `HellsBellChoirManager.getDemonReplacement` sorts a zone's encounterable monsters by the MD5 of `hellsbells:<zone id>:<monster id>`. It then takes the left four bits `mod` the count, so a one-monster zone always gives its one monster. `HellsBellsCommand` takes `familiar vibrating` as passive plus demon. Given one demon name, it keeps the passive. It sends nothing when the setting already matches, reads a non-binary setting as `0000000`, refuses unless the Choir is installed, and treats `none` as `0000000`. Section 4.1's silencing order (never set `unread` before `hellsbells none`) is right.
- **Barf order, recomputed.** MD5s for zone 442: family (1759) `1492...`, garbage (1760) `5dd1...`, angry (1758) `cc5b...`. So 0000 gives the family, 1000 (10 Meat) the angry tourist and 1001 (familiar experience) the family, as section 3.4 says.
- **Data.** In `monsters.txt`, all seven demons have `Scale: 0`, `Init: -10000`, phylum demon and no Meat. The knife-faced demon's cap is 10,000 and the others' is 250. Only the vibrating demon is `NOWISH`, and none is `NOCOPY`. Foods and drinks are c30. The mask, harness and chaps drop at 10, the seven accessories at 5, and the case at c0. In `combats.txt`, Noob Cave has only the crate and The Dire Warren only the bunny. In `adventures.txt`, Noob Cave (240) has no `nowander` flag and the Warren (92) does.
- **loathers.net, read today.** The page gives the 66 cap. It says replacement happens on "natural encounters" only (not Peridot or Map the Monsters picks). It says "the first 7 vibrating demons ... per day are free" and has the "7 delay turns into 7 free fights" sentence. It also has the base-monster banish sentence, says the foods and drinks are capped at 3 a day and need more than +234% item drop, says a yellow ray works on the overdressed demon, says the knife-faced demon scales "up to 10,000", and says aftercore bells change "at any time". All of this matches sections 2 and 3.4.
- **Read-only state.** Bells are `0000000`. `_workshedItemUsed` is false, and `_feelEnvyUsed`, `_genieFightsUsed` and both demon counters are 0. Only the bunny is banished (ice house). `hpAutoRecovery` is −0.05. No Choir line appears in the 12-23 or 12-24 session logs, so the box is still unopened.

| Figure | Plan | Mine |
|---|---|---|
| Barf picks, 1000 / 1001 | angry / family | 8 mod 3 = 2 (angry), 9 mod 3 = 0 (family) |
| c30 certain at | +234% | 30% x 3.34 = 100.2% |
| Overdressed at +800% | 0.9 / 0.45 a piece | 10% x 9, 5% x 9 |
| Overdressed goods at +800% | about 15,000 | 2,615 + 12,613 = 15,228 |
| Most tourists lost | about 304,000 | 66 x 4,600 = 303,600 |
| Case rate, keeper day, 38.6M | 1 in 4,710 to 5,180 | 1 in 4,709 to 5,178 |
| Case rate, morning, 38.6M | 1 in 7,100 to 7,200 | 1 in 7,116 to 7,217 |
| Wishes against the block | about 225,000 | 6 x 47,546 + 4,600 - 62,000 = 227,876 |

- **Round 14 dispositions.** All ten are applied: about 9,000 for the overdressed repeat (6.3), the belt's spike (3.4 *Markets*), "five of the six" (3.4), 0.5% to 1% (6.4), the +70,000 low case (sections 1, 3, 3.5 and 6.4), the combat-settings check (3.4 *Where*), the game value read when the choice is still shown (4.1), the arming date (follow-up 9), the package map's use (4.3), and the diet's stale ranks (6.2, 3.4 *Finish*).
- **Locket and wishes.** The plan has three reminiscences a day and one per monster a day, and each repeat costs a turn. It has at most three wished fights a day. Feel Envy has three casts a day and drops every regular item, so all ten pieces drop and the c30 foods are not relied on. All of this is right.

## Findings

None. The game rules, caps, drop rates, turn costs, locket rules, workshed change rules and HP safety steps are right. Each rule that no source settles is labelled untested, and the block tests it before it costs much.

## Not verified

- These are labelled untested, and the block or the first visits settle them: whether the locket accepts the demons, whether every encounter in a one-monster zone becomes the demon, whether locket repeats drop the conditional foods and drinks, whether the bells survive removal, and whether evening steps work after the nightcap.
- Whether the 66 cap counts the free vibrating demon. If it does not, the plan's 59 is the cautious figure.
- How much damage the knife-faced demon takes and whether hits land. Its defence scales to Tquilla's Muscle, up to 10,000, while the logged 33,000 to 39,000 hits were on tourists with 100 defence. The plan allows for misses and a few rounds.
- Turn-taking interruptions in Noob Cave other than wanderers, such as a June cleaver noncombat if the cleaver is worn. Each would cost at most a turn, and item-drop dress is unlikely to include it.
- Release months other than the Time-Spinner's. The item-number cut-off decides ownership either way. The KoL wiki refuses automated fetches, and I did not check OnlyFax's lists.
