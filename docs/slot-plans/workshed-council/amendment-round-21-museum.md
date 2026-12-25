# Amendment round 21: Museum and Display Case

**Score: 9.9 / 10.** I would approve with one nit. The Choir goods, the box and the case are kept safe from the scripts. The 700,000 figures and the box's Museum value now match the live data and the logs.

## What I checked

- Round 20's dispositions are in the plan. 6.4 no longer turns the box into 29 to 33 milestones. It says a sale adds no milestones by itself, and that purchases by hand need gaps for sale, not Meat. Sections 1, 3, 3.4 and 3.5 give the Sword's value both ways: to sole first place, and with the buffer.
- Museum data (museum.loathers.net item API, 12-25) for the box, the Choir, the 16 products, the sunglasses and the case. The API returns only the top ten.
- Pricegun (snapshot 12-24 23:56 to 12-25 04:45 UTC), item IDs only.
- KoLmafia `items.txt`: IDs 12396 to 12414 and 12453 are as the plan says. The box and the Choir autosell for 0.
- Code: `smmMuseumBounds` (first place is the leader plus 11; the top ten is the tenth other plus 1), `smmMuseumGoal` (an unstored item is looked up unless cache-only), `smmSpendBuyBlock` (the pause blocks every buying path), `smmIRLoot` and `smmIRSimpleLoot` (conditional drops, the case included, are worth 0 and are never seeded), `smmTGKind` and `smmTGIsTarget` (the sunglasses' seed line makes them a register target; nothing farms them, since no zone drops them), `dc iotm`/`iotmtop10` (they act on a package's products, never the box), and the diet's Museum guard.
- Local files, read only: the rank store has only Sheolive bread (12-10) and Manhabbadon (12-06), both stale; there is no box rank after more than 20 days in inventory. No Choir pause or `keepItem` is set yet. The bells are `0000000`. The 12-25 session log does not mention the box.

| Figure | Plan | Mine |
|---|---|---|
| 16 singles, latest / average | 111,000 / 170,000 | 110,890 / 168,017 |
| Two of each | 222,000 / 340,000 | 221,780 / 336,034 |
| Buying to the leader plus 11 | 3.8M avg, 2.5M latest; up to 620,000 (Manhabbadon, Discuit) | 3.80M / 2.50M; 618,028 and 606,564 |
| Sole first place, foods and drinks | 13 or 14 copies | leaders 12 to 13, so 13 to 14 |
| Equipment gaps | 15 to 31 a piece | 15 (harness, bib) to 31 (swizzle stick) |
| Rank with two copies | #2 to #8 | #2 to #7 today |
| Sword gaps after discount and easing | 420,000 to 560,000 | 420,000 to 585,000 (the averages carry the 12-20 spike) |
| Same, to sole first place | +145,000 to +215,000 net | 211,000 to 292,000 gross, so about the same net |
| Box sales 12-22 to 12-24 | 13 at 56M to 59M | 13 at 56.7M to 59.0M |
| Tenth box holder | 5 | 5 |
| Opened Choir holders | sole #1 if placed | 0 holders |
| Black sunglasses holders | one pair ties for #1 | 1 holder, with 1 |
| Food and drink sales, 3 days to 12-24 | 11 or 12 | 11 |
| Case, average / latest | 38.6M / 40M (12-23) | 36.9M / 33M (12-25, after the snapshot). The rule fails by far either way |

The collection logic holds. A case costs about 35 million a pair after the discount, so it fails the rule. The box and the case stay paused, with `keepItem` 1 and 99, and are left out of the review of the 16. Hand listing uses `keepItem` 99, and listed copies leave committed stock. The stale ranks are refreshed in *Finish* and before any pause is lifted. Placing the buffer copies of the Sword's equipment follows rule 2, since every gap is under the line. The foods stop at sole first place while paused, because their copies are scarce and could sell.

## Findings

1. **Nit, section 6.2 ("Before an item on the list is blocked").** "also set `smm.IR.keepItem.12396` to 1, as for 12397" reads as if 12397's `keepItem` were already set. It is set only once the box is opened (follow-ups 7 and 8), and 12397 is not held while the box is shut.
   *Fix:* "also set `smm.IR.keepItem.12396` to 1 (follow-ups 7 and 8 do the same for the Choir, 12397, once it is opened), so a change to the default keep cannot case it."

## Not verified

- The 15 to 20 one-copy holders, and so Tquilla's row 18 to 23 with one copy. The Museum API returns only the top ten, and it gives a single copy tie rank 8, so how the wiki shows ties still needs the browser check that 6.2 asks for.
- Whether the Manhabbadon and Sheolive bread are still held. There is no state capture after 12-05.
- How many whole gaps are for sale at the price ceiling, so how many milestones purchases by hand could really buy.
