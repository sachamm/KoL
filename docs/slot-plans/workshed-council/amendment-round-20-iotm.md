# Amendment round 20: IoTM completionism

**Score: 9.9 / 10.** I approve with one nit. The six owned worksheds, the two older exclusions, the Choir's three completion rows (opened, seven demons in the locket or on the refusal list, the Cenobite Tattoo) and recommendation (a) all hold. The round 19 fixes are in the plan.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` has 16 entries. Six are numbered above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382) and the Mayo Clinic (8260) are older. The release months in 2.1 match the `Last Available` dates in `modifiers.txt`, and the Time-Spinner's is 2016-09. So "September 2016" in the plan is right. The brief's "October 2016" is wrong.
- **Other permanent progress.** The TakerSpace's hook, tricorn, flag and dinghy are quest items (`q`) that reset on ascension, so the audit's rule leaves them out. Its lasting rows (pet rock, Finery, jolly roger, parrot) are in 6.1. The Asdon, cube, cabinet and train set have no lasting unlock in KoLmafia's data. The Choir's only outfit is Hellish Leathers (outfit 192, `cenotat.gif`, mask, harness, chaps and face-knife), as 6.1 says. The "Hellish tattoo" (12426) and the Grimoires are Crimbo 2026 items, not Choir products. loathers.net (read today) names no Choir trophy, skill or zone.
- **Demons.** `monsters.txt` 2547 to 2553: only the vibrating demon is `NOWISH`, and none is `NOCOPY` or a boss. The overdressed table (three at 10, seven at 5) matches 3.4.
- **Account state, read-only (12-24 prefs and logs).** Bells `0000000`, both demon counters 0, `_workshedItemUsed=false`, `questM02Artist=unstarted`, Sword target 733 (urchin urchin). No 12-23 or 12-24 log line names the Choir. The newest state capture is still 12-05.
- **Scripts.** `kSmmWorkshedAllowed` still lists the Mayo Clinic, and the values-file `owned` map covers only three items. Follow-up 9 fixes both. No script opens a box: the only "boxed" hit outside the package maps is a price table in `smmUnrestricted.ash`. `kSmmCPackages` reads `item_amount` only, so follow-up 6's three-place read is needed.
- **Round 19 dispositions.** All six are in the plan: leaving 1643 and checking `handling_choice()`, the fallback returning the train set, the net labels, the Habitat and VHS checks, keepItem 99, and the timing in 6.4. I checked that the timing rule is right: a Choir install on the evening before test day A uses up day A's change for the return.

| Claim | Plan | Mine (pricegun, now) |
|---|---|---|
| Owned / excluded worksheds | 6 / 2 | 6 / 2 |
| Box average | 58.5M | 58,499,845 |
| Cenobite set, latest / average | 5,900 to 7,600 / 11,000 | 5,890 to 7,574 / 10,976 |
| Pet rock, latest / average | 30,650 / about 18,000 | 30,655 / 17,994 |
| Six wishes and a fax | about 290,000 | 289,876 |
| Milestones from the sale | 29 to 33 | 29.4 to 32.7 |
| Waiting cost a day (38 days) | 8,000 to 17,000 | 7,900 to 15,800 |

## Findings

1. **Nit: header, amendment line. The list of changed sections is incomplete.** It says the amendment "adds sections 2.1 and 3.4, rewrites 6.3 and 6.4, and adds Choir rows to sections 1, 2, 3, 4, 7, 8, 9 and 10". Against `origin/main` it also changes 6.1 (the Cenobite, seven-demons and sunglasses rows, and the follow-up questions) and 6.2 (two copies of each Choir product instead of one, the pauses and the keepItem settings). The old 3.4 Horizon is now 3.5. A reader using the header to find what changed would miss two Museum and completion sections.
   *Fix:* replace that sentence with: "The amendment adds sections 2.1 and 3.4 (the old 3.4 Horizon is now 3.5), rewrites 6.3 and 6.4, changes the Choir rows of 6.1 and 6.2, and adds Choir rows to sections 1, 2, 3, 4, 7, 8, 9 and 10."

## Not verified

- Whether the locket takes the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both untested and tests them with the free fight first.
- Whether the Choir has a trophy or other lasting unlock that neither KoLmafia's data nor loathers.net shows. The wiki refuses automated fetches.
- Whether the box and the two Choir foods are still held today (#641).
- Whether outfit tattoos need the Artist quest done in this ascension. The plan checks the quest log first, which covers both cases.
- OnlyFax's lists of the demons it has and is looking for.
