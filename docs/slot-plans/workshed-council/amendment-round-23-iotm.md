# Amendment round 23: IoTM completionism

**Score: 9.9 / 10.** I approve with two nits. The six owned worksheds, the two older exclusions and the Choir's completion rows are right: the Choir opened, the seven demons in the locket or on the refusal list, and the Cenobite Tattoo. Recommendation (a) follows from the goals, and the round 22 fixes are in the plan, apart from one price that was missed in 6.1.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` has 16 entries. Six are numbered above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382), the Mayo Clinic (8260), the warbear six, the snow machine and the spinning wheel are all older. The audit dates the two older IoTMs to 2014 and 2015, as 2.1 does.
- **Choir items and lasting unlocks.** `items.txt` 12396 to 12414 and 12453 match the plan. The opened Choir (12397) is not tradeable. The only Choir outfit is Hellish Leathers (192, `cenotat.gif`): mask, harness, chaps and face-knife. loathers.net, read today, names no trophy, skill, zone, familiar or other lasting progress. It confirms seven demons, the 66 cap, 7 free vibrating demons and the three-a-day food and drink caps. The audit's note on the Mimic DNA bank still holds, so the locket is the only per-monster copier collection.
- **Demons.** `monsters.txt` 2547 to 2553: only the vibrating demon is `NOWISH`. None is `NOCOPY` or a boss, so `smmCMissing` counts all seven as missing.
- **Account, read-only.** The 12-24 prefs still show the bells at `0000000`, both demon counters at 0, `_workshedItemUsed` false and `questM02Artist` unstarted. The 12-25 session log so far names no Choir, box or workshed step. `kSmmCPackages` still lists only the three 11-28 boxes, and it reads inventory only, so follow-up 6's storage and closet reads are needed.
- **Round 22 dispositions.** Seven of eight are fully in the plan: both half-price bases, the HP wording, the morning flag, `smmDTGarboRunFor`, the stop at about 20 fights, `keepItem` 0 for 12404 to 12407 after the tattoo, and the named precedent. Disposition 6 is applied in 3.4 but not in 6.1 (finding 1).

| Claim | Plan | Mine (pricegun, now) |
|---|---|---|
| Owned / excluded worksheds | 6 / 2 | 6 / 2 |
| Box average / latest | 58.5M / 56–59M | 58,499,845 / 58,999,999 |
| Case average / latest (12-25) | 36.9M / 33M in 3.4; 38.6M in 6.1 | 36,866,234 / 33,000,000 |
| Cenobite set, latest / average | 5,900–7,600 / 11,000 | 5,890–7,646 / 10,976 |
| Pet rock, latest / average | 30,650 / about 18,000 | 30,655 / 17,994 |

## Findings

1. **Nit: section 6.1, Black sunglasses row (also follow-up 8 and the amendment sources). The case price is still the 12-23 average.** Round 22's disposition 6 says 3.4 and 6.1 give 36.9 million average and 33 million latest on 12-25. Section 3.4 does. Section 6.1 still says "about 33 to 38.6 million (latest sale and average)", which mixes the 12-25 latest sale with the 12-23 average. Follow-up 8 says "at about 38.6 million", and `amendment-sources.md` lists only the 12-23 figures. Nothing changes: the case fails the 700,000 rule at any of these prices.
   *Fix:* in 6.1, write "at about 33 to 36.9 million (latest sale and average, 12-25)" and "about 30 to 33 million after the discount". In follow-up 8, write "at about 33 to 36.9 million". Add the 12-25 average and latest sale to the price table in `amendment-sources.md`.

2. **Nit: section 10, follow-up 7 (#615), answer (a). It does not carry the timing that round 21 put into 6.4.** It says "open the box and set `smm.IR.keepItem.12397` to 1, install the Choir on an evening that meets the visit conditions". That can be read as opening now. Section 6.4 option (a) and follow-up 6's report row both say to open it on the evening the block visit is installed. The closing paragraph replaces #615's scope with follow-up 7 as written, so this is the text Sacha will act on. Opening early is safe, but it gains nothing and closes the sale sooner.
   *Fix:* "If the answer is (a): on an evening that meets the visit conditions (section 4.1, rule 0, and the timing of 6.4), open the box by hand, set `smm.IR.keepItem.12397` to 1 and install the Choir; the next morning, …".

## Not verified

- Whether the locket accepts the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both untested and checks them first with the free fight.
- Whether the Choir has a lasting unlock that neither KoLmafia's data nor loathers.net shows. The wiki refuses automated fetches.
- Whether the snow machine and spinning wheel were ever IoTMs. Either way they are older than the Time-Spinner, so the exclusion stands.
- Whether the box and the two Choir foods are still held today (#641 covers the live check).
- OnlyFax's current lists of the demons it holds and the ones it is looking for.
