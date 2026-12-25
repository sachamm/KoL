# Amendment round 32: IoTM completionism

**Score: 9.8 / 10.** I approve after one minor fix. The owned worksheds, the two older ones left out, the Choir's three completion rows and recommendation (a) are still right, and round 31's fixes are in. But origin/main has merged #664 (follow-up 3, #611) since the branch's last merge, and several sentences now describe code that has changed.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` has 16 entries. Above the Time-Spinner (9104) are only 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382), the Mayo Clinic (8260), the snow machine (7082) and the spinning wheel (7140) are below it. This matches 2.1, `amendment-sources.md` and `smmOwnership.ash`.
- **Choir data.** Monsters 2547 to 2553 are the seven demons. Only the vibrating demon is `NOWISH`, and none is `NOCOPY`. The attentive demon's case is a conditional drop with no rate (`c0`). Outfit 192, Hellish Leathers, has four pieces, the face-knife included. 6.1, 6.3 and 3.4 match.
- **Other worksheds.** No TakerSpace product is part of an outfit except the Finery pieces from the garment. The other four worksheds have nothing lasting. No workshed teaches a skill or keeps a monster collection, so the locket is the only copier involved.
- **Account, read-only.** The bells read `0000000`. Both demon counters are 0, `_workshedItemUsed` is false and `questM02Artist` is `unstarted`. The 12-25 log shows no box use and no workshed change.
- **Round 31 dispositions.** All ten are in the plan. I confirmed in `dc.ash` that the `dc` commands ignore `museumPause` (it appears only in a help line), so the keeps as a second guard are right.
- **origin/main.** `git fetch` shows #664 merged after the branch's last merge. On main, `kSmmWorkshedAllowed` is the five owned worksheds other than the Choir. The Mayo Clinic is gone, the values-file `owned` map counts storage, and 1455, 1485 and 1537 are walk-away choices, but 1643 is not. The safe return runs in the run-start hook. `unrestricted`'s assert is now a printed warning (line 8470). The return still ignores an installed Choir, and the stage 3 switch still puts the train set in through `smmWorkshedDefaultFallback` without silencing the Choir. So the plan's safety rule in 6.4 and follow-up 7 still holds.

| Claim | Plan | Mine (pricegun, read today) |
|---|---|---|
| Box latest | 59.0M | 58,999,999 (12-24) |
| Case latest | 33M | 33,000,000 (12-25) |
| Cenobite set, latest | 5,900 | 507 + 1,994 + 394 + 2,995 = 5,890 |
| Pet rock latest | 100-Meat sales | 100 (12-24) |

## Findings

1. **Minor: sections 1, 4.1, 4.3 and follow-ups 3, 8 and 9. The branch is behind main, and #664 makes several statements stale.**
   - Section 1, "What Sacha can do now" 3: "If a run starts first, it does this itself, but only after 40 to 106 fights, which costs 10,000 to 26,000." The run-start return now collects the delivery and puts the train set back before the first task. It does not craft, because that is #613.
   - 4.1, "Open choices": "Today `smmDLeaveKnownChoice` leaves only through a labelled exit option, so these four need a new branch." Three of the four now walk away. Only 1643 still waits (#647).
   - 4.1 and follow-up 9: "`unrestricted` (whose assert at line 8468 would otherwise abort)". The assert is gone. `smmWorkshedReady` must still decline, or `smmWorkshedSwitch` removes the Choir unsilenced.
   - Follow-up 3 is listed as only "filed". Follow-up 8 says the worker "comes after #611 and #647". Follow-up 9 still asks for the keeper list, the storage count and the Mayo Clinic's removal, which #664 has done.

   None of these weakens a Choir safeguard. But Sacha would read a cost and a script behaviour that are no longer true.
   *Fix:* merge origin/main. In section 1 item 3, write: "If a run starts first, its run-start return (#664) collects the delivery and puts the train set back before the first task, but does not craft." In 4.1, write: "Since #664 the cabinet, train set and TakerSpace choices are left by loading `main.php` when `can_walk_from_choice()` is true. The Choir's 1643 joins them under follow-up 9." In 4.1 and follow-up 9, replace the assert clause with "whose call would otherwise remove the Choir unsilenced (since #664 it warns instead of asserting)". Mark follow-up 3 "merged in #664". In follow-up 8, write "comes after #647 (#611 is merged)". In follow-up 9, drop the keeper-list, storage and Mayo items as done in #664. Keep the rest, which #664 did not build: the visitor list, silencing, the hook stop, 1643, `smmWorkshedTarget` and `smmWorkshedDefaultFallback` for the Choir, the pre-adventure abort, and arm and disarm.

## Not verified

- Whether the locket accepts the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both untested and checks them first with the free fight.
- Whether the Choir has a lasting unlock, such as a trophy, that neither KoLmafia's data nor loathers.net shows. The wiki refuses automated fetches.
- Whether the box and the other five worksheds are still where 2.1 says. The last state capture is from 12-05, and #641's live check covers it.
