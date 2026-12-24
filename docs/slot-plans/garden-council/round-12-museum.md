# Round 12: Museum and collection review

Score: 9.85/10

Method: I read the plan, its evidence pages, all eleven disposition tables and my specialty's papers from rounds 10 and 11. I checked the Museum claims against the code (`smmMuseumPolicy.ash`, `smmIotmRoute.ash`, `smmSpend.ash`, `smmDailyPolicy.ash`), the ranking store, 18 public Museum pages and pricegun, the last two read again on 2026-12-24. No game request was made. Our counts are left out.

Deductions: F1 0.1, F2 0.05 (total 0.15).

F0, F8, F9, F1 and F2 of the plan can go ahead. Finding 1 should be fixed before question 1 goes to Sacha, because gravel is the answer asked for first. Finding 2 matters only when F7's test is built.

## Findings

### 1. (P2, 0.1) Unsold gravel "goes to the top-ten place" even when too few copies are left to reach it

**Section:** 10 (F7, question 1, "Sell").

**Evidence**

- If Sacha answers "sell", "gravel that has not sold by about 2027-01-04 goes to the top-ten place".
- Tenth place still takes 66 copies from zero on today's page. The sentence has no condition, so it also covers a remainder that falls short of 66.
- A partial sale is the likely case. The plan itself says a sale is no longer sure, and I again found no gravel sale after 12-23.
- A deposit short of tenth place gains no place and cannot be undone, because the route never takes copies back.
- The gap would then stay open. New gravel comes at one a day, and at 87k the plan's own answer for gravel is "sell", so nothing is set to finish the place.
- Sacha also is not told that "sell" can give up the place after only part of the stock has gone. How many copies he can sell and still fill it depends on the private counts.

**Fix**

1. Replace the sentence with: "On about 2027-01-04, if the case plus the unsold copies still reach tenth place, deposit the exact count as in F0 step 5. Otherwise leave them out of the case, with the pause on, and ask Sacha."
2. When he gets the private counts, add how many gravel and whet stones he can sell before each place is lost.

### 2. (P3, 0.05) Eight paused items, and every #1 step, have no starting answer

**Sections:** 7 (pause table), 10 (F7, starting answer).

**Evidence**

- Round 11's finding 3 was accepted with "F7 starts from Sacha's answers". That works for the items the questions name.
- These rows also end with "F7's answer", but no question asks about them: Egnaro berry, Disgeist, Cornbeefadon, statuary chunk, black rose pentacle, pristine piranha seed and pressed black garden rose. Immense mushrooms join them if question 3 is refused.
- The black thorn key's last stage ("then after top ten") has no end at all.
- Question 1 asks about top ten. Once a "keep" item reaches it, the next step is #1, and only gravel, the daily rocks, colossals and fertilizer have a stated answer there.
- An implementer has to pick a default, and today's rule is "deposit". An answer changes only after three buying days in a row, and the last three spanned a week (12-16 to 12-23). Until then each new or loose copy would go into the case for good: about 80k for a Cornbeefadon, 51k for a Disgeist, 40k for a key, 37k for an Egnaro berry, 31k for a seed, 26k for a pentacle.
- At a steady c\* of 87k the test says "sell" for the #1 step of all the tradeable ones. The nearest are the key, pentacle and pressed rose, whose leaders hold 11, 13 and 18 copies, so even those cost several hundred thousand Meat from tenth place.

**Fix**

1. Add one sentence to F7: "Sacha's answers cover top ten. Every step to #1 starts as 'sell', and so does any paused item the questions do not name." A "sell" can be reversed later and a deposit cannot.
2. End the key's last stage with F7's answer, like the other rows.
3. Add a test: on the first pass after the pauses end, a Cornbeefadon and a pentacle past top ten are not deposited, and neither is a "keep" item that has just reached tenth place.

## Notes (no deduction)

- **A purchase of a "sell" item that we partly hold.** The portfolio counts held copies toward a gap and buys only the rest. F9 says the case must then hold the place, while F7 says a "sell" item is never deposited automatically. The skip for listed or recently sold copies avoids most cases, but not an item too rarely or unevenly sold to list. The F7 issue should say that F9 wins: a whole gap that was bought takes the held copies with it. Otherwise Meat is spent and the place stays open.
- **Round 11's milestone note** still holds: milestones keep going into the case past top ten, at 451 Meat a day. That does not matter.

## What holds up

- **Round 11 dispositions.** An approved shop place is a "keep" whatever the test says, with a test. The turkey, Disgeist and Cornbeefadon are in the pause table. A "keep" repeats F0 step 5's exact deposit for stored copies. The starting answer is there for the items the questions name (finding 2 covers the rest).
- **F7 without automatic deposits.** Removing the deposit of unsold copies is the right call. Every remaining error in a "sell" answer can be undone, and the daily report names what does not sell.
- **Thresholds.** The top-ten counts I read again match today's pages: gravel 66, whet stone 63, fruity pebble 21, lodestone 13, cornucopia 797, Stooper 15, Unspeakachu 30, and bulky 5 with 17 for #1.
- **The need for the pauses.** `smmIRGenerateMuseumDeposits` still moves on to first place once tenth is reached, and `smmMuseumDepositAmount` allows copies up to #1 plus the buffer. F8 must ship before the lookups, as ordered.
- **F9.** `smmMuseumStock` still counts closet and storage, while the deposit reads only the inventory. The fix by result covers it.
- **First claim.** The untradeable sizes come before colossals, fewest visits first and with no price test. Immense mushrooms stay out of the case until question 3 is answered.
- **Question 1's table.** The costs from zero match today's prices, and both columns follow from the test.
- **Purchases.** The portfolio stays outside the test, so nothing in F7 can push c\* down.
