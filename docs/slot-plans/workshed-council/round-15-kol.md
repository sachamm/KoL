# Round 15: KoL game rules

**Score: 9.9 / 10.** The workshed rules, timers, zones and two-day visits are right. I found one nit, in how long the Asdon's rum lasts.

## What I checked

I read the plan, sources, dispositions, snapshot and the change since round 13. I checked the game claims against the saved KoLmafia data files, libram's Asdon code, `smmWorksheds.ash` and the December session logs. I then read the KoL papers of rounds 12 to 14 and the round 14 efficiency paper.

- **Round 14 changes for my role: done and right.** Section 9 leaves out tourist fights that pay exactly 1,000 Meat.
- **Earlier first Asdon load: right.** Driving effects survive the swap and are not lost at rollover, so loading on the last labyrinth evening covers the first Barf day.
- **Fuel rule: confirmed.** libram accepts any tradeable, discardable, non-NPC food or booze with average adventures above zero, which fits base booze.
- **Fuel sums: confirmed at 3 fuel a bottle.** One drive takes 13 bottles, 3,000 turns take 1,234, and 544 turns burn 224.
- **Today's switch: confirmed.** When it leaves the Asdon it tops Observantly up to 600 turns, which is 740 fuel, and stops if that fails.
- **Zones: confirmed.** The Dire Warren (no wandering monsters) and Cobb's Knob Menagerie, Level 1 are underground and always a fight. The labyrinth is underground, Barf Mountain indoor.
- **Demons: confirmed.** Only the vibrating demon is `NOWISH`. The foods and drinks are conditional at 30%; the overdressed demon has three pieces at 10% and seven at 5%.

## Findings

1. **Nit: 25,000 rum lasts more than a year only if other booze is burned too, and follow-up 4 names rum alone (3.1, 6.2, follow-up 4).**
   - **Evidence:** section 3.1 sets the train's 173 bottles a day against 224 burned, a net draw of 51. But the Grain Silo gives six kinds. From 12-17 to 12-23 it gave 486 bottles, of which 88 were rum. At 710 fights that is about 31 rum a day.

     | Burned | Net draw on the 25,000 rum | It lasts |
     |---|---|---|
     | All of the train's booze, then rum (3.1) | 51 a day | about 490 Barf days |
     | The same without vodka, which sells near 100 | about 79 | about 315 |
     | Rum only (follow-up 4 as written) | about 193 | about 130 |

     Follow-up 4 makes only the rum usable (`museumSpend.787`) and protects only the rum (`keepItem.787`).
   - **Effect:** small. Every bottle autosells for 35, so no Meat is lost while the other kinds pile up. But the year's supply is the reason given for autoselling about 45,000 rum, which cannot be undone. If the other bottles are then sold or put in the case, fuel must be bought after about four months, at 25 to 49 Meat a turn instead of 14.
   - **Fix:** in follow-up 4, write "burn the train's gin, whiskey, tequila and boxed wine first, then rum, with `museumSpend` and `keepItem` set for each kind burned". In 3.1, change "for more than a year" to "for most of a year or longer".

**Better uses considered:** eating into the Breathitin instead of selling it. Five free outdoor fights save at most about 23,000 Meat at 4,592 a turn, below the 35,000 to 45,800 sale value.

I found no better use of an owned workshed, and no error in the change limit, the consult timing or the visit schedule.

## Not verified

- The mechanics the plan labels untested: evening steps after the nightcap, the late TakerSpace delivery, the overnight consult wait, mining turns and the cabinet's timer, labyrinth rooms and the pill, what picks the cream, and whether a wished demon drops anything without the Choir. Each has a cheap check in the plan.
- That a bottle gives exactly 3 fuel. The 13-bottle trial settles it.
- The sunglasses drop rate, current stock and today's prices. I fetched none.
- The booze share comes from seven labyrinth days with few fights. No full Barf day has been logged with the train set in.
