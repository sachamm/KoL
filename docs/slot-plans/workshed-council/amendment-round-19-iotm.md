# Amendment round 19: IoTM completionism

**Score: 9.9 / 10.** I approve with one nit. The owned list, the Choir's completion rows (opened, seven demons in the locket or on the refusal list, the Cenobite Tattoo) and recommendation (a) are right. All three round 18 IoTM findings are in the plan.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` has 16 entries. Six are numbered above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382) and the Mayo Clinic (8260) are older. #628 records Sacha's correction that neither is owned. "September 2016" matches the audit's Mr. Store reading.
- **Locations, read-only.** The 12-05 capture has the keyfob, cube, train set and boxed Choir in inventory, the cabinet in Hagnk's, and the TakerSpace installed. No log after 12-02 names the box. Manhabbadon (12-06) and Sheolive bread (12-10) were acquired, and no log line uses or sells them. On 12-24: bells `0000000`, both demon counters 0, `_workshedItemUsed=false`, `questM02Artist=unstarted`.
- **Familiars.** The Profane Parrot is owned. The Golden Pet Rock is not, and 29 hatchlings are in the case. Section 6.1 matches.
- **Demons.** `monsters.txt` 2547 to 2553: all are phylum demon, only the vibrating demon is `NOWISH`, and none is `NOCOPY` or a boss. `FightRequest` reads "warm light", "already a photo" and "too painful", and `get_locket_monsters()` reads LocketManager's list. Section 3.4's checks are sound.
- **Other copier collections.** The audit finds the locket is the only per-monster copier, and the Mimic DNA bank is shared by all players. I found nothing that contradicts this. loathers.net (read today) names no Choir trophy, skill or other permanent unlock. It does say the 66-power outfit pieces widen the Prismatic Beret's busking seeds. The route's default keep of three equipment already keeps those pieces held, so nothing needs changing.
- **Box reasoning.** The 11-28 precedent is in the audit (three boxes opened). The opened Choir (12397) is untradeable. Opening costs no Meat or turn.
- **Round 18 dispositions.** All applied: the Sword check covers every wished, faxed or locket demon fight in 6.3; 6.4 calls the goods "the cheaper and surer route"; the Cenobite row buys only if the wish fails or the cast is missed.

| Claim | Plan | Mine (pricegun, now) |
|---|---|---|
| Owned / excluded workshed IoTMs | 6 / 2 | 6 / 2 |
| Box sales 12-22 to 12-24 | 13, 56M to 59M | 13, 56.0M to 59.0M |
| Box average | 58.5M | 58,499,845 |
| Six wishes and a fax | about 290,000 | 289,876 |
| Cenobite set, latest / average | 5,900 to 7,600 / 11,000 | 5,900 to 7,566 / 11,092 |

## Findings

1. **Nit: section 6.4 (recommendation) and section 4.1 rule 0. The block's timing during the labyrinth is not stated.** Rule 0 applies "from the end of the labyrinth" (4.1 heading). If Sacha answers (a) now, 6.4 says to install "that evening if the visit conditions of section 4.1 hold". Section 1 puts the first Crimbo test "before anything else that uses the slot". But nothing places the block against a successful test's repeats (until 12-30), or against the Asdon load that section 1 item 4 puts on "the last evening before ordinary days". A block installed the evening before a test's day A uses day A's change for the train set's return, so the test slips a day. A block on that last evening pushes the Asdon load onto Barf days.
   *Fix:* in 6.4, after "...if the visit conditions of section 4.1 hold (rule 0)," add: "and, until the labyrinth closes, the evening is neither the day before a Crimbo test day nor the last evening before ordinary days, which the Asdon load keeps (section 1)."

## Not verified

- Whether the locket accepts the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both untested.
- Whether the Choir has a trophy or other lasting unlock outside KoLmafia's data and loathers.net. The wiki refuses automated fetches.
- Whether the box and the two Choir foods are still held today (#641).
- Whether the Artist quest must be finished in the current ascension before an outfit tattoo can be claimed. The plan checks the quest log first, which covers either case.
