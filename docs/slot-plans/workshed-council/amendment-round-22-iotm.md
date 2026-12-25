# Amendment round 22: IoTM completionism

**Score: 9.9 / 10.** I approve with one nit. The six owned worksheds, the two older exclusions and the Choir's three completion rows are right: the Choir opened, the seven demons in the locket or on the refusal list, and the Cenobite Tattoo. Recommendation (a) follows from the goals, and the round 21 fixes are in the plan.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` has 16 entries. Only six are numbered above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The warbear six, the snow machine (7082), the spinning wheel (7140), the DNA lab (7382) and the Mayo Clinic (8260) are all older. The replica DNA lab (11225) is a quest item and not on the list.
- **Locations.** The 12-05 state capture has the keyfob, pizza cube, train set and box in inventory, the cabinet in storage and the TakerSpace installed, as 2.1 says. The 12-24 prefs still show the bells at `0000000`, both demon counters at 0 and `_workshedItemUsed` false. The new 12-25 session log names no Choir, box or workshed step.
- **Lasting unlocks.** KoLmafia's `defaults.txt` has only three Choir settings (the bells and two daily counters), so it tracks no lasting Choir progress. The only Choir outfit is Hellish Leathers (192, `cenotat.gif`): mask, harness, chaps and face-knife, as 6.1 says. loathers.net, read today, names no Choir trophy, skill, zone or tattoo. The audit records the locket as the only per-monster copier collection. No completion script wishes for a locket monster, so clearing follow-up 10's exclusion under (b) or (d) cannot spend a wish without Sacha.
- **Demons.** In `monsters.txt` (2547 to 2553), only the vibrating demon is `NOWISH`. None is `NOCOPY` or a boss, so `smmCMissing` counts all seven as missing until they are in the locket or on the refusal list.
- **Precedent.** The 11-28 log shows `use 1` of the seal-clubbing club loot box, the meat shield toddler and the stocking full of bones.
- **Round 21 dispositions.** All eight are in the plan, including option (a)'s timing, `keepItem.12396`, the adventuring-script rule and the `smmPreAdventure.ash` bells check.

| Claim | Plan | Mine (pricegun, now) |
|---|---|---|
| Owned / excluded worksheds | 6 / 2 | 6 / 2 |
| Box average / latest | 58.5M / 56–59M | 58,499,845 / 58,999,999 |
| Cenobite set, latest / average | 5,900–7,600 / 11,000 | 5,890–7,558 / 10,976 |
| Pet rock, latest / average | 30,650 / about 18,000 | 30,655 / 17,994 |
| Precedent boxes | about 60 to 103M | 60.0M, 85.0M, 103.5M |

## Findings

1. **Nit: section 6.4, Precedent. "three boxed IoTMs" is loose, and the items are not named.** Two of the three were familiar hatchlings (the stocking full of bones and the meat shield toddler). The third was the seal-clubbing club loot box. All three are the tradeable packaged forms of IoTMs, so the precedent stands. Naming them lets Sacha check it.
   *Fix:* replace "Sacha opened three boxed IoTMs on 2026-11-28" with "Sacha used three packaged IoTMs on 2026-11-28 (the seal-clubbing club loot box and the stocking full of bones and meat shield toddler hatchlings)".

## Not verified

- Whether the locket accepts the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both untested and checks them first with the free fight.
- Whether the Choir has a lasting unlock that neither KoLmafia's data nor loathers.net shows. The wiki refuses automated fetches.
- Whether the box and the two Choir foods are still held today (#641 covers the live check).
- Whether outfit tattoos need the Artist quest done in this ascension. The plan checks the quest log first, which covers both cases.
- OnlyFax's current lists of the demons it holds and the ones it is looking for.
