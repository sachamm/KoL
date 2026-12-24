# Round 13: Museum and Display Case

**Score: 9.2/10.** The rule, the verdicts and the script settings in section 6.2 hold. The base booze added after round 12 lacks the script limits that the other goods got, and its sale outlook is too good.

## What I checked

- I recomputed both milestones for every workshed product from the 12-23 case file, stored ranks, saved Museum pages, the 12-05 capture and pricegun. The figures I compared agree.
- The booze arithmetic is right. Round 12 rows 1 and 2 are done.
- I read the spending and deposit code (`smmSpend.ash`, `smmMuseumPolicy.ash`, `smmIotmRoute.ash`) and the December logs.

## Findings

### 1. Major: the scripts may buy the booze the plan burns or sells, and put the fuel in the case (6.2, follow-ups 1 and 4)

All six boozes have stored ranks, so the spending step treats them as candidates. None is on the plan's #579 list.

| Booze | Held | Needed for top ten | Still to buy | Cost |
|---|---|---|---|---|
| vodka | 16,280 | 26,789 | about 10,500 | 1.08 million |
| tequila | 15,570 | 27,383 | about 11,800 | 1.18 million |

- **The price is within reach.** The step takes top-ten gaps before first places. From 12-20 to 12-23 it bought single top-ten gaps for 1.28, 1.43 and 1.79 million.
- **Burning tequila widens the gap** by 100 Meat a bottle.
- **The fuel would go too.** After a purchase, `smmSpendDeposit()` puts in every inventory copy above `keepItem`, up to first place plus 11. That takes all the tequila, and no script takes copies out. The route's own deposit can also take whiskey, vodka and spare gin.
- **The planned setting does not help.** `smm.IR.museumSpend.<id>` only lifts the guard on *using* copies. The `keepItem` advice covers goods for sale, not fuel.

It had not happened by 12-23, but nothing prevents it.

*Fix:*

- Add all six boozes to the #579 list.
- Until it exists, set `keepItem` above the number held for tequila, whiskey, vodka and rum. This stops deposits, not purchases, but it hides the held stock, so each gap costs about 2.7 million and is less likely to be bought.
- Set `keepItem` for the spare gin, then place gin and boxed wine by hand.
- In follow-up 4, name `keepItem` beside `museumSpend`.

### 2. Minor: listing at the 100-Meat minimum has been tried, and sold nothing (6.2)

The plan offers the surplus at 100 because buyers took over 100,000 each on 12-12. Tquilla has had about 2,300 rum in the shop at 100 all month. At every logged restock from 12-01 to 12-23 the shop still held the whole previous target, even after 12-12, when 110,054 rum sold elsewhere. A 15% share of usual rum sales would have been about 500 bottles.

So at the price floor, where many shops tie, the 15% share does not hold. That also weakens the candies' "55,000 a month". Vodka averages about 103, so it may do better (untested).

*Fix:* state the rum result; count rum, spare gin and the three candies at autosell; list a trial batch of vodka, and autosell what the Asdon will not need if it fails. The logs confirm about 72,800 rum on 12-23, shop included.

### 3. Minor: gin needs a limit, not only a rank check (6.2)

The row says to place gin "if they still reach the top ten". With 34,361 held it probably will, but the rule allows only 20,000 bottles (700,000 at 35 each). If a 12-12 buyer has placed gin, the tenth place may now be 22,500, which costs 787,000 and fails.

*Fix:* add "and at most 20,000 gin".

## Not verified

- Whether enough vodka or tequila is listed at or under the average. The step skips a whole gap that is short of listings.
- Why the route has not deposited gin or whiskey so far (follow-up 1 asks this).
- Stock of the other five boozes after 12-05, and current Museum pages. The booze ranks are from 11-23, rum from 12-02.
- That KoLmafia's shop count was fresh at each rum restock.
