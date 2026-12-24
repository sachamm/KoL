# Round 2: efficiency and valuation lead

**Score: 9.6/10.** The default follows from the figures, and all four of my round 1 must-fix findings are correctly fixed. Three statements still need correcting.

## Recomputed and confirmed

- **Daily values:** New-You 16,147; Candles 9,059; lead 7,088; 14,532 and 8,153 after the sale haircut. All 30-day and 365-day figures match.
- **Sensitivity:** Always be Collecting breaks even at 10,447. With Think Win-Lose at 100, New-You is worth 12,452. A simulated 95% range for a 30-day mean is 9,650 to 23,600.
- **Museum:** 21 places for New-You and 10 for Candles. Every kit gap and cost matches.
- **Food:** every row follows from the configured rates (Meat 3.0, items 2.0, familiar weight 7.5).
- **Xi:** about 24.6 expected deliveries for seven recipes; payback 75.7 years on the plan's price.
- **Paid quests:** 17.4 and 13.9 turns at 500,000; about 3 at 50,000.

## Must fix

1. **The quest cost counts casts, not turns (-0.2).** Section 4 turns 5 to 40 casts into "80 to 640 fights, or 0.36M to 2.88M Meat". The skill counts only against the named monster, and the source notes say the cast count depends on how many monsters share the zone. Five casts in a zone of several monsters take several times five turns. So the range is too low. If follow-up 3 compared the cast count with the 17-turn limit, it would accept quests that lose Meat.
   - *Fix:* call the range a minimum. Add to rule 2: "Expected turns are the remaining casts divided by the monster's share of encounters in its zone, not the cast count."

2. **"No routine rotation pays on the figures we have" contradicts follow-up 5 (-0.15).** Section 11's candle source calls the picks deterministic, and switching is free. On the plan's own figures, known Clover days add about 1,827 a day, or 667,000 a year. The real reason to wait is that the prediction is untested and each such day gives up a New-You quest.
   - *Fix:* in section 1, write: "No rotation yet. Switching for predicted Smoldering Clover days might add about 1,800 a day; follow-up 5 tests it first."

3. **The tie rule can never apply (-0.05).** The monthly check already requires a 20% lead, so "wins ties" does nothing.
   - *Fix:* delete that sentence.

## Optional polish

- **Say which unlock value applies today.** The stored place price (3.58M) gives the 500,000 ceiling, so the 17 and 13 turn limits are live.
- **Self-Esteem is not that small.** At 3,125 Meat a day it is worth about 1.1M a year. Seven quests at the 17-turn limit pay back in about 175 days.
- **Xi stint:** no recipe drops without a 5D printer. The second transmission's cache locator simcode supplies it, so say to use that simcode before opening the third.

## Not verified

The exact link between cast count and zone size, and whether the candle prediction sheet still matches the game.
