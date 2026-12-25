# Amendment round 9: KoL game rules

**Score: 9.8 / 10.** I would approve after one minor fix. The game rules hold, and the round 8 fixes are in the plan. The new *Extra overdressed fights* step meets a locket line that the plan's checks do not expect. A worker built to follow-up 8 would stop on the first extra fight.

## What I checked

- **KoLmafia `main`, read today.** `FightRequest` (locket): "warm light" means added and "too painful" means refused. A monster already in the locket gives "already a photo". Only the first two lines are written to the session log. The demon counters: the vibrating demon counts in both, the other six in `_hellsBellChoirDemonsDefeated`. Both count by monster name, whatever the source of the fight. `LocketManager`: each monster once a day (`_locketMonstersFought`).
- **loathers.net, read today.** It gives the 66 cap, natural encounters only (not Peridot or Map the Monsters picks), "the first 7 vibrating demons ... are free", three foods and three drinks a day, and no daily limit on equipment. It says the overdressed demon "can be yellow-rayed" and the case drops "very rarely". It says nothing about copies, the locket, wanderers or free-fight zones, and the plan labels each of those correctly.
- **Data.** `combats.txt`: Noob Cave has only the crate, The Dire Warren only the fluffy bunny, both at 100. `items.txt`: the Choir and the sunglasses cannot be traded; the box and the case can. The six worksheds' numbers match 2.1.
- **Time-Spinner month.** KoLmafia's first Time-Spinner commits are dated 2016-09-01 ("Some Time-Spinner stuff"), so September 2016 is right. My brief's "October" is wrong, which settles the note of rounds 7 and 8.
- **Read-only state.** Bells `0000000`, Choir counters 0, `_workshedItemUsed` false, `_feelEnvyUsed` and `_genieFightsUsed` 0. Only the bunny is banished (ice house).
- **Round 8 dispositions.** My K1 (OnlyFax's looking-for list, in 6.3 and 6.4) and K2 (+250%, with the fallback) are applied as worded.

| Figure | Plan | Mine |
|---|---|---|
| c30 certain at | +234% | 30% × 3.34 = 100.2% |
| Extra overdressed fight | 15,200 goods, 13,700 net of discount, 4,900 cost | 15,228; 13,705; 4,600 + 265 to 334 |
| 20 extra fights | about +175,000 | 20 × (13,705 − 4,900) = 176,100 |
| Block plus 20 extras | within 66 | 27 demons |

## Findings

1. **Minor, 3.4 *Extra overdressed fights* and follow-up 8.** By the time of the extra fights the overdressed demon is already in the locket. Each of them therefore shows "already a photo", not "warm light" or "too painful" (`FightRequest`, `lovelocket.gif` branch). Follow-up 8 records "a demon fight with neither line" as unknown and stops the block. The step's own condition also asks for "the locket's line read". Built to this text, the worker stops after the first extra fight and loses the +175,000. KoLmafia also does not write "already a photo" to the session log, so the session-log fallback in follow-up 8 cannot see it. *Fix:* in follow-up 8, after "recorded as unknown, which stops the block", add: "For a demon already in the locket, as in the extra overdressed fights, the expected line is "already a photo". Read it from the page text (`run_combat()`'s return), because KoLmafia does not log it. Do not count it as unknown." In 3.4 *Then*, add "already a photo" to the lines checked.

2. **Nit, 3.4 *Extra overdressed fights*.** The condition says "each a demon, each a paid turn", but the vibrating demon is free by design. *Fix:* "each a demon, each but the vibrating demon a paid turn".

3. **Nit, section 9 and the 66 cap.** `_hellsBellChoirDemonsDefeated` also counts demons met by locket, fax or wish, so it is not a count of replacements. On the block's morning it is exact, because no repeat comes before it. *Fix:* in section 9, after "`_hellsBellChoirDemonsDefeated`", add "(counts every demon defeated, by any source)".

## Not verified

- These stay labelled untested, and the block settles them: the locket taking the demons, every encounter in a one-monster zone becoming the demon, locket repeats dropping the conditional foods and drinks, the bells surviving removal, and setting the bells after the nightcap.
- Whether the game's 66 cap counts locket or wished demons.
- KoL's real hit chance against the knife-faced demon, beyond KoLmafia's model.
- Whether `smmConsult.ash` would banish or free-kill a demon in Noob Cave. A free kill saves a turn. A banish would end the zone's demons, and the two-crate stop catches that.
