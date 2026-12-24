# Round 14: KoLmafia and ASH review

**Score: 9.7/10.** The slot itself (keeper, visits, return, Crimbo test, rum as Asdon fuel) matches the code and is safe to build. What is left is small and concerns the held goods.

## What I checked

- **Code:** the workshed module, the `smmdaily` engine and its run-start hook, the spending, route, Museum and `dc` scripts, the store restock, KoLUtils' fuel, consult and guard functions, libram's fuel rule. Nothing new on `origin/main` changes the plan.
- **Live folder (read only):** preferences, stored ranks, the 12-05 capture, December logs. Also issue #579.
- **Sums recomputed and agreed:** 1,233 bottles and 43,000 Meat for 3,000 turns, 224 bottles a Barf day, about 314 days of rum, 54,000 to 66,000 net a day.

**Round 13 dispositions:** rows 1 to 3 (my area) are done, and rum is a sound choice:

- First place needs about 3.8 million more bottles, far beyond the spending step's budget.
- The route's deposit is refused above 10,000 copies.
- With `keepItem.787` above the stock, the route, the spending step and `dc` all leave the rum alone, and `museumSpend.787` still lets the loader burn it.

## Findings

1. **Minor: "place by hand" is unsafe with this repository's own command (6.2, base booze and Medical-Grade Wine).** The usual command, `dc top10 <item>`, does not stop at the top ten: it goes to the highest rank the held stock can reach (`calcHighestGoalAmount` in `dc.ash`), and `dc addall` places everything but the reserve.

   | Item | Plan | `dc top10` would place |
   |---|---|---|
   | gin | about 19,700, at most 20,000 | 29,893 (just past #6, who has 29,882) |
   | Medical-Grade Wine | 5 | about 12 |

   The gin would give up 1.05 million at autosell, over the plan's 700,000 line. Only Sacha could undo it, by hand.

   *Fix:* in "Script settings", say: "Where the plan names a number, place exactly that many on the Display Case page or with KoLmafia's `display put <number> <item>`. Do not use `dc top10` or `dc addall`: they place as many as the stock allows."

2. **Nit: no follow-up puts this plan's items on the #579 list (6.2, section 10).** The issue is open, and its text names only the Apron meal kits. Section 6.2 names some 30 more items, and most sales, several placements and two wishes wait for them. If #579 closes as written, the step can still buy vodka or tequila.

   *Fix:* start follow-up 1 with "add the items of section 6.2 to #579 when these issues are filed; 'after #579' means that the setting works **and** holds them."

3. **Nit: some goods are not in Hagnk's (section 1 point 6, follow-up 1's title, "Script settings").** In the 12-05 capture the 791 Polka Pop and all the base booze were in inventory. Only goods left in Hagnk's are out of the scripts' reach. "Set `keepItem` … before pulling it from Hagnk's" reads as if Polka Pop were safe until pulled.

   *Fix:* write "in Hagnk's or inventory" in section 1 and the title. In "Script settings", add that Polka Pop is already in inventory, so its `keepItem` should be set at once.

4. **Nit: the reason given for rum is wrong (6.2).** "The case is already #4, so no script tries to buy more" does not follow, because the spending step buys toward first place for any stored rank. The gap's size is what stops it.

   *Fix:* "The next place up needs far more than is held, and first place about 3.8 million more, so no script can afford it."

## Not verified

- Whether the convertor accepts rum at 3 fuel a bottle. The 13-bottle trial tests it.
- `display put` is KoLmafia's command from general knowledge and the round 10 Museum paper; I did not run it.
- The mechanics labelled untested, and stock outside the case since 12-05 apart from rum.
- Current Museum pages; the gin and wine ranks are from late November.

**Independence:** a text search across the council folder showed me one line of this round's efficiency paper, about how to list vodka. I opened no other round 14 paper, and no finding here uses that line.
