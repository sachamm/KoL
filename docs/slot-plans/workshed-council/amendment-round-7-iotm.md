# Amendment round 7: IoTM completionism

**Score: 9.8 / 10.** I approve after one minor fix. The owned list, the completion items for each workshed, the seven demons and recommendation (a) are right, and every round 6 disposition is in the plan. One gap is left: the completion report's list of boxed IoTMs does not include the Choir box, and no follow-up adds it.

## What I checked

- **Ownership range.** KoLmafia `main` is at `02f3e33b92` (12-24). `CampgroundRequest.workshedItems` has 16 entries. Six are numbered above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The warbear appliances (6964 to 7037), the snow machine (7082), the spinning wheel (7140), the DNA lab (7382) and the Mayo Clinic (8260) are all older. #626 records that the DNA lab and the Mayo Clinic are not owned, and names the Horsery and the Laughing Stock as the exceptions.
- **Locations.** On 12-24 the prefs show bells `0000000`, both demon counters at 0, `_workshedItemUsed=false` and `questM02Artist=unstarted`. No session log uses the box. The only "Hell's Bell Choir" lines are KoLmafia's data updates.
- **Demons.** `monsters.txt` 2547 to 2553 holds exactly seven cenobite demons. Only the vibrating demon is `NOWISH`, and none is `NOCOPY`. No other Choir monster exists. KoLmafia has no special code for opening the box (search: `HELLS_BELL_CHOIR` appears only in ItemPool, CampgroundRequest, HellsBellsCommand and tests), so the box gives only the Choir.
- **Permanent unlocks.** `outfits.txt` 192 (Hellish Leathers, `cenotat.gif`) is mask, harness, chaps and face-knife. `smmIotmTattoos.ash` reads that file and claims the tattoo through the Artist once the quest is finished, so nothing new is needed there. Items 12398 to 12414 and 12453 teach no skill. Item 12426 (Hellish tattoo) is from Crimbo, as the source paper says.
- **Commands.** `HellsBellsCommand` accepts `hellsbells familiar vibrating` and `hellsbells none`, and refuses unless the Choir is installed, as section 4.3 says.
- **Round 6 dispositions 1 to 16:** all applied (3.4 *Later visits*, the 7,500 HP cap, follow-up 9's keeper list, `try`/`finally`, the second refresh, `keepItem.12453`, #649, rule 0's third-block question, and the exceptions in the header, 2.1 and 6.4).

| Claim | Plan | Mine (pricegun, 12-25) |
|---|---|---|
| Owned workshed IoTMs / missing demons | 6 / 7 | 6 / 7 |
| Box average / latest | 58.5M | 58,499,845 / 59.0M |
| Cenobite set, latest / average | 5,900 to 7,600 / 11,100 | 5,895 to 7,560 / 11,038 |
| Precedent boxes | 60 to 103M | 60.0M / 85.0M / 103.5M |
| Opening vs wishes | 62,000 vs 290,000 | 30,000 + 22,000 + 10,000; 6 x 47,546 + 4,600 = 289,876 |

## Findings

1. **Minor: section 10 (follow-ups 6 and 10). `completion.read` does not report the boxed Choir as unopened.** `smmCompletion.ash` line 601 sets `kSmmCPackages` to the three boxes opened on 11-28 only. The checklist's "still packaged" row (line 1540) therefore never names the boxed Hell's Bell Choir. #641 will report where the box is, but as a location, not as a completion gap. Under (b) or (c) the report would show the Choir as complete. The row's present advice, "use it by hand", would also be wrong while the decision is open.
   *Fix:* add to follow-up 6: "Add `boxed Hell's Bell Choir` to `kSmmCPackages`. While #615 is open, its row says 'Sacha's decision (#615): do not open'. Under (b) it says 'kept boxed, recorded exception'. It reads only `item_amount`, so it is no rank lookup (section 6.2)."

2. **Nit: section 4.1 rule 0. The vibrating demon cannot be wished for.** A demon still missing after two blocks goes to Sacha as "a third Choir morning ... or one wish (about 50,000)". The vibrating demon is `NOWISH` (section 6.3), so for that demon the second choice cannot be used.
   *Fix:* "or one wish (about 50,000; for the vibrating demon, the fax of section 6.3)".

## Not verified

- Whether the locket accepts the demons, and whether every encounter in a one-monster zone becomes the demon. Both are labelled untested, and the block tests them first.
- The Time-Spinner's month. The plan and the audit say September 2016, and this brief says October. Either way the same items are in range.
- That OnlyFax lists the vibrating demon and no other demon. The wiki and the bot were not checked.
- Whether the box is still in inventory today. The plan asks for a live check (#641).
