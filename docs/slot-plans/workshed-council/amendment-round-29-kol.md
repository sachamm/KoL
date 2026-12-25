# Amendment round 29: KoL game rules

**Score: 10 / 10.** I would approve as is. Every game rule the amendment relies on still matches KoLmafia's code and data and Tquilla's logs. Round 28's fixes are in the plan, and the new wish costing describes the genie bottle correctly.

## What I checked

- **KoLmafia `main` is still `02f3e33b92` (12-24).** `HellsBellChoirManager` last changed on 12-12 and `HellsBellsCommand` on 12-12 (#402, which added `none`). No later commit touches the Choir. `monsters.txt` has changed since 12-20 only for unrelated items (#4076).
- **The demons in `monsters.txt`, downloaded again.** All seven are `Scale: 0`, `Init: -10000`, phylum demon, with no Meat. The knife-faced demon is capped at 10,000 and the rest at 250. Only the vibrating demon is `NOWISH`. Foods and drinks are c30. The overdressed demon has three base pieces at 10 and seven accessories at 5, ten in all. The case is c0. None is a boss.
- **`modifiers.txt`.** The Hellish Leathers outfit gives Familiar Experience +6, as 6.2 says. The six avatar accessories are "Changes Your Avatar" only. The black sunglasses have no modifier in KoLmafia's data. The Everything Looks cut comes from loathers.net, and the sources paper cites it.
- **The genie wishes (new in round 28).** In the 12-20 to 12-24 session logs, the daily audit shows "genie wishes: 3 of 3 ... used" and three pocket wishes a day go into the case (3,268 on 12-21, 3,277 on 12-24). So "goodnight otherwise turns them into pocket wishes for the case or sale" matches the logs. Wished fights are capped at three a day. That is why 6.3 needs two days for six wishes.
- **Tquilla's state (read only).** Bells `0000000`, `_hellsBellChoirDemonsDefeated` 0, `_feelEnvyUsed` 0, `_hotTubSoaks` 0, `_photocopyUsed` false, `_swordOfSWordsKills` 0, and genie wishes reset to 0 at rollover on 12-25. No log shows the box used.
- **Round 28 dispositions.** All seven are in the plan. The box's price in 6.4 now reads 59.0 million (latest) and 52.7 million (90% of the average). The knife-faced demon stays excluded under (b) and (d) in follow-ups 6, 7 and 10. One Cenobite set stays out to wear, with three of each piece in 6.1, 6.2 and follow-up 1. `smmWorkshedSwitch` declines to remove the Choir on an armed morning.

| Figure | Plan | Mine |
|---|---|---|
| Item drop for a certain c30 drop | +234% | +233.3% |
| Base pieces at +800% (latest sales) | about 2,600 | 0.9 x 2,895 = 2,606 |
| Cenobite set at the latest sales | 5,900 to 7,600 | 5,890 to 7,574 |
| Six paid demon turns | 27,600 | 6 x 4,600 = 27,600 |
| One own wish with its turn | about 43,000 | 38,700 + 4,600 = 43,300 |
| Six wishes and a fax | about 265,000 | 259,800 + 4,600 = 264,400 |
| Sunglasses rate needed, morning visit | 1 in 6,120 to 6,200 | 353,000 to 358,000 / (66 x 33.2M) = 1 in 6,120 to 6,210 |
| Box: latest sale and average | 59.0M and 58.5M | 58,999,999 (12-24) and 58,499,845 |

## Findings

None. These rules all hold:

- the bells and the hash replacement rule;
- natural encounters only, and the 66 cap;
- seven free vibrating demons a day, and a paid turn for each other demon;
- the drops, the conditional drops and the three-a-day caps;
- the +234% and +250% item drop floors;
- Noob Cave as the zone, and the exclusion of the ice-house monster;
- the locket: three reminiscences a day, each monster once;
- Feel Envy, a yellow ray, and three wished fights a day;
- one workshed change a game day, with the evening install and the morning return;
- full HP before each demon fight, and no +monster level for the knife-faced demon.

One small market note, not a game rule: on 12-25 pricegun also shows a lot of 20 pocket wishes at 33,333 beside the sales at 49,000. The plan values wishes at the average and buys at the mall price, so nothing changes.

## Not verified

- The rules the plan marks untested: the locket accepting the demons, every encounter becoming a demon, drops on locket repeats, the bells surviving removal, and steps after the nightcap (opening the box included, which I expect works, since items can be used while overdrunk).
- Whether the six other demons can actually be wished for. The data allows it, and the plan treats it as untested.
- Whether a faxed vibrating demon is free. The plan charges it a turn, which is the cautious side.
- The KoL wiki, which refuses automated fetches, and OnlyFax's live lists.
