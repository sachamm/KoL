# Round 16: KoLmafia and ASH review

**Score: 9.4/10.** The slot itself (keeper, visits, return, Crimbo test, Asdon load) still matches the code. The deduction is for the booze instructions added in rounds 14 and 15: followed as written, they can make the spending step buy stock that is already held.

## What I checked

- **Code:** `smmWorksheds.ash`, the `smmdaily` run-start hook and choice handling, `smmSpend.ash`, `smmPortfolio.ash`, `smmMuseumPolicy.ash`, the route's deposits, the planner's 10,000 limit, KoLUtils' fuel, consult and sale guards.
- **Live data (read only):** stored ranks, case file, December spending lines, Pricegun averages.
- **Round 15 dispositions, row 3 (my area):** done as asked. Finding 1 is a side effect of that fix.

## Findings

1. **Minor, but fix first: `keepItem` hides the held booze from the spending step (6.2, "What does not wait").**

   The step's top-ten gap is `tenth - case - (held - keepItem)` (`smmSpendTenGap`, `smmMuseumStock`). With `keepItem` above the stock, held bottles count as zero. Bottles listed in the shop never count. All five ranks are stored; the case holds none.

   | Booze | Gap today | Gap after `keepItem` or listing | Cost at the step's limit |
   |---|---|---|---|
   | boxed wine | 0 | 12,649 | 1.26 million |
   | gin | 0 | 19,670 | 1.97 million |
   | vodka | 10,509 | 26,789 | 2.76 million (1.08 today) |
   | tequila | 11,813 | 27,383 | 2.74 million (1.18 today) |
   | whiskey | 0 | 28,829 | none at today's 99.99 average (limit 99); 2.88 million at 100 |

   These are within reach. The step's remaining allowance passed 2.76 million at some point on 14 of the 16 days from 12-08 to 12-23. It bought single gaps of 2.5 to 4.9 million on 12-08, and 13,777 BRICKO studs at 100 each on 12-21.

   So "listing them soon is safer than waiting" is wrong for vodka and tequila: listing more than doubles the possible loss. For gin and wine, a run between the setting and the placing could spend up to 3.2 million on bottles already owned.

   *Fix:*
   - *Gin and boxed wine:* place the exact number first, then set `keepItem` for the remainder, in one sitting with no `smmdaily` or spending run in between. Until then leave it unset: the route cannot deposit piles over 10,000.
   - *Vodka, tequila and whiskey:* move them to "What waits for that list". Set `keepItem` and list them only when #579 works and holds them. Waiting costs little.
   - *Rum:* set it now, as planned.
   - Delete the sentence that begins "The held vodka and tequila".

2. **Nit: the #579 list stops too low (6.2).** Round 15 left out cotton candy pinch (first place 3.5 million) and lime-and-chile gum (5.1 million) as beyond the step's reach. On 12-08 it paid 4.88 and 3.75 million for single first places. Pink and green candy hearts also fail the rule, with top-ten gaps of roughly 2.4 and 1.4 million, and are not listed.

   *Fix:* add these four, and place the pinch and the lime gum after the list works. State the test: any slot product whose next milestone fails the rule and costs under about 6 million.

3. **Nit: follow-up 1 contradicts 6.2.** It says "the rest after #579", but in 6.2 most placements (four cotton candies, star pops, vinyl ore, wines) do not wait. It also gives the 10,000 limit as the only reason that the route placed none of the goods. That holds for the booze. The candies and Polka Pop were left alone because they have no stored rank, which `smmIRGenerateMuseumDeposits` requires.

   *Fix:* "the rest as 6.2 says"; limit the reason to the booze.

## Not verified

- Whether the mall lists enough bottles at 100 Meat. The step refuses a gap that its search cannot fill, which may be why it has not bought vodka or tequila yet.
- Stock since 12-05, current Museum pages (these ranks are from 11-23), and the candy costs (round 15 Museum paper).

**Independence:** I read the round 14 and 15 KoLmafia papers and the round 15 Museum paper after most of the code check, and no other round 16 paper.
