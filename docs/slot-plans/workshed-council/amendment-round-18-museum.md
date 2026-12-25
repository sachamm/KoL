# Amendment round 18: Museum and Display Case

**Score: 9.8 / 10.** I would approve after one minor fix. The round 17 Museum fixes are applied, and every collection figure I recomputed holds. One gap is left: if the box stays shut, the plan says the 6.3 wish leads to the same Sword gap fill, but it never gives that path the rank and placement steps it gives the block.

## What I checked

- Round 17 dispositions 1, 2, 3, 8, 9 and 10 are in the text (sections 1, 3, 3.4, 3.5, 6.1, 6.2, 6.3, 6.4).
- KoLmafia `items.txt`: 12396 box, 12397 Choir, 12398 to 12413 the 16 products, 12414 sunglasses (no `t` flag), 12453 case (tradeable). The IDs in 6.2 and follow-up 1 are right.
- Pricegun for the box, the 16 products and the case. museum.loathers.net for 12396 to 12414 and 12453.
- Code: `smmMuseumGoal` (an unseen item is looked up unless cache-only), `smmMuseumDepositAmount` and `smmMuseumKeep` (keepItem 99 and 1 block deposits), `smmIRGenerateMuseumDeposits` (only items with a stored rank or `museumHold` above 0), `smmSpendPortfolio` (only stored ranks), `dc iotmtop10` and `dc addall` (both use `smmMuseumKeep`).
- Local files, read only: no pause or keepItem is set yet for any Choir item. Stale ranks are stored for 12399 and 12402 only. The logs show no purchase, consumption or deposit of any Choir good, and the box never used.

| Figure | Plan | Mine |
|---|---|---|
| 16 singles, latest / average | 111,000 / 170,000 | 110,890 / 168,017 |
| Lift all pauses, average / latest | 3.8M / 2.5M | 3.80M / 2.50M |
| Dearest item | about 620,000 | Manhabbadon 618,000, Discuit 607,000 |
| Equipment targets | 15 to 31 | 15 to 31 |
| Equipment gaps less the block's copy, latest | about 622,000 | 622,082 |
| Food and drink sales, 12-22 to 12-24 | 11 or 12 | 11 |
| Box sales 12-22 to 12-24; average; tenth holder | 13; 58.5M; 5 | 13; 58.5M; 5 |
| Sunglasses holders; Choir holders | one with 1; none | one with 1; none |
| Rates needed at 38.6M | 4,710 to 5,180; 7,100 to 7,200 | same |

The case has moved since the snapshot. Its average is now 36.9M, and a case sold at 33M on 12-25. The rate table shifts about 5%, which changes no decision.

## Findings

1. **Minor, sections 6.3 (step 1) and 6.2 (Choir bullet): the shut-box path has no Museum steps.** Sections 1, 3 and 6.4 say the 6.3 wish leads to the same Sword step. But keepItem 0 for the six accessories, hand placement and `dc refresh <item name>` for the 16 products are tied to "the block" and "the locket morning" only. Without stored ranks, the route deposits only items with `museumHold` above 0 (`smmIRGenerateMuseumDeposits`). A hand wish fight sets no hold, and neither do garbo's Sword kills. `smmSpendPortfolio` also skips unranked items. So on that path the Sword's roughly 100 copies would sit in inventory, neither placed nor listed. And `smmIRRewardValue` would see no gaps for the seed to value. *Fix:* add to 6.3 step 1: "Before the wish, set `smm.IR.keepItem.<id>` to 0 for the six accessories, as in 6.2. After it, place its copies by hand as 6.2 says for the block's copies, and run `dc refresh <item name>` by name for each of the 16 products, as in 3.4 *Finish*, so the route places the Sword's copies and the seed values them as gaps." Add the same step to follow-up 6.

2. **Nit, 6.2 (Choir bullet): "two copies reach #2 to #7".** Steak Tartarus is 12, 10, 6, 5, 5, 2, 2: two copies tie two others behind five holders, so #6 to #8. Sheolive bread is 13, 12, 10, 5, 5, 4, 2: #7 or #8. Both are still in the top ten. *Fix:* "#2 to #8".

## Not verified

- How the wiki shows ties, and the "15 to 20 one-copy holders" figure: the museum API returns only the top ten.
- Whether the Manhabbadon and Sheolive bread are still held. The logs show no use, but no state capture after 12-05 shows them.
- Whether the spending step would buy the two stale-ranked foods before the pause is set. Its 12-10 to 12-24 runs bought none, but nothing stops it until the pause exists.
