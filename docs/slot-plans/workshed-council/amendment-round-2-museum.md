# Amendment round 2: Museum and Display Case

**Score: 9.6 / 10.** I would approve after minor fixes. All round 1 Museum dispositions are applied and correct. What is left: the box's Museum cost ignores the half-of-net rule, the way Choir goods are sold is described in the wrong order, and one follow-up would make the register class the sunglasses as buyable.

## What I checked

- Dispositions 1 to 7 against the plan text. Pause semantics in `smmMuseumPolicy.ash` (`smmMuseumPause`) and `smmSpend.ash` (`smmSpendBuyBlock`, `smmSpendBuy`, `smmSpendPortfolio`). The box, a case or one copy of each product is never deposited (keep 1) and never listed (surplus counts only copies past first place).
- Item IDs in KoLmafia `items.txt`: products 12398 to 12413, box 12396, Choir 12397, sunglasses 12414 (not tradeable), case 12453.
- Museum API (`museum.loathers.net/api/item/<id>`), 12-25. Box: top ten 5, #1 has 20. Opened Choir: no holders. Sunglasses and case: one holder each, with 1. Each product: the tenth holder has 1.
- Pricegun, 12-25, for all 20 items.

| Figure | Plan | Mine |
|---|---|---|
| 16 singles, latest sales | 111,000 | 110,900 |
| Consumables sold 12-22 to 12-24 | 11 or 12 | 11 (12 with 12-25) |
| Box sales 12-22 to 12-24 | 13 at 57M to 59M | 13 at 56.0M to 59.0M |
| Box after discount / at 1.79M | 52.6M / 29 to 33 | same |
| All 16 sole #1s | not stated | 2.1M at averages, 1.4M at latest; each under 350,000 |

## Findings

1. **Minor, 6.4 "What it costs": the milestone figure assumes all the Meat gets spent.** `smmSpendNet` is the day's change in liquid Meat, shop sales included. `smmSpendFraction` caps buying at half of it, and nothing carries over to the next day. So a 52.6M sale lets the step spend at most about 26M on the day it lands. That is about 14 or 15 milestones at 1.79M, and only if its 60 daily lookups find that many gaps. The other half stays as Meat unless Sacha approves purchases by hand. *Fix:* "...about 29 to 33 milestones if all of it is spent. The spending step spends at most half of a day's net, so about 15 come by themselves on the day of the sale; the rest need purchases by hand that Sacha approves."

2. **Minor, 3.4 "Markets": the scripts do the reverse of share-then-case.** Once a product's rank is stored, which 6.2 says happens by itself, the route places every copy past the one it holds back. `smmSpendPortfolio` lists only copies past first place, and first places need 5 to 21 copies. So no Choir good is sold by the scripts until its #1 is held, as 6.2 "Selling anything short of #1" already says. The "15% share" sales and the "9,000 per sellable overdressed fight" happen only if Sacha lists by hand. *Fix:* "The scripts place every copy until first place is held, then list the surplus. Sales below first place need a listing by hand. Value both at recent sales."

3. **Minor, follow-up 8: the sunglasses in the package map would be classed as buyable.** `smmTGAcquire` finds no trade, shop, recipe or drop for item 12414. It then takes the package: the box is tradeable, so the result is `package-buy`, `smmTGBuyable` is true and `targets.ash` reports "obtainable with Meat". This is the same fault 6.2 notes for the Finery pieces. *Fix:* leave the sunglasses out of the package map, since they come from the case, not the box. Or add their `smm-target-sources.txt` line (kind `oneoff`, source "black sunglasses case, attentive demon") in the same change.

4. **Nit, 6.2: say that every Choir first place passes the rule.** At today's counts each sole #1 costs 4,000 to 350,000 at the averages. All 16 cost about 2.1M together, roughly 130,000 a milestone against the marginal 1.79M. *Fix:* add "All 16 first places pass the 700,000 rule; on 2027-01-31 lift the pause unless a leader's count has pushed one over."

5. **Nit, 6.4:** boxes sold at 56 to 59 million, not 57 to 59. "Older workshed boxes sell for 80 to 280 million" leaves out the Asdon voucher's one sale at 2.11 billion (11-20). The cube box last sold in September. *Fix:* "80 million to over 2 billion".

6. **Nit, follow-up 6:** this branch is behind origin/main (#643, #645). Main's audit now lists the boxed Choir, though it still says the TakerSpace is installed. *Fix:* rebase, then drop "and the boxed Choir" from the audit correction.

## Not verified

- How many gaps near 1.79M the step could find on one day.
- Whether `diet.ash` would eat Choir foods or drinks held between the block and the hand placing. The plan places them before the next run, which avoids it.
- Drop rates, and whether locket repeats drop the conditional foods and drinks.
