# Amendment round 11: KoLmafia and ASH

**Score: 9.7 / 10.** I would approve after two small fixes to the follow-ups. Round 10's KoLmafia dispositions (M1 to M3) are in the plan and are right. What is left is how the run-start stop works in the engine, and a heal call that can buy.

## What I checked

From KoLmafia main I read `HellsBellsCommand`, `HellsBellChoirManager`, `UseSkillRequest`, `MPRestoreItemList`, and `items.txt`, `monsters.txt`, `combats.txt` and `defaults.txt`. In this repository I read `smmDRun`, `smmDRunStep`, `smmDRunTask`, `smmDLeaveKnownChoice` and `smmDRequireActiveDay` (`smmDailyCore.ash`), `smmDCombatPrepare` and `smmDPrepareMonster` (`smmDailyGate.ash`), `smmSpendRestoreOwnedHP`, the Feel Envy code in `smmConsult.ash`, `smmPreAdventure.ash`, `smmWorksheds.ash`, the package list and fax code in `smmCompletion.ash`, `smmIotmItems.ash`, `dc.ash refresh` and `data/smm-target-sources.txt`. I also read nine settings in Tquilla's prefs.

| Claim | Plan | Mine |
|---|---|---|
| `hellsbells familiar vibrating`; `none`; no change sends nothing | valid | yes (two-argument form; `none` = 0000/000; `newBells.equals(current)`) |
| Noob Cave one monster; Dire Warren the bunny | yes | yes (`combats.txt`) |
| Vibrating `NOWISH`; foods and drinks `c30`; case `c0` | yes | yes |
| Box 12396 tradeable; Choir 12397 not | yes | yes (`t` flag only on the box) |
| An empty `smm.daily.active` passes the pre-adventure script | yes | yes (`smmDRequireEpoch("")` returns) |
| `smm.envy.minGain` 1 casts on any gain | yes | yes (`gain >= 1`; conditional drops skipped) |
| `dc refresh <item>` only looks up | yes | yes |
| The keeper list and fallback | as follow-up 9 says | yes: Mayo listed; `owned` checks 3 items, no storage; only the Asdon falls back |

## Findings

1. **Minor. Sections 4.1 and 4.3, follow-up 9: the engine has no way to stop "in the hook, before the first task".** The hook runs at `smmDRun` line 1271. After that, the run reads `smmDStopRun` only once a task has run (line 1214, in `smmDRunStep`). So a hook that sets `smmDStopRun` lets the first selected task run first. On a full run that is `day.open`, which does not fight. But `smmdaily run route`, `run grinds` or `run garbo` start with fights. The route and realms are natural encounters, so demons would replace monsters there. The check before garbo catches only garbo. *Fix:* add to follow-up 9: "The hook stops the run by setting the halt kind to `INVARIANT` and aborting. `smmDRun`'s `finally` then leaves the choice, runs the run-end hook and clears `smm.daily.active`. Alternatively, `smmDRun` checks `smmDStopRun` right after the hook, before the task loop. Setting `smmDStopRun` alone stops the run only after the first selected task. A test covers `smmdaily run route` with the bells on."

2. **Minor. Section 3.4 *Safety* and follow-up 8: `restore_hp(my_maxhp())` can buy.** Tquilla's HP list is the three skills, but `autoSatisfyWithMall` and `autoSatisfyWithNPCs` are `true`, and the MP list includes magical mystery juice. When MP runs short, KoLmafia's skill cast calls `RecoveryManager.checkpointedRecoverMP`, and `MPRestoreItemList` buys from NPC stores when buying is allowed. Restoring about 59,000 HP takes about 59 Cannelloni Cocoons. The repository already has the safe path: `smmSpendRestoreOwnedHP(target)` turns off buying, `buyScript`, `recoveryScript` and rests, and the labyrinth and tower code use it. Raw `restore_hp` spends outside `smmSpend`'s allowance, which goes against the goals' spending rules. *Fix:* in follow-up 8, replace "`restore_hp(my_maxhp())` and check `my_hp()`" with "`smmSpendRestoreOwnedHP(my_maxhp())`, then check its result and that `my_hp()` is at maximum. If either check fails, stop the block." The same applies to the knife-faced fight.

## Not verified

- Whether KoLmafia buys magical mystery juice for this class from an NPC store. Finding 2 stands either way, because the repository rule is owned-only healing.
- Feel Nostalgic in the block. `monsterCurrentItemMeatValue` lives outside this repository. The cost is small, as round 10 said.
- Whether `smmUnrestricted.ash`'s `dailyGrind`, if run by hand outside `smmdaily`, needs its own Choir stop. Its realm fights come before its workshed switch. I found no entry point that calls it outside the engine.
- Locket acceptance, replacement in a one-monster zone, bells after removal and the caps on locket fights all need a live test, as the plan says.
