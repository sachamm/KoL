# Amendment round 15: efficiency and valuation

**Score: 9.9 / 10.** I approve, with one nit. Every Meat figure I recomputed holds within rounding. Round 14's four efficiency fixes and the +70,000 low case are applied everywhere they were asked for.

## What I checked

I fetched pricegun again, sending only item IDs (the box, the 16 products, the case, the pocket wish and the golden pet rock). The latest sales match the plan's snapshot. The wish average has drifted to 42,426, so the ceiling is still about 46,700. I recounted sales from pricegun's lists. From 12-22 to 12-24 the six foods and drinks sold 11 copies in all, and each equipment piece sold 15 to 21, so *Markets* and the 15% share hold. Only one food sold on 12-24, so "barely sell" is, if anything, generous. I also read `smmSpendRestoreOwnedHP` and Tquilla's HP recovery settings.

| Figure | Plan | Mine |
|---|---|---|
| Block goods (after 10%) | 111,000 (100,000) | 110,900 (99,800) |
| Block costs / net | 62,000 / +40,000 to +50,000 | 61,600 to 62,000 / +37,800 to +49,300 |
| Wishes and fax / against the block | 290,000 / about 225,000 | 286,800 / 224,800 at 42,426 |
| Extra fight (after 10%) / cost | 15,200 (13,700) / 4,900 | 15,228 (13,705) / 4,845 |
| 20 extra fights | +70,000 to +175,000 | +67,600 to +177,200 |
| +330% floor against the 6,500 stop | clears it | 6,544 against 6,533 |
| Feel Envy on an extra fight | +10,600 to +14,000 | +10,600 to +14,100 |
| Keeper day | 15,000 to 30,000 | 16,200 to 30,300 |
| Later morning; halved; two casts | +75,000 to +144,000; +7,000; +21,000 | +76,700 to +145,200; +8,100; +22,300 |
| +234% fight | 5,650 | 5,648 |
| Sunglasses 38.6M, keeper / visit | 1 in 4,710–5,180 / 7,100–7,200 | 4,709–5,178 / 7,116–7,217 |
| Sunglasses 15M, keeper / visit | 1 in 1,830–2,010 / 2,770–2,800 | 1,830–2,012 / 2,765–2,805 |
| Two of each product | 222,000 / 340,000 | 221,800 / 336,000 |
| Leader plus 11, dearest item | up to about 620,000 | 618,000 (Manhabbadon, 23 copies) |
| Box as milestones; on the day of sale | 29 to 33; about 15 | 29.4 to 32.7; 14.7 |
| Option (c) per day | 8,000 to 17,000 | 8,600 to 17,100 |
| 6.3 repeats: food, drink, overdressed | 42,000 / 28,000 / 9,000 | 42,366 / 28,400 / 9,105 |

The valuation logic holds. Placed singles count as purchases avoided, so the 10% discount on them is cautious. Extra-fight copies count as repeat copies freed for sale, which is why the gap-only stop rule is right. Rule 0's order holds too: a day's delay of the block costs far less than a day without Driving Observantly. The 6.3 food and drink repeats are rightly left undiscounted, because they are Display Case stock and not sales. The overdressed repeat is discounted, because once the gaps fill it is sold.

## Findings

1. **Nit. 3.4 *Safety* and follow-up 8: the first full heal may cost MP that a free soak would save.** `smmSpendRestoreOwnedHP` uses only the HP recovery list, and Tquilla's list is Cannelloni Cocoon, Tongue of the Walrus and lasagna bandages (rests are filtered out). On the morning of 12-24 Tquilla had about 2,300 of 59,030 HP. Healing to full before the first demon fight therefore takes about 57 Cocoon casts, roughly 1,100 MP. Tquilla holds a clan VIP key, and `_hotTubSoaks` read 0. If the clan's VIP room has the hot tub, one of its five free daily soaks restores all HP with no turn and no MP. The top-ups between demon fights are small either way. I could not confirm that the clan has the tub. The saving is small and changes no decision.
   *Fix:* in follow-up 8, after "restoring HP to full before each demon fight", add: "for the first heal, use a free hot tub soak (`hottub`) if the clan has one and `_hotTubSoaks` is under 5, then top up with `smmSpendRestoreOwnedHP`".

## Not verified

- Whether Tquilla's clan VIP room has the hot tub, and Tquilla's MP pool and its Meat cost.
- The leader counts behind "15 to 31 copies". I took them from earlier Museum papers.
- Pricegun's daily price history behind "easing 5% to 40% a week" (round 14 read it). The precedent and older box prices come from amendment-sources.md.
- The carried figures: train income, the 22,000 visit and 4,600 a turn. The block's charge for seven fights without the train slightly overcounts, because the free vibrating fight displaces no train fight. The difference is about 300 Meat.
