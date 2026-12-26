# Amendment round 24: KoL game rules

**Score: 9.9 / 10.** I would approve. Every game rule the amendment relies on matches KoLmafia's code and data and the loathers.net analysis, and round 23's fixes are in the plan. I found only one nit.

## What I checked

- **KoLmafia `main` is still `02f3e33b92`.** `HellsBellChoirManager` sorts a zone's encounterable monsters by the MD5 of `hellsbells:<zone>:<monster>` and picks `left four bits mod count`. So a one-monster zone always gives its one monster.
- **Barf order.** I hashed the three tourists for zone 442 myself. The order is family (1759), garbage (1760), angry (1758). So 1001 and 0000 pick the family, and 1000 picks the angry tourist, as 3.4 says.
- **`HellsBellsCommand`.** Left four bits are the bonus and right three the demon. `hellsbells familiar vibrating` parses. `none` silences both. The command refuses unless the Choir is installed. It treats a non-binary setting as `0000000` and sends nothing when the setting already matches, which is why 4.1 refreshes first and never sets `unread` before `none`.
- **`FightRequest`.** A win over any of the seven demons raises `_hellsBellChoirDemonsDefeated`, keyed on the monster's name, so locket and faxed fights count too, as section 9 says. The vibrating demon also raises `_vibratingDemonsDefeated`. The locket lines ("warm light", "already a photo", "too painful") are read as the plan says.
- **Data files.** All seven demons are `Scale: 0` and `Init: -10000`. The knife-faced demon is capped at 10,000 and the others at 250. Only the vibrating demon is `NOWISH`. None is `NOCOPY`, and none drops Meat. Foods and drinks are c30, base pieces 10%, accessories 5% and the case c0. Hellish Leathers (outfit 192) is the mask, harness, chaps and face-knife. The opened Choir (12397) is untradeable, and the box, products and case are tradeable. Autosell is 66 for a base piece and 6 for an accessory. Noob Cave and The Dire Warren are 100% combat zones. Only the Warren is `nowander`. `defaults.txt` resets `_juneCleaverFightsLeft` to 1, so round 23's cleaver exclusion is right.
- **loathers.net (re-read today).** It confirms the 66 a day, natural encounters only (not Peridot or Map picks), 7 free vibrating demons, 3 foods and 3 drinks a day, that the base monster cannot be banished, a yellow ray on the overdressed demon, the knife-faced demon's 10,000 scale, and that bells can change any time in aftercore.
- **Tquilla's settings (read only, 12-24 22:37).** Bells `0000000`, no demons defeated, the fluffy bunny alone in the ice house, no phylum banished, Habitats and Gregarious at 0, `mappingMonsters` false, `hpAutoRecovery` −0.05.
- **`smmConsult.ash`.** It never banishes or runs, so no demon fight ends without a win. `smmSpendRestoreOwnedHP` turns off buying and strips rests from its recovery list. A heal cannot spend a turn.
- **Round 23 dispositions.** All seven are applied as recorded.

| Figure | Plan | Mine |
|---|---|---|
| Six wishes + turns + fax turn | about 290,000 | 289,876 |
| Block vs wishes (62,000 cost) | about 225,000 better | 227,876 |
| Sunglasses, visit at 36.9M | 1 in 6,800 to 6,890 | 1 in 6,803 to 6,889 |
| Sunglasses, keeper at 36.9M | 1 in 4,500 to 4,950 | 1 in 4,502 to 4,950 |
| Same at 15M (keeper / visit) | 1,830–2,010 / 2,770–2,800 | 1,830–2,012 / 2,765–2,801 |
| Overdressed at +800% | 15,000; 30,900 with Envy | 15,228; 30,889 |
| Item drop for certain c30 | +234% | +233.3% |

## Findings

1. **Nit. Section 3.4 *Where*: the pause range includes the Choir itself.** It checks `smm.IR.museumPause.<id>` "for 12396 to 12413 and 12453". Section 6.2 and follow-up 1 pause 12396, 12398 to 12413 and 12453, not 12397. Someone following *Where* literally finds 12397 unset and sets an extra pause. That is harmless, since the opened Choir cannot be bought, but it does not match.
   *Fix:* "reads `buy` for 12396, 12398 to 12413 and 12453".

Nothing else needs correcting. These rules all hold: bells and replacement, natural encounters only, the 66 cap, free and paid demons, drops, caps and conditional drops, the +234% floor, the zone choice and the ice house, the locket rules, the change rules, the evening and morning visits, and the HP stops.

## Not verified

- The rules the plan marks untested: locket acceptance, every encounter becoming a demon, drops on locket repeats, the bells surviving removal, and steps after the nightcap.
- Whether the 3-a-day cap counts each category or each item. loathers.net's wording reads as each category, as the plan does.
- Whether a Crimbo 2026 holiday wanderer or a Lucky! adventure can appear in Noob Cave.
- The KoL wiki (it refuses automated fetches) and OnlyFax's lists.
