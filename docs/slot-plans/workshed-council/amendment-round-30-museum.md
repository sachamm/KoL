# Amendment round 30: Museum and Display Case

**Score: 9.8 / 10.** I approve after one small fix. Round 29's Museum fixes are in the plan, and every Choir figure I recomputed matches it. The box and the case are still protected by two settings per machine, though one code default would do the job better.

## What I checked

- **Round 29's dispositions.** All seven are applied: #659's defaults in sections 1, 3.4, 6.2 and follow-up 1, `off` to lift a pause, the bases for 420,000 and 560,000, and 12,000 to 22,000 for two sets.
- **Prices.** Pricegun (item IDs only), 12-25 snapshot. **Museum.** museum.loathers.net item API for 12396 to 12414 and 12453. **Data.** KoLmafia `items.txt` and `monsters.txt`.
- **Code.** `smmMuseumPolicy.ash`, `smmIRGenerateMuseumDeposits`, `smmTargets.ash` and `dc.ash` (`refresh`, `iotm`, `iotmtop10`). I also read origin/main's newer commits.
- **Local prefs (read only).** No Choir pause or `keepItem` is set. The bells read `0000000`, and no demon has been fought.

| Figure | Plan | Mine |
|---|---|---|
| One of each product, latest | about 111,000 | 110,890 |
| To leader + 11, average / latest | 3.8M / 2.5M | 3.80M / 2.50M |
| Dearest item to leader + 11 | about 620,000 | 618,000 (Manhabbadon) |
| Gaps to sole first place, equipment / food | 5 to 21 / 13 or 14 | 5 to 21 / 13 or 14 |
| Two copies reach | #2 to #8 | #2 to #8 |
| Box: tenth holder; opened Choir holders | 5; none | 5; none |
| Sunglasses / case holders | 1 / 1 | 1 / 1 |
| Case drop in `monsters.txt` | "very rarely" | `c0`, so the route never values it |
| `buy` defaults in #659 | 52 goods and the 16 products | 36 goods (37 with the apron kit) and the 16 products |

The scripts cannot buy, place or list the box or the case on this machine once 6.2's settings are made. `dc iotmtop10` would not place one box, because it cannot reach the tenth holder's five.

## Findings

1. **Minor, sections 1, 3.4 *Where*, 6.2 and follow-up 1: the box and the case would be better paused at `all`, in code.** The plan keeps `buy` because it places the first copies by hand and lets the route fill the rest. That reason fits the 16 products, but not the box or the case, which should never be bought, placed or listed. `buy` plus `keepItem` 1 or 99 does that only on machines where Sacha sets both. `all` stops buying, deposits and portfolio listing in one setting (`smmMuseumPauseStopsDeposits`). For an unranked item it also holds nothing (`smmMuseumHeldFrom`). Main now has a code-level guard of the same kind, `smmMuseumGardenSeed` (#593). Two entries in `kSmmMuseumPauseDefaults` would cover every machine.
   *Fix:* in follow-up 1, write "add `12396: "all"` and `12453: "all"` to `kSmmMuseumPauseDefaults`; until then set both by hand to `all`." Make the same change in section 1 item 2, 6.2 and the 3.4 check. Keep `keepItem.12453` 99 and `keepItem.12396` 1 as a second guard.

2. **Nit, 6.2 *Set the pause now*:** "`buy` for 52 goods and the 16 products" counts the products twice. The map has 53 `buy` entries: the apron kit, 36 goods and the 16 products.
   *Fix:* "`buy` for 36 goods and the 16 products (52 in all)".

3. **Nit, follow-up 8:** the reason given for `repeatable`, "because cases keep dropping and trade", is really an argument for `buyable`. `target-register.md` defines `buyable` as a Meat route that Mafia cannot see. With `repeatable`, the sunglasses become the register's first row, one copy short of the top ten. The choice is defensible, but the line must warn that this target is not cheap.
   *Fix:* "`repeatable`, because the attentive demon can be tried again; note: a case can be bought for about 33 to 36.9 million, which fails the 700,000 rule".

4. **Nit, 3.4 *Against the wishes* and 6.3:** pricegun's 42,946 for the pocket wish is below every daily average from 12-11 to 12-24 (45,800 to 49,800). Bulk sales at 100 Meat pull it down, which amendment-sources.md itself notes. The plan already flags the same distortion for the pet rock. At about 49,000, own wishes are worth about 44,000. The wish route is then about 297,000 and the block about 230,000 better. The decision does not change.
   *Fix:* add "(pricegun's figure is pulled down by bulk sales at 100 Meat; at the daily averages, about 49,000, the block is about 230,000 better)".

5. **Nit, process:** origin/main gained #662 after the branch's last merge. So `git diff origin/main` now shows #662's changes reversed in `collection-objective.md` and `smmMuseumPolicy.ash`. None of them touches the Choir or the workshed text.
   *Fix:* merge origin/main before the PR.

## Not verified

- The one-copy tie order and rows 18 to 23. The API returns only the top ten.
- KoLUtils' `saveAmount` and `smmMuseumReservedCopies`: the default keeps, and whether a `keepItem` of 99 changes what the diet sees as spare.
- Which average `smmPriceCap`'s callers read for the pocket wish.
- How fast `smmSpend` lists the Sword's surplus, and whether that pushes Choir equipment prices down further.
