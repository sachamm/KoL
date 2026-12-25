# Amendment round 5: IoTM completionism

**Score: 9.8 / 10.** I approve after one minor fix. The owned list, the completion items and recommendation (a) are right, and the round 4 dispositions are in the plan. One gap is left: the completion report hides demons that are only presumed refused, so the test block that waits for Sacha's yes would never be asked about.

## What I checked

- **Ownership range.** KoLmafia `main` is still at `02f3e33b92`. `CampgroundRequest.workshedItems` has 16 entries. Six are numbered above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382) and the Mayo Clinic (8260) are older, and both are tradeable, so only the Museum could ever want them. My brief and the memory note say the Time-Spinner came out in October 2016. A web search (the wiki's package page and its History of Loathing 2016 page, as search snippets) says September 2016, which is what the plan says. The plan is right.
- **Exceptions to the statement.** #626 lists two items Sacha does not own: the Horsery and the Portable Laughing Stock. Neither is a workshed, so section 2.1 is not affected. Each of the six worksheds is also shown by the files, so the list does not rest on the date range alone.
- **Locations.** The latest session log is from 12-24. No log touches the box. The prefs read: bells `0000000`, both demon counters 0, `_workshedItemUsed=false`, `questM02Artist=unstarted`. `items.txt` marks the box tradeable and the Choir not tradeable.
- **Completion items.** The only workshed outfits are Hellish Leathers (`outfits.txt` 192: mask, harness, chaps, face-knife) and Governor's Daughter's Fancy Finery (172). The other TakerSpace goods that could look permanent are quest items (`q`: dinghy, hook, tricorn, flag), and quest items reset on ascension. `classskills.txt` has no Choir skill. `smmIotmTattoos.ash` claims outfit tattoos only once `questM02Artist` is finished. In `monsters.txt` (2547 to 2553), none of the demons is `NOCOPY` and only the vibrating demon is `NOWISH`. The locket is still the only per-monster copier collection (audit, line 170).
- **Box figures (pricegun, 12-24/25).**

| Claim | Plan | Mine |
|---|---|---|
| Owned workshed IoTMs / missing demons | 6 / 7 | 6 / 7 |
| Box average | 58.5M | 58,499,845 |
| Precedent boxes (bones, club, toddler) | 60M to 103M | 60.0M, 85.0M, 103.5M |
| Cenobite set, latest sales | 5,900 to 7,600 | 5,900 to 7,565 |

## Findings

1. **Minor, follow-up 10 and section 4.1 rule 0: demons that are only presumed refused drop out of the report for good.** Follow-up 10 puts the presumed refusals on the list "marked as such". It then says that `smmCMissing` and `smmCFaxCandidates` "leave those monsters out for good, so neither the report nor `completion.fax` counts them again". Rule 0 says that "a block to test them waits for Sacha's yes". The report is the only place Sacha would see that question. If it hides the three demons, the completion state reads as finished while three monsters that may be copyable are untested. The goal asks for every copyable monster, and a presumption has not shown that these three are not copyable.
   *Fix:* in follow-up 10, replace "leave those monsters out for good, so neither the report nor `completion.fax` counts them again" with "leave confirmed refusals out for good. `smmCFaxCandidates` and rule 0 also skip presumed refusals, but `smmCMissing` lists them on a line of their own ('presumed not copyable, untested: a test needs one Choir morning, about 13,800 of turns plus about 32,000 for the visit, and Sacha's yes'). A tested refusal then replaces the mark."

2. **Nit, section 6.2 (the Choir bullet): "one of each food, drink and accessory" includes the face-knife.** The block's Feel Envy gives one face-knife. If it is placed, the outfit is incomplete and the Cenobite Tattoo is blocked. The next sentence makes the exception, but someone following the instruction step by step reads the first sentence first.
   *Fix:* "place one of each food and drink, and of each accessory except the face-knife, by hand".

3. **Nit, section 2.1: the live check has an issue now.** The text says locations "must be confirmed live before any step". #641 (open) adds that check to `completion.read`.
   *Fix:* append "(#641 adds this check to `completion.read`)".

## Not verified

- Whether the locket accepts the demons, and whether every encounter in a one-monster zone becomes the demon. Both are labelled untested, and the block tests them first.
- Whether opening the box gives anything besides the Choir. The wiki refuses automated fetches.
- The Time-Spinner's month, from the page itself. I saw only search snippets of the wiki and of Reddit.
