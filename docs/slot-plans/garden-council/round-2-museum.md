# Round 2: Museum and collection review

Score: 8.2/10

Method: I read the plan, its evidence pages, the round 1 dispositions and my specialty's round 1 paper. I checked each Museum claim against the code (`smmMuseumPolicy.ash`, `smmIotmRoute.ash`, `smmSpend.ash`, `smmTargets.ash`, `dc.ash`, KoLUtils `smmUtils.ash`), KoLmafia's `items.txt`, pricegun, the local ranking store and the public Museum pages, all read on 2026-12-24. No game request was made. Holdings are left out.

Deductions: F1 0.4, F2 0.4, F3 0.3, F4 0.2, F5 0.2, F6 0.1, F7 0.1, F8 0.1 (total 1.8).

## Findings

### F1 (P2, 0.4). Fertilizer keeps going into the case while F7 waits

**Sections:** 5.2.1 ("Until F7 is decided"), 10 (F0, F7).

**Evidence**

- The plan holds new colossals out of the case until F7 is answered, because holding is reversible and the route never takes copies out.
- The same argument fits Poké-Gro fertilizer better. Its top ten is held and its #1 is 4,020 copies on today's Museum page. On an ordinary farming day the route deposits up to three, 44.6k at market price.
- F0 sets `keepItem` only for the mushrooms, so every farming day until F7 is answered and built puts that Meat out of reach.
- The plan gives no value for the colossal's setting. `keepItem` is a count of copies to hold back, so `1` would hold one and deposit the next.

**Fix:** in F0, set `smm.IR.keepItem.9761` and `smm.IR.keepItem.10488` to a number no stock will reach (for example 9999) until F7 is decided. Say in F7 that a yes or a no both end the hold.

### F2 (P2, 0.4). The cheapest garden-linked Museum places are missing: the rose's tradeable products

**Sections:** 7 ("Buyable targets"), 10 (F0).

**Evidence**

- `smmSpendPortfolio` considers only items with a stored ranking (`smmMuseumStored`). The store has no entry for eleven tradeable Black Rose Garden products, so the collection portfolio can never buy them. `dc refresh` does not find them either: its rotation covers only the case and items already stored.
- The items are new and their thresholds are tiny:

| Item | Copies to beat tenth place | Price each |
|---|---|---|
| black thorn key | 4 | 40.1k |
| black rose pentacle | 3 | 25.7k |
| pressed black garden rose | 2 | 27.0k |
| bed of stone roses | 2 | 22.2k |
| black rose hips extract | 2 | 17.6k |
| wide-eyed cherub statue | 2 | 12.6k |
| giant stonefruit | 2 | 11.8k |
| partial tombstone | 2 | 10.4k |
| black rose pastille | 2 | 2.7k |
| tiny stone harp | 2 | 0.4k |
| statuary chunk | 12 | 2.1k |

- From zero that is about 470k for eleven top-ten places, or about 86k a Museum point. The plan's best is about 0.5M a point (5.4).
- Section 7 lists only the three small rocks as buyable targets. The plan buys a cherub statue to hatch and never mentions that the case wants copies too.

**Fix:** F0 runs `dc refresh <item>` once for each of the eleven. The existing portfolio then prices and buys them under its own caps. Add them to section 7. Homeowner's loam (4 copies, about 99k) has no stored ranking either and can join the list.

### F3 (P2, 0.3). The 630k house-mushroom line is built on the one-day c\* the plan rejects

**Sections:** 5.2.1 (second bullet), 6 (third trigger), 7.

**Evidence**

- Breaking down a colossal instead of selling it pays when the sale price is below 181k + (half of c\*) / 4. The plan's 630k comes from c\* = 3.58M, which is the single-day value of 12-23.
- The next bullet tells the reader never to use that value. At the 142k recorded for 12-18 to 12-20, the line is about 199k. At 2.76M (12-21) it is about 526k.
- As written, the section 6 trigger would break colossals down at a 600k sale price while the steady c\* says to sell.
- The plan also treats the house in two ways. Section 7 puts it under "unbuyable targets, first claim", which has no price test. Section 5.2.1 applies a price test.

**Fix**

1. Replace 630k in both places with the formula, using the steady c\*.
2. Say that the house is priced because Meat can get it (buy a colossal, break it down), and move it out of the "first claim" line in section 7.
3. The four houses will still come from colossals the market does not take.

### F4 (P2, 0.2). F7 does not ask for permission to break colossals down

**Sections:** 5.2.1, 10 (F3, F7).

**Evidence**

- [collection-objective.md](../../collection-objective.md) lets only copies above the #1 target be spent. `smmMuseumReservedCopies` therefore reserves every colossal, and the `museumSafe*` guard refuses to use one unless `smm.IR.museumSpend.10488=true`.
- F7's proposed rule covers stopping deposits and selling. It says nothing about using copies up, yet 5.2.1 relies on that for most colossals, and F3 builds it.

**Fix:** add "or use up" to the F7 question, naming the breakdown. Make F3's breakdown wait for the answer.

### F5 (P2, 0.2). The steady c\* gets a second definition and the wrong owner

**Sections:** 5.2.1, 9, 10 (F2, F7).

**Evidence**

- The approved [v2 daily plan](../../maximize-daily-goals-plan.md) (step 3) already specifies a smoothed c\*: a 7-day EMA or median once five buy days exist, written by the spending step. This plan uses a median of 14 buying days, recorded by a garden ledger.
- F7 is a rule for every item, so its price cannot live in a garden file.
- Waiting for 14 recorded buying days is not needed. The daily metrics file already stores c\* for the days it has logged since 2026-12-18.

**Fix:** have `smmSpend` own one smoothed c\*, using the approved definition or replacing it openly. The garden rule and F7 read it. The ledger only copies it. Name this as a dependency of F7 and of the #1 rule in F3.

### F6 (P3, 0.1). The Thanksgarden packet has no step that places it or takes it back

**Sections:** 6, 7, 10 (F0, F1).

**Evidence**

- On today's Museum page every listed holder of the packet has one copy, so one displayed copy ties for first at no cost.
- Section 7 says it "can sit in the case between absences", but no issue does it. The default keep of one copy blocks the deposit.
- If it is placed by hand, `garden.close` cannot plant it for a 3–5 day absence: the route never takes copies out.

**Fix:** add the deposit to F0 (`keepItem` 0 for item 9186, then `dc addall`). Make taking it out part of declaring an absence, either as an operator step or in F1.

### F7 (P3, 0.1). The colossal's #1 target is out of date

**Section:** 5.2.1 ("one hundredth of a half point").

**Evidence:** the stored ranking has a leader with 145 copies. That collection is no longer on the Museum page, and the largest other one now holds 68, so first place takes 69. A deposited colossal is worth roughly four times the progress the plan states. The decision does not change: at 11 visits a copy, #1 is still far slower than bulky's 36 visits.

**Fix:** correct the fraction, and date the colossal's threshold like the others.

### F8 (P3, 0.1). One acceptance line fails by design

**Section:** 9 ("Every pick was a size with an open gap, or a colossal. Case counts for that size rose by the same number").

**Evidence:** colossals are held, sold or broken down under 5.2.1, so their case count should not rise.

**Fix:** limit the case-count test to the untradeable sizes. For colossals, require that each pick is accounted for as held, sold, broken down or deposited.

## What holds up

- **Thresholds.** Today's Museum pages give exactly the plan's numbers for the four open small sizes (33 / 6 / 5 / 4), immense #1 (129), the other #1 counts, the house (4), all four Black Thorn pieces (3 / 3 / 2 / 2 and their largest collections), and the rocks (66 / 78 / 63).
- **First claim.** Closing the untradeable sizes' top-ten gaps without a price test follows the target register. The order by fewest visits is right, and the table's visit counts are correct.
- **The level rule** never wastes growth on an unwanted size, and it handles today's level correctly.
- **The bulky #1 arithmetic** (12 more, 36 visits, c\* of 3.3M–5.2M) follows from the inputs. Bulky is the nearest #1.
- **F0's deposits work with no code.** `dc addall` pulls from storage, then the closet, and respects `keepItem` 0.
- **Black Thorn.** The pieces are now treated as targets, with a cost per place, a small trial first and a proposal to Sacha before any key is bought. Refresh the four thresholds with that proposal, since new items' thresholds tend to rise.
- **The target register gap** is described correctly: a tradeable package makes these items `package-buy`, and a `repeatable` line overrides that.
- **Nothing untradeable is missing.** In `items.txt`, the displayable untradeable products of the owned gardens are the five sizes, the house, the four pieces, the four seed packets and the black garden rose. The plan names them all. The mushroom slab's folded gear and the giant pilgrim hat are quest items.
- **F7's rule** fits the goals, and it is rightly left to Sacha and widened to every item.
- **Round 1 dispositions.** Museum F1, F3 and F5 to F9 are done as claimed. F2 and F4 are done except for the points in F3 and F5 above.
