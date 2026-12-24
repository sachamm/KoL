# Round 14: efficiency and valuation

**Score: 9.7 / 10.** The slot decision, daily values, horizon, schedule and Crimbo figures hold.

## What I checked

I recomputed the plan's figures, queried pricegun by item ID, read the stored ranks, and counted train steps, booze and tourist fights in the December session logs.

| Figure | Plan | Recomputed |
|---|---|---|
| Tourist fights a Barf day | 450 | mean 460 on six sampled days |
| Asdon net per turn | 100–120 | 100–121 |
| 30 days with the plan | 6.9M | 6.87M |
| Crimbo test, gain | 100,000–155,000 | 101,000–155,000 |
| Crimbo break-even at worst | about 45% | 46–48%, charging a displaced TakerSpace visit at 12,000 (after its risk charge) |
| Choir break-even table | 6.4 | matches |

Round 13's efficiency findings on gin, cash share and the stop rule are done correctly. Finding 1 reopens the fourth, on which booze to sell.

## Findings

1. **Minor: a 1,000-bottle trial is worse than listing everything (6.2, base booze row).** The plan lists 1,000 each of whiskey, vodka, tequila and spare gin for two weeks and holds the rest. The held bottles earn nothing meanwhile and can still be autosold at 35 afterwards, so a full listing at 100 costs nothing extra.

   - *Whiskey:* pricegun shows 3,220,347 sold on 12-23 and 100,055 on 12-12, against 25 to 418 on most other days. Demand comes in rare bulk purchases, which a listing of 1,000 mostly misses. At stake: 35,117 × (90 − 35) = up to 1.9 million. The chance is modest: about 2,300 listed rum did not sell when 110,054 went on 12-12.
   - *Vodka needs no trial.* It sold 1,700 to 4,100 a day from 12-13 to 12-23. A 15% share is about 300 a day, so all 16,280 would sell in about eight weeks, for about 0.9 million over autosell.
   - *Tequila and gin* usually sell 1 to 50 and 80 to 330 a day, so most will probably end at autosell.

   *Fix:* "Once the #579 list exists, list all the vodka at the going price (about 103), and all the whiskey, tequila and spare gin at 100. After two weeks, autosell the tequila and gin left over. Keep the vodka listed while it sells. Sacha decides how long the whiskey waits for a bulk buyer." Add the 12-23 sale to `sources.md`.

2. **Nit: the first Asdon load can start one evening earlier (1, step 4; 4.1 heading).** "When the labyrinth closes" leaves the first Barf day without the effect, which costs about 55,000. If the closing date turns out wrong, a mining day burns only about 8,000 of rum. The step also waits for the TakerSpace visit to have "worked", but a missing late delivery says nothing about the Asdon.

   *Fix:* "Load it on the evening of the last labyrinth day, once an evening install and a morning return have worked, whether or not the late delivery came."

3. **Nit: the rum stock far exceeds the fuel need (3.1, 6.2).** The logs show 486 bottles from 243 Grain Silo passes in 1,994 steps: about 173 a day at 710 fights, against 224 burned. If the train's booze is burned first, the stock falls by about 51 a day. The 70,248 rum then lasts over three years, not 300 days.

   *Fix:* state the net draw and keep 20,000 to 25,000 rum, which is over a year's need. The rest is worth about 1.6 million at autosell. Selling it is not urgent and cannot be undone, so it is Sacha's choice.

## Not verified

- Wiki rules, taken from `sources.md`, and every mechanic labelled untested, including 3 fuel a bottle (KoLmafia lists 3 adventures for each).
- Holdings after 12-05, and booze ranks after 11-23.
- Whether the bulk purchases came from one shop.
- The 12 of 23 usable evenings, and train income on a full Barf day (none logged).

I read the round 13 efficiency and Museum papers, and searched earlier rounds, after recomputing the main figures. I read no other round 14 paper.
