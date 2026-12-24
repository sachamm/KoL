# Round 10: efficiency and valuation

**Score: 9.7 / 10.** The ranking, daily values, horizon, thresholds and default schedule hold. What remains is one income source missing from the Choir section and three nits. None changes a decision.

## What I checked

I redid the arithmetic, re-queried pricegun for about 50 items, re-read the train and Barf lines of the session logs, and simulated the evening schedule.

| Figure | Plan | Recomputed |
|---|---|---|
| Train cash per ordinary day | 174,000 | 173,950 |
| Train items per step, listed / autosell | 101 / 20 | 101 / 20 |
| Asdon net per day | 35,000–60,000 | 35,300–60,400 |
| Cover with a 2,200-turn trigger | 98% | 98.3% if evenings are independent, 94% if they cluster moderately |
| Crimbo test | 105,000–160,000 | 106,000–160,000 |
| Eight Choir break-even rates | table in 6.4 | all match |
| Six wishes with turns | 300,000 | 298,000 |
| Snapshot costs (20 rows) | | within 2%, given the stored counts |

The round 9 efficiency findings are done.

## Findings

1. **Minor: the Choir's equipment income is missing (6.4).** The plan calls the sunglasses case "the only thing that could make the box pay". The overdressed demon also drops ten tradeable pieces.
   - *Drop rate:* on four December Barf days, a 5% item (the angry tourist's cheap sunglasses) dropped in 29% of 1,218 fights. At that item bonus, one demon yields about 12,000 Meat of equipment at 12-24 prices.
   - *Market:* each piece sells about 8 to 12 copies a day. A 15% share is about 1.3 of each, or **about 45,000 a day** after a 10% discount, from about five demons. If each costs a paid turn, about 22,000 is left.
   - *Effect:* foods, drinks and equipment reach about 125,000 a day before turn costs, still below the train set. With prices halving every three weeks, equipment adds at most 1.4 million to the 2.5 million for all future visits. Option (c) stands.
   - *Fix:* add a bullet, raise the visit ceiling to about 4 million, and say that the break-even table counts sunglasses alone.

2. **Nit: the anti-goosebump cream fails only on a quote nobody may pay (6.2, snapshot).** It is 22 copies short of #1, priced at the 36,313 quote (799,000). The price ceiling is about 9,700, so the gap can never cost more than about 214,000, which passes. The parrot and pet rock are also over their ceilings but are marked "wait". This one is marked for sale and the do-not-buy list, which would block cheap copies.
   *Fix:* "passes, waits for the ceiling", and leave it off the #579 list.

3. **Nit: the Cenobite set uses inflated averages (6.1).** Odd sales on 12-20 lifted three of them. The four pieces sold for about 7,900 together on 12-24, not 11,400.
   *Fix:* "about 8,000 at the latest sales".

4. **Nit: the train set's upper item figure includes a drop most ordinary days lack (3, sources).** 44 diner passes duplicated jumping horseradish, only on days when garbo fought Witchess Knights: 24,000 of the 203,000 listed total. No Knights were fought from 12-07 to 12-15. Without them the upper figure is about 63,000, not 72,000. `sources.md` also omits that garbo values the diner at horseradish on those days.
   *Fix:* "14,000 to 63,000 (72,000 on Knight days)", and correct the garbo line.

## Not verified

- Wiki rules, taken from `sources.md`, and every mechanic labelled untested.
- Train income on a full Barf day, since none has been logged.
- The fight and turn counts and the 12 good evenings in 23, taken from earlier rounds, and whether those evenings cluster.
- Holdings after 12-05, rivals' counts, and live mall listings.
- That overdressed demons drop at the rate inferred from the tourist's 5% item.

**Independence:** a search across `round-*.md` for Choir equipment unintentionally returned three lines of the round 10 IoTM paper and one of the KoL paper. I opened neither, and no finding or figure here comes from those lines.
