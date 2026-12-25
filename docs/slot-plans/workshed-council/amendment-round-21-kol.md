# Amendment round 21: KoL game rules

**Score: 9.8 / 10.** I would approve after one small fix. The Choir rules the amendment relies on still match KoLmafia's code and data and the loathers.net analysis. Round 20's fixes are in the plan. One point is missing: the locket's daily reminiscences are already fully used.

## What I checked

- **KoLmafia `main` is still `02f3e33b92`.** I read `HellsBellChoirManager` and `HellsBellsCommand` again. The zone's monsters are sorted by MD5 and the left four bells pick one, modulo the count, so a one-monster zone always gives its one monster. `hellsbells familiar vibrating` and `hellsbells none` parse as the plan uses them.
- **Demons and crate (`monsters.txt`).** All seven are `Scale: 0` and `Init: -10000`, capped at 250 (the knife-faced demon at 10,000). Only the vibrating demon is `NOWISH`. The foods and drinks are c30, the base pieces 10, the accessories 5 and the case c0. The crate has HP 1. 30% × 3.34 = 100.2%, so +234% is right.
- **Round 20 dispositions.** The free test and the extra fights now leave choice 1643 and restore HP. Follow-up 8's dress string excludes the Peridot and checks `mappingMonsters`. *Where* names `_monsterHabitatsFightsLeft`, `beGregariousFightsLeft` and `spookyVHSTapeMonster`, and all three match `defaults.txt`.
- **loathers.net, read again.** It confirms natural encounters only, no Peridot or Map picks, the 66 cap, 7 free vibrating demons, three foods or drinks a day at over +234%, the yellow ray, "can't banish the base monster", and bells changeable at any time in aftercore.
- **Locket (`LocketManager`).** Monsters already reminisced today are left off the menu, so each monster can be fought once a day, three a day in all. The session logs from 12-10 to 12-24 show **all three reminiscences used every day**. garbo used one on a Witchess piece (Bishop or Knight), and the route used the others (Mer-kin baker on most days).

| Figure | Plan | Mine |
|---|---|---|
| Box, average / 12-22 to 12-24 sales | 58.5M, 13 sales at 56M to 59M | 58.5M, 13 sales at 56.0M to 59.0M |
| Pocket wish, latest sales | 49,000 to 49,950 | 49,000 to 49,950 |
| Lip coil, latest sale | 3,500 | 3,500 |
| Sunglasses case, average | 38.6M | 36.9M (no decision changes) |

## Findings

1. **Minor. Sections 3.4 (*Later visits*, *The Sword of S Words*), 6.2 and 6.4: the plan treats the demons' locket repeats as if reminiscences were free.** The locket allows three a day, and every one was used on each day from 12-10 to 12-24. So three demon repeats would take all of them. That includes garbo's Witchess fight, which comes later in the day and finds the locket spent. The Sword seed and its move back take one each too. On the seed day the seed fight itself is that day's overdressed repeat, and on the move-back day only two demons can be repeated. 6.3 says "before the reminiscence's other use", but 3.4 and 6.4 do not. 6.4's delay cost of 8,000 to 17,000 a day is therefore gross. The recommendation does not change, because it rests on the goals. *Fix:* in 3.4 *Later visits*, after "(three reminiscences a day)", add: "The locket allows three a day, each monster once, and all three were used every day from 12-10 to 12-24 (garbo's Witchess piece and the route's picks), so each repeat replaces one of those, and is worth its goods less that fight's value; the Sword seed and its move back each use one too." In 6.4, after "about 8,000 to 17,000 a day", add "before the value of the reminiscences the repeats replace".

2. **Nit. Section 3.4 *As the keeper*: the 10-Meat bell is counted as 7,100 a day without a label.** No source says whether Meat drop raises the bell's 10 Meat. At Tquilla's +1,700% it would be about 180 a fight, or about 128,000 a day. "Never the keeper" holds either way, since the train set gives 188,000 to 237,000 with items. *Fix:* after "7,100 from the 10-Meat bonus (710 fights)", add "(if Meat drop does not raise it, untested; if it does, about 128,000, still under the train set)".

Nothing else needs correcting: the replacement rule, free and paid demons, caps, item drop floors, zone choice, wanderer checks, locket text, workshed change rules and safety rules all hold.

## Not verified

- Whether the Peridot offers a pick in a one-monster zone, and Crimbo 2026 holiday wanderers in Noob Cave.
- The rules the plan marks untested: locket acceptance, every encounter becoming a demon, conditional drops on locket repeats, the bells surviving removal, and steps after the nightcap.
- The KoL wiki (it refuses automated fetches) and OnlyFax's lists.
