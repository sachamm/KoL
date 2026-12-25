# Amendment round 15: Museum and Display Case

**Score: 9.9 / 10.** I would approve, with two nits. The round 14 Museum fix is in place. Every collection figure I recomputed holds, and I found no path by which the scripts would place, buy back, sell or look up the box, the case or the Choir goods in a way the plan does not intend.

## What I checked

- Round 14 disposition 10 (Mu1). Section 6.2 now names the diet among the scripts that look up ranks. *Finish* notes the stale Manhabbadon and Sheolive bread ranks. Both are correct.
- Pricegun for 12396 to 12413 and 12453 (the snapshot is still 12-24 23:56), and the golden pet rock (11703). museum.loathers.net for 12396 to 12414 and 12453. KoLmafia `items.txt` and `monsters.txt`.
- Code paths:
  - Route deposits: `smmIRGenerateMuseumDeposits` acts only on items with a stored rank or `museumHold` > 0.
  - Spending portfolio: covers only tradeable items with a stored rank.
  - Diet spares: `smmMuseumSpareCopies` returns 0 when the rank is unknown, and nothing beyond first place plus 11.
  - Daily close: `smmDTMuseumReport` looks up only items whose case count rose since that day's opening snapshot. So copies placed by hand before the run trigger no lookup, as *Finish* says.
  - Others: `dcMuseumRotationItems`, `dc refresh <name>`, `stockTop10Item` (named items only), `smmTGAcquire`, `smmMuseumProgress` and `smmIRMonsterProgress`.
- Local preferences, read-only. No Choir item has `museumHold`, `keepItem` or a pause yet. `hellsBellChoirBells` is `0000000`. There is no session log after 12-24.

| Figure | Plan | Mine |
|---|---|---|
| Sole first place, foods and drinks | 13 or 14 | leaders 12 to 13, so 13 to 14 |
| Equipment gaps to first place plus 11 | 15 to 31 | leaders 4 to 20, so 15 to 31 |
| Two copies reach | #2 to #7 | rank 2 to 7 (ties share a rank; the lowest row is 8, steak and Sheolive) |
| Sunglasses / case on the Museum | a tie for #1 | one holder with 1 each |
| Box: tenth holder; Choir holders | 5; none | 5; none |
| Box as milestones at 1.79 million | 29 to 33 | 29.4 to 32.7 |
| Half the sale on the sale day | about 15 | 14.7 |
| Case rate table (4 cells) | 4,710-5,180 / 7,100-7,200 / 1,830-2,010 / 2,770-2,800 | all match |
| Leader + 11 cost; Manhabbadon over the line | 620,000; after four more | 618,028; four (three gives 698,646) |
| Golden pet rock average | about 18,000 | 17,994 |

Other safety checks:

- The attentive demon's case is `c0` in `monsters.txt`. The route's monster progress skips rates of zero and conditional rates, so no locket value is credited for the case.
- The sunglasses (12414) have no access flags, so they are displayable and not tradeable. Their only source is the case. With no seed line, `smmTGAcquire` classes them as `unknown`. They stay off the register until one is held, which is harmless.

## Findings

1. **Nit, amendment-sources.md, "Search for a sunglasses rate".** "Sales show that at least 21 cases have been found game-wide since 2026-12-01." The 21 is pricegun's sale count. A case that is resold counts twice, so 21 sales is not a lower bound on cases found. The plan itself correctly says only "It sold 21 times". *Fix:* "Pricegun records 21 sales from 12-10 to 12-23. Resales count again, so fewer distinct cases may have been found, and unsold ones are not seen."
2. **Nit, 6.1 Cenobite Tattoo row.** "11,100 at the averages." The same snapshot gives 868 + 3,687 + 1,806 + 4,615 = 10,976. The latest-sales range (5,883 to 7,658) is right. *Fix:* "about 11,000 at the averages". This changes no decision.

## Not verified

- How the wiki shows ties. The Museum API uses shared ranks, ordered by name in ASCII order. The wiki refuses automated fetches, and the plan already asks for a browser check.
- The one-copy holder counts below row 10 (the API returns ten rows).
- Holdings since 12-24, including whether the 12-06 Manhabbadon and the 12-10 Sheolive bread are still held.
- Whether garbo itself ever sells a case or Choir equipment. Nothing in this repository does.
- The route's spending once `dc refresh` stores the 16 ranks. It will rate overdressed locket repeats in the millions through `smmMuseumProgress` (c*/2 for each milestone). That matches the plan's intent, and I found no route action that buys Choir goods on the strength of it.
