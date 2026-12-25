# Amendment round 6: KoL game rules

**Score: 9.9 / 10.** I would approve with one nit. Every game rule the amendment relies on matches KoLmafia's code and data and loathers.net, and the round 5 fixes are in the plan as the dispositions say.

## What I checked

- **KoLmafia `main`, read today.** `HellsBellsCommand`: `familiar` is 1001, `vibrating` 010, and `none` silences both. It refuses unless the Choir is installed, sends nothing when the setting already matches, and reads anything that is not seven bits as `0000000`. So 4.1's "never set `unread` before `hellsbells none`" is right. `HellsBellChoirManager`: MD5 order over the zone's monsters, then `value mod count`. `CampgroundRequest.workshedItems` has 16 entries. `ChoiceControl` puts 1643 in `canWalkFromChoice`. `MonsterData.getRawHP`/`getRawAttack`: the scaling model as 3.4 describes it.
- **Barf order, recomputed** with `md5sum` on `hellsbells:442:<id>`: family (1759), garbage (1760), angry (1758). So 1001 and 0000 pick the family and 1000 picks the angry tourist, as 3.4 says.
- **Data.** `monsters.txt` 2547 to 2553: all have `Scale: 0` and `Init: -10000`, with no Meat. The knife-faced demon's cap is 10,000 and the others' 250. Only the vibrating demon is `NOWISH`. The foods and drinks are c30, the equipment 10/5, the case c0. `combats.txt`: Noob Cave (crate) and The Dire Warren (fluffy bunny) each have one monster at 100. `items.txt`: all six workshed numbers are above 9104, the DNA lab and Mayo Clinic are below, and the eight non-IoTM worksheds are 6964 to 7140. The Hellish harness is a shirt. `modifiers.txt`: Driving Observantly gives +50% Meat and +50% item drop.
- **loathers.net, read again.** Natural encounters only, not Peridot or Map picks. 66 a day. The first 7 vibrating demons are free. All three consumables need ">234%" item drop, with a cap of 3 a day. The overdressed demon can be yellow-rayed. Bells can be changed at any time in aftercore. To meet a demon more often, banish the zone's other monsters. "You can't banish the base monster."
- **Read-only state** (preferences and logs): bells `0000000` and the Choir counters at 0. The bunny is in the ice house. `hpAutoRecovery` is −0.05 and `_feelEnvyUsed` is 0. No log line uses the box. Tquilla has Torso Awareness, so the Hellish Leathers outfit can be worn for the Cenobite Tattoo.
- **Round 5 dispositions.** All three are applied: the open-fight path in *Safety* and follow-up 8, the wanderer counters and wanderer gear, and the wording on copies and banishing.

| Figure | Plan | Mine |
|---|---|---|
| c30 certain at | +234% | 30% × 3.34 = 100.2% |
| Overdressed at +800% | 0.9 / 0.45 a piece | 0.9 / 0.45 |
| Block cost | about 30,000 | 6 × 4,600 + 7 × (265 to 334) = 29,500 to 29,900 |
| Sunglasses rate, keeper / visit at 38.6M | 1 in 4,710 to 5,180 / 7,100 to 7,200 | 4,709 to 5,178 / 7,116 to 7,217 |
| Morning 66 fights without the train | 17,500 to 22,000 | 17,490 to 22,044 |

## Findings

1. **Nit (clarity), 3.4 *Safety*.** The text says a demon's "HP three quarters of Muscle, each plus monster level, capped at 250 (the knife-faced demon at 10,000) before monster level". In `getRawHP` the cap applies to Muscle *before* the three quarters. So the knife-faced demon has at most 7,500 HP before monster level, and the other six at most 187. Tquilla's logged hits are 33,000 to 39,000, so one hit that lands kills any demon, and that is why only misses matter. The current wording reads as though the knife-faced demon could have 10,000 HP. *Fix:* "…and its HP three quarters of its Muscle figure, where each figure is capped at 250 (the knife-faced demon at 10,000) and monster level is then added. So the knife-faced demon has at most about 7,500 HP and dies to one hit that lands, but…"

## Not verified

- These are labelled untested in the plan and are settled by the block itself:
  - whether the locket takes the demons;
  - whether every encounter in a one-monster zone becomes the demon;
  - whether locket or wished demons drop the conditional foods and drinks;
  - whether the bells survive removal;
  - whether setting the bells works after the nightcap.
- KoL's real hit and damage formulas, beyond KoLmafia's model, and Tquilla's buffed Muscle in the block's outfit, which decides how often the knife-faced demon is missed. Whether winning initiative means a demon answers Sing Along at all (the plan assumes once, which is the cautious reading).
- The Time-Spinner's release month. My brief says October 2016; the plan and its source paper say September 2016. The wiki refuses automated fetches. It changes nothing, because ownership follows item numbers and every workshed is clearly on one side of 9104.
- Whether OnlyFax lists the vibrating demon, and whether the train's diner copy of a demon food counts toward the three-a-day cap (6.3 says "may").
