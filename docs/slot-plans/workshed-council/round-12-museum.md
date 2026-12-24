# Round 12: Museum and Display Case

**Score: 9.0/10.** The rule and the existing verdicts in section 6.2 hold. One real gap remains: about 186,000 bottles of base booze were held on 12-05, and the plan neither lists nor uses them.

## What I checked

- I recomputed stock, rank and both milestones for the cabinet, TakerSpace and Choir products and the main train outputs, from the 12-23 case file, stored ranks, saved Museum pages, the 12-05 capture, pricegun and the 12-24 quotes.
- **Confirmed:** every "Sell" and "Place" verdict; anchor bombs 725,000; one of each Choir product 170,000 at averages; Finery 548,000 to 648,000 a piece; the snapshot's ore, cream, currse, tamale and tattoo-kit rows.
- Round 11 rows 3 and 4 are done, and I found no other missed placement.

## Findings

### 1. Major: the base booze already held is missing (1, 3.1, 6.2, follow-ups 1 and 4)

The 6.2 table claims to cover goods "in Hagnk's or inventory". The snapshot says only that base booze is "beyond the line at both milestones or already in the top ten". The 12-05 capture shows these in **inventory**:

| Booze | Held | Tenth other (11-23) | Median sold a day |
|---|---|---|---|
| gin | 34,361 | 19,669 | 151 |
| whiskey | 36,117 | 28,828 | 112 |
| boxed wine | 13,441 | 12,648 | 11 |
| vodka | 16,280 | 26,788 | 2,040 |
| tequila | 15,570 | 27,382 | 11 |
| rum | 70,248 | already #4 | 219 |

Only rum is in the case.

**a. Asdon fuel is already paid for.**

- 3,000 turns take 3,700 fuel, or 1,234 bottles at the plan's 3 fuel each. Section 1 loads 13 bottles and buys "the rest" for 74,000 to 147,000. Section 3.1 counts only a day's drops.
- At a 15% share, all but the vodka sell far too slowly to fetch 100, so they are worth their 35 autosell. A load then costs about **43,000, with nothing bought**: 14 Meat a turn instead of 25 to 49.
- The net rises to about 100–121 a turn, or **54,000 to 66,000 a day** instead of 35,000 to 60,000.
- At about 224 bottles a day the stock lasts for years.

**b. Two places may be free.** The rule counts what held copies "would sell for". At the 100 average, gin's top ten costs 1.97 million and wine's 1.26 million, so both fail. At a realistic 35, 19,670 gin cost 688,000 and 12,649 wine cost 443,000, and **both pass**. Whiskey fails at 1.01 million.

**c. The rest has no verdict.** Autosell for the whole stock is 6.5 million, more than the Breathitin. Vodka could sell at about 300 a day.

**d. The scripts would not burn it.** KoLUtils' `asdonFuel()` considers only craftable items, so never base booze. `smmMuseumMaySpend` also reserves every copy short of #1, and buys replacements or refuses.

*Fix:*

- Add a base-booze row to 6.2: recheck stock and Museum pages, place gin and boxed wine if they still pass, keep a fuel reserve of tequila, whiskey and rum, list the vodka, and decide on the surplus.
- In the rule, value held copies at what our share of sales would fetch, and at autosell beyond that.
- In 1, 3.1, 3.4, 7 and 8, fuel from stock and restate the cost.
- In follow-up 4, name the bottles as fuel and set `smm.IR.museumSpend.<id>` to `true` for them.
- Correct the base-booze line in the snapshot and `sources.md`.

### 2. Minor: the booze ranks are a month old and may have moved

Pricegun shows over 100,000 each of gin, vodka, rum and whiskey sold on 12-12, and 3.2 million whiskey on 12-23. If new collectors place them, the tenth place rises. Gin has room for that. Boxed wine has only 792 bottles to spare.

*Fix:* read the public pages just before placing.

## Not verified

- Whether the bottles are still held. The December logs I searched show only a few used in crafting, and the 12-23 case file shows none of the five placed.
- That each bottle gives 3 fuel (the plan's figure).
- Why the route has not placed the gin, whiskey or wine by itself.
- Whether bulk buyers will return at 100 Meat.
