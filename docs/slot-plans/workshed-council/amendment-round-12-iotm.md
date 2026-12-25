# Amendment round 12: IoTM completionism

**Score: 9.9 / 10.** I approve, with one nit. The owned list, the two older worksheds left out, what each workshed needs to be fully prepared, the seven demons, the Cenobite Tattoo and recommendation (a) are right. All ten round 11 dispositions are in the plan, and one of them was pasted with a repeated phrase.

## What I checked

- **Ownership range.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` has 16 entries. In `items.txt`, six are numbered above the Time-Spinner (9104): 9508 (the keyfob on its ring, the only keyfob item), 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382) and Mayo Clinic (8260) are older. My brief says October 2016 for the Time-Spinner. The plan says September, from amendment disposition 20. No workshed falls between the two, so nothing changes.
- **Tradeability.** The box (12396) and the case (12453) carry `t`. The opened Choir (12397) and the sunglasses (12414) do not. So "opening cannot be undone" holds.
- **Demons.** `monsters.txt` 2547 to 2553 hold exactly seven Choir demons. Only the vibrating demon is `NOWISH`, and none is `NOCOPY` or a boss. The monsters from 2554 on are Crimbo's Hell monsters, not the Choir's.
- **Outfit and tattoo.** Hellish Leathers (outfit 192, `cenotat.gif`) is the mask, harness, chaps and face-knife. `smmIotmTattoos.ash` claims an outfit tattoo only once `questM02Artist` is `finished` and every piece is held. So keeping one of each piece out of the case (3.4 *Finish*, 6.2) is needed. Item 12426, "Hellish tattoo", is a Crimbo item and not this tattoo.
- **Other permanent progress.** loathers.net lists only bells, demons, the outfit bonus and the sunglasses. The +6 familiar experience from the outfit and the 66-power pieces for the prismatic beret are both daily use. The audit leaves out familiar weight (Sacha's ruling) and lists the beret as daily use only. Follow-up 10 puts the #615 exclusion in `smmCFaxCandidates`, not in `smmCMissing`. So the locket report keeps listing the seven demons while the exclusion stands.
- **State, read-only.** Prefs: bells `0000000`, both demon counters 0, `_workshedItemUsed=false`, `questM02Artist=unstarted`. No Choir pause or keep is set yet. The session logs show no use of the box. They show one Manhabbadon and one Sheolive bread acquired.
- **Prices (pricegun, read now).**

| Claim | Plan | Mine |
|---|---|---|
| Owned workshed IoTMs / older ones left out | 6 / 2 | 6 / 2 |
| Missing demons / wishable / `NOCOPY` | 7 / 6 / 0 | 7 / 6 / 0 |
| Box average; sales 12-22 to 12-24 | 58.5M; 13 at 56–59M | 58.50M; 13 at 56.0–59.0M |
| Precedent boxes now | 60–103M | 60.0M, 85.0M, 103.5M |
| Cenobite set, latest sales / averages | 5,900–7,600 / 11,100 | 5,900–7,570 / 11,040 |
| Pet rock, recent sales | 30,650 | 30,650–30,655 (plus one 100-Meat sale on 12-24) |

- **Round 11 dispositions.** I1 is in item 7 and in 6.4 ("if the locket takes them"). I2 is in 6.4 ("Opening spends no Meat and no turn"). Mu2 is in follow-up 1, with the slip below. Mu3 is in 6.2 ("unless the extra fights ran"). E1, K1, K2, M1 and M2 are in 3.4 and follow-ups 8 and 9.

The box's daily average fell from about 75 million (12-11) to about 57 million (12-21 onward). The precedent boxes are dearer a year on. Both fit 6.4's "sell not before 2027-01-31".

## Findings

1. **Nit: follow-up 1.** Applying round 11 Mu2 left a repeated phrase: "`smm.IR.keepItem.12396` set to 1, as in 6.2, as in 6.2."
   *Fix:* "...and `smm.IR.keepItem.12396` set to 1, as in 6.2."

## Not verified

- Whether the locket takes the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both as untested, and the free vibrating fight tests them first.
- Whether the outfit tattoo needs the Artist quest finished in this ascension or only once. KoLmafia resets `questM02Artist` on ascension, and the wiki refuses automated fetches.
- Whether any Choir trophy exists. `completion.read` reads the trophy pages, so a live run would show one.
- The Time-Spinner's release month (above).
- Whether the box and the two Choir foods are still held today. #641 adds that check.
