# Round 4: Museum and collection review

Score: 9.2/10

Method: I read the plan, its evidence pages, all disposition tables and my specialty's earlier papers. I checked the Museum claims against the code (`smmMuseumPolicy.ash`, `smmIotmRoute.ash`, `smmIotmRouteCore.ash`, `smmIotmRouteExtras.ash`, `smmSpend.ash`, `smmPortfolio.ash`, `dc.ash`, `smmTargets.ash`, KoLUtils `smmUtils.ash`), KoLmafia's `items.txt`, the local ranking store, 56 public Museum pages and pricegun, all read on 2026-12-24. The findings come from reading code; none has been seen live. No game request was made. Holdings are left out.

Deductions: F1 0.3, F2 0.2, F3 0.2, F4 0.1 (total 0.8).

None of these blocks F0's first two steps, F1 or F2.

## Findings

### F1 (P2, 0.3). F7's price test can only push the steady c\* down

**Sections:** 5.2.1 (steady c\*, bulky trigger), 6 (c\* trigger), 10 (F7).

**Evidence**

- `smmSpendPlacePrice` records c\* as twice the cost of a whole gap bought that day, and the day keeps the dearest one.
- F7 applies the test to the portfolio's purchases too: a gap may cost at most half the steady c\*. So no purchase can record more than the current steady c\*.
- The steady c\* is the median of those records. Each new buying day adds a value at or below it, so once the days from before F7 leave the window, the median can fall but never rise.
- I ran 60 buying days on made-up gaps of 20k to 2M. The steady c\* fell from 142k to about 42k. The model has no budget limit, so more Meat would not have helped.
- As c\* falls, the route sells more items the Museum could use, and the budget goes unspent. The bulky trigger at 1.2M could never fire.
- "Remaining gap" is also unclear. If held copies count toward it, copies saved during the pause make a gap look cheap. With 40 of 66 gravel held, the other 26 cost about 450k, but closing the gap still gives up about 1.14M of saleable gravel.

**Fix**

1. When the test refuses a gap that the day's budget could have paid for, record twice the cost of the cheapest such gap as that day's price. c\* then rises until it matches the budget.
2. Define the gap's cost as every copy missing from the **case**, held or not, at the current price.
3. Add a test: with ample budget and only gaps above half of c\*, c\* rises.

### F2 (P2, 0.2). F0 looks up the Thanksgiving shop items, so the portfolio can buy them before F7

**Sections:** 7 (Thanksgiving shop), 10 (F0 step 3).

**Evidence**

- Section 7 says buying waits for F7. F0 step 3 looks up the eight unranked shop items now, and only the cashew is paused.
- `smmSpendPortfolio` considers any tradeable item with a stored ranking. Four of the eight also have at least five sales in 14 days and a latest sale within the price cap: gravy boat, glass pie plate, turkey blaster and stuffing fluffer.
- It would pay mall prices, which are well above the cashew route for two of them:

| Item | Copies | Mall | With cashews at 6.7k |
|---|---|---|---|
| Glass pie plate | 8 | about 350k | 107k |
| Gravy boat | 8 | about 306k | 161k |

- Six of the eight are equipment, so three copies are kept back by default. Eight gravy boats bought would put five in the case. The place stays open, and a later pass buys three more. Round 3 asked for `keepItem` 0 here. The plan sets it only for the bombs.

**Fix:** pause the eight shop items under F8 and look them up only after that, or move their lookup to F7's yes. Set `keepItem` to 0 for the six equipment items when buying is approved.

### F3 (P2, 0.2). Some pauses have no end, and they block cheap places while the thresholds rise

**Sections:** 7 ("Each pause ends when its unlock is done"), 10 (F8).

**Evidence**

- F8's pause also stops purchases. Four paused rose items have cheap top-ten places:

| Item | Copies to beat tenth place | Cost from zero | What ends the pause |
|---|---|---|---|
| Statuary chunk | 12 | 26k | The statue, which F0 hatches before F8 exists |
| Pressed black garden rose | 2 | 54k | The Black Thorn campaign, if it is ever approved |
| Black rose pentacle | 3 | 77k | Nothing: the plan names no unlock that uses it |
| Black thorn key | 4 | 160k | The Black Thorn campaign, if it is ever approved |

- Waiting has a cost, because the garden is new and collections are growing. Between the stored rankings of 11-23 and today, the count that beats tenth place rose from 8 to 12 for the black rose bowl, from 7 to 12 for the black garden rosé and from 7 to 9 for clove incense.

**Fix**

- Let the pause take a level: "stop at top ten" or "stop everything". Use the first for these four, so the case gets its place and later copies stay free for chests and passes. It fits colossals and fertilizer too, since their top ten is held.
- Give each paused item its own end condition, including "Sacha declines the campaign".

### F4 (P3, 0.1). The Thanksgarden packet can go back into the case before it is planted

**Sections:** 6 (absence), 7 (Seeds), 10 (F0 step 4).

**Evidence**

- F0 sets `keepItem` 0 for the packet and never restores it.
- `dc refresh` covers everything in the Display Case, never-checked items first, so the next general refresh gives the packet a stored ranking.
- From then on the route deposits any copy in inventory, up to the first-place target. A packet taken out by hand for an absence can go back on the next route pass, before `garden.close` plants it.
- F1's rule covers "the working seeds", which does not clearly include this one.

**Fix:** make F1 exclude every seed packet from the route's deposits, whatever `keepItem` says. If the packet is missing at close, plant rock and leave a note.

## What holds up

- **Thresholds.** Today's Museum pages match every top-ten count I checked in the plan: the six mushroom sizes, the house (4), the slab (5), the four Black Thorn pieces and their largest collections, the three small rocks (66 / 78 / 63), loam (4), the bomb (6), the eight shop items and all eleven rose products. The #1 counts for the five small sizes match too.
- **Refreshing first is right.** Milestone's stored top-ten count is 105 and today's is 78. The stored colossal leader has also gone: first place now takes 69.
- **First claim and pick order.** Fewest visits first, with no price test for the untradeable sizes, follows the target register. The visit counts are right, and growth is never thrown away.
- **Bulky #1.** Twelve more copies, 36 surplus visits and about 0.6M are correct. The slab's own #1 is nearly as close: 12 copies, so seven after its top ten, also about 0.6M. The plan leaves that to F7, which is fine.
- **F8 fixes round 3's P1.** Held copies still count as stock, so the portfolio does not buy the same gap again, and paused items can still be used.
- **The interim colossal hold is safe.** Two sales in 14 days is below the five the portfolio asks for.
- **F0's deposits** of the untradeable sizes, the house and the packet work with `keepItem` 0 and `dc addall`, which needs no ranking.
- **Lookup order.** Hatching the statue before its lookup avoids losing it to the case.
- **Black Thorn.** Ten pieces do hold all four places. Trial first, then a proposal with the cost per point, is the right order.
- **Target register.** A `repeatable` line does override the `package-buy` result: `smmTGKind` reads the source file first.
- **Coverage.** I found no untracked item from the owned gardens beyond the plan's 24. The untradeable, displayable products in `items.txt` are the five sizes, the house, the bomb, the four pieces, the seed packets and the rose, and the plan names them all.
- **Round 3 dispositions.** Museum findings 1, 3, 4 and 6 are done as claimed. Finding 2 is done except for F2 above. Finding 5 is done, and its shared test is what raises F1.
