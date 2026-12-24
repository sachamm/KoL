# Round 5 review: Kingdom of Loathing expert

Score: 8.6/10

Lens: game mechanics. I checked section 2 and the schedule against the saved wiki texts, KoLmafia data, garbo at `bb3bf55` and libram. I also used a source no earlier round read: the account's **archived session logs from 2016 to 2026-11-19**, in `runtime/kol/sessions`, beside the live `mafia` folder.

The daily schedule works, and the archive confirms two parts of it that were still marked open. The score is lower than in round 4 because the archive also shows a mushroom rule that every round missed, including mine. It changes section 5.2 and one F0 step that cannot be undone.

## Findings

### 1. P1: a mushroom breaks down one size at a time, so a large one supplies any smaller size (R7, 5.2, F0 step 4, F1) — 0.9 points

**The missing rule**

The plan treats a breakdown as all or nothing: "two slabs, nine filets and a house-sized mushroom". Each use goes down only one size:

| Use one | You get | Source |
|---|---|---|
| Colossal | house-sized mushroom + **immense** | archived log 2022-06-10 |
| Immense | mushroom slab + **giant** | wiki page, read only through a search result |
| Giant | mushroom slab + **bulky** | wiki page, read only through a search result |
| Bulky | 3 filets + **plump** | difference between rows of the wiki's yield table |
| Plump | 3 filets + **free-range** | archived logs, four times from 2020 to 2022 |
| Free-range | 3 filets | archived logs |

The steps add up to the wiki's yield table exactly. autoscend also uses the sizes in this order, largest first.

**What it changes**

- **F0 step 4 is a permanent mistake as written.** It deposits every owned immense mushroom. The immense top ten is already held and its #1 is far off, so another copy in the case gains nothing. The same mushroom gives a **giant plus a slab** today, with no garden visit. Giant needs only four copies to beat tenth place, at four visits each. The route never takes copies back out of the case.
- **The level rule is wrong above the target.** For *L* > *T*, 5.2 says to keep growing to the next open size, or to colossal, because an unwanted size is wasted. It is not wasted: pick now and break down to *T*. From level 5 up, that also gives a slab for a giant, or two slabs for a bulky or smaller.
- **Giant and bulky should be grown to level 5 while slabs are wanted.** A giant taken from an immense costs one more visit and adds one slab. A bulky costs two more visits and adds two slabs. That is about 90k for each extra visit, as much as a visit to a colossal that sells (91k). The plan wants nine slabs: four for the tattoo and five for the slab top ten. Four giants and three bulkies grown this way supply ten. F6(b) would otherwise pay 360k–400k for the first four.
- **The bulky #1 gap needs no campaign of its own.** Any immense or colossal broken down can stop at bulky, for the loss of nine filets (about 1.2k). The 0.6M cost and the 1.2M c\* trigger then no longer apply.
- **"Cannot be bought" is not quite true.** The small sizes are not sold, but a bought colossal yields one of them. They belong with the house: "not sold, but Meat can get them". At today's prices garden visits are still the better way.

**Fix**

1. Add the table to R7 and sources.md, with the two search-result rows marked for a check on first use.
2. Take the immense size out of F0 step 4. Hold copies that are outside the case until F7 is answered, then break them down for the open giant and bulky gaps.
3. Widen F7 question 3 from "surplus colossals" to any larger mushroom, stopping at a wanted size.
4. Rewrite the level rule. At *L* ≥ *T*, pick and break down to *T*. For giant and bulky, grow to 5 first while fewer than nine slabs are held or displayed. Until question 3 is answered, keep the present rule, but do not deposit immense mushrooms.
5. Change the F1 and F3 test cases and the acceptance line "every pick was a size with an open gap, or a colossal".

### 2. P2: surplus visits are worth about twice as much at level 5 as at level 11 (sections 4, 5.2.1) — 0.3 points

**Evidence**

- The plan prices a surplus visit at 16.5k: a colossal's 181k breakdown over 11 visits.
- An immense gives the same two slabs and nine filets after **five** visits, or **36.2k a visit**. A colossal adds only the house.
- This follows from the plan's own table in sources.md. In late 2022 the account picked at level 5 again and again.
- With one colossal sale every 15 to 28 days, the visits between sales are the surplus. Spending them on immense mushrooms gives 58k–76k a visit overall, against the plan's 46k–72k.
- **Limit.** Slabs sell slowly. Pricegun counts 46 sold in 14 days, but 36 of those were dumped at about 100 Meat. About ten sold at 100k, so a 25% share is two or three per 14 days once the first nine are placed.
- A house from a surplus colossal is therefore not free. It costs about 217k of slab value (11 visits at 36.2k, less the 181k), while slabs still have a use.

**Fix**

- After each colossal that will sell, spend surplus visits on immense picks while slabs have a use or a buyer.
- Grow a second colossal only for a house, and show the 217k in F7's price table.
- Correct the 16.5k, the 46k–72k and the figures built on them (visit cost range, cost of holding the slot).

### 3. P2: the archive settles questions the plan leaves open (R3, R6, sections 4, 6 and 9, account-evidence.md) — 0.2 points

account-evidence.md says that earlier days "are not available here". They are. What they show:

- **Fresh rock has one day of growth, even after a mushroom pick (R3).** On 2023-01-03 a bulky mushroom was picked, then rock was planted and gave one gravel, one milestone and one whet stone at once. On 2022-05-23 a plump was picked, then a fresh Thanksgarden gave one cornucopia. So a pick is not a harvest, and section 9's first risk is mostly answered.
- **The zero-growth case is right too.** Thanksgarden planted after a harvest on 2018-03-21 gave three cornucopias two days later: two days' growth, not three.
- **Fertilizer drops in event zones (R6).** The archive has 31 drops at The Wreck of the H. M. S. Kringle, a Crimbo zone, from 2019-12-19 to 2020-01-06. That is good evidence that labyrinth fights will count.
- **Fertilizer timing over about 680 days (2018–2020 and 2026).** The median number of paid fights before each drop is 27, 101 and 180. The means are 29, 103 and 181. This supports the 60-fight test and "about one, sometimes two". About 3% of drops came on a fight that left the adventure count unchanged, so "free fights never drop it" should stay a pattern, not a rule.
- **Cornucopia contents.** 429 opened cornucopias gave 1,470 cashews, **3.43 each**, always between 2 and 5. At 5.2k–6.7k a cashew that is 18k–23k, plus three or four raw foods.
- **Effect on the harvest trigger.** "Rock still beats an unopened cornucopia at half this price" is true but misleading. Opened, a cornucopia overtakes the 26.6k rock set once rock falls by about 15–30%, which is likely after the holiday spike. Cashew sales are thin (361 in 14 days), so the comparison must use a realistic sale price.

**Fix**

- Add these facts to R3, R6 and account-evidence.md, with the dates.
- Drop F0 step 6's five cornucopias as a measurement. Open one only to check the shop.
- Use 3.43 cashews in the first trigger row and in F7's shop price table.

## What holds up

**Rules**

- **R1, R2, R4, R5, R9, R11, R12** match the wiki texts, and R11 now lists the shared-growth unknown.
- **R5** is confirmed by the archive. Thanksgarden planted on 2022-06-14 gave 15 cornucopias on 06-19.
- **R7 levels.** A size-*k* mushroom takes *k* visits. The archive has many cycles that show it.
- **R10, R13.** Sourced, with the unknowns marked.

**Schedule**

- **Order.** Rose, rock, mushroom, grass is right. A pick turns out not to be a harvest, so the mushroom visit could also go before the rock, but nothing is gained by moving it.
- **Overnight and absence.** Rock at close, the missed-step table and the 1–2, 3–5 and 6-or-more rows all follow from R3 to R5.
- **Drunkenness and adventures.** Both kinds of garden fight run early. Planting and harvesting need neither sobriety nor adventures.
- **Day pass.** Using it before `garden.open`, planting no rose on pass days and setting both garbo properties avoids the reset that round 4 raised.
- **garbo.** With tall grass at its start and the two properties set, it skips exactly the tasks the plan names.
- **Snow machine and ascension rows.** Both are right.

**Dispositions.** All three of my round 4 findings are in the plan as claimed.
