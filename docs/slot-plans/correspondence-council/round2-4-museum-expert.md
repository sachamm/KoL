# Round 2, reviewer 4: Museum and collection

**Score: 9.7 / 10**

All four round 1 findings are fixed correctly, and the decision serves the Museum.

## Must fix

**1. "Other collections stand still" does not hold (-0.15).** Section 3 projects 21 places from New-You. Rankings stored on 2026-11-28 and today's pages show one collector adding affirmations at about our future rate:

| Affirmation | That collector, 28 Nov | 24 Dec | Us after a year |
|---|---:|---:|---:|
| Think Win-Lose | 211 | 213 | 248 |
| Superficially interested | 206 | 209 | 255 |
| Adapt to Change | 205 | 208 | 237 |
| Mind Master | 214 | 217 | 233 |
| Work For Hours | 222 | 225 | 205 |

At about 39 more a year each, we would not pass them on Adapt or Mind Master, and Win-Lose is a toss-up. That makes 18 or 19 places. New-You still beats Candles.

*Fix:* write "up to 21, about 18 if the one active rival keeps its pace", and make section 8's quarterly check "4 to 5".

**2. The spending step may take the kit decision from Sacha (-0.15).** Section 3 calls buying up to #2 "a separate one-time choice", then says `smmSpend` "may buy part of that gap" inside its daily limits. Those limits can be millions of Meat, and one sale gap may use all that remains. Kits qualify at a quote of 116 or less; the median recent sale is 100. I found no per-item setting that stops it.

*Fix:* add: "Once the ranking is stored, `smmSpend` may buy many kits without asking, and copies past 1,315 gain no place until 46,601." If that is unwanted, add a per-item purchase block to follow-up 2. Skipping `dc refresh` only delays it, because later refreshes cover the whole case.

## Optional polish

- **Show what the places cost to buy.** At the plan's prices, New-You's 21 cost about 4.38M Meat; Candles' 10 cost about 52,000. Those ten Candles places are cheap to buy now, if enough copies are listed.
- **Recommend a kit target.** #3 costs 10,400 for two places; #2 costs 42,500 more for one.

## Verified

- Kits: 87 collections, all five thresholds, the purchase costs, and the 125,000 Meat of sales given up.
- `dc` keeps one copy, pulls from Hagnk's, and accepts the three commands as written.
- All 17 ranks and the cookie's, and the one-year table on its stated assumption.
- Two more copies of Keep Free Hate in your Heart make #9.
- The spending step never aims for #2.
- `dc refresh` covers only the case and stored rankings.
- Valuing needed copies at replacement price matches `collection-objective.md`. No delivery from an owned correspondent belongs in the target register.

## Could not verify

Today's kit stock and mall quote. No points taken off.
