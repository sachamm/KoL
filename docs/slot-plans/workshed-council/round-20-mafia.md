# Round 20: KoLmafia and ASH review

**Score: 9.9/10.** The plan matches the code, and the round 19 changes are done and correct. Two nits remain, one sentence each.

## What I checked

- **Code read:** the workshed module, the `smmdaily` engine and task table, the spending, Museum and `dc` scripts, the TakerSpace worker, the store restock, KoLUtils' fuel, consult and Museum guards, and KoLmafia's current `AsdonMartinCommand`.
- **Round 19 changes:**
  - *Block:* I ported the parse, "due" and save functions to JavaScript and put the plan's two entries through 388 daily rewrites, once from the live setting and once from an empty one. Both entries survive. The items are skipped before sale purchases, whole gaps and listings.
  - *Reach:* the only list-driven buying pass outside the portfolio, `unrestricted_buy_map.txt`, names nothing on the do-not-buy list.
  - *Test line:* `Spending: portfolio selected` is printed just before the step that rewrites the setting. It is in the 12-18 to 12-21 and 12-23 logs, and missing on 12-22.
  - *Hand purchases:* 1.5 times the price is right (lower net, plus operating spend). The gaps sum to 3.57 million with held copies, about 2.7 million without.
- **Asdon load by hand:** KoLmafia's `asdonmartin fuel` rejects only items sold in NPC stores. Its current `npcstores.txt` has none of the six boozes, so it should accept rum. The Museum guard is in KoLUtils' helper, so a hand load needs no extra setting. The sums hold: 3,700 fuel, 1,234 bottles, 43,190 Meat at autosell, 740 fuel for today's switch.
- **`keepItem` at 1,000,000:** safe with `dc.ash`. Available copies are floored at zero, and removal from the case is off by default and not enabled in the live settings.
- **TakerSpace by hand:** if a run starts first, the route collects and crafts in phase 2, and the stage 3 task then restores the train set, as the plan says. The live target is `model train set`.

## Findings

1. **Nit: a second script path can put the rum in the case (6.2, "Base booze").**

   The plan says the route leaves the six boozes alone "only because each pile is over 10,000 copies". That is true of the route. But the store restock also handles rum: `stockTop10Item` (`scripts/smmUnrestricted.ash:154`, called at line 324) runs `dc top10 bottle of rum` at each restock, with no 10,000 limit.

   It moved nothing on 12-23, because the case is #4 with 94,131 and #3 has 370,791. If #5 (94,120) passed Tquilla and that rank were renewed, the restock could deposit up to the whole loose stock to retake the place. That stock includes the Asdon's fuel, and no script takes copies out.

   The planned `keepItem` stops this too, so the action is right and only the reason is incomplete. It matters if Sacha delays the booze decision.

   *Fix:* add "The store restock also runs `dc top10` on rum, so set rum's `keepItem` as soon as its block has held, whatever is decided about selling."

2. **Nit: the Polka Pop fallback does not stop every purchase (6.2, "If they are gone").**

   With `smm.spend.rankPass` set to `false`, `smmSpendGapOffer` still returns its sale offer first. Once a rank is stored, the step can therefore buy other sellers' Polka Pop at 20% or more under the average, while Sacha is selling. The plan states this rule for rum, but not here.

   The harm is small: `keepItem` keeps those copies out of the case, and they can be sold again.

   *Fix:* add "Copies at least 20% under the average may still be bought; sell those on as well."

## Not verified

- The block in a live KoLmafia run.
- Whether the game gives exactly 3 fuel a bottle. The 13-bottle trial covers this.
- Stock since 12-05 apart from rum (70,525 loose on 12-23, which agrees with the plan), current Museum pages and prices.
- The untested mechanics of section 2, which the plan labels and gates.

**Independence:** I read `dispositions.md` and parts of the round 19 KoLmafia paper before finishing my view. Text searches showed me single lines from papers of rounds 13 to 19. A status listing showed the names of the other round 20 papers, which I did not open.
