# Round 11: KoL game rules

**Score: 9.9 / 10.** The mechanics that carry the plan's value are right, or labelled untested with a check. One step added after round 10 needs its timing stated.

## What I checked

I read the plan, sources, dispositions and the change since round 10. I checked them against the saved KoLmafia, garbo and libram code, the game data, the Choir article and the December session logs.

**Round 10 disposition for my role**

- **Follow-up 5** now says to keep one adventure, wear Drunkula's wineglass, check the fight text for cold damage and dress for rollover again. Done, and right.

**Confirmed**

- **Pill rule:** KoLmafia needs more than 10 of the last 20 recorded fights in one environment.
- **Wine rule:** the two highest stat buffs must be equal and above 5 for Special Reserve Wine.
- **Zones:** The Dire Warren (bunny only, no wanderers) and Menagerie Level 1 are underground, both 100% combat. Barf Mountain is indoor.
- **Walk-away choices:** KoLmafia lists 1455, 1485 and 1537 as choices that can be left.
- **Demons:** only the vibrating demon is `NOWISH`. The food and drink drops are 30% each, so +234% item drop makes them certain. The Choir article says the overdressed demon's equipment can be yellow-rayed.
- **Asdon sums:** 3,000 turns need 3,700 fuel, about 617 loaves. The cost, the net per turn and the daily range all recompute.
- **Crimbo sum:** 210,000 less 50,000–57,000 and 0–47,000 gives about 105,000–160,000.
- **Choir table and horizon:** all eight rates and the +1.4 million recompute.

## Findings

1. **Nit: "a yellow ray ready" is rarely true on an ordinary day (6.3).**
   - **Evidence:** garbo fires the Jurassic Parka's ray whenever it can, and each use gives 99 turns of Everything Looks Yellow. On the six Barf days I sampled (12-03 to 12-14) it fired five or six times, 70 to 100 adventures apart.
   - On all six the effect still had about 30 turns or more at the day's end. So the ray is blocked late in the evening and the next morning before `smmdaily`, the natural times for a wish by hand.
   - On 12-21 and 12-23, both labyrinth days, it fired once, so there it lapses.
   - **Effect:** without a ray, one demon yields about 12,000 Meat of equipment (round 10 efficiency paper), against roughly 38,000 for the full set. The loss is about 26,000, once. The locket entry is not affected.
   - **Fix:** in 6.3, replace "a yellow ray ready" with: "a yellow ray ready: garbo keeps Everything Looks Yellow running on Barf days, so make this wish on a labyrinth day after it has lapsed, or on the morning of an Asdon visit with the Missile Launcher (100 fuel, once a day), before the train set goes back."
   - **Why the missile should work:** `sources.md` records it as a free kill that collects all the monster's items. garbo and autoscend both use it without checking for Everything Looks Yellow. It should also save the wish fight's turn. The shared `smmResourcePlanner.ash` (line 955, in the live scripts folder) does charge it a yellow ray, so read the skill first.

**Better uses considered:** the missile on the wished demon, above, is the only new one. Earlier rounds rightly rejected it for sandworms and Barf turns. I found no other use of an owned workshed that the plan misses.

## Not verified

- That a wished demon drops its items without the Choir, which the plan labels untested.
- That the missile ignores Everything Looks Yellow. This rests on two scripts, not on the game's text.
- That the last damage type picks the cream, and whether an overdrunk fight can reach a zone with a cold monster.
- The mechanics the plan labels untested: steps after the nightcap, late TakerSpace delivery, the overnight consult wait, labyrinth rooms in the pill's record, and mining turns on the cabinet's timer.
- The sunglasses drop rate, the labyrinth's closing date and current stock in Hagnk's.
- My ray timing uses the adventure counter printed in the logs, which rises when the character eats or drinks. The gaps are therefore approximate.
