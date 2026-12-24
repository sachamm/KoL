# Round 15: KoLmafia and ASH review

**Score: 9.7/10.** The slot itself (keeper, visits, return, Crimbo test, rum as Asdon fuel) matches the code and is safe to build. One small gap remains: what the scripts do with the train's daily booze once the big piles are gone.

## What I checked

- **Code:** `smmWorksheds.ash`, the `smmdaily` task table and run-start hook, `smmSpend.ash`, `smmMuseumPolicy.ash`, the route's deposit step, `dc.ash`, the store restock in `smmUnrestricted.ash`, KoLUtils' fuel, sale and Museum guards, and the planner's 10,000 limit. The newer commits on `origin/main` change nothing the plan relies on.
- **Live folder (read only):** stored ranks, prices, preferences, and the logs of 12-10 to 12-24. Also issue #579, which still names only the meal kits.
- **Sums recomputed and agreed:** 1,234 bottles and 43,000 Meat for 3,000 turns, 14 Meat a turn, 1.6 million for the spare rum, 688,000 and 443,000 for the gin and boxed wine placed, and 173 train bottles for a 710-fight day.

**Round 14 dispositions in my area (3, 4 and 5):** done. The other changes also fit the code:

- **Vodka and tequila:** the stock held cuts their top-ten gaps to about 1.1 and 1.2 million, within what the spending step has paid (1.79 million). With `keepItem` above the stock the gaps are about 2.7 million each, so that setting makes a purchase less likely, as intended.
- **Gin and boxed wine:** first place would cost over 95 million each, so placing them starts no purchase.
- **Whiskey:** it averages 99.99, so the step's limit is 99, under the mall minimum. It cannot buy any.

## Findings

1. **Minor: clearing the booze piles lets the route put the train's booze in the case, and the fuel sum assumes that booze is burned (3.1, 6.2, follow-up 4).**

   *The deposits.* The route offers every held item with a stored rank to the case (`smmIRGenerateMuseumDeposits`). It skips the booze today only because each pile is over 10,000 (`smmResourcePlanner.ash:607`). After section 6.2 is carried out, the gin, whiskey, vodka, tequila and boxed wine in inventory are near zero. From then on:

   - the train's bottles of these five kinds go into the case, about 140 on a Barf day, or 4,900 Meat at autosell;
   - so do the 792 boxed wines left after placing 12,649;
   - so does any unsold remainder under 10,000 that is taken back from the shop to be autosold.

   These copies lie between milestones, where the plan's own rule says they earn nothing, and no script takes them out. The plan sets `keepItem` for rum, and for vodka and tequila only until #579. A do-not-buy list does not stop deposits.

   *The fuel sum.* "Burn the train's booze first and 25,000 rum lasts for more than a year" needs all six kinds as fuel: 25,000 / (224 − 173) is about 490 Barf days. Follow-up 4 names only rum and sets `museumSpend` only for item 787, so the Museum guard refuses the other five. Rum is about a fifth of the train's booze (82 of 418 bottles from 12-18 to 12-23), or about 34 a day. With rum alone the stock lasts 25,000 / (224 − 34), about 130 Barf days.

   *Fix:* in 6.2, before any pile is placed or listed, set `smm.IR.keepItem` above the stock for all six (rum 787, gin 237, vodka 238, whiskey 328, tequila 1004, boxed wine 1005), and leave it set. In follow-up 4, set `museumSpend` to `true` for all six and let the loader burn the train's bottles first, then rum. Placing by hand is not affected. If only rum is to be burned, say "about four months" in 3.1 and autosell the other train booze.

## Not verified

- Whether the convertor accepts these bottles at 3 fuel each. The 13-bottle trial tests rum.
- `display put`: I relied on `dc.ash`'s help text, which names it as a built-in command. I did not run it.
- Stock outside the case since 12-05, apart from rum (the 12-23 restock log agrees with the plan).
- The mechanics labelled untested, and current Museum pages.

**Independence:** I read the round 14 KoLmafia paper and the dispositions, and no other round 15 paper.
