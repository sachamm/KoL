# Round 3: Museum and collection review

Score: 8.3/10

Method: I read the plan, its evidence pages, both disposition tables and my specialty's two earlier papers. I checked the Museum claims against the code (`smmMuseumPolicy.ash`, `smmIotmRoute.ash`, `smmIotmRouteCore.ash`, `smmSpend.ash`, `smmPortfolio.ash`, `dc.ash`, `smmTargets.ash`, KoLUtils `smmUtils.ash`), KoLmafia's data files, the local ranking store, the public Museum pages and pricegun, all read on 2026-12-24. No game request was made. Holdings are left out.

Deductions: F1 0.5, F2 0.4, F3 0.3, F4 0.2, F5 0.2, F6 0.1 (total 1.7).

## Findings

### F1 (P1, 0.5). The 9999 hold on gravel and whet stone can make the spending step buy the same gap every day

**Sections:** 1, 10 (F0).

**Evidence**

- `smmMuseumStock` is what we hold minus `keepItem`. With `keepItem` 9999 it is always 0, so held copies stop counting toward the gap.
- `smmSpendTenGap` is the tenth-place target minus the case minus that stock. Gravel (66) and whet stone (63) are not in the top ten, so the portfolio sees an open top-ten gap whatever we hold.
- After a purchase, `smmSpendDeposit` calls `smmMuseumDepositAmount`, which is inventory minus 9999. It deposits nothing. The gap stays the same, and the purchase clears the item's "miss" entry, so the next day's pass can buy it again.
- Both items pass the portfolio's sales filter (thousands sold in 14 days), and it buys top-ten gaps before first-place gaps. The plan's own figures are 1.14M and 563k a gap. The recorded c\* of 3.58M means a gap of about 1.79M was bought in one go this month.
- Fertilizer and colossals are much safer. Their top ten is held, a whole #1 gap costs tens of millions, and colossals sell too rarely to be quoted.

I traced this in the code; it has not been seen live. The copies would not be lost, but the Meat would be tied up daily with no Museum place to show for it.

**Fix**

1. Take gravel and whet stone out of F0's hold. No rock is harvested before F1 ships, so the hold protects nothing now.
2. In F1, hold rocks in a way the portfolio can count. The closet already works: `smmMuseumStock` counts it and the route's deposit step does not touch it. The other way is an explicit hold that `smmSpendPortfolio` skips.
3. Add a test: a held item with an open top-ten gap is neither bought nor deposited.

### F2 (P2, 0.4). The Thanksgarden's cashew shop is missing, both as Museum targets and in the cornucopia's value

**Sections:** 4 (Thanksgarden rows), 6 (first, 3–5 day and 6+ day rows), 7, 10 (F0).

**Evidence: places**

- A cornucopia holds 2 to 5 cashews (the plan's own `sources.md` section 2, and the saved wiki page *Campground patch strategy*). Cashews buy nine items from the travelling Thanksgiving salesman (KoLmafia `shoprows.txt`, rows 899–907).
- Eight of the nine, and the cashew itself, have no stored ranking, so the portfolio cannot see them. That is the gap the plan fixes for the rose products.
- At about 6.7k a cashew:

| Item | Copies to beat tenth place | Cashews each | Cost of the place |
|---|---|---|---|
| can opener | 7 | 1 | 47k |
| glass casserole dish | 8 | 1 | 54k |
| potato masher | 11 | 1 | 74k |
| bomb of unknown origin (from a bread mold) | 6 | 2 | 80k |
| glass pie plate | 8 | 2 | 107k |
| mini-marshmallow dispenser | 12 | 2 | 161k |
| gravy boat | 8 | 3 | 161k |
| turkey blaster | 11 | 3 | 221k |
| stuffing fluffer | 29 | 3 | 583k |

- The first eight cost about 0.9M, or 113k a place. The Black Thorn campaign costs 250k–280k a place.
- The bomb is cheaper this way than the plan's 125k–155k. Only two bread molds sold in 14 days, so buying six is also slow.
- The portfolio needs five sales in 14 days. Dispenser, casserole dish and masher do not reach that, so a refresh alone will not buy them.

**Evidence: value**

- The plan prices a cornucopia at 7.5k–10k, its unopened price. Two to five cashews are worth 13k–33k, about 23k at the midpoint. Nobody here has measured the real average, and the low mall price is a reason to test it before trusting it.
- At the midpoint, daily rock (26.6k) still wins, but narrowly. The section 4 claim that the ranking "survives rock at half this price" would then be false.
- The 3–5 day absence crop would be worth roughly 190k–350k, not 60k–150k.

**Fix**

1. In F0, `dc refresh` the eight shop items and the cashew.
2. Open a few cornucopias, record the cashews, and check that the shop opens. Then buy the cheap places with cashews. Six of the items are equipment, so set `keepItem` to 0 for them.
3. Price a cornucopia at the better of its sale price and its measured contents, in sections 4 and 6 and in the planner. Correct the half-price claim.

### F3 (P2, 0.3). Refreshing the rose products makes the route deposit keys, passes and chunks the plan needs

**Sections:** 5.4, 7, 10 (F0, F5).

**Evidence**

- `smmIRGenerateMuseumDeposits` offers any inventory item with a stored ranking. Today the rose products are left alone because they have none. After F0's `dc refresh` they all qualify.
- The route deposits up to the largest rival plus 11: 22 black thorn keys, 29 pressed roses and 3,432 statuary chunks. By default it keeps back one of each, and it never takes copies out again.
- So a key dropped by a golem or bought for the campaign can go into the case before a chest is opened. The same holds for the trial's second day pass, and for chunks being saved toward the 23 for the cherub statue.
- Raising `keepItem` does not solve it for keys: `smmIRMayConsume` uses the same number, so the chest worker would then refuse to use them.

**Fix**

- In F0, combine the cherub statue before refreshing the chunk's ranking, or set `keepItem` 23 for chunks until it is hatched. Then add chunks to the F7 list, since 3,422 is another far-off #1.
- In F5, keep campaign keys and passes in the closet until used, or give the campaign its own hold that the deposit step respects. Add a test that a campaign key is never deposited.

### F4 (P2, 0.2). The mushroom slab has no ranking, so a breakdown does not yield 181k

**Sections:** 4 ("Colossal rate"), 5.2.1, 6 (third row), 7, 10 (F0, F6).

**Evidence**

- The slab is tradeable, displayable and not in the ranking store. Five copies beat tenth place (450k–500k to buy) and twelve take first.
- Almost all of the breakdown's 181k is its two slabs. With no ranking, the shared stock helper refuses to list them (`smmMuseumSaleQuantity` returns 0). With one, the first copies belong in the case.
- F6(b) also wants the first four slabs, for the tattoo.

**Fix:** refresh the slab in F0 and list it in section 7 as a buyable target. State the order for slabs: four for the tattoo, five for the top ten, then sale under F7. Call the 181k "market value", as the plan already does for other outputs.

### F5 (P2, 0.2). F7's rule stops deposits but not the purchases and guards that work against it

**Section:** 10 (F7).

**Evidence**

- The rule says when to deposit and when to sell. The portfolio buys whole gaps, top ten first and cheapest first, with no c\* test. If the answer to question 1 is yes, the route would sell gravel while the portfolio buys the same 66 back at up to 10% over the average.
- `smmMuseumSaleQuantity` protects every copy below the top-ten count, so a stock rule cannot sell gravel or whet stone until that changes too.
- `smmSpendSurplus` lists only copies beyond first place, so it will not sell fertilizer or colossals either.

**Fix:** state F7 as one shared test, "is this gap worth closing?", used by the deposit step, the sale guard, the surplus listing and the portfolio's purchases. Add a test that no item is both sold and bought in one day.

### F6 (P3, 0.1). The count of untracked items is short, and homeowner's loam was dropped

**Sections:** 1, 7, 10 (F0).

**Evidence:** round 2 suggested adding homeowner's loam to the refresh list. The disposition says "Accepted", but the plan does not list it. Four copies beat tenth place, about 99k. With loam, the slab, the cashew and its eight shop items, the "thirteen" untracked items become twenty-four.

**Fix:** add them to F0 and section 7, and correct the count in sections 1 and 4.

## What holds up

- **Thresholds.** Today's Museum pages match the plan for all six mushroom sizes, the house (4), the bomb (6), the four Black Thorn pieces and their largest collections, the three small rocks and all eleven rose products.
- **First claim and pick order.** Fewest visits first, no price test for the untradeable sizes, and never discarding growth all follow the target register. The visit counts are right.
- **Bulky #1.** Twelve copies more, 36 surplus visits, about 0.6M, worth it at a steady c\* of about 1.2M: the arithmetic is correct, and no other #1 gap is close.
- **c\*.** Nothing acts on the one-day value any more. The plan uses the approved smoothed figure, owned by the spending step, and waits for it.
- **House-sized mushroom.** It now comes only from surplus colossals, so the old 630k line is gone.
- **Holding fertilizer and colossals** until F7 is decided is right and reversible. So is asking Sacha before colossals are used up.
- **F0's deposits** of the untradeable sizes, the house and the Thanksgarden packet work with `keepItem` 0 and `dc addall`, which needs no ranking.
- **Seed packets.** One copy ties for first on the pages I checked, and the default keep of one protects the working seeds.
- **Black Thorn.** A small trial, a measured proposal and refreshed thresholds before any key is bought is the right order.
- **Target register.** The `package-buy` explanation is correct for the sizes, the house and the pieces, and `repeatable` lines fix it. The bomb is made from tradeable parts, so it rightly stays out.
- **Round 2 dispositions.** Museum findings 1 and 3 to 8 are done as claimed, apart from the side effect in F1. Finding 2 is done except for loam (F6).
