# Amendment round 7: KoL game rules

**Score: 9.8 / 10.** I would approve after one minor fix. Every game rule the amendment relies on still matches KoLmafia's code and data and loathers.net, and the round 6 fixes are in the plan. One later-visit figure quietly assumes the farming outfit's item drop, which the block's own dress rule does not give.

## What I checked

- **KoLmafia `main`, read today.** `HellsBellChoirManager`: monsters sorted by the MD5 of `hellsbells:<zone>:<monster>`, then `value mod count` on the left four bits. `HellsBellsCommand`: 1000 is "10 Meat" (a flat per-fight gain, so the keeper's 7,100 stands), 1001 is familiar experience, 010 is the vibrating demon. `FightRequest`: the locket's "warm light" (added), "already a photo" and "too painful" (refused) lines. `defaults.txt`: `hellsBellChoirBells`, `_hellsBellChoirDemonsDefeated`, `_vibratingDemonsDefeated`, `_workshedItemUsed`, `_feelEnvyUsed` and `_genieFightsUsed` all exist.
- **Barf order, recomputed** with `md5sum` (zone 442): family 14927..., garbage 5dd19..., angry cc5b1.... So 1001 picks the family and 1000 the angry tourist, as 3.4 says.
- **Data.** `monsters.txt` 2547 to 2553: `Scale: 0`, `Init: -10000`, no Meat. The knife-faced cap is 10,000 and the others' 250. Only the vibrating demon is `NOWISH`. Foods and drinks c30, equipment 10/5, case c0. `combats.txt`: Noob Cave (crate) and The Dire Warren (bunny) have one monster at 100. `adventures.txt`: the Warren is `nowander` and Noob Cave is not. `items.txt`: products 12398 to 12413 and the case tradeable, the Choir and the sunglasses not. `outfits.txt` 192 matches the Cenobite set.
- **Read-only state.** Bells `0000000`, Choir counters 0, `_workshedItemUsed` false, `hpAutoRecovery` −0.05. Only the bunny is banished (ice house). No banished phylum.
- **Round 6 dispositions.** K1 (HP cap before the three quarters), the `try`/`finally`, the seven-digit check, the skipped-demon question and the keeper and visitor lists are all applied.

| Figure | Plan | Mine |
|---|---|---|
| c30 certain at | +234% | 30% × 3.34 = 100.2% |
| Block cost | about 30,000 | 6 × 4,600 + 7 × (265 to 334) = 29,500 to 29,900 |
| Wishes and fax | about 290,000 | 6 × (42,946 + 4,600) + 4,600 = 289,900 |
| Overdressed fight at +800% | about 15,000 | 15,228 |
| Same fight at +234% | not stated | 0.334 × 2,905 + 0.167 × 28,029 = about 5,650 |

## Findings

1. **Minor, 3.4 *Later visits* and follow-up 8.** The later Choir morning ("about 20 fights, mostly without Feel Envy (0.9 or 0.45 of a piece a turn) ... about 300,000") needs about +800% item drop. The only dress rule the plan gives for Choir fights is the block's "at least +234%", and follow-up 8's worker dresses "for item drop with the locket". At +234% a fight gives about 5,650, not 15,228, so 20 fights bring about 113,000 against about 130,000 of costs: a loss. Rule 2 measures a morning first, so the harm is one bad morning, but a worker built to the text would cause it. *Fix:* in *Later visits*, after "(0.9 or 0.45 of a piece a turn)": "at Tquilla's farming item drop of about +800%; at the block's +234% floor a fight gives only about 5,650, and the morning loses money". In follow-up 8: "later overdressed mornings dress for maximum item drop, not the block's floor".

2. **Nit, 4.1 rule 0.** "A demon still missing after the second block goes to Sacha as a question: a third Choir morning ... or one wish (about 50,000)." The vibrating demon is `NOWISH`, so for it the alternative is the fax of 6.3. *Fix:* "or one wish (about 50,000; for the vibrating demon, which cannot be wished for, the fax of section 6.3)".

3. **Nit, 3.4 *Where*.** The plan excludes the ice-house zone because a banished base monster is taken to give no demon. Any banish of the crate would do the same, and a phylum banish counts: the crate is a construct, and Patriotic Screech banishes a phylum for 100 turns, through rollover (`BanishManager`). None is active now. *Fix:* add "and that `is_banished($monster[crate])` is false (it also covers phylum banishes)" to the checks before the first fight.

## Not verified

- These stay labelled untested and are settled by the block: the locket taking the demons; every encounter in a one-monster zone becoming the demon; locket or wished demons dropping the conditional foods and drinks; the bells surviving removal; setting the bells after the nightcap.
- KoL's real to-hit and damage formulas beyond KoLmafia's model, so how often the knife-faced demon is missed.
- The Time-Spinner's month (my brief says October 2016, the plan September). It changes nothing: every workshed is clearly on one side of item 9104.
- Whether OnlyFax lists the vibrating demon, and whether the train's diner copy of a demon food counts toward the cap.
