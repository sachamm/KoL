# Round 11: Museum and collection review

Score: 9.8/10

Method: I read the plan, its evidence pages, the disposition tables of rounds 6 to 10 and my specialty's papers from rounds 7 to 10. I checked the Museum claims against the code (`smmMuseumPolicy.ash`, `smmIotmRoute.ash`, `smmSpend.ash`, `smmDailyPolicy.ash`, KoLUtils `smmUtils.ash`), 29 public Museum pages and pricegun, both read again on 2026-12-24, plus the ranking store, the late November and December captures and the December logs. No game request was made. Our counts are left out.

Deductions: F1 0.1, F2 0.05, F3 0.05 (total 0.2).

F0, F8, F9, F1 and F2 of the plan can go ahead, and F7's questions can go to Sacha now. All three findings concern what happens **after** he answers. They need a few sentences in F7 and section 7 before F7's test is built.

## Findings

### 1. (P2, 0.1) A shop place approved in question 2 stays blocked by its pause, and F7's test then lists the copies for sale

**Sections:** 7 (Thanksgiving shop, pause table), 10 (F7, question 2).

**Evidence**

- The eight shop items are fully paused until "F7's answer". Question 2 asks which of their places to fill. Its approval sets `keepItem` 0 but never lowers the pause, so the route would not deposit the approved copies. Section 7's "keep" rule is written for question 1.
- Once the test is live, it covers these items, because they are in the pause table. It counts every copy missing from the case at its sale price, held copies included. From zero, every one of the eight fails the 44k limit: from about 67k (can opener) to about 554k (stuffing fluffer).
- What happens next depends on the market, using the code's own rules on today's sales:

| Item | Copies for top ten | Expected own sales in 180 days | Result under the test |
|---|---|---|---|
| Stuffing fluffer | 29 | about 303 | held for buyers and listed |
| Gravy boat | 8 | about 40 | held for buyers and listed |
| Glass pie plate | 8 | about 13 | held for buyers and listed |
| The other five | 7 to 12 | 0 (no steady market) | deposited as unsaleable surplus |

- The turkey blaster joins the first group within days: one lot of 33 on 12-12 is 80.5% of its volume, just over the 80% limit, and is about to leave the 14-day window.
- So Sacha could approve a place, pay for it in cashews, and see the copies listed instead of displayed.

**Fix**

1. A place approved in question 2 is a "keep": its full pause drops to `top10` on approval.
2. The test treats that item as "keep" until the case holds the place. The simplest way is to deposit the exact count by hand at purchase, as F0 step 5 does.
3. Add an F7 test: an approved gravy boat place with a steady market is deposited up to tenth place, and none of those copies is listed.

### 2. (P3, 0.05) Some of question 1's rows have nothing that carries out the answer

**Sections:** 6 (six or more missed days), 7 (pause table), 10 (F0 step 5, F7).

**Evidence**

- **Thanksgiving turkey.** Question 1 lists it (sell at 87k). Since round 10 the test starts "with the items in section 7's pause table only", and the turkey is not in that table. It would keep today's rule, so a "sell" does nothing and new copies still go into the case.
- **"Keep" for stored copies.** For gravel and whet stone, "Display" says to deposit the exact count as in F0 step 5. The other rows have no such step. The deposit code moves only inventory copies, and F0 step 5 leaves the dearer items for question 1. The portfolio counts stored copies as owned, so it does not buy them either. A "keep" for the lodestone, Unspeakachu or turkey could leave the place open. This is the storage fault F9 describes, but F9 excludes garden items because F0 is meant to cover them.
- **Two hatchlings.** Section 6 values a very tall grass hatchling at about 34k without Stoopers. Most of that is the Cornbeefadon (about 80k) and Disgeist (about 51k). Both already hold top ten, #1 is hundreds of copies away, and hatchlings have no default keep. Neither is paused, so the route would deposit one instead of selling it.

**Fix**

1. Add the turkey (full), and the Disgeist and Cornbeefadon (after top ten), to the pause table, each ending with F7's answer.
2. Add to question 1: after a "keep" for any row, repeat F0 step 5's exact pull and deposit for that item.

### 3. (P3, 0.05) The pauses end when the test goes live, but the test has no settled answer yet

**Sections:** 7 (when an answer ends a pause), 10 (F7).

**Evidence**

- Section 7 ends the pauses when the test is live. F7 says an item's answer changes only after three buying days in a row with the new result. It does not say what the answer is on the first day.
- Today's rule is "deposit", so an implementer could reasonably start there. Then every "sell" item would be deposited until its third buying day.
- Buying days are not daily. The logs show eight from 12-10 to 12-23, and the last three of them span a week (12-16, 12-21, 12-23).
- In that week the day's fertilizer (about 45k a day), gravel and whet stone (about 26k a day at today's prices) and any loose copies waiting to be listed would go into the case. Deposits are never undone.

**Fix:** say that each item starts with the answer Sacha gave in question 1, or that its pause ends only once the test has its first settled answer. Add a test: on the first pass after the pauses end, an item marked "sell" is not deposited.

## Notes (no deduction)

- **Bread molds for the bomb.** Bread mold is ranked, holds its top ten and is not paused. Molds bought for the six bombs should be pasted in the same sitting, as the plan already says for cornucopias, or a route pass could deposit them.
- **Milestones.** Question 1 says the daily rocks are sold on either answer. The milestone is not in the pause table, so it keeps going into the case past top ten. At 451 Meat a day this does not matter.

## What holds up

- **Round 10 dispositions.** Both Museum findings are done as claimed. A "keep" before the test is live lowers a full pause to `top10`, with an F8 test. The cashew's pause lasts until question 2's purchases are made. The Thanksgarden packet goes back into the case after an absence, and `garden.open` leaves a note.
- **Thresholds.** All 29 top-ten counts I compared match today's pages: four mushroom sizes, the house, the slab, all nine rocks, cornucopia, the eight shop items, turkey, bomb, Stooper, Unspeakachu and Mu. First place also matches for the four open mushroom sizes.
- **F7's reach.** The new sentence that today's limit would stop direct deposits for about 70% of the item types is right. My own count from the December logs gives 74% of about 1,040 tradeable types, using stored prices. Starting with the garden's items is the right scope.
- **Items without a steady market.** Separating a failed lookup, a thin market and a dear rare item works. Cheap items reach their top ten, and a Stooper without buyers is held and reported.
- **Question 1's table.** The costs from zero match today's prices, and both columns follow from the test. The cornucopia's remaining gap passes at 2.8M and fails at 87k, as stated.
- **Steady c\*.** The logs confirm eight buying days from 12-10 to 12-23, so the median has the seven it needs.
- **First claim.** The untradeable sizes come before colossals, fewest visits first, with no price test. Exact deposits in F0 step 5 keep spare copies out of the case, and immense copies wait for question 3.
- **F9 and the purchase rule.** The code still counts stored copies as closing a gap that the deposit step cannot fill, so F9 is needed. The portfolio stays outside the test, so nothing here can push c\* down.
- **Gravel first.** Pricegun shows no gravel sale after 12-23, so asking about it before everything else is right.
