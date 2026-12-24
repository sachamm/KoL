# Round 13: KoLmafia and ASH review

**Score: 9.5/10.** The slot itself (keeper, visits, return, Crimbo test) matches the code and is safe to build. The gaps are in the base booze that round 12 added: the scripts can put the Asdon's fuel in the Display Case, and our own store contradicts the plan for selling the surplus.

## What I checked

- **Code:** the workshed module, the `smmdaily` engine, the spending, route and Museum scripts, KoLUtils' planner, fuel, consult and guard functions, garbo's workshed tasks, libram's fuel rule.
- **Live folder (read only):** scripts, preferences, stored ranks, logs of 11-21 to 12-23, the 12-05 capture. The live `smmSpend.ash` is older, but its deposit step is the same. Also issue #579 and pricegun.

**Confirmed:** the run-start hook comes before the first task; today's switch wants 740 more fuel after one drive; `museumSpend` is needed to burn held booze.

**Round 12 dispositions:** rows 1 and 6 (my area) are done, but row 1 needs the additions below.

## Findings

1. **Minor, but it can lose the fuel: nothing keeps the tequila out of the Display Case (6.2, follow-up 4).** `museumSpend` lets the loader burn a bottle. It does not stop a deposit, and no script takes anything out again. There are two ways in:

   - *The spending step.* Tequila and vodka have stored ranks, are short of the top ten, and are not on the plan's #579 list. The gaps are 11,814 tequila (about 1.18 million) and 10,510 vodka (about 1.08 million). The step bought whole top-ten gaps of 1.43 and 1.79 million between 12-17 and 12-23. After such a purchase, `smmSpendDeposit()` places all but one of the copies in inventory, so the 15,570 tequila would go too. The snapshot says both items fail the rule.
   - *The route.* This also answers follow-up 1's question. The planner refuses any action of more than 10,000 copies (`smmResourcePlanner.ash:607`), and each of these deposits is larger. That accidental protection ends when a stock falls to 10,000: for tequila, after about five loads.

   Setting `keepItem` before #579 makes it worse. Kept copies no longer count as stock, so the tequila gap grows to 27,383.

   *Fix:*
   - Add tequila, vodka and whiskey to the #579 list in 6.2.
   - Once that list works, set `keepItem` above the number held for the fuel, and for any booze being sold.
   - Until then, burn whiskey first, with its `keepItem` unset, and stay above 28,829 bottles. It has no top-ten gap to buy, and its deposit is over the planner's limit. That leaves about 7,280 bottles, or five loads.
   - In follow-up 1, replace "find out why the route has not placed any of it" with the 10,000 limit.

2. **Minor: rum at 100 Meat does not sell in our store (6.2, base booze row).** The plan offers the surplus at 100 Meat and expects a 15% share. The store has listed rum at 100 since at least 11-21: 2,268 bottles then, 2,320 on 12-22. Restocking explains the increase, so none sold in a month, not even on 12-12, when 110,054 sold elsewhere. Other goods in the store did sell.

   After fuel and the two placements, about 102,000 bottles are left, worth 3.57 million at autosell, 2.46 million of it rum.

   *Fix:* unless Sacha keeps it, autosell the rum held outside the case. List a trial batch of vodka and gin for two weeks, then autosell what does not move. Test the three 100-Meat candies the same way before counting 55,000 a month.

3. **Nit: the whiskey ranks may be out of date (6.2).** Pricegun shows 3.2 million whiskey sold at 100 Meat on 12-23, so somebody may be collecting it. Read its Museum page with the gin and wine pages, and do not autosell it before then.

## Not verified

- Whether the game's convertor accepts these bottles at 3 fuel each. libram's rule allows them, and the 13-bottle trial tests it.
- Whether enough tequila or vodka is listed for the step to buy either gap. It has not done so yet.
- Mechanics labelled untested.
- Stock outside the case since 12-05, apart from rum, and Museum figures for other goods.
