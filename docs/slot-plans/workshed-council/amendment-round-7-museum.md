# Amendment round 7: Museum and Display Case

**Score: 9.6 / 10.** I would approve after minor fixes. All four round 6 Museum dispositions (10 to 13) are applied correctly, and the prices, pause costs and box-as-milestones figures check out. But a single copy of a Choir product joins a tie of 15 to 20 players. That tie probably does not show in the wiki's top ten, so the plan's "16 top-ten places from one of each" claims more than it gets.

## What I checked

- Round 6 dispositions: `keepItem.12453` set to 99 (6.2, follow-up 1), the 6.1 case-listing wording, "the plan's 10% sale discount" (6.4), and the 12-06/12-10 copies kept as stock (3.4, 6.2). All four are there.
- I read the museum.loathers.net pages for all 20 Choir items, plus five appliances, and decoded them today. Pricegun for the same IDs.
- Code: `smmMuseumBounds`, `smmMuseumKeep`, `smmMuseumDepositAmount` and `saveAmount`; the spending step's ten-gap and pause; `smmTGRank`, `smmTGKind` and `smmTGAcquire`; `dc iotm`/`iotmtop10`; the diet's Museum guard.
- The box is safe. The pause stops buying. The default keep of 1 covers the one box held. `keepItem.12397` and `keepItem.12453` also protect against a manual `dc iotmtop10`. Adding the box to the package map starts no lookup. The diet guards Museum stock. The ranks stored in the rank file (Sheolive bread and Manhabbadon) do not include the box.

| Figure | Plan | Mine |
|---|---|---|
| 16 singles, latest / average | 111,000 / 170,000 | 110,895 / 168,079 |
| Leader + 11, average / latest | 3.8M / 2.5M | 3,798,106 / 2,504,309 |
| Dearest first place | about 620,000 | Manhabbadon 618,028; Discuit 606,564 |
| Manhabbadon over the line after | four copies | four (725,512; three gives 698,641) |
| Box sales 12-22 to 12-24 | 13, 56M to 59M | 13, 56M to 59M |
| Box as milestones | 29 to 33 | 29.4 to 32.7 |
| Equipment first place + 11 | 21 to 31 | 15 to 31 |

## Findings

1. **Minor, 6.2 Choir bullet and Manhabbadon sentence, 3.4 *Return*, 6.4.** "One of each … makes the top ten" counts a rank, not a visible place. For every product, 15 to 20 holders have one copy each. museum.loathers.net orders tied players by name in ASCII order. So with one copy TQuilla would be row 18 to 23. With two, TQuilla would be row 3 to 8. The goal counts what the wiki shows. The repository's own rank store keeps only the first 11 entries, so it would not list TQuilla either. The spending step's rule (`smmMuseumBounds`: the tenth other plus one) needs two copies. Round 15 used the same rule for the anti-freeze cream: "one copy only joins a large tie". The two held Manhabbadon and Sheolive bread are therefore not "each a top-ten place by itself". *Fix:* "One copy joins a tie of 15 to 20 players, which the wiki probably does not show. Two copies reach #3 to #8 (Museum, 12-25). A second copy of each costs about 111,000 more at the latest sales, and every one passes the rule." For placing: place the block's copy now. Place the second by hand when the first locket repeat brings one, because the route keeps 1 copy (3 of equipment). Buy a second only where no repeat will supply one. Before acting, check one wiki page in a browser to see how ties are shown.
2. **Minor (original text, new evidence), 6.2 "Place now" and *Appliances*.** "Tie for #1" has the same problem. The pizza cube has 44 holders with one copy each, so TQuilla would be row 35. The cabinet would be row 22, the Asdon row 25 and the train set row 14. Only the TakerSpace (row 9) would probably show. Placing the cube trades away "prepared" for a place the wiki probably does not show. *Fix:* "the pizza cube (a tie for #1 among 44 holders, which the wiki probably does not show)". Move it out of "Place now" until the wiki check in finding 1 is done. In *Appliances*, change "ties for #1" to "ties for #1 among 13 to 44 holders; visible only if the wiki shows ties". An opened Choir would still be a visible sole #1.
3. **Nit, 3.4 *Later visits*.** Equipment first place plus the buffer is 15 to 31 copies, not 21 to 31. The leaders hold 4 to 20 today: the harness and bib 15, the swizzle stick 31. *Fix:* "about 15 to 31 copies a piece, two to four and a half weeks of repeats".

## Not verified

- How the wiki renders ties. Its pages refuse automated fetches, so findings 1 and 2 say "probably".
- Holdings since 12-05, and whether the Manhabbadon and Sheolive bread are still held. The logs show no use or sale.
- Mall quotes, and any drop rate, including the case's.
