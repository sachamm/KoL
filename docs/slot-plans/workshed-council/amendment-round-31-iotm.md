# Amendment round 31: IoTM completionism

**Score: 9.9 / 10.** I approve, with two nits. The six owned worksheds, the two older ones left out, the Choir's three completion rows and recommendation (a) are right, and round 30's fixes are in the plan. Two sentences still read as if round 30 had not happened.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` has 16 entries. Above the Time-Spinner (9104) are 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382), the Mayo Clinic (8260), the snow machine (7082) and the spinning wheel (7140) are below it. `smmOwnership.ash` puts the Asdon voucher in July 2017. The 12-05 state has the box in inventory and the cabinet in storage, as 2.1 says.
- **Choir data.** Monsters 2547 to 2553 are the seven demons. Only the vibrating demon is `NOWISH`, none is `NOCOPY`, and the knife-faced demon's cap is 10,000. Outfit 192, Hellish Leathers, has the tattoo image `cenotat.gif` and four pieces, the face-knife included. `smmIotmTattoos.ash` claims it by itself once `questM02Artist` is finished and a set is held. KoLmafia keeps no lasting Choir setting except the bells, so the Choir has no lasting progress beyond the three rows. loathers.net names no trophy or skill.
- **Other worksheds.** The TakerSpace recipes add nothing lasting beyond the pet rock, the parrot and the two tattoos. The other four have nothing lasting, as 6.1 says.
- **Account, read-only.** The bells read `0000000`, both demon counters are 0, `_workshedItemUsed` is false and `questM02Artist` is `unstarted`. The 12-25 log shows no box use. No Choir setting is set yet.
- **Round 30 dispositions.** All nine are in the plan: `all` for 12396 and 12453, the blank-or-`buy` check, `mcd 0`, 33,000, the #648 comment, 52.6 million, 228,000 / 350,000, the `repeatable` wording and the daily-average basis.
- **Branch.** origin/main has #663 (garden ledger) since the last merge. It touches no workshed, museum or completion code.

| Claim | Plan | Mine (pricegun, read today) |
|---|---|---|
| Box average / latest | 58.5M / 59.0M | 58,499,845 / 58,999,999 |
| Case average / latest | 36.9M / 33M | 36,866,234 / 33,000,000 |
| Cenobite set, latest / average | 5,900 / 11,000 | 5,890 / 10,976 |
| Pet rock average | about 18,000 | 17,994 (latest 100) |

## Findings

1. **Nit: section 6.2, "Set the pause now" and "Before an item on the list is blocked". Two sentences describe the box's and case's pause as `buy`.** Round 30 moved both to `all`. `smmMuseumPolicy.ash` (lines 105 to 110) says `all` means no automatic deposit and no portfolio buying or listing. But 6.2 still says "Also set `smm.IR.keepItem.12453` to 99, so the route never places a case: the pause alone stops buying, not deposits." That repeats the keep set one sentence earlier, and it contradicts the `all` described just before it. The later bullet says "the pause stops buying, and the route's default keep of one stops it placing the single box". Sacha could take the keeps for the main guard, or think `all` is not needed.
   *Fix:* replace the "Also set ... not deposits." sentence with: "The keeps matter only if a pause is lifted or set back to `buy`, which stops buying but not deposits." In the later bullet, replace "the pause stops buying, and the route's default keep of one stops it placing the single box" with "the `all` pause stops buying, deposits and listing, and the keep of one is a second guard".

2. **Nit: section 6.3, vibrating demon. "Or clear its exclusion" invites the `none` that rounds 28 to 30 removed.** Under (b) or (d), follow-up 7 already sets `smm.daily.completionLocketExclude` to the four-demon list, which leaves the vibrating demon out. So there is nothing left to clear. If Sacha reads "clear its exclusion" as clearing the setting, then `completion.fax` may fax the overdressed, abdominous or boozehound demon once OnlyFax lists it. It would do that with only the locket on, without the item drop, the familiar check or Feel Envy that 6.3 requires.
   *Fix:* replace "or clear its exclusion and let `completion.fax` do it" with "or let `completion.fax` do it, since follow-up 7's four-demon setting already leaves it out (never set the exclusion to `none`)".

## Not verified

- Whether the locket accepts the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both untested and tests them first with the free fight.
- Whether the Choir has a lasting unlock that neither KoLmafia's data nor loathers.net shows. The wiki refuses automated fetches.
- Whether the box and the other five worksheds are still where 2.1 says. The last state capture is from 12-05, and #641's live check covers it.
