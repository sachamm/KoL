# Amendment round 9: IoTM completionism

**Score: 9.9 / 10.** I approve, with one nit. The owned list, the two excluded older worksheds, what "maximally unlocked and prepared" needs for each workshed, the seven demons, the Cenobite Tattoo and recommendation (a) are all right. Every round 8 disposition is in the plan.

## What I checked

- **Ownership range.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` has 16 entries. In `items.txt`, six of them are numbered above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382) and the Mayo Clinic (8260) are older. The only other later number is the replica DNA lab (11225), a Legacy of Loathing item that is not on the list.
- **Time-Spinner month.** A web search finds the wiki's page for the Dear Past Self Package, which calls it the September 2016 Item of the Month, announced on 2016-08-31. So the plan and the audit are right to say September. My brief said October, and that is wrong. Round 8 left this unverified. The item-number cut-off gives the same six worksheds either way.
- **Locations.** The 12-05 capture holds one each of the Asdon keyfob, the pizza cube, the train set and the boxed Choir in inventory, the cabinet in storage, and the TakerSpace installed. The Mayo Clinic and the DNA lab appear only in the restrictions catalogue, not in the holdings. Prefs on 12-24 show bells `0000000`, both demon counters at 0, `questM02Artist=unstarted` and the bunny in the ice house. The session logs show no use of the box. Every matching line is a data-file update.
- **Permanent progress.** None of the 18 TakerSpace recipes adds a familiar or tattoo beyond the ones in 6.1. The pirate dinghy is a per-run convenience. `HellsBellChoirManager` and `defaults.txt` show no Choir progression beyond the bells. Hellish Leathers (outfit 192, `cenotat.gif`) is the four pieces the plan names. Items 12398 to 12414 and 12453 are the Choir's 16 products, the sunglasses and the case. Items 12415 to 12452, which include the Hellish tattoo, belong to Crimbo. The audit says the locket is the only per-monster copier collection, because the Mimic DNA bank is shared by all players. `LocketManager` has no rule for which monsters the locket accepts, so "untested" is the right label.
- **Prices (pricegun, 12-25).** Box 58.50 million. Case 38.59 million. Precedent boxes 103.5, 85.0 and 60.0 million, which matches "60 to 103 million". Cenobite set 5,895 to 7,563 at the latest sales and 11,038 at the averages. Pet rock: average 17,994, recent sales 30,655, so the price cap still refuses it.
- **Round 8 dispositions 1 to 12.** All are applied: the extra overdressed fights, "by hand", OnlyFax, +250%, the retry, `unread`, the wanderer's Feel Envy, the first repeats, the box row wording, keep-and-list, the hand-off paragraph in section 10 and `locketMonstersKnown`.

| Claim | Plan | Mine |
|---|---|---|
| Owned workshed IoTMs / older ones excluded | 6 / 2 | 6 / 2 |
| Time-Spinner month | September 2016 | September 2016 |
| Missing demons / wishable / `NOCOPY` | 7 / 6 / 0 | 7 / 6 / 0 |
| Box / case average | 58.5M / 38.6M | 58.50M / 38.59M |
| Choir permanent rows | opened, 7 in the locket, Cenobite Tattoo | the same |

## Findings

1. **Nit: section 3.4, *Extra overdressed fights*.** The condition is "if all seven fights behaved as section 2 expects (each a demon, each a paid turn, the locket's line read)". But section 2 expects the vibrating demon to be a free fight. Read literally, the free test fight fails the condition, so the extra fights would never run. Section 9 already handles the opposite case ("Free paid demons: revalue").
   *Fix:* "(each a demon, each but the vibrating demon a paid turn, the locket's line read)".

## Not verified

- Whether the locket accepts the demons, and whether every encounter in Noob Cave becomes the demon. Both are labelled untested, and the block tests them first.
- That outfit tattoos need the Artist quest done since the last ascension, and that the pieces are worn to claim one. The plan relies on `smmIotmTattoos.ash`, which wears the outfit. The wiki refuses automated fetches.
- Whether the box and the 12-06 and 12-10 Choir foods are still held today (#641 checks this).
- The box prices of the precedent on 11-28 itself. Pricegun keeps only the latest 20 sales.
