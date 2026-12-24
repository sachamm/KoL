# Round 2: Museum and Display Case

**Score: 8.1/10.** The keeper choice, the Breathitin sale and the untradeable Finery pieces now serve the goal. Two gaps remain: the cabinet's creams are missing, and the new keep rule would hold back most of what a cabinet visit makes.

## What I checked

I recomputed the gaps for all cabinet, TakerSpace and Choir products from the stored ranks (mostly 11-23 to 11-28), the 12-23 case file, the 12-05 capture, December logs and fresh pricegun data. I also read the Museum scripts and KoLmafia code and data.

Confirmed: 182 Breathitin in the case, with 133 left in storage after 20 were pulled on 11-28; 51 anchor bombs against a leader's 111; the Finery zap group; the four-piece Cenobite outfit.

## Findings

1. **Major: the cabinet's creams are not in the plan, and one is its dearest product.** `sources.md` lists the offer but prices none.

   | Cream | Average price | Recent sales |
   |---|---|---|
   | anti-freeze | 149,469 | 13 from 12-15 to 12-24; 8 in the six weeks to 11-30 |
   | anti-burn | 27,091 | 38 from 12-15 to 12-21 |

   - Both beat Extrovermectin (8,968). Two anti-freeze creams would gross about 299,000, against the plan's 18,000 to 42,000 a visit, though demand may be only one or two a week.
   - What decides the cream is unclear ("the damage taken"), so this is untested, like the wine.
   - **Free placement missed:** two anti-freeze creams were in Hagnk's on 12-05. None is in the case and no rank is on file.
   - *Fix:* add an untested cream row to section 3. On the first visit, record the cream offered and the damage last taken; then try cold damage. In follow-up 1, look up the anti-freeze rank and place the two copies.

2. **Major: "hold up to the #1 target, list only what is beyond it" (6.1) blocks nearly all cabinet sales.** Round 1 asked for it, but it goes too far. `collection-objective.md` protects only the top-ten count from sale, because a sold tradeable copy can be bought back.
   - The scripts value a milestone at half the stored place price: 3.58M / 2 = 1.79M. Spread over the copies missing for sole #1:

     | Product | Missing | Worth of a kept copy | Price | Better |
     |---|---|---|---|---|
     | Extrovermectin | 1,110 | 1,600 | 8,968 | sell |
     | Special Reserve Wine | 140 | 12,800 | 23,367 | sell |
     | anchor bomb | 61 | 29,300 | 10,836 | keep |
     | anti-burn cream | 42 | 42,600 | 27,091 | keep |

   - Under the plan's rule, Extrovermectin and wine visits earn no cash, contrary to sections 3 and 3.2. It also blocks selling the 48 stored Extrovermectin (about 430,000).
   - *Fix:* keep copies when finishing the gap costs less than the milestone is worth; otherwise protect the top ten and sell the rest. Add the 48 Extrovermectin to follow-up 1.

3. **Minor: cheap places are missing from 6.1.** *Fix:* add these:
   - Jolly roger tattoo kit: tradeable (10,339), none in the case, no rank on file.
   - Anti-creep cream: three more for sole #1 after placing the stored one, about 50,000.
   - Profane parrot: 17 more, 73,000 at the average price, but recent sales were at 9,499.

4. **Minor: "waiting costs little" is the wrong default for the Choir's 16 products.** One of each costs about 116,000 at latest sales, under a tenth of one milestone's worth, for up to 16 top-ten places. The two known lists have 7 and 11 holders.
   - *Fix:* look up the ranks now and buy one where one copy makes the top ten. Wait only on #1.

5. **Minor: the Finery pieces stay hidden from the target register.** `smmTargets.ash` classes them `package-buy`, because the boxed TakerSpace is tradeable. Round 1 asked for a source line; the dispositions omit it.
   - *Fix:* add to follow-up 6 a `smm-target-sources.txt` line naming the luxury garment.

6. **Nit:** the six Choir consumables come to about 80,000 at latest sales, not 73,000.

## Not verified

- What selects the cream; the wiki and forum refuse fetches.
- Holdings after 12-05, and rivals' counts since late November.
- Top-ten thresholds for items with no rank on file.
