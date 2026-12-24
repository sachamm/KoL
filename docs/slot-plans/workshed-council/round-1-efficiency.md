# Round 1: efficiency and valuation

**Score: 7.6 / 10.** The ranking is right and most of the arithmetic reproduces. One success test cannot decide anything, two triggers disagree with the plan's numbers, and some cabinet, Crimbo and Choir figures lack support.

## What I checked

Recomputed from the session logs (11-30 to 12-23), the saved price snapshot, data files, and garbo and KoLmafia source.

| Figure | Result |
|---|---|
| Train per step | Reproduced: 1,994 steps, 244.6 Meat, between the plain cycle (225) and garbo's rotation (257) |
| Train per day | 245 × 740 = 181,000; I count 710 won fights: 174,000 |
| Asdon net, fuel, break-even share | Follow from the stated inputs |
| TakerSpace visit | 22,000–23,000 |
| Horizon | Adds up; no keeper counted twice |
| Risk floor | 5% × 195,000–255,000 = 9,750–12,750: agrees |

## Findings

1. **Major: the Asdon test (section 9) cannot detect the effect.** From 12-01 to 12-15, daily mean Meat per tourist fight had a standard deviation of about 440, so a three-day against three-day comparison has a standard error of about 360. "At least 60 more" passes about 43% of the time with no effect and 57% with the full +125. Untreated comparisons in that period ranged from −697 to +964. *Fix:* confirm the modifier (`modifiers.txt`: Meat +50, Item +50), check drops per fight against 250 × (1 + Meat bonus), and judge the load on Barf turns covered and fuel price paid.

2. **Major: the load trigger leaves gaps.** A visit on evening A uses day B's change for the return, so the next chance is evening C. Simulated with 3,000-turn loads, "will not last through tomorrow" leaves about 800 of 5,800 turns uncovered per ten days, about 7,000 Meat a day. *Fix:* load when under two days' turns remain (about 1,200), and expect Barf days for the whole load, not two. Other visits then earn about 7,000 a day; 9,000 needs 6,000-turn loads.

3. **Minor: the stop rule does not match the floor.** Fourteen days hold seven visits. Two full failures cost 390,000–510,000, against 161,000 from seven TakerSpace visits, which break even at a 9%–12% failure rate. *Fix:* pause non-Asdon visits after one lost day and Asdon loads after two. Count returns caught by the stage 3 backstop separately.

4. **Minor: the cabinet's best Barf-day offer is missing.** Doc's Special Reserve Wine averages 23,367, against 8,968 for Extrovermectin. KoLmafia's code expects it when the two highest stat buffs are equal and above 5. Two are worth about 27,000 (last sale, less 10%) to 42,000, more than a TakerSpace visit. The market is thin: five sale days since 12-13, mostly two bulk purchases. *Fix:* add it as untested, and have the worker read the wine offer.

5. **Minor: the Crimbo gain assumes every day qualifies.** Only 3 of the 7 days from 12-17 to 12-23 had 80 or more mining turns. At that rate 3.4 of 8 days qualify, for roughly 0.5M–0.7M, not 0.8M–1.4M. The 205,000 "keeper" cell also omits the train income a real keeper would lose. *Fix:* state the value per pair and the historical rate; drop the keeper cell.

6. **Minor: the Choir's 30,000–80,000 a visit has no derivation.** At snapshot averages, three foods and three drinks are about 126,000 a day, but they need fights, which an evening-to-morning visit lacks. Keeping it boxed still looks right: prices are falling and Hades Bee's Knees sells 1–7 a day. *Fix:* show the calculation, fights needed and assumed price fall.

7. **Minor: the Barf inputs are high.** Tourist fights, the ones with 250 base Meat, average 450 a day; 490 counts every fight there. Turns average about 544 (12-03 to 12-15). The Asdon range becomes about 35,000–60,000. *Fix:* restate.

8. **Nit: two thresholds decide nothing useful.** "At least 200 a fight" has no action below it. "Beats the train by 20% over three days" could cost 540,000 to measure. *Fix:* require a forecast above the train set before a live trial.

## Not verified

- Wiki text: the saved copies are error pages.
- Whether equal buffs are reachable after garbo's effects.
- Supply survival, the timer on mining turns and the overnight reset. These need live checks, which the plan gates properly.
