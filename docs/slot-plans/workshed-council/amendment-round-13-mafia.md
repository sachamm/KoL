# Amendment round 13: KoLmafia and ASH

**Score: 9.6 / 10.** I would approve after two minor fixes. Round 12's KoLmafia disposition (the route cannot cast Feel Envy) is applied and is right. One earlier fix is incomplete: an aborted overdressed fight still leaves `smm.envy.minGain` at 1. Also, no follow-up says how the scheduler knows a Choir morning will have someone, or the worker, to run it.

## What I checked

From KoLmafia main I read `HellsBellsCommand`, `HellsBellChoirManager`, `ApiRequest` and its test, `ChoiceControl` (choice 1643 and `canWalkFromChoice`), `LocketManager`, the locket lines in `FightRequest`, `run_combat`, `get_locket_monsters`, `is_banished`, `defaults.txt`, `monsters.txt`, `combats.txt` and `items.txt`. I also read the commit history of the Choir files. In this repository I read `smmDRun`, `smmDLeaveKnownChoice`, `smmDSafeExitOption`, the hook setup, `smmDCombatPrepare`, `smmDPrepareMonster`, `smmSpendRestoreOwnedHP`, `smmWorksheds.ash`, the fax and locket report paths in `smmCompletion.ash`, `smmConditionalDrops.ash`, the Feel Envy code in `smmConsult.ash`, `smmIotmCombat.ash` and every user of `iotmItems()`. I also read a few of Tquilla's settings.

| Claim | Plan | Mine |
|---|---|---|
| `hellsbells` refuses without the Choir; sends nothing when the setting matches | yes | yes |
| The setting is written from the form sent (`bells=5` gives `0000101`) | yes | yes (`ChoiceControl`, test) |
| A non-binary setting is read as `0000000` | yes | yes (`getCurrentBells`) |
| The status writes `hellsbells` unchecked; may omit it | yes | yes (`json.getString`, null skipped) |
| 1643, 1455, 1485, 1537 can be walked away from | 1643 | all four |
| `hells_bells_demon_replacement` throws on a bad setting | yes | yes (`substring`, `parseInt`); two-argument form in #4029 |
| `run_combat()` after `adv1` gives the last fight page | yes | yes (`lastDecoratedResponseText`) |
| "already a photo" not logged; adds to the known list | yes | yes |
| The hook runs inside `smmDRun`'s `try`, for any selector | yes | yes (line 1271) |
| Choir settings at their defaults; no box use logged | yes | yes, to the 12-24 log |

## Findings

1. **Minor. Follow-up 8 and section 3.4 (*Then*, *Finish*): an aborted overdressed fight leaves `smm.envy.minGain` at 1.** Round 7 (disposition 6) asked for the setting to be cleared. The fix clears it only "when no fight is open". An abort in that fight leaves the fight open, so nothing clears it. By hand, 3.4 says to clear it "straight after", but the abort sentence and *Finish* do not. The setting is permanent (no `_`). At 1, `doItemsAndBuffs` casts Feel Envy on any monster with a tradeable uncertain drop. So every day after, the first three such fights in `smmdaily` take the casts, until someone notices. *Fix:* in follow-up 8, write "whose `finally` first clears `smm.envy.minGain` if the worker set it, whether or not a fight is open (it is a setting, not a request), then, when no fight is open, leaves choice 1643…". In 3.4's abort sentence and in *Finish*, add "clear `smm.envy.minGain` if it was set for the block, and cast Feel Envy by hand if the open fight is the overdressed demon".

2. **Minor. Rule 0 and follow-ups 3, 8 and 9: the scheduler cannot tell that a Choir morning has someone to run it.** Rule 0 says to plan the block "only for a morning with" someone at the keyboard or the worker. But no follow-up says what starts the worker, or how the evening install learns that someone will be there. Follow-up 9 puts the Choir on the scheduler's visitor list. If nobody runs the block, the morning return removes the Choir unused. That wastes two days' changes (about 22,000 or an Asdon load) and pushes back the load. *Fix:* add to follow-up 9: "Rule 0 and rule 2 pick the Choir only when Sacha has armed the morning (for example `smm.workshed.choirMorning` = the game date). The worker clears it. The worker is started by hand before `smmdaily`. It never starts from a scheduled run without Sacha's yes."

3. **Nit. Section 4.1 and follow-up 9: the status refresh has no command.** *Fix:* "refresh the status (`cli_execute("refresh status")`, which runs `ApiRequest.updateStatus()` and copies the `hellsbells` field unchecked)".

4. **Nit. Follow-up 8 depends on follow-ups 3 and 9.** It returns the train set "through the safe return of follow-up 3" and silences as section 4.1 says (follow-up 9). *Fix:* "after #611 and #647 merge, or with a Choir-only return of its own: silence as in 4.1, then `use(1, $item[model train set])`, checked with `get_workshed()`". The block by hand needs neither.

## Not verified

- Whether r29557 matches main for every file read. The Choir commits (12-11, 12-12) are older than the release, and `locketMonstersKnown` (12-24) is newer, as the plan says.
- Whether `is_banished` covers phylum banishes. I read only the start of `BanishManager.isBanished`.
- Locket acceptance, replacement in a one-monster zone, the bells after removal and steps after the nightcap all need a live test, as the plan says.
