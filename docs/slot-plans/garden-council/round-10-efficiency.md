# Round 10: efficiency and valuation lead

Score: 9.7/10

I would start F0, F8, F9, F1 and F2 as written. Both of my round 9 findings are in the plan as the dispositions say, and F7 now sells the colossal and the Mu. But one sentence I proposed for that fix goes too far. F7 covers every tradeable item, and I had only checked the sentence against garden items. The first two findings come from checking it against what the route really deposited.

**Method.** On 2026-12-24 (about 19:45 UTC) I pulled prices and sales from pricegun again and recomputed sections 4 to 6. I then took the route's own Display Case deposits from the session logs of 2026-12-10 to 12-23 and ran F7's test on each item type. The inputs were the stored rankings, today's prices, the code's sales rate (`smmSpendDailyRate`) and case counts from the 12-05 capture plus later deposits. The counts below are item types, not copies, and are approximate for those reasons.

## Findings

### P2-1. "A rate of zero: neither deposited nor listed" strands ordinary items and blocks their purchases (section 10, F7). Deduct 0.15

**What the plan says.** For an item the test says to sell, an expected rate of zero means *unknown*, and "the item is neither deposited nor listed".

**What it does.** The code returns zero for any item without a steady market: fewer than five sales in 14 days, fewer than three selling dates, or one date with over 80% of the volume. That is common outside the garden.

- The route deposited 438 tradeable types that still had a next step open. The test says "sell" for 311 of them, and **95 of those have a rate of zero**. They would stay loose, with no Museum progress and no Meat.
- These are cheap items. Their median price is about 144 Meat, and none is above about 40k. Their step costs more than 44k only because it needs many copies.
- In those two weeks the route completed 59 top-ten places from copies already held. **Twelve of them** were for such items. F7 as written would have left all twelve open.
- It also stops purchases. The portfolio skips an item "while we hold loose copies marked for sale". A copy that is never listed and never deposited keeps that skip on for good. This contradicts "never skips a gap for its cost".

Nothing is lost for good, since the copies stay in stock. But it works against the first goal, and nobody would notice.

**Fix.** Tell the two kinds of zero apart:

1. **Lookup failed:** do nothing this pass.
2. **Lookup worked, but no steady market:** the copies are unsaleable surplus, so deposit them up to the next step, as the route does now. Exception: if one copy is worth more than half the steady c\* (44k today), hold it and report it, so Sacha can list it by hand. Held copies of that kind must not make the portfolio skip the item.

This keeps round 9's result. The Mu stays fully paused and is far above 44k. The colossal and its spare have their own rule. Stoopers are held if their sales dry up. Gravel with fewer than five sales in 14 days goes to its top ten.

Add tests: 1,000 held copies of a 100 Meat item with one sale in 14 days are deposited to top ten; a failed lookup deposits nothing; a single 1M item with two sales is held and reported, and its gap can still be bought.

### P3-1. Question 1 shows Sacha eleven garden rows, but the answer changes most of what the route deposits (section 10, F7). Deduct 0.1

**Evidence.** F7 is "one shared test for every tradeable item", but its question 1 table lists only garden and Thanksgiving items. Over the same two weeks:

| Steady c\* | Limit | Types still kept | Types no longer simply deposited |
|---|---|---|---|
| 87k | 44k | 127 of 438 (29%) | 311 (71%) |
| 2.8M | 1.38M | 332 of 438 (76%) | 106 (24%) |

For top ten alone, 193 of the 312 types with that place open change at 87k. Of the 59 places completed from held copies, 36 would not have been completed on the spot: the twelve above and 24 with a steady market.

**Effect.** Selling may well be right, since the same Meat buys cheaper places. But Sacha would think he is deciding about gravel and whet stone, while he changes the route's main source of top-ten places. "Does the test also cover top ten?" is the question that matters most, and its scale is missing.

**Fix.** Add two sentences to question 1: "This applies to every tradeable item, not only the garden's. At today's limit it stops the direct deposit of about 70% of the item types the route put in the case from 12-10 to 12-23." Offer the narrow option too: use the test for the items in section 7's pause table first, and extend it after a dry run lists the other items it would change. The garden plan needs no more than that.

### P3-2. A chosen tall grass crop is not carried through (sections 5.1 and 6). Deduct 0.05

Two gaps follow from round 9's new trigger. Both matter only once grass has beaten rock.

- **After a stop.** The patch counts at 14.9k unless question 5 is "refused". If the 400 patches bring no Mu, use stops, but the question was still approved. The row would keep choosing grass at 14.9k when it is worth 3.9k, against about 10k for rock after the rush. That loses about 6k a day.
- **Standing patches.** Grass left overnight as the daily crop is not a held crop. So step 1 does not harvest it, and neither does `smmGardenEnsureGrass()`, which names only rock, the absence crop and *held* tall grass. After one missed day two patches stand, step 2 digs them up, and step 5 gets one back. When `garden.open` is missed, garbo's rose tasks dig up the patch. Each case costs one patch.

**Fix.** Write "at its berries (3.9k) if question 5 is refused **or its use has stopped**". In step 1 and `smmGardenEnsureGrass()`, harvest standing grass with any overnight growth when it was the chosen crop. In step 1 that means two or more patches, as for rock. Add both to F1's cases.

Deductions: 0.15 + 0.1 + 0.05 = 0.3.

## What holds up

- **Round 9 dispositions.** The test prices every missing copy in full, and only stock beyond 180 days of sales is deposited. The colossal, slab, fertilizer and slow-selling gravel now come out as the plan wants. Section 6 prices a patch at one fertilizer, and the acceptance line follows the chosen crop.
- **Prices.** They have hardly moved. Rock is still 26.6k. Gravel has had no sale since 12-23, so asking about it first is still right. Whet stone keeps selling, at about 8.4k.
- **Rock after the rush.** At six gravel sales in 14 days a set brings in about 10k at whet stone's latest price, so "about 11k–15k in a normal market" is fair, with the upper end coming from grass.
- **Mushroom values.** 46.6k–52.9k a visit for a sale every 36 to 58 days, 36.2k for a surplus visit, 91k for a saleable one, 217k for a house. The level rules follow from these.
- **Question 5.** The value of a patch, both break-evens, the 35% and 5% chances, and the 4.4M stake reproduce.
- **Section 4 and holding cost.** All 14-day totals and 74k–124k a day are right.
- **Absence rows.** Crop choices hold with a patch at one fertilizer. Thanksgarden still beats grass for three to five missed days, and grass wins from six.
- **Question 1's garden rows.** Every "sell" and "keep" is right at both c\* levels, and the slab, lodestone, cashew and whet stone costs reproduce.
- **Steady c\*.** 87k, and about 2.8M after two more dear days, are right. The three-buying-day rule is a good guard.
- **Thanksgiving shop and Black Thorn.** The cashew costs, the campaign range and the risk steps of 54k, 135k and 270k agree with each other.
- **Double counting and measurement.** One harvest a day is booked, fertilizer use is an alternative to its sale, and the ledger can check every estimate the plan relies on.
