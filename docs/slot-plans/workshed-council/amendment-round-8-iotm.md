# Amendment round 8: IoTM completionism

**Score: 9.8 / 10.** I approve after one minor fix. The owned list, what each workshed needs, the seven demons, the Cenobite Tattoo and recommendation (a) are right, and every round 7 disposition is in the plan. The gap is outside the document: the decision issue Sacha will answer, #615, still gives the old recommendation and an install method the amended plan calls unsafe.

## What I checked

- **Ownership range.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` has 16 entries. In `items.txt`, six are above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382) and Mayo Clinic (8260) are older. Sacha's #626 comment of 12-24 says both "are not owned", so 2.1 and follow-up 6 are right.
- **Locations.** The 12-05 capture holds one each of the Asdon keyfob, cube, train set and boxed Choir in inventory and the cabinet in storage. The "packaged" entries further down that file are the restrictions catalogue, not holdings. Prefs on 12-24: bells `0000000`, both demon counters 0, `questM02Artist=unstarted`. No session log uses the box.
- **Demons.** `monsters.txt` lines 2239 to 2245 hold the seven demons (2547 to 2553). Only the vibrating demon is `NOWISH`, and none is `NOCOPY`. `FightRequest` reads "warm light" (it then calls `rememberMonster`) and "too painful". `get_locket_monsters()` returns that in-memory set, so the block's check works.
- **Permanent progress.** In `outfits.txt`, Hellish Leathers (192, `cenotat.gif`) is the four pieces the plan names, and Fancy Finery (172) the three. The TakerSpace's 18 recipes include no other tattoo, familiar or skill beyond those in 6.1. `smmWorksheds.ash` already pulls a workshed from storage (`take_storage`), so a cabinet in Hagnk's counts as prepared.
- **Round 7 dispositions 1 to 13:** all applied (rule 2's gap wording, sizing the measured morning, maximum item drop, rule 0's fax, `is_banished`, the `finally`, the locket text, the second `hellsbells none`, the locket report, two copies, *Appliances*, 15 to 31 copies, `kSmmCPackages`).

| Claim | Plan | Mine |
|---|---|---|
| Owned workshed IoTMs / older ones excluded | 6 / 2 | 6 / 2 |
| Missing demons / wishable | 7 / 6 | 7 / 6 |
| Box in the 12-05 capture | 1, inventory | 1, inventory |
| Follow-up issues 641, 646 to 649 | open | open |

## Findings

1. **Minor: section 10 (follow-ups 6 and 7) and the hand-off. The issues still carry the pre-amendment text.** The body of #615 says "Recommendation: keep it boxed until then. Look up a measured black sunglasses drop rate first." Its scope for answer (a) is the old method: install before the last 30 to 35 Barf fights and set the left bells to the most common tourist. Section 4.3 now says that a Choir with its bells on at Barf can cost up to about 304,000. #614's body still lists the fax and wishes without "only if the box stays shut", and has no `kSmmCPackages` step. #628's scope item 4 asks for the result to be folded into #615's decision, and nothing in the plan or the dispositions records doing it. Sacha will answer from #615, so its body should match 6.4.
   *Fix:* add to section 10, after the list: "When this amendment merges, replace the scopes of #614 and #615 with follow-ups 6 and 7 as written here (recommendation (a), the morning block of section 3.4, the silencing of section 4.1), and comment on #615 that the earlier recommendation is withdrawn."

2. **Nit: follow-up 10. KoLmafia now saves the locket list.** Commit `2c463d7e19` (r29559, 12-24, #4079) adds `locketMonstersKnown`. It is written whenever the reminisce page is read or a "warm light" is seen, and it lasts across sessions. The local client is r29557, so it does not have it yet. Today `completion.read` prints "could not be read" unless the reminisce page has been opened in that session.
   *Fix:* add to follow-up 10: "After KoLmafia is updated to r29559 or later, the locket report and the refusal check may read `locketMonstersKnown` as the saved locket list; until then use `get_locket_monsters()`."

## Not verified

- Whether the locket accepts the demons, and whether every Noob Cave encounter becomes the demon. Both are labelled untested, and the block tests them first.
- The Time-Spinner's month: the plan and the audit say September 2016, and this brief says October. The item-number cut-off gives the same six worksheds either way.
- That outfit tattoos are claimed from the Artist with the pieces held, not worn. The plan relies on `smmIotmTattoos.ash`, which I did not test.
- Whether the box and the two Choir foods are still held today (#641 checks).
