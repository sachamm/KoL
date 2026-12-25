# Amendment round 29: Museum and Display Case

**Score: 9.7 / 10.** I approve after two small fixes. Round 28's Museum fixes are in the plan, and every Choir figure I recomputed matches it. But #659 merged into main after the branch's last merge and paused the 16 Choir products in code. The plan still tells Sacha to set those pauses by hand, and its text does not cover how the new defaults behave.

## What I checked

- **Round 28's dispositions.** 6.4 now lists the box at about 59.0 million (latest sale) and 52.7 million (90% of the average). 6.1, 6.2, 3.4 *Finish* and follow-up 1 now keep one Cenobite set out and hold three of each piece. The wishes are priced as Tquilla's own: 6 × (38,700 + 4,600) + 4,600 ≈ 265,000, so the block is about 200,000 better.
- **Prices.** Pricegun (item IDs only) still serves the 12-25 snapshot for the Choir goods. The pocket wish average now reads 42,314, not 42,946. The ceiling becomes about 46,500, still under the 49,000 sales, so nothing changes.
- **Museum.** I used the museum.loathers.net item API for 12396 to 12414 and 12453.
- **Code.** I read `smmMuseumPolicy.ash` (keep, pause, deposit target = leader + 11) and `smmSpend.ash` (surplus listing needs a stored rank), plus `git show b9794b16` (#659) on origin/main.
- **Local files (read only).** The bells read `0000000`, and no Choir pause or `keepItem` is set. The 12-06 Manhabbadon and the 12-10 Sheolive bread came from after-battle drops. No log shows either one eaten, drunk, sold or placed. `smm.museum.placePrice` moved from 3,580,000 to 753,160 on 12-24, so the gaps were 1.79 million and 0.377 million.

| Figure | Plan | Mine |
|---|---|---|
| One of each product, latest | about 111,000 | 110,890 |
| Two of each, latest / average | 222,000 / 340,000 | 221,780 / 335,909 |
| Food and drink sales, 12-22 to 12-24 | 11 or 12 | 11 |
| Equipment sales a day, 12-22 to 12-24 | 5 to 7 | 5.7 to 6.7 |
| Gaps to sole first place, equipment / food | 5 to 21 / 13 or 14 | 5 to 21 / 13 or 14 |
| To leader + 11, average / latest | 3.8M / 2.5M | 3.80M / 2.50M |
| Box: 13 sales, range; tenth holder | 56M to 59M; 5 | 56.0M to 59.0M; 5 |
| Box as milestones | about 29 / 140 | 29.4 / 139.7 |
| Sunglasses / case / opened Choir holders | 1 / 1 / none | 1 / 1 / none |

## Findings

1. **Minor, sections 1 and 6.2, 3.4 *Where* and follow-up 1: #659 put pause defaults in code, and the plan does not reflect them.** On 12-25 #659 (refs #609) added `kSmmMuseumPauseDefaults`. It sets `buy` for 12398 to 12413 and for 36 other do-not-buy items, and `top10` for 20 items, such as Extrovermectin, the creams, gin and boxed wine. It does not cover the box (12396) or the case (12453). A blank setting now means "use the default", and `off` lifts it. The plan was written before this, and that causes three problems. (a) "Set the pause now … `buy`" for the whole list would replace the 20 `top10` defaults with `buy`. `buy` does not stop deposits past the top ten, so it undoes a stronger protection that has already merged. (b) "Lift each item's pause" does not say to set `off`. Clearing the setting leaves the Choir goods paused, which is safe but does not do what Sacha meant. (c) The 3.4 check "`smm.IR.museumPause.<id>` reads `buy`" fails on a blank setting that is in fact paused. The other-machines note is now true only for the box, the case and the `keepItem` settings.
   *Fix:* in 6.2, write: "Since #659 the 16 Choir products and the rest of the do-not-buy list are paused by default in code (`kSmmMuseumPauseDefaults`; 20 at `top10`). Do not set `buy` over a `top10` default. Set by hand only `smm.IR.museumPause.12396` and `.12453=buy`, with `keepItem.12453` 99 and `keepItem.12396` 1. To lift a default pause, set it to `off`." In 3.4, make the check "the 16 products blank or `buy`, 12396 and 12453 `buy`". Change section 1 item 2 and follow-up 1 to match.

2. **Minor, section 3.4 (*Sword of S Words*): the gap range has one stated basis, but its two ends use two bases.** "About 420,000 to 560,000 at the latest sales after the 10% discount and the 25% easing allowance" gives only one number on that basis. The gaps of about 622,000, after one block copy, times 0.9 × 0.75 come to 420,000. The 560,000 is 622,000 × 0.9, which leaves out the allowance. The same applies to the net figures (+350,000 to +500,000; +145,000 to +215,000) and to section 1's and 3.5's "+150,000 to +500,000". The decision does not change.
   *Fix:* "about 420,000 at the latest sales after the 10% discount and the 25% easing allowance (about 560,000 without the allowance)". Then label the net ranges the same way.

3. **Nit, follow-up 1:** "the other two (about 6,000 to 11,000 more)" reads as the price of two sets. That figure is the price of one set, the extra copy added since round 28. Two sets cost about 11,800 to 22,000.
   *Fix:* "the other two (about 12,000 to 22,000; one set more than before)".

## Not verified

- **One-copy ties.** The tie of 15 to 20 one-copy holders, and so rows 18 to 23. The API returns only the top ten.
- **Held copies.** Whether the 12-06 Manhabbadon and the 12-10 Sheolive bread are still held. There is no state capture after 12-05.
- **Gaps for sale.** How many whole gaps are for sale at the ceiling. That limits the box's 29 to 140 milestones.
- **Outside this repository.** KoLUtils' `saveAmount` defaults (the keep of one for the box, three for equipment) and garbo's own selling.
