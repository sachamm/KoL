# Round 19: KoL game rules

**Score: 10 / 10.** I would approve the plan as it stands. I found nothing wrong in the game rules, and no better use of an owned workshed. Every game rule that is still unproven is labelled untested and has a cheap check or a way round it.

## What I checked

I read the plan, sources, dispositions, snapshot and the text changed since round 17. I tested the game claims against the saved KoLmafia data and code, the garbo and libram extracts, the Choir article, KoLUtils, the stored preferences and the December session logs. I then read the KoL papers of rounds 17 and 18.

**Round 18 changes for my role: done and right**

- *Feel Envy.* Section 6.3 now says "all its ordinary items", puts the demon first on Spacegate days, and warns against wishing for the attentive demon to get its sunglasses. The sources give the log evidence. The logs of 12-01 show all three casts spent on hostile intelligent aliens, as stated. The overdressed demon's ten pieces are plain 10% and 5% drops, so the skill should collect them.
- *Foods and drinks.* `monsters.txt` marks all six as conditional 30% drops. +234% item drop makes a 30% drop certain, and the plan rightly relies on that instead of Feel Envy. The three foods sum to 47,000 and the three drinks to 31,000–33,000 at the latest sales listed.

**Rules and zones**

- The Dire Warren is underground, always a fight, has one monster and no wanderers. Cobb's Knob Menagerie, Level 1 is also underground and always a fight. Barf Mountain is indoor. The labyrinth is underground.
- The fluffy bunny is still in the ice house in the stored preferences, so the plan's check of the first paid fight, with its fallback zone, is needed.
- KoLmafia records a fight for the pill only if it cost a turn, came from an ordinary zone, the cabinet is installed and fewer than five consults were taken. This matches section 2. A wished, faxed or locket fight does not enter KoLmafia's record.
- Five consults 20 turns apart take 80 turns, as garbo also assumes.
- The stored train layout has the coal hopper directly before the Meat Mine, so the doubled Meat Mine in section 3 is what is running.
- Today's preferences still show the Artist quest as unstarted, and the TakerSpace supplies as 3 spice, 4 rum, 1,824 anchors and no mast, silk or gold. Two deliveries therefore make two anchor bombs, limited by gold, as the plan says.
- The Choir's left bells recompute by KoLmafia's formula: 0000 replaces the tourist family, 0001 the garbage tourist and 0010 the angry tourist.

**Sums recomputed**

- 3,000 turns of Driving Observantly take 1,233.3 bottles at 3 fuel each (the plan's 1,234), worth 43,000 at autosell.
- A 544-turn Barf day burns 224 bottles, and today's switch would buy 740 fuel.

**Better uses considered**

- *Asdon Missile Launcher on the overdressed demon:* it would also collect the equipment, but needs a visit and 100 fuel. Feel Envy needs neither.
- *A free kill after Feel Envy:* it would save the demon's turn, but only by taking the free kill from another fight.
- *Breathitin used instead of sold:* it gives five free outdoor fights for 2 spleen, about 23,000 at 4,600 a turn. Selling at 35,000 to 45,800 is better, and it does nothing at indoor Barf Mountain.

## Findings

None.

## Not verified

- The mechanics that the plan itself labels untested: workshed steps after the nightcap, the TakerSpace delivery on a late install, the consult wait clearing at rollover, mining turns advancing the cabinet's timer, labyrinth rooms counting for the pill, and what picks the cream.
- Whether the six demons can be wished for, whether they drop anything without the Choir, and Feel Envy on one of them. The first wish tests all three for the equipment. The second tests the foods.
- The sunglasses drop rate, the wiki quotations, stock since 12-05 and today's prices. No network requests.
- The `smm.spend.portfolioMiss` block in play. By the code, an entry dated far ahead is skipped and kept.
