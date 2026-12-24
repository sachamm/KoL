# Round 1, reviewer 4: Museum and collection

**Score: 9.0 / 10**

The decision is right and serves the Museum better than the plan says. The kit placement needs correcting.

## Must fix

**1. The spending step will not aim for #2 (-0.4).** Section 10, issue 2 relies on it. `smmSpendPortfolio` aims only at the top ten and first place. Once deposited, the kits are in the top ten, so its target is first: about 45,700 more. When the mall quote is 20% under the average, it may buy part of that gap, up to the day's collection budget. That is plausible: the median recent sale was 100, the average 146.

*Fix:* make the #2 purchase a separate, one-time decision with a fixed quantity, and say what the portfolio may do once the ranking is stored.

**2. The cheap next places are missing (-0.2).** The last capture (2026-12-05) held 954 kits: 759 in inventory, 195 in Hagnk's. `dc` keeps one, so 953 go in, at #5.

| Place | Copies needed | More to buy | At 146 each |
|---|---:|---:|---:|
| #4 | 993 | 40 | 5,800 |
| #3 | 1,024 | 71 | 10,400 |
| #2 | 1,315 | 362 | 52,900 |

*Fix:* add this table, and recount before buying.

**3. Placing the kits needs no new code (-0.2).** Existing commands do it, including the pull from Hagnk's:

    dc refresh Black and White Apron Meal Kit
    dc addall Black and White Apron Meal Kit

*Fix:* list them beside `eudora newyou` as a manual step. Keep issue 2 for the cause: `dc refresh` covers only the case and rankings already stored, so it never finds other owned items.

**4. No Museum result over a horizon (-0.2).** The plan gives current ranks and asks only that they stay in the top ten. The goal is #1. Expected change after 365 deliveries, all placed, other collections unchanged:

| Default | Places gained | Detail |
|---|---:|---|
| New-You | 21 | Collecting 8 to 5; Win-Lose 7 to 3; Superficially 8 to 6; Adapt 9 to 5; Mind Master 7 to 4; Work 8 to 6; Free Hate 10 to 7 |
| Candles | 10 | Scent 6 to 4; Beast 6 to 5; Napalm 6 to 4; magick 5 to 3; banana 9 to 6 |
| Apron | 3 | Kits 5 to 2, which 52,900 Meat also buys |

*Fix:* add this table, and measure places gained as well as places kept.

## Optional polish

- Two more copies of Keep Free Hate in your Heart, about 14,400 Meat, lift the weakest rank to #9.
- Say that deliveries alone take none of these items to #1 within a year.

## Verified

- All 18 affirmation, cookie and candle ranks, and the kit thresholds.
- The kits have no stored ranking, and none are in the case.
- Loose affirmations and candles are too few to gain a place outright.
- Valuing a needed copy at its purchase price matches `collection-objective.md`.
- The regular deliveries are tradeable, so none belongs in the target register.

## Could not verify

Current kit stock and today's mall quote. No points taken off.
