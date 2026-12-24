# Round 12: efficiency and valuation

**Score: 9.8 / 10.** The ranking, daily values, thresholds, horizon and schedule hold. What is left concerns how two side decisions are put to Sacha, plus two small errors. None of it changes the use of the slot.

## What I checked

I recomputed the figures, queried pricegun again by item ID, counted tourist fights in the session logs, and read the fuel and consult code in KoLUtils.

| Figure | Plan | Recomputed |
|---|---|---|
| Train cash per ordinary day | 174,000 | 173,950 |
| Asdon net per day | 35,000–60,000 | 35,300–60,400 |
| Visits in ten days, with evenings at 52% | three to four | 3.4 |
| Eight Choir break-even rates | table in 6.4 | match |
| Future Choir visits: food and drink / equipment | 2.5M / 1.4M | 2.50M / 1.41M |
| 16 Choir singles, latest / average | 116,000 / 170,000 | 117,300 / 170,200 |
| About 20 snapshot costs with known counts | | match |

Round 11's three efficiency findings are done correctly.

## Findings

1. **Minor: the 300,000 of wishes is really two purchases, and only one might pay for itself (1, 6.3, follow-up 6).** The plan asks one yes or no for all six and quotes one net cost of 130,000 to 185,000. Each wish with its turn costs about 49,700:

   | Wishes | Cost | Choir products they might give | Net |
   |---|---|---|---|
   | overdressed | 49,700 | 38,000–44,000 | costs 6,000–11,000 |
   | boozehound, abdominous | 99,500 | 79,000–126,000 | from 20,000 cost to 26,000 gain |
   | knife-faced, collector, attentive | 149,200 | nothing reliable | **costs 149,200** |

   The first three are about free if a wished demon drops its items (untested). The other three cost 50,000 a monster, against the 10,000 at which the locket phase values one.

   *Fix:* ask two questions. "Three wishes, about 150,000, which the Choir products may repay; stop after the overdressed demon if it drops nothing. Three more, about 150,000, for the locket alone."

2. **Nit: the order between the box and the wishes is unclear under the recommended option (1, 6.4).** Section 1 says to take the box first, because opening it makes the wishes and single purchases unnecessary. The recommendation, (c), leaves the box undecided until 2027-01-31, while item 7 says that nothing else waits for it. A reader cannot tell whether to spend up to 300,000 in the meantime.

   *Fix:* add to 6.4: "Under (c), send for the fax now, since it costs almost nothing. The wishes and singles may go ahead, at the risk of wasting that money if the box is opened later, or wait until that date."

3. **Nit: the gain of the Crimbo test leaves out two small costs (3.4, 5).** The loss of 70,000 includes the optional cold fight (4,600), but the gain does not. With it the range is 101,000 to 155,000. The test also displaces a TakerSpace visit worth about 19,500, on the half of evenings that allow one. With both, the worst-case break-even rises from about 40% to 46%. The recommendation stands.

   *Fix:* write "about 100,000 to 155,000" and "about 45% at worst".

4. **Nit: "at any price" is not what the fuel code does (4.3).** `fuelAsdonMartin()` pays at most 1.05 times the recent mall price of the fuel it picks. What it lacks is a limit on the cost per unit of fuel.

   *Fix:* "with no limit on the cost per unit of fuel".

## Not verified

- Wiki rules, taken from `sources.md`, and every mechanic labelled untested.
- Train income on a full Barf day, since none has been logged.
- Good evenings (12 of 23), the 710 fights and 544 turns, and train item values, all from earlier rounds.
- Holdings after 12-05, rivals' counts, and the snapshot rows for velcro, cardboard, styrofoam and vinyl ore.

I read round 11's efficiency paper and searched the other earlier papers for overlap. Round 10's IoTM paper noted that three wishes might supply the products; the split by cost is new. I read no other round 12 paper.
