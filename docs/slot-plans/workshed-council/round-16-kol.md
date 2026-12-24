# Round 16: KoL game rules

**Score: 9.9 / 10.** The workshed rules, timers, zones and two-day visits are right. I found two nits. The first would make a step added in round 15 fail if it were ever used.

## What I checked

I read the plan, sources, dispositions, snapshot and the round 15 changes. I tested the game claims against the saved KoLmafia data and code, libram's Asdon code, the December session logs and today's pricegun history. I read the KoL papers of rounds 14 and 15 before the log checks, and three other round 15 papers after them.

- **Booze settings (round 15): right.** Items 237, 238, 328, 787, 1004 and 1005 are gin, vodka, whiskey, rum, tequila and boxed wine. All fit libram's fuel rule.
- **Train candies: no conflict with the diet.** `diet.ash` casts Synthesis: Greed with complex candies only. All 39 candies in the snapshot's table are simple ones.
- **Candy hearts: selling is right.** A pink heart gives +20% Meat for 10 turns, about 415 Meat at Barf, against about 610 from a sale after 10%. About 370 pink hearts sell a day, so a 15% share clears 699 in about two weeks. The 670,000 total recomputes.
- **Zones and demons:** underground, indoor and `NOWISH` facts and all drop rates match the data files.

## Findings

1. **Nit: "the last 25 or so Barf fights" collects seven demons only with the right left-hand bells (6.4, follow-up 7).**
   - **Evidence:** the figure assumes that the three tourists are equally common. They are not. On ten December Barf days the most common tourist made up about 48% to 65% of all Barf encounters, and the tourist family only about 9% to 11%. The favourite changes: the angry tourist on seven of the ten days, the garbage tourist on 12-06, 12-13 and 12-14.
   - The left four bells choose which tourist is replaced. I recomputed KoLmafia's formula (`HellsBellChoirManager.getDemonReplacement`) for Barf Mountain:

     | Left bells | Tourist replaced | Chance of seven demons in 25 fights |
     |---|---|---|
     | 0000 (all down) | tourist family | about 1% |
     | 0001 | garbage tourist | near certain on its days, lower on others |
     | 0010 | angry tourist | near certain on its days, lower on others |

     Even with equal shares the chance would be only 78%.
   - **Effect:** none unless Sacha opens the box. Then a wrong setting leaves most demons uncollected.
   - **Fix:** in follow-up 7, after "wear the locket", add: "set the left four bells to the day's most common tourist (0010 angry, 0001 garbage; check the first replacement), and stop when all seven are in".

2. **Nit: "more than a year" of rum assumes that the train's vodka is burned, but follow-up 4 excludes vodka (3.1).**
   - **Evidence:** vodka was 80 of the train's 486 bottles from 12-17 to 12-23, or about 28 of 173 a day. Without it the draw on the rum is about 79 a day, so 25,000 bottles last about 315 Barf days, not 490.
   - **Effect:** very small. Keeping 25,000 is still right.
   - **Fix:** write "lasts for about 315 Barf days (not burning vodka)".

**Better uses considered:** eating the pink hearts (worth less than selling them), and collecting the demons in The Dire Warren, which has a single monster. The second is not safe to plan: that monster is in the ice house, and the saved Choir article says that the replaced monster must not be banished.

I found no better use of an owned workshed, and no error in the change limit, the consult timing or the visit schedule.

## Not verified

- The bell table comes from KoLmafia's formula, not from a live Choir. I also assumed that a tracked tourist still counts as a natural encounter.
- The mechanics that the plan labels untested. Each has a cheap check there.
- That a bottle gives exactly 3 fuel. The 13-bottle trial settles it.
- The sunglasses drop rate, stock since 12-05, and current Museum pages.
