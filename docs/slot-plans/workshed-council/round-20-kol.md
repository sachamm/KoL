# Round 20: KoL game rules

**Score: 10 / 10.** I would approve the plan as it stands. I found no wrong game rule and no better use of an owned workshed. Each unproven rule that the plan depends on is labelled untested and has a cheap check or a fallback.

## What I checked

I read the plan, sources, dispositions, snapshot and the changes made after round 19. I tested the game claims against the saved KoLmafia data and code, the stored preferences and the December session logs. I also read the round 19 KoL paper, before I had finished my own checks.

**Round 19 changes: done, and consistent with the game**

- *Rum blocked at once, gin and boxed wine after placing.* Item IDs 787 (rum) and 4342 (Polka Pop) are right. All six base boozes autosell for 35, as stated.
- *The block.* By the code in `scripts/smmSpend.ash`, an entry dated 99999 is never due, so the item is skipped and the entry is rewritten. Stored entries are day numbers near 20,811, so 99999 is far enough ahead. The log line that the test needs appears in the 12-23 log.
- *Purchases by hand.* The snapshot's twelve candies and two ores sum to 3.57 million with the held copies counted, and about 2.7 million without, for 14 places. Both match the plan.

**Rules and zones**

- The Dire Warren is underground, 100% combat, has one monster and no wanderers. Cobb's Knob Menagerie, Level 1 is underground and 100% combat. Barf Mountain is indoor.
- The creams' effects resist hot, cold and sleaze as section 3.2 says. The plan rightly calls the link to damage taken an inference.
- The demons: only the vibrating one is marked as not wishable. The overdressed demon's ten pieces are plain 10% and 5% drops, so Feel Envy should give them. The foods and drinks are conditional 30% drops, and +234% item drop makes 30% certain.
- The stored train layout has the coal hopper directly before the Meat Mine, so the Meat Mine is doubled as section 3 assumes.
- Preferences still show the Artist quest unstarted, no mast, silk or gold in the TakerSpace supplies, and the train set as the target. Two deliveries therefore make two anchor bombs.

**Sums recomputed**

| Claim | My figure |
|---|---|
| Train set, 710 fights at 245 | 173,950 |
| Asdon net at 100 to 121 a turn | 54,000–66,000 a day |
| Fuel for 3,000 turns at 3 a bottle | 1,234 bottles, 43,000 at autosell |
| Failed trial load, 600 turns bought by today's switch | 740 fuel |
| 25,000 rum, with 173 train bottles a day less vodka | about 313 Barf days |
| Crimbo test, six pills at 35,000 less costs | about 101,000–155,000 |
| Sunglasses break-even at 38.6 million | 1 in 14,600, or 1 in 7,600 with the box |

**Order of play.** The Crimbo steps are sound: the underground record is set before the install, one cold hit does not displace the 11 fights, five consults take 80 turns, and the 20 extra turns keep day B independent of the overnight rule. Day B's offer holds because no fight comes before it.

**Better uses considered.** Chewing the cabinet's pills, pizza effects and the TakerSpace as keeper. By the plan's own figures none beats the schedule. I made no new sums for these.

## Findings

None.

## Not verified

- The mechanics the plan itself labels untested: workshed steps after the nightcap, TakerSpace delivery on a late install, the consult wait clearing at rollover, mining turns advancing the cabinet's timer, labyrinth rooms counting for the pill, and what selects the cream.
- That rum gives 3 fuel in the Asdon. The plan reads the gauge first.
- Whether the six demons can be wished for, and what they drop without the Choir. The plan's first two wishes test this.
- The sunglasses drop rate, the wiki quotations, stock since 12-05, and current prices and Museum pages. I made no network requests.
- The spending block in play. I only read the code.
