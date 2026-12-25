# Amendment round 28: Museum and Display Case

**Score: 9.7 / 10.** I approve after two small fixes. Round 27's Museum fixes are in the plan, and every Choir figure I recomputed matches it. But applying round 27 put the case's prices into the box's listing rule, and the new keep of one Cenobite set leaves the "two of each" count one copy short.

## What I checked

- **Round 27's dispositions.** 6.1 now says an unopened case fills its own page (12453), not the sunglasses' page (12414). Both listing rules now use "the higher of the latest sale and 90% of the average". *Dress* and *Later visits* both use +250%. The Cenobite keep is now 1.
- **Prices.** I fetched pricegun again (item IDs only). It still serves the 12-25 snapshot.
- **Museum.** I read the museum.loathers.net item API for 12396 to 12414 and 12453. It returns only the top ten.
- **Code.** In `smmMuseumPolicy.ash`, `smmMuseumKeep` lets an explicit `keepItem` replace the default keep. Kept copies do not count toward the deposit. `buy` stops purchases but not deposits. `smmIRGenerateMuseumDeposits` acts only on items with a stored rank or a hold. In `smmTargets.ash`, the register is a report only, so a `repeatable` line for the sunglasses starts no farming. `dc refresh <number>` renews stale rankings, as 3.4 says.
- **Local files (read only).** The bells read `0000000`. No Choir pause or `keepItem` is set yet. The 12-24 and 12-25 logs show no Choir item bought, used, placed or looked up.

| Figure | Plan | Mine |
|---|---|---|
| One of each product, latest sales | about 111,000 | 110,890 |
| Two of each, average | 340,000 | 335,908 |
| Equipment gap to sole first place | 5 to 21 | 5 to 21 |
| Food and drink sole first place | 13 or 14 | 13 or 14 |
| Box sales 12-22 to 12-24, range | 13, 56M to 59M | 13, 56.0M to 59.0M |
| Box average, latest sale | 58.5M | 58,499,845, 58,999,999 |
| Box tenth holder; opened Choir holders | 5; none | 5; none |
| Sunglasses and case holders | 1 with 1 each | 1 with 1 each |
| Box as milestones at 52.6M | about 29 / 140 | 29.4 / 139.7 |
| Manhabbadon to the leader plus 11 | about 620,000 | 618,033 |

## Findings

1. **Minor, 6.4 (*Selling it*): the box's listing example uses the case's prices.** Round 27 changed the rule correctly, to "the higher of its latest sale and 90% of pricegun's average". But it copied the case's example into the box's sentence: "on 12-25 the latest sale, 33.0 million, was below 90% of the 36.87 million average". Those are the black sunglasses case's figures. The box's latest sale was 58,999,999 (12-24). 90% of its 58,499,845 average is 52.65 million. So for the box the latest sale is the higher figure. If Sacha follows the example, the box could be listed at about 33.2 million, about 26 million too low. The rule protects Sacha, but the example is the most concrete number in the paragraph.
   *Fix:* "(on 12-25 the latest sale, 59.0 million, was above 90% of the 58.5 million average, 52.6 million, so it would be listed at about 59 million)".

2. **Minor, 6.1 (Cenobite row), 6.2 (*Two of each*) and follow-up 1: one set kept out means three copies are needed.** Since round 27, 6.2 sets `smm.IR.keepItem.<id>` to 1 for 12404 to 12407 once the tattoo is claimed. That keeps one set out to wear, and only the rest count toward the gap. But follow-up 1 still buys "up to two of each Choir product", with "the second" copy for the Cenobite pieces. Two held, less one kept, puts one copy in the case. That is a tie of 15 to 20 one-copy holders, below the visible top ten. 6.1 also still says "Claim the tattoo, then place the four pieces", which would leave no set to wear. The Sword path or the locket repeats will probably supply the third copy anyway, and a third set costs only about 5,900 at the latest sales. The text should still agree with itself.
   *Fix:* 6.1: "Claim the tattoo, then place all but one of each piece (one set stays out, `keepItem` 1, 6.2)". Follow-up 1: "for the four Cenobite pieces, follow-up 6 supplies the set kept out to wear, and this follow-up the two for the case (three of each in all)". 6.2 *Two of each*: add "(three of each Cenobite piece, because one set stays out)".

## Not verified

- **One-copy ties.** The 15 to 20 one-copy holders, and so row 18 to 23. The API returns only the top ten.
- **Held copies.** Whether the Manhabbadon of 12-06 and the Sheolive bread of 12-10 are still held. There is no state capture after 12-05.
- **Gaps for sale.** How many whole gaps are for sale at the price ceiling. That limits the box's 29 to 140 milestones.
- **Outside this repository.** KoLUtils' `saveAmount` defaults, and garbo's own selling.
