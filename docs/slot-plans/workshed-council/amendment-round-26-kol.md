# Amendment round 26: KoL game rules

**Score: 9.9 / 10.** I would approve. Every game rule the amendment relies on still matches KoLmafia's code and data and the loathers.net analysis, and round 25's fixes are in the plan. I found two nits and no errors of substance.

## What I checked

- **KoLmafia `main` is still `02f3e33b92`.** `HellsBellChoirManager` is unchanged. It sorts a zone's encounterable monsters by the MD5 of `hellsbells:<zone id>:<monster id>` and picks the left four bits mod the count. `combats.txt` gives Noob Cave one monster (crate), so any left bells pick it.
- **Barf order, hashed again myself.** Family (1759), garbage (1760), angry (1758). So 1001 picks the family and 1000 the angry tourist, as 3.4 says.
- **`HellsBellsCommand`.** 1000 is "10 Meat" and 1001 is "familiar". `familiar vibrating` parses. `none` silences both halves.
- **Data files.** All seven demons are `Scale: 0`, `Init: -10000` and phylum demon. The knife-faced cap is 10,000 and the others 250. Only the vibrating demon is `NOWISH`, and none drops Meat. Foods and drinks are c30, base pieces 10, accessories 5 and the case c0. Items 12396 to 12414 and 12453 match the plan's numbers and tradeability, and so do the workshed item numbers in 2.1.
- **loathers.net, re-read today.** It still confirms every Choir rule the plan cites from it.
- **Tquilla (read only).** Tquilla is a Turtle Tamer. So the attacks are melee on Muscle, and `smmConsult.ash` aborts after 8 misses, as *Safety* says. Bells are `0000000`, no phylum is banished, only the fluffy bunny is in the ice house, and `_mobiusRingPrimed` is false.
- **Round 25 dispositions.** All seven are in the plan as recorded.

| Figure | Plan | Mine |
|---|---|---|
| Item drop for a certain c30 drop | +234% | +233.3% |
| Overdressed fight at +800% | about 15,000 | 15,228 |
| Six wishes, their turns and the fax's turn | about 290,000 | 289,876 |
| Block against the wishes | about 225,000 better | 227,876 |
| Sunglasses at 36.9M, visit / keeper | 1 in 6,120–6,200 / 4,050–4,450 | 6,123–6,209 / 4,052–4,455 |
| The same at 15M | 2,490–2,520 / 1,650–1,810 | 2,489–2,524 / 1,647–1,811 |

## Findings

1. **Nit. Section 6.4, *Options*: one sentence has a timing rule inside an action.** It reads "...then install it at once and, until the labyrinth closes, the evening is neither the day before a Crimbo test day nor the last evening before ordinary days, ..., and do the block the next morning." The Crimbo condition is part of when to open, but it sits between "install" and "do the block". Also, "the timing below" points to words in the same sentence.
   *Fix:* "Open it only on an evening that already meets the visit conditions of section 4.1 (rule 0), before a morning with someone at the keyboard. Until the labyrinth closes, that evening must not be the day before a Crimbo test day or the last evening before ordinary days, which the Asdon load keeps (section 1). Then install it at once and do the block the next morning."

2. **Nit. Section 3.4 *Dress*, and follow-up 8's dress string: the Lil' Doctor bag.** `smmAutomation.ash` adds the bag to an item-drop dress whenever Otoscope charges are left, and they are always left in the morning. It also adds the bag when no doctor quest is active. While no quest is active, wearing the bag can bring the quest offer, choice 1340, which is a noncombat and could fall inside the block. Today the risk is very small. The Hidden Hospital quest has been active since at least 11-21, and no 1340 encounter appears in the December logs. While the quest is active, the bag is harmless, and Otoscope helps item drop.
   *Fix:* in the checks before the first fight, add "`questDoctorBag` is not `unstarted`, or the Lil' Doctor bag is excluded". In follow-up 8, add `-equip Lil' Doctor™ bag` to the dress string only when that check fails.

Nothing else needs correcting. These rules all hold: the bells and the replacement rule, natural encounters only, the 66 cap, the free vibrating demons and the paid others, drops, caps and conditional drops, the +234% floor, the zone and ice-house rules, the locket rules, the change rules, the evening and morning visits, and the HP stops.

## Not verified

- The rules the plan marks untested: locket acceptance, every encounter becoming a demon, drops on locket repeats, the bells surviving removal, and steps after the nightcap.
- Whether the 3-a-day cap is per category or per item. loathers.net reads as per category, and so does the plan.
- What happens if the demon phylum itself is banished. Nothing banishes it today.
- A Lucky! adventure or a holiday wanderer in Noob Cave. Neither appears in `encounters.txt` or the logs.
- The KoL wiki, which refuses automated fetches, and OnlyFax's lists.
