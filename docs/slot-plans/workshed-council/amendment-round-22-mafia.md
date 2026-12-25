# Amendment round 22: KoLmafia and ASH

**Score: 9.8 / 10.** I would approve after one small fix. Round 21's dispositions are applied and correct, and every KoLmafia and script claim I rechecked holds. One gap is left in the new pre-adventure guard: the plan does not say when the morning flag is cleared, and a block run by hand is not told to set it.

## What I checked

In KoLmafia main (whose Choir code round 21 matched to r29557): `HellsBellsCommand`, `HellsBellChoirManager`, choice 1643 in `ChoiceControl`, the `hellsbells` field in `ApiRequest`, `hells_bells_demon_replacement` in `RuntimeLibrary`, and `defaults.txt`, `items.txt`, `monsters.txt`, `combats.txt` and `cup_of_13s.txt`. In this repository I read `smmWorksheds.ash`, `smmPreAdventure.ash`, `smmDRun`, `smmDLeaveKnownChoice`, `smmDRestoreCombatScript`, `smmDCombatPrepare`, `smmDPrepareMonster`, `smmSpendRestoreOwnedHP`, the Feel Envy gate in `smmConsult.ash`, `smmConditionalDrops.ash`, the Sword seed and locket code in `smmIotmRouteCore.ash`, the completion fax path, `kSmmCPackages`, `dc.ash`'s rotation and the garbo starts in `smmDailyTasks.ash`. I also read the installed KoLUtils `preAdventureChecks`, `smmHealToHP` and `smmRestoreMP`.

| Claim | Plan | Mine |
|---|---|---|
| `hellsbells` refuses unless the Choir is installed; `none` clears all seven bells; a non-binary setting is read as `0000000` | yes | yes |
| Choice 1643 writes the setting from the form sent | yes | yes (`bells` field) |
| Property names (`mappingMonsters`, `beGregariousFightsLeft`, `_monsterHabitatsFightsLeft`, `spookyVHSTapeMonster`, `_feelEnvyUsed`, `_hotTubSoaks`, `_vibratingDemonsDefeated`) | exist | all in `defaults.txt` |
| Noob Cave holds one monster, the crate | yes | yes |
| Feel Envy's gain ignores conditional drops; `smm.envy.minGain` defaults to two turns | yes | yes |
| `smmIRSimpleLoot` rejects `c` and `0` drops, so the abdominous, boozehound and attentive demons are never seeded | yes | yes |
| `ask.fax` reaches `smmCFaxCandidates` through `smmCFaxTarget` | yes | yes |
| The KoLUtils heal behind `smmDPrepareMonster` buys nothing | implied | yes (owned sources only) |
| No script can turn the box into the Choir or spend it | yes | yes: no concoction row, autosell 0, not in the Cup of 13s table, and `dc.ash`'s rotation never reaches the package map |

## Findings

1. **Minor. Follow-up 9 (and 3.4, follow-up 7): the morning flag's lifetime is not stated, and a block run by hand does not set it.** Follow-up 9 adds a bells check to `smmPreAdventure.ash`, waived while `smm.workshed.choirMorning` holds today's date. It says only "the worker clears it". If the worker clears the flag before its fights, the pre-adventure script aborts its own demon fights. If the flag is cleared late or never, the waiver lasts the whole game day. A block that stops on an open fight (3.4 *Safety*) then leaves Sacha's hand play with no bells guard. Also, the evening install sets the flag only through the scheduler. Once #647 is merged, a block by hand (3.4, follow-up 7) on a morning nobody armed fails at the free test, because the pre-adventure script aborts it. No turn is lost, but the plan gives no reason for the abort. *Fix:* in follow-up 9, write "the worker clears it in its `finally`, after the silencing, whether or not a fight is left open". In 3.4 *Where* (and follow-up 7), add: "Once follow-up 9 is merged, set `smm.workshed.choirMorning` to today's game date before the free test, and clear it in *Finish*, or the pre-adventure script aborts every demon fight."

2. **Nit. Follow-up 9 and 4.3: "again before garbo" should name the shared start.** In `smmdaily`, the `garbo` task, `garbo.final` and the overdrunk garbo sink all start through `smmDTGarboRunFor`. If the check sits only in the `garbo` task, the two later starts run with no check. garbo clears the between-battle script, so the new pre-adventure check does not cover them either. *Fix:* "and again in `smmDTGarboRunFor`, the start shared by `garbo`, `garbo.final` and the overdrunk garbo sink".

## Not verified

- Whether the page after `hellsbells` still shows choice 1643, and whether the locket's line is on the last fight page. The first block settles both.
- That KoLmafia clears custom `_smm.choir.*` settings at rollover. The repository already relies on this for many `_smm.` settings, but I did not reread `Preferences.resetDailies`.
- Whether the locket accepts the demons, whether Noob Cave gives only demons, and whether the bells survive removal. These need the live tests the plan names.
