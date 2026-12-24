# Round 6: Museum and collection review

Score: 9.0/10

Method: I read the plan, its evidence pages, the disposition tables and my specialty's rounds 4 and 5 papers. I checked the Museum claims against the code (`smmMuseumPolicy.ash`, `smmIotmRoute.ash`, `smmSpend.ash`, `smmPortfolio.ash`, `dc.ash`, KoLUtils `smmUtils.ash`), KoLmafia's data files, the local ranking store, 59 public Museum pages and pricegun, all on 2026-12-24. I also compared the plan with the account's own stock files (the 2026-11-26 lists and the 2026-12-05 state capture) and the December session logs. No game request was made. Our counts are left out.

A text search for earlier mentions of F3's topic also returned a few lines from this round's efficiency and completionism papers. I had already run F3's numbers, and I did not open those papers. Still, F3 overlaps with the efficiency paper and should not count as a second independent vote.

Deductions: F1 0.7, F2 0.2, F3 0.1 (total 1.0).

F8, F1's schedule and F2's ledger can go ahead as written. F0 needs the step in finding F1, and F7 should not go to Sacha before F1 and F2 are fixed.

## Findings

### F1 (P1, 0.7). Garden stock already in storage is missing, so F0 skips places we can take now and F7 asks the wrong questions

**Sections:** 1 (one-off gains), 4 (rock row), 7 (Thanksgiving shop), 10 (F0 steps 4 and 6, F7 questions 1 and 2).

**Evidence**

- Section 1 says the route counts storage as stock but never deposits it. The plan applies that only to the mushrooms. It is just as true of the rocks, the shop items and the cashews.
- The 12-05 capture lists all nine rocks, several shop items and cashews in storage. The December logs show none of them being pulled since.
- Set against today's thresholds, that stock closes several of these gaps outright and shortens others:

| Item | Copies to beat tenth place, from zero |
|---|---|
| Gravel / milestone / whet stone | 66 / 78 / 63 |
| Fruity pebble / bolder boulder / hard rock | 21 / 32 / 43 |
| Lodestone / molehill mountain / strange stalagmite | 13 / 19 / 13 |
| Can opener / casserole dish / potato masher / pie plate | 7 / 8 / 11 / 8 |
| Marshmallow dispenser / gravy boat / turkey blaster / fluffer | 12 / 8 / 11 / 29 |
| Bomb of unknown origin | 6 |

- **F7 question 1 is wrong.** It says top ten for gravel and whet stone "decides about 26k a day for some 65 days". That assumes none are owned. With owned copies counted, it is a one-time choice: display the copies held, or sell them. Once the places are taken, #1 is thousands of gravel away, so the daily harvest is sold on either answer.
- **F7 question 2 is wrong too.** It asks which shop places to buy, at 0.9M or through cornucopias, and drops the fluffer as too dear. Some of these places need only a deposit. Owned cashews would pay for much of the rest.
- **The medium and large rocks never appear as Museum places.** Closing them from stock gives up little sale value, and hard rock and stalagmite sell too rarely (3 and 4 in 14 days) for the portfolio to buy or list.
- **The logs show the fault happening.** On 12-23 the portfolio bought bolder boulders as a "top-ten allocation". It bought only what was missing after counting storage, and deposited only what it bought. The same run then reported the item still short of top ten. Meat was spent and no place was gained.
- **The cause:** `smmMuseumStock` counts inventory, closet and storage, but `smmMuseumDepositAmount` and `smmSpendSurplus` use `item_amount`. So F7's deposit and listing steps would not see storage either.

**Fix**

1. Add an F0 step: for each item in the table, compare case plus loose copies with a fresh threshold. Where they reach top ten and the gap costs less than half the steady c\*, deposit now. Hold gravel, whet stone and the dearer ones for question 1.
2. Pull and deposit the **exact number** needed. `dc addall` would put every spare copy in the case for good, and spare lodestones and molehill mountains are worth selling. Set `keepItem` 0 first where the default keep would leave the count one short.
3. Rewrite question 1 as the one-time choice above, and question 2 as "use owned shop items and cashews first, then buy the rest". Price a cashew at its sale value. Give Sacha the counts privately, not in the repo.
4. Drop F0 step 6's cornucopia purchase. An owned cashew is enough to check the shop.
5. Add to F7 (or its own issue): deposits and listings use closet and storage copies through the `dc` transfer helper, and a purchase that counted stored copies deposits them in the same pass. Test: a gap covered partly by storage is really closed in the case after the purchase.

### F2 (P2, 0.2). The cornucopia's top ten is not 797 copies away

**Sections:** 7 ("Cornucopia itself"), 10 (F7 question 1).

**Evidence**

- 797 is the count from zero. My round 5 paper gave it that way. The disposition read it as the distance ("a place 797 copies away"), and section 7 now says "several million" and "a place we will not reach".
- Our case is not at zero. The public Museum page shows it, and the copies still missing are a small part of 797. At 7.5k–10k each, the gap costs less than gravel's from zero.
- F7's own test counts copies missing **from the case**, so the plan contradicts its own measure here.

**Fix:** state the gap from the case count, and list the cornucopia in question 1 beside gravel and whet stone. If Sacha keeps top ten at any price, absence harvests go toward this place. If not, they are sold or opened. The full pause is still right until he answers.

### F3 (P3, 0.1). Two dear buying days would reverse the answers F7 gives at 87k

**Sections:** 5.2.1 (steady c\*), 10 (F7 questions 1 and 3).

**Evidence**

- 87k is right: the median of the last seven buying days is 87,420. But the last two buying days recorded 2.76M and 3.58M.
- I added more days to the logged values:

| Next buying days | Median after one | After two |
|---|---|---|
| Like 12-13 (about 30k) | 87k | 87k |
| 500k each | 142k | 500k |
| Like 12-21 (2.76M) | 142k | 2.76M |

- At 2.76M the test keeps any gap under about 1.38M. Gravel, whet stone and the house's top ten (870k) all change from "sell" or "no" to "keep" or "yes".
- "It moves with each buying day" does not tell Sacha that the listed outcomes may reverse within a week. Selling and then keeping is also uneven, because deposits are never undone.

**Fix:** in questions 1 and 3, show each outcome at 87k and at about 2.8M. Let an item's answer change only after the test has given the new result on three buying days in a row.

## What holds up

- **Thresholds.** Every other count in the plan matches today's pages: the six mushroom sizes at top ten and first place, house 4, slab 5, bomb 6, loam 4, the eight shop items, the four Black Thorn pieces with their largest collections, and the rose products.
- **Costs from zero.** The eleven rose places come to about 472k. The seven shop items and the bomb need 135 cashews, about 0.9M at 6.7k. The per-item ranges at 3.43 cashews are right.
- **Mushroom rule.** 76 visits from zero for four places, fewest visits first, with no price test for sizes that cannot be bought. It works from the current gaps, so it stays right once F0's deposits are made. Bulky #1 as a by-product is sound.
- **Immense held back.** Its top ten is safe, #1 is far off, and a deposit cannot be undone. Leaving those copies in storage works for the reason F1 describes.
- **F8.** Held copies still count as stock, so nothing is bought twice. Both levels stop where they should, and every pause has an end.
- **Round 5 dispositions.** The portfolio wording is fixed: it skips only items being sold, deposits what it buys, and has tests for both. The trial's day pass is protected by a full pause. The pristine piranha seed is in the table. Only the cornucopia's distance came out wrong (F2).
- **Clearing `museumHold`** for items marked for sale is needed: `smmPortfolioSurplus` subtracts it.
- **F0's order.** The statue is hatched before its lookup, and untradeable sizes are refreshed before they are deposited.
