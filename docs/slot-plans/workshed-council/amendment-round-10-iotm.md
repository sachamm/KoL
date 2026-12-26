# Amendment round 10: IoTM completionism

**Score: 9.8 / 10.** I approve after one minor fix. The owned list, the two older worksheds left out, what each workshed needs to be fully prepared, the seven demons, the Cenobite Tattoo and recommendation (a) are all right, and every round 9 disposition is in the plan. The gap is that follow-up 7 starts section 6.3 under option (c), which the rest of the plan rules out.

## What I checked

- **Ownership range.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` has the 16 entries the plan names. Six are numbered above the Time-Spinner (9104) in `items.txt`: 9508, 10335, 10815, 11045, 11687 and 12397. The opened Choir has no `t` flag, so it cannot be traded, and the box can.
- **Locations.** The 12-05 capture holds one each of the Asdon keyfob, cube, train set and boxed Choir in inventory, the cabinet in storage, and the TakerSpace installed. There is no DNA lab and no Mayo Clinic. Prefs today: bells `0000000`, both demon counters 0, `questM02Artist=unstarted`, the bunny in the ice house, target `model train set`. Feel Envy is known.
- **Demons and outfit.** `monsters.txt` 2239 to 2245: only the vibrating demon is `NOWISH`, and none is `NOCOPY` or a boss. Hellish Leathers (192, `cenotat.gif`) is the four pieces the plan names. `smmIotmTattoos.ash` claims outfit tattoos only once `questM02Artist` is `finished`.
- **Prices (pricegun, read now).** Box average 58.50 million. The 13 sales from 12-22 to 12-24 ran 56.0 to 59.0 million, which matches the plan. (The source paper says 57 to 59 million.) Case average 38.59 million, 21 sales. Pet rock: recent sales 30,655, average 17,994.
- **Round 9 dispositions 1 to 15.** All are in the plan, including the stop rule, idle Feel Envy casts, "already a photo", the free vibrating demon, the fallback and the case listing.
- **`completion.fax` code** (`smmCompletion.ash` 2473 to 2600) as it stands after #166.

| Claim | Plan | Mine |
|---|---|---|
| Owned workshed IoTMs / older ones left out | 6 / 2 | 6 / 2 |
| Missing demons / wishable / `NOCOPY` | 7 / 6 / 0 | 7 / 6 / 0 |
| Box sales 12-22 to 12-24 | 13, 56 to 59M | 13, 56.0 to 59.0M |
| Choir completion rows | opened, 7 in the locket, Cenobite Tattoo | the same |

## Findings

1. **Minor: follow-up 7 and section 6.4 (option (c)).** Follow-up 7 ends "Any other answer: section 6.3, through follow-up 6." Option (c) is one of those answers. But section 6.3 says that "while the box decision is open, nothing here goes ahead", and (c) only puts the decision off. The plan's own cost of waiting under (c), 0.3 to 0.6 million, is mostly lost overdressed repeats. That assumes no wishes are made. Read literally, answer (c) would spend about 290,000 on six wishes and a fax that opening on 2027-01-31 would waste. Under (d), 6.4 says to sell "and then do section 6.3", while follow-up 7 says to start now.
   *Fix:* in follow-up 7, write "Answer (b) or (d): section 6.3 from the answer, through follow-up 6 (under (d) only the sale waits for 2027-01-31). Answer (c): nothing in section 6.3 until Sacha answers again on 2027-01-31." In 6.4 (d), write "and do section 6.3 in full from the answer".

2. **Nit: section 6.3, vibrating demon.** The plan says to answer no to `completion.fax` "because `smmdaily` may then skip the fight and garbo sends the photocopy back". That reason dates from before #166 (`7e91d401`, 12-24). Now `completion.fax` runs before garbo and fights the photocopy as soon as it arrives (`smmCFaxChange` calls `smmCFaxFight`). It also fights a held photocopy of a monster the locket lacks. While the box decision is open, answering no is still right, because opening makes the fax unnecessary.
   *Fix:* "answer no there while #615 is open, because opening the box makes this fax unnecessary. Under (b) or (d), fetch and fight it by hand as below, or clear its exclusion and let `completion.fax` do it, which since #166 fights the copy at once before garbo."

3. **Nit: section 6.1, the second question for Sacha.** It bundles "the Artist quest and one garment, about 45,000 to 81,000". If the box is opened, the quest alone (about 32,000 to 69,000) frees two tattoos: the Cenobite Tattoo (the Choir's last completion row) and the Scorched Skeleton Suit. The garment (about 12,500 by zapping) only adds the Finery. A no to the bundle would also block the Choir's tattoo.
   *Fix:* "The Artist quest, about 32,000 to 69,000: it frees the Scorched Skeleton Suit tattoo and the Cenobite Tattoo. Then, separately, one garment (about 12,500) for the Finery tattoo."

## Not verified

- Whether the locket accepts the demons, and whether every Noob Cave encounter becomes the demon. Both are labelled untested, and the block tests them first.
- Whether outfit tattoos need the outfit worn or only held. `smmIotmTattoos.ash` wears it, and the wiki refuses automated fetches.
- Whether the box and the 12-06 and 12-10 Choir foods are still held today (#641 checks this).
