# Round 10: Museum and collection review

Score: 9.85/10

Method: I read the plan, its evidence pages, all nine disposition tables and my specialty's papers from rounds 7 to 9. I checked the Museum claims against the code (`smmMuseumPolicy.ash`, `smmIotmRoute.ash`, `smmSpend.ash`, `smmDailyPolicy.ash`, `smmNpcResale.ash`, KoLUtils `smmUtils.ash`), KoLmafia's `items.txt` and `ShopCommand`, the ranking store, the 2026-12-05 state capture, the December logs, pricegun and public Museum pages. Except for the marshroom's, the Museum pages were copies saved earlier on 2026-12-24, which I parsed again myself. No game request was made. Our counts are left out. One of my text searches matched a line of this round's completionism paper (the start of its note on item lists). I did not open that paper, and nothing here rests on that line.

Deductions: F1 0.1, F2 0.05 (total 0.15).

F0, F8, F9, F1 and F2 of the plan can go ahead, and F7's questions can go to Sacha as written. Finding 1 must be fixed before any "keep" answer is acted on.

## Findings

### 1. (P3, 0.1) A "keep" answer lifts a full pause completely, so copies past top ten go into the case

**Sections:** 7 (when an answer ends a pause, and the pause table), 10 (F7 question 1).

**Evidence**

- Section 7 says a "keep" ends a pause at once. Question 1 is about **top ten**. For everything after top ten, the plan expects the shared test to say "sell".
- That test is not live when Sacha answers. Until it is, `smmIRGenerateMuseumDeposits` does not stop at top ten: `smmMuseumMilestone` moves on to first place, and `smmMuseumDepositAmount` allows copies up to #1 plus the buffer. The route never takes them back.
- Question 1 handles this for gravel and whet stone: "Display" deposits the exact count, then sets the pause to `top10`. Section 7 gives the same two items a full pause that a "keep" ends at once. Followed literally, section 7 would put each day's gravel and whet stone in the case, about 26k a day at today's prices.
- The other fully paused items have only section 7's rule. It matters when they arrive in inventory:
  - **Cornucopia**, if section 6's first row makes it the daily harvest. #1 takes 2,156 copies, against 797 for top ten.
  - **Lodestone, Unspeakachu, Stooper and Mu**, whenever one is gained or pulled.
- **Cashew** has a second problem. Question 1 says "keep, after question 2's purchases", but its pause ends at the answer. Loose cashews could then be deposited before the shop purchases are made.

**Fix**

1. In section 7, say: a "keep" for top ten lowers a full pause to `top10`, and that pause ends when F7's shared test is live. This is what question 1 already does for the two rocks.
2. End the cashew's full pause only when question 2's purchases are done, then treat it the same way.
3. Add an F8 test: a full pause lowered to `top10` deposits up to tenth place and no further.

### 2. (P3, 0.05) Nothing puts the Thanksgarden packet back after an absence

**Sections:** 7 (Seeds), 6 (return from an absence).

**Evidence**

- F0 puts the packet in the case by hand, where one copy ties for first. It is taken out by hand when an absence is declared.
- F1 excludes every seed packet from the route's deposits, whatever `keepItem` says. That is right, but it also means the packet stays in inventory once the crop is replaced.
- So the first absence of three to five days would lose that place for good, without a note.

**Fix:** add to the "Return from an absence" row that the Thanksgarden packet goes back into the case by hand. `garden.open` can leave a note when it clears `smm.IR.gardenHeld` for that crop.

## Notes (no deduction)

- **Items with an unknown sales rate.** F7 neither deposits nor lists them, which is right for a Mu. The test covers every tradeable item, so other dear, rarely sold items will also wait, with nobody told. The F7 issue could add a line to the daily report naming them, so Sacha can sell or display them by hand.
- **`dc top10` in the old store stocking.** `stockTop10Item` calls it for a fixed list of items, outside both the pause and F7's test. No garden item is on that list, so nothing here is at risk. The F7 issue should name it as a second deposit path.

## What holds up

- **Round 9 dispositions.** The Museum findings are done as claimed. F7 prices every missing copy in full, only surplus beyond 180 days of expected sales is deposited, and the colossal for sale and its spare are never deposited. The Mu, colossal and fertilizer tests are there. F8 and question 2 count copies in our own shop. Whet stone no longer has gravel's deadline.
- **Thresholds.** All 45 top-ten counts I compared match today's pages: the four mushroom sizes with an open place, the house, the slab, all nine rocks, cornucopia, cashew, the eight shop items, bomb, loam, the four Black Thorn pieces, the named foods and drinks, and the Egnaro berry, Stooper, Unspeakachu and Mu. The marshroom's 16 is right too. The first-place counts for the untradeable sizes also match.
- **Coverage.** The 25 untracked items are all still without a stored ranking, and the split into 14 paused and 11 looked up in F0 adds up. I found no other displayable garden product missing.
- **F0 step 5.** The captured stock reaches top ten for each food and drink it names, and for the marshroom. The rule of exact counts keeps spare copies out of the case. None of the stock was in the closet, so `pull` is enough.
- **Steady c\*.** The logs hold eight buying days. The last seven give a median of 87,420, and two more like 12-21 and 12-23 lift it to about 2.76M.
- **Question 1's table.** The costs from zero match today's prices, and the answers at both levels follow from the test.
- **Market rates.** With the code's own rules, gravel, whet stone, lodestone, slab, cornucopia, cashew and fertilizer all count as steady markets today. No single day passes the 80% limit. The colossal and Mu fall under five sales, so their rate is zero, as the plan says.
- **Hand sale.** `shop put using storage <item> @ <price>` and `shop take all <item>` are valid KoLmafia commands. The full pause must be live first, as question 1 now says, or the spending step could buy the copies back.
- **First claim.** The untradeable sizes come before colossals, fewest visits first, with no price test. Immense copies stay out of the case until question 3 is answered.
- **F9.** The code still counts closet and storage copies as closing a gap that the deposit step cannot fill. Stating the fix by its result covers every case.
- **F7's purchase rule.** The portfolio stays outside the test, deposits what it buys in the same pass and never buys what it is selling, so nothing here can push c\* down.
