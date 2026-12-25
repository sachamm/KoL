# Amendment round 21: IoTM completionism

**Score: 9.9 / 10.** I approve with one nit. The six owned worksheds, the two older exclusions and the Choir's three completion rows are right: the Choir opened, all seven demons in the locket or on the refusal list, and the Cenobite Tattoo. Recommendation (a) follows from the goals, and the round 20 fixes are in the plan.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still at `02f3e33b92`. `CampgroundRequest.workshedItems` has 16 entries. Six have item numbers above the Time-Spinner's 9104 (9508, 10335, 10815, 11045, 11687, 12397). The DNA lab (7382) and the Mayo Clinic (8260) are older. #628's scope note and #626 record Sacha's word that neither is owned. Sacha's two exceptions are not on the workshed list. No IoTY is a workshed.
- **Other permanent progress.** In `items.txt`, 12398 to 12413 are the 16 products. The only Choir outfit is Hellish Leathers (192, `cenotat.gif`), made of the mask, harness, chaps and face-knife. The black sunglasses (12414) are untradeable and the case (12453) is tradeable. The Hellish tattoo (12426) and the Grimoires are Crimbo 2026 items. loathers.net (read today) names no Choir tattoo, trophy, skill or zone.
- **Tattoo automation.** `smmTattooOutfits()` reads KoLmafia's `outfits.txt`, so the route can claim the Cenobite Tattoo by itself once `questM02Artist` is finished and all four pieces are held. That supports 6.1's order: claim first, then place.
- **Demons.** In `monsters.txt` (2547 to 2553), only the vibrating demon is `NOWISH`. None is `NOCOPY` or a boss. The drop tables match 3.4, and the case is `c0`.
- **Precedent.** The 11-28 session log shows the three box uses named in 6.4.
- **Account, read-only.** In the 12-24 prefs, the bells read `0000000`, both demon counters are 0, `_workshedItemUsed` is false, `questM02Artist` is unstarted and the Sword targets monster 733. No 12-23 or 12-24 log line names the Choir. The completion script `smmCompletion.ash` has `kSmmCPackages` with only the three 11-28 boxes, so follow-up 6 is still needed.
- **Round 20 dispositions.** All seven are in the plan: the 6.4 milestones rewrite, the net Sword figures, leaving choice 1643 and restoring HP in the test and extra fights, the Peridot, Be Gregarious, and the header.

| Claim | Plan | Mine (pricegun, now) |
|---|---|---|
| Owned / excluded worksheds | 6 / 2 | 6 / 2 |
| Box average / latest | 58.5M / 56–59M | 58,499,845 / 59,000,000 |
| Cenobite set, latest / average | 5,900–7,600 / 11,000 | 5,890–7,555 / 10,976 |
| Pet rock, latest / average | 30,650 / about 18,000 | 30,655 / 17,994 |

## Findings

1. **Nit: section 6.4, Options. "(a) open it now" does not match the timing the plan gives.** The recommendation in the same paragraph says to open the box "on an evening before a morning with someone at the keyboard". Follow-up 6's report row for (a) says the same. "Now" could lead Sacha to open the box days before the block. That would be safe: no script installs, places or sells the opened Choir, `keepItem.12397` is set to 1 when it is opened, and it cannot be traded. But it closes the sale sooner and gains nothing, because the Choir counts as prepared only once it is in inventory, and the demons wait for the block anyway.
   *Fix:* change the option to "(a) open it, by hand, on the evening its locket-block visit is installed (opening earlier gains nothing and closes the sale sooner)". Follow-up 7 already says to open it and then install it.

## Not verified

- Whether the locket accepts the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both untested and checks them first with the free fight.
- Whether the Choir has a trophy or other lasting unlock that neither KoLmafia's data nor loathers.net shows. The wiki refuses automated fetches.
- Whether the box and the two Choir foods are still held today. No file is newer than the 12-24 prefs, and #641 covers the live check.
- Whether the KoLmafia build Tquilla runs already has outfit 192, which the route's tattoo claim needs.
- OnlyFax's current lists of the demons it holds and the ones it is looking for.
