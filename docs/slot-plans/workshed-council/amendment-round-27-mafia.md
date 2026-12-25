# Amendment round 27: KoLmafia and ASH

**Score: 9.8 / 10.** I would approve after one minor fix. All seven of round 26's dispositions are in the plan. Every KoLmafia claim I rechecked holds in r29557. One exclusion from round 26 reached section 3.4 but not follow-up 8, and the dresser that follow-up relies on adds that item by itself.

## What I checked

From KoLmafia main I read `HellsBellsCommand`, `HellsBellChoirManager`, choice 1643 in `ChoiceControl` (including `canWalkFromChoice`), the demon counters in `FightRequest`, `hellsbells` in `ApiRequest`, `DisplayCaseCommand`, `monsters.txt`, `combats.txt` and the Doctor bag quest steps. In the local `KoLmafia-29557.jar` I confirmed that `RuntimeLibrary` has `hells_bells_demon_replacement`, `can_walk_from_choice`, `get_locket_monsters` and `get_location_monsters`. In this repository (origin/main merged, 0 behind) I read `smmLocketRefusals.ash`, the #652 parts of `smmCompletion.ash`, `smmOwnership.ash`, `smmDRun` and `smmDRunStep`, `smmDCombatPrepare`, `smmDPrepareMonster`, `smmSpendRestoreOwnedHP`, `smmWorksheds.ash`, the Feel Envy gate in `smmConsult.ash`, `smmConditionalDrops.ash`, `dc refresh` and the dresser in `smmAutomation.ash`. I read Tquilla's prefs and the 12-25 session read-only.

| Claim | Plan | Mine |
|---|---|---|
| Choice 1643 can be walked away from | yes | yes, since 12-11 (before r29557) |
| An abort in the run-start hook leaves the choice and clears `smm.daily.active` | yes | yes: the hook runs inside `smmDRun`'s `try` |
| `smmDStopRun` alone would let the first task run | yes | yes: it is checked only after a task |
| Feel Envy default threshold | 9,000 | 9,000 (`smm.TurnValue` 4,500 × 2) |
| The demons' foods and drinks, and the case, never trigger Feel Envy | implied | yes: type `c` counts as 0 |
| A model row can test an empty flag | yes | yes: `_smm.choir.foodCapped=` matches an unset setting |
| `_hellsBellChoirDemonsDefeated` counts only wins, by any source | yes | yes |
| #652's exclusion, refusal list and presumed line | merged | yes, as described |
| State today | boxed, bells at default | `hellsBellChoirBells=0000000`, counter 0, no Choir line in the 12-25 log |

## Findings

1. **Minor. Follow-up 8: the dress string leaves out the Lil' Doctor™ bag.** Round 26's disposition 6 put the bag in 3.4 *Dress*: check that `questDoctorBag` is not `unstarted`, or exclude the bag. Follow-up 8 gives the worker an explicit `-equip` list, "because the repository's dresser otherwise adds the cleaver, the glass and Kramco by itself". The dresser adds the bag by itself too. `smmAutomation.ash` lines 1249 to 1253 equip it whenever `questStage("questDoctorBag") <= -1`, the state in which choice 1340 can come up. Lines 1162 to 1164 also add it when the champagne bottle is worn and Otoscope charges are left. The state changes often: KoLmafia resets the quest to `unstarted` after every house call (`ChoiceControl` 3967 and 3983). It is `step1` today. A worker built from follow-up 8 alone would wear the bag on such a morning, and the noncombat would land inside the block. *Fix:* in follow-up 8, after "`mappingMonsters` checked false before the first fight", add: "and, when `questDoctorBag` is `unstarted`, `-equip Lil' Doctor&trade; bag` too, because the dresser adds it in that state (choice 1340 is a noncombat); when a quest is open the bag stays allowed for its Otoscope".

2. **Nit. Follow-ups 6 and 10 name different #652 lines to correct.** Three places tell Sacha to set the exclusion to `none` under (b) and (d): the setting's help text (`smmCompletion.ash` line 42), the `completion.read` exclusion row (line 1653) and `docs/daily-script.md` line 216. Follow-up 6 names the help text and the daily-script line. Follow-up 10 says "#652's help text and `completion.read` row … those two lines are corrected under follow-up 6". Whichever list is followed, one of the three is left saying `none`. *Fix:* in both follow-ups, name all three: "the setting's help text and the `completion.read` exclusion row (`smmCompletion.ash`), and the **Monsters left alone** paragraph of `docs/daily-script.md`".

## Not verified

- Whether the page after `hellsbells` still shows choice 1643, and whether the status always carries `hellsbells`. The plan's silencing handles both cases.
- Whether the locket takes the demons, whether Noob Cave gives only demons, whether the bells survive removal, and whether Choir steps work after the nightcap. These need the live tests the plan names.
- Whether `historical_price` is set for all ten Choir equipment pieces. If it is 0, Feel Envy's gain is 0 and even `smm.envy.minGain` 1 casts nothing. The plan's check that `_feelEnvyUsed` rose would catch this, but a retry would fail the same way.
