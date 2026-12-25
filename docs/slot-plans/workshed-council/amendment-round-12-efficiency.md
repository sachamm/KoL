# Amendment round 12: efficiency and valuation

**Score: 9.8 / 10.** I would approve after one minor fix. Every figure I recomputed still holds. Round 11's finding is applied in sections 1, 3, 3.4 and 3.5. What is left is consistency: the later-morning figure lacks the same price allowance, and the +300% floor no longer matches the new stop rule.

## What I checked

I fetched pricegun again, sending only item IDs (the box, the 16 products, the case and the pocket wish). Most items are still in the 12-25 snapshot. A few have newer sales: the harness at 1,994, the lip coil averaging 5,141, and the wish averaging 42,511 (the plan uses 42,946). From the sales lists I counted 11 food and drink sales from 12-22 to 12-24. Each equipment piece sold 3 to 11 a day, about 6 on average. Both match *Markets*, and so does the 15% share: 0.6 copies a day for the six foods and drinks, 0.9 for each piece. I also read `smmSpendRestoreOwnedHP`. It turns off buying and resting, so a full heal uses only owned restorers.

| Figure | Plan | Mine |
|---|---|---|
| Block goods / costs / net | 111,000 / 62,000 / +40,000 to +50,000 | 110,900 / 61,600 to 62,000 / +38,000 to +49,000 |
| Against the wishes | at least 225,000 | 227,900 at 42,946; 225,300 at 42,511 |
| Extra fight at +800% (after 10%) | 15,200 (13,700) | 15,223 (13,701) |
| 20 extra fights | +110,000 to +175,000 | +107,500 to +176,000 |
| Feel Envy on an extra fight | +10,600 to +14,000 | +10,600 to +14,100 |
| Stop rule | about 6,500 | 4,900 / 0.75 = 6,533 |
| Keeper day | 15,000 to 30,000 | 16,200 to 30,300 |
| Later morning; halved; two casts | +144,000; +7,000; +21,000 | +144,000; +7,000; +21,100 |
| Sunglasses at 38.6M, keeper / visit | 4,710–5,180 / 7,100–7,200 | 4,709–5,178 / 7,116–7,207 |
| Sunglasses at 15M, keeper / visit | 1,830–2,010 / 2,770–2,800 | 1,830–2,012 / 2,765–2,801 |
| Two of each product | 222,000 / 340,000 | 221,800 / 336,200 |
| Box as milestones; on the day of sale | 29 to 33; about 15 | 29.4 to 32.7; 14.7 |
| Cenobite set | 5,900 to 7,600 | 5,900 to 7,566 |

The order in rule 0 is right. The block goes first unless Asdon turns run low, because a day's delay of the block costs far less than the Asdon's 55,000 a day. Single block copies are counted as purchases avoided. The extra fights are counted as later repeat copies freed for sale. Both follow from section 6.2.

## Findings

1. **Minor. 3.4 *Later visits*: the +144,000 uses today's prices, unlike the extra fights.** Round 11 applied a 25% allowance to the extra fights, because their copies pay out over weeks while equipment prices ease. A later Choir morning comes even later and pays out over the same weeks, but it is still valued at today's prices. With the same allowance: 274,000 × 0.75 = 205,500, less 130,000, gives about +75,000. The halved-price case (+7,000) is already given, but the middle case is missing, and only the higher figure is printed as the expected value. This decides nothing on its own, since a later morning waits for a measured one under rule 2. But rule 2 compares visitors on figures like this one.
   *Fix:* "would bring about 274,000 after the discount for about 130,000 of turns, train fights and visit costs: about +75,000 to +144,000, the lower figure with the 25% allowance for easing prices used for the extra fights (about +7,000 if prices halve first, or about +21,000 with two Feel Envy casts)".

2. **Nit. 3.4 *Extra overdressed fights* and *Later visits*: the +300% floor is below the new stop rule's break-even.** With every gap open, a fight at +300% gives 4 × (0.1 × 2,905 + 0.05 × 28,029) = 6,766, or 6,089 after the 10% discount. That is under the 6,500 stop, so the stop rule would refuse the first extra fight anyway. The goods reach 6,500 at about +327%. The behaviour is safe, but the two thresholds disagree.
   *Fix:* "only at about +330% item drop or more (where a fight with every gap open first clears the 6,500 stop)". In *Later visits*, change "item drop under +300%" to "item drop under about +330%".

3. **Nit. 6.4 *What opening gives* leaves out the extra fights.** Sections 1, 3 and 3.5 list the +110,000 to +175,000. The decision section lists the block's 111,000 of goods but not that figure. It is small next to 58.5 million, but this is the list Sacha reads before deciding.
   *Fix:* in the third bullet, add "plus about +110,000 to +175,000 from extra overdressed fights the same morning (section 3.4)".

4. **Nit. 3.4 *Against the wishes* and 3.5: "at least 225,000" is now right at its edge.** At the newer wish average of 42,511, six wishes and the fax come to about 287,300. Less 62,000, that is 225,300.
   *Fix:* "about 225,000 better" in 3.4 and 3.5, or reprice when the box is decided.

## Not verified

- The leader counts behind "15 to 31 copies a piece", which set how many extra fights run.
- The "49,000 to 49,950" wish sales. Pricegun's latest wish sales are all bulk sales at 100.
- Whether the 10-Meat bell is flat. The keeper verdict holds either way.
- The cost of the first full heal on the block morning, which uses owned restorers. It is probably a few thousand Meat and is not in the block's 30,000.
- The box precedent prices, older workshed boxes, the 2.11 billion voucher, and the carried figures (train income, 4,600 a turn, the 22,000 visit).
