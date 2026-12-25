# Amendment round 28: KoL game rules

**Score: 9.8 / 10.** I would approve after two small fixes. The game rules still match KoLmafia's code and data, and round 27's fixes are in the plan. The box's sale paragraph quotes the case's prices, and an automatic fax could fight the knife-faced demon without the full-HP rule.

## What I checked

- **KoLmafia `main` is still `02f3e33b92`.** `HellsBellChoirManager` last changed on 12-12 (`009979e31a`). The replacement rule is `value mod count` over the zone's monsters, sorted by the MD5 of `hellsbells:<zone>:<monster>`. I recomputed Barf Mountain (zone 442): the order is family (1759), garbage (1760), angry (1758). So 1000 picks the angry tourist and 1001 the family, as 3.4 says. In Noob Cave (one monster, the crate) every setting picks the crate.
- **`HellsBellsCommand`.** `familiar` and `vibrating` are valid words, `none` silences both parts, and the command refuses unless the Choir is installed.
- **`FightRequest`.** The vibrating demon raises both `_vibratingDemonsDefeated` and `_hellsBellChoirDemonsDefeated`. The other six raise only the second.
- **Data files.** `combats.txt`: Noob Cave is 100% combat with only the crate. All seven demons are `Scale: 0` and `Init: -10000`, with no Meat. Only the vibrating demon is `NOWISH`. The knife-faced cap is 10,000 and the rest 250. Foods and drinks are c30, base pieces 10, accessories 5, case c0. The opened Choir (12397) is untradeable. The box (12396) and the case (12453) are tradeable.
- **Tquilla's state (read only, 12-25).** Bells `0000000`, no demons fought, `_workshedItemUsed` false, `_mobiusRingPrimed` false, `mappingMonsters` false, `questDoctorBag` `step1`, Habitats and Gregarious fights 0. The 12-25 session log has no Choir or box line.
- **Round 27 dispositions.** All seven are in the plan.

| Figure | Plan | Mine |
|---|---|---|
| Item drop for a certain c30 drop | +234% | +233.3% |
| Overdressed copies a fight at +800% / +520% | 0.9, 0.45 / 0.6, 0.3 | 0.9, 0.45 / 0.62, 0.31 |
| 3,000 Observantly turns in rum | about 1,234 bottles | 100 drives x 37 / 3 = 1,233 |
| Box: latest sale and average (pricegun) | 33.0M and 36.87M (6.4, *Selling it*) | 59.0M (12-24) and 58.5M |

## Findings

1. **Minor. Section 6.4, *Selling it*: the listing example quotes the case's prices, not the box's.**
   - The parenthesis "(on 12-25 the latest sale, 33.0 million, was below 90% of the 36.87 million average)" was copied from 6.1's case row. Pricegun has the box's latest sale at 58,999,999 (12-24) and its average at 58,499,845. So for the box, the latest sale is the higher figure.
   - The rule still gives the right price. But a reader could take 33 million as the box's price, about 26 million too low.
   - *Fix:* replace it with "(on 12-24 the latest sale, 59.0 million, was above 90% of the 58.5 million average, 52.6 million)".

2. **Minor. Follow-ups 7 and 10: under (b) or (d), `completion.fax` may fight the knife-faced demon without 3.4's safety rules.**
   - Under (b) or (d) the exclusion keeps only the three productive demons. The knife-faced demon is cleared, so `completion.fax` would fax it if a faxbot ever listed it.
   - `smmCFaxFight` puts on only the locket. `smmCFaxTurnBlock` asks for only a third of maximum HP. The demon's attack, defence and HP scale up to 10,000 plus monster level. 3.4 asks for full HP and no +monster level for this fight, because the macro aborts below 20% to 25% of HP or after eight misses, which leaves the fight open in the middle of `smmdaily`.
   - OnlyFax is not looking for this demon today, so the risk is small. 6.3 step 3 already asks Sacha before it is fought.
   - *Fix:* under (b) and (d), keep the knife-faced demon excluded as well: `knife-faced demon|overdressed demon|abdominous demon|boozehound demon` in follow-ups 7 and 10, and in follow-up 6's correction of the three #652 texts. Add to follow-up 10: "the knife-faced demon stays excluded until it is fought by hand with 3.4's *Safety* (full HP, no +monster level)".

Nothing else needs correcting. These rules all hold: the bells and the replacement rule, natural encounters only, the 66 cap, the free vibrating demons and the paid others, the drops, caps and conditional drops, the +234% and +250% floors, Noob Cave and the ice-house exclusion, the locket (three a day, each monster once), Feel Envy and three wished fights a day, one change a game day with the evening and morning visit, and the full-HP stops.

## Not verified

- The rules the plan marks untested: locket acceptance, every encounter becoming a demon, drops on locket repeats, the bells surviving removal, and steps after the nightcap.
- Whether a faxed or wished vibrating demon is free. The plan charges it a turn, which is the cautious side.
- Whether the Chest Mimic can give a demon never met. I think its eggs need an earlier fight, but I could not check the DNA bank's rules. The plan marks it untested.
- The KoL wiki, which refuses automated fetches, and OnlyFax's live lists.
