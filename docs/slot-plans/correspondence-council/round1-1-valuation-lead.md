# Round 1: efficiency and valuation lead

**Score: 8.8/10.** The default is right and survives every price test I ran. The item-farming trigger does not follow from the account's own settings, and two switch rules contradict each other.

## Confirmed

- New-You 16,147, Candles 9,059, lead 7,088, the horizons and the Pen Pal range.
- Always be Collecting break-even 10,447; a Clover day 25,281, or 1,827 a day averaged.
- Simulated 95% range for a 30-day New-You mean: 9,700 to 23,600.
- 950 kits is #5; #2 needs 365 more.
- With the repository's 0.9 sale haircut: New-You 14,532, Candles 8,153. The default holds.

## Must fix

1. **The item-farming trigger uses the wrong rate and weapon (-0.5).**
   - 9 Meat per +1% items is only the diet code's fallback. `data/smm-prefs.txt` and the live preferences set `smm.ItemDropValue` to **2.0**, which `smmDietEffectRates` uses first.
   - The 2026-12-05 capture has four void shards in inventory: one-handed, **+13%** items. The gain is +12%, not +15%.
   - Break-even turns are 7,088 / (0.6 x 12 x rate): **109** at 9 Meat, **492** at 2 Meat, not 88. The 2.0 is calibrated for Barf Mountain, so neither rate is measured for a collection block.
   - *Fix:* give the formula and both results; leave the trigger off until a block's rate is measured.

2. **Two price triggers conflict (-0.3).** "Prices move" needs a 20% lead at any time. The last row needs any lead, but only after 30 points. They disagree on a 10% Candles lead after 30 points and a 30% lead before.
   - *Fix:* one rule. For example: before 30 points, switch only on a 20% lead; afterwards take the higher monthly value.

3. **The food table is not at the diet's configured rates (-0.2).** The configured Meat Drop rate is 3.0, not 4.5. Horseradish becomes about 39,200, a +100% Meat kit 27,950 and a +50% items kit 21,300. The best kit now falls below the turkey leg (31,500), so "do not eat" stands more firmly.
   - *Fix:* replace the figures and split the best-case row.

4. **Xi is ranked first without a liquidity check (-0.2).** About 2 transmissions sell a day, so one a day is half the market. At the repository's 20% market share and 0.9 haircut, the long-run value is about 11,000 a day, below New-You. The 11.2M yearly figure is overstated.
   - *Fix:* rank Xi below New-You for Meat, flag the thin market, and use it only for recipes.

## Optional

- Show the 0.9 haircut figures.
- Placing 950 kits forgoes at most about 125,000 Meat of sales. Say so.
- If both correspondents prove predictable, picking the better each day averages about 20,400, or 4,200 above New-You alone. Follow-up 5 counts only 1,800. New-You's aftercore seeding is undocumented.

## Not verified

The Correspondence, New-You form, Affirmation Cookie, Self-Esteem and meal pages were cached as error pages, so I took their rules from the plan.
