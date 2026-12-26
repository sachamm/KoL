# Amendment round 9: Museum and Display Case

**Score: 9.8 / 10.** I would approve after one minor fix. All four round 8 Museum dispositions are in the plan, and every collection figure I recomputed holds. One problem remains: sections 6.2 and 6.3 give different points at which food and drink copies stop going into the case.

## What I checked

- Round 8 dispositions 2, 8, 9 and 10: "bought by hand" in 3.4 *Return*; the later-day abdominous and boozehound repeats in 6.2 and follow-up 8; the box row worded for every answer except (a) in follow-up 6; and the keep-and-list step added to 6.2. All four are there.
- Pricegun for 12396 to 12413 and 12453, and museum.loathers.net for the box, the opened Choir, the 16 products, the sunglasses and the case (12-25).
- Code: `smmMuseumGoal` and `smmMuseumDepositAmount`, which confirm that `keepItem` 99 or 1 stops deposits; `smmMuseumRetainGains`, which looks up a rank only for route gains; `dcUnrankedOwned`, which never looks up held unranked items such as the box; `smmMuseumSaleQuantity`, which sells nothing that has no stored rank; `smmSpendNet`, which counts shop sales as the day's net; and the `kSmmCPackages` row. Nothing in the plan makes a script buy, place, open or look up the box.

| Figure | Plan | Mine |
|---|---|---|
| Lead + 11 for all 16, averages / latest | 3.8M / 2.5M | 3,798,106 / 2,504,309 |
| Dearest item, lead + 11 | ~620,000 (Manhabbadon, Discuit) | 618,028 / 606,564 |
| Manhabbadon with the leader at 16 | over the line | 27 × 26,871 = 725,517 |
| Food and drink sole #1 | 12 to 14 | 13 to 14 |
| Equipment lead + 11 | 15 to 31 | 15 (harness, bib) to 31 (swizzle) |
| Food and drink sales, 12-22 to 12-24 | 11 or 12 | 11 |
| Equipment sales a day, same days | 5 to 7 | 5.7 to 6.7 |
| Box sales; tenth other holder | 13; 5 | 13; 5 |
| Opened Choir holders; sunglasses | none; one with 1 | none; one with 1 |
| Box as milestones at 1.79M | 29 to 33 | 29.4 to 32.7 |
| Drink and armour price falls | 33–67%; 42%, 78% | 34–67%; 42%, 78% |

## Findings

1. **Minor, 6.2 Choir bullet (last sentence) and 6.3 step 2.** The two sections set different stopping points. 6.2 says "Once a food's or drink's first place plus the buffer is held, set `smm.IR.keepItem.<id>` ... (as in 6.3 step 2)". But 6.3 step 2 sets it at first place (12 to 14 copies), "or the route places about ten more of each, which rule 3 of 6.2 values at nothing". These differ by about ten copies of each of the six (about 0.9 million at the averages), and the scripts never take copies back out of the case. Neither rule is right in every case. Rule 3 applies only to an item that fails the line. All six pass today, and an unpaused step buys to lead + 11 anyway. After lead + 11, the spending step lists surplus by itself (3.4 *Markets*). Setting `keepItem` at that point only turns that listing off. 3.4 *Return* already has the correct condition: "list them by hand only if the 2027-01-31 review keeps their pauses". *Fix (6.2, and 6.3 step 2 to match):* "If a food's or drink's pause is lifted, let the route fill to first place plus the buffer; the spending step then lists the surplus by itself. If the pause is kept, set `smm.IR.keepItem.<id>` above the count held once sole first place is held (12 to 14 copies), and list later copies by hand, since copies past a milestone not pursued earn nothing."
2. **Nit, 3.4 *Return*.** The sentence "if the Manhabbadon of 12-06 and the Sheolive bread of 12-10 are confirmed held and placed, the block's copies of those two are still stock toward first places" treats the block's copy as a third copy. But 6.2 places it as the second copy (`display put 2`). *Fix:* "If the Manhabbadon of 12-06 and the Sheolive bread of 12-10 are confirmed held, each makes the top ten's two with the block's copy (6.2), and the repeats' copies count toward first place; the figure stands."
3. **Nit, 6.2 and 3.4.** Two dated details are slightly off. Two copies now place #2 to #7, not #3 to #8 (pocketwatch 9, 2, 1). The 21 case sales listed run from 12-10 to 12-23, which is two weeks, not "about three weeks". *Fix:* "#2 to #7"; "21 times in about two weeks".
4. **Nit, 6.1 sunglasses row.** "List any case the Choir drops by hand" gives no price. Case sales ranged from 14 to 85 million, with four at 14 to 15 million on 12-20, and a listing that is too low cannot be undone. *Fix:* add "at or near its latest sales, never under 90% of pricegun's average without Sacha's yes, and never with the scripts' undercut functions".

## Not verified

- How the wiki shows ties. Its pages refuse automated fetches.
- Holdings since 12-05, including whether the 12-06 and 12-10 copies were eaten or drunk.
- Whether garbo or KoLmafia ever uses or sells a case. Nothing in this repository does.
- Whether the step would find about 15 gaps it can buy at around 1.79M on the day of a box sale. The 6.4 figure is a ceiling.
