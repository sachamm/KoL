# Amendment round 3: Museum and Display Case

**Score: 9.7 / 10.** I would approve after minor fixes. Every round 2 Museum disposition is applied, and the box, the case and the goods are safe from the scripts. What is left: the pause review prices the wrong target, one valuation sentence contradicts 6.2's own rule, and the sunglasses entry needs tidying.

## What I checked

- Round 2 dispositions 10 to 14 and 21: all applied.
- Pricegun and the Museum API (12-25) for all 20 Choir items. Nobody displays an opened Choir. One player has one pair of sunglasses and one case. Every product's tenth holder has 1.
- `smmMuseumPolicy.ash` (`goal.first`), `smmSpend.ash` (rank pass, pause, surplus), `smmTargets.ash`, `dc.ash` (`top10Item`), `smmDiet.ash` (Museum spares) and `saveAmount` in the installed `smmUtils.ash`.
- Read-only prefs and rank store: `smm.museum.placePrice` is 3,580,000. Ranks for Sheolive bread (12-10) and Manhabbadon (12-06) are already stored, so the "pause now" in 6.2 is needed now. No Choir purchase is in the logs.

| Figure | Plan | Mine |
|---|---|---|
| 16 singles, latest / average | 111,000 / 170,000 | 110,900 / 168,199 |
| All 16 at leader + 1, averages | 2.1M | 2.12M |
| Box: milestones / on the day of sale | 29 to 33 / about 15 | 29.4 to 32.7 / 14.7 |
| Equipment sold a day (12-22 to 12-24) | 5 to 7 | 5.7 to 6.7 |
| Sunglasses rate needed at 38.6M | 1 in 4,710 to 5,180 | same |

## Findings

1. **Minor, 6.2 (Choir pause review).** The step buys to the leader's count plus `smm.IR.museumBuffer`, which defaults to 11 (`goal.first = strongest + 11`). It does not stop at leader + 1. So lifting the pause commits about 3.8 million at the averages (2.5 million at the latest sales), not 2.1 million. The dearest item is Manhabbadon, at about 618,000, and Discuit is about 607,000. Each is still under the line, but a leader who gains three copies pushes it over, while the plan's leader + 1 test would still show about 350,000. *Fix:* "...review those 16 on 2027-01-31. Lifting the pause lets the step buy to the leader's count plus 11: about 3.8 million at the averages, up to about 620,000 an item. Lift each item's pause only if that figure is under the line on the day."

2. **Minor, 6.3 step 2 (and 3.4 *Later visits*).** "Only the overdressed repeat pays for itself... foods and drinks... repeats lose money after the first copies, except as Display Case stock." By 6.2 and rule 2 of 4.1, copies up to a passing first place count at recent sales. Each food and drink needs 12 to 14 copies for first place, and all of them pass. So for about its first dozen repeats, an abdominous fight is worth about 47,000 and a boozehound fight about 33,000. That is more than the overdressed repeat. *Fix:* "Until each food's and drink's first place is held (12 to 14 copies, all passing the 700,000 rule), a repeat is worth its goods as Display Case stock: about 47,000 and 33,000 at the latest sales. After that, the copies sell at about one every two days, so only the overdressed repeat keeps paying."

3. **Nit, 6.1 sunglasses row.** "Placing one is the whole target" is true of the top ten only. Sole #1 needs a second pair, so a second case, which fails the rule. The sunglasses are equipment, and `saveAmount` keeps three of any equipment, so the route never places a pair: placing one must be done by hand. While a pair is in the case, its −20% to Everything Looks effects is given up. *Fix:* "One pair reaches the top ten (a tie for #1). Sole #1 would need a second case, which fails the rule. Place it by hand (`display put 1`), and accept that the case then holds its Everything Looks bonus."

4. **Nit, follow-up 8 (register kind).** `target-register.md` defines `oneoff` as "fixed supply, such as one per account". Cases keep dropping (21 sold since 12-01) and trade, so the kind is `repeatable`. In code it changes only a note, but `targets` would call the supply fixed. *Fix:* "kind `repeatable`, source 'black sunglasses case (attentive demon; the case trades at about 38.6 million, over the 700,000 rule)'."

5. **Nit, 6.2.** "The route holds back one copy of each item" should say three of equipment, as 6.1 does. The word "block" also means two different things in 6.2. In the "Place after the block" row it means the purchase pause. In the Choir bullet it means the locket morning. *Fix:* add "(three of any equipment)". Call the purchase block "the pause" throughout 6.2.

## Not verified

- Whether garbo or KoLmafia would ever use a black sunglasses case automatically. No repository script does.
- How many gaps near 1.79 million the step could find on the day of a box sale, given its 60 lookups.
- Drop rates, and whether locket repeats drop the conditional foods and drinks.
