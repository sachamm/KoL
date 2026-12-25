# Amendment round 19: KoLmafia and ASH

**Score: 9.8 / 10.** I would approve after one small fix. Round 18's dispositions are in, and every KoLmafia and script claim I rechecked holds. One gap is left in follow-up 8: the worker's heal does nothing while the choice that `hellsbells` opens is still open.

## What I checked

In KoLmafia main I read the Choir command and manager, choice 1643, the status parser, `RefreshStatusCommand`, `hells_bells_demon_replacement`, `run_combat`, the locket lines and demon counters in `FightRequest`, `abortIfInChoice`, the workshed list and the data files. In this repository I read `smmWorksheds.ash`, `smmDRun`, `smmDRunStep`, `smmDLeaveKnownChoice`, `smmDCombatPrepare`, `smmDPrepareMonster`, `smmPreAdventure.ash`, `smmSpendRestoreOwnedHP`, the Feel Envy code, `smmIotmCombat.ash`, `smmCDConditions`, the completion fax path, `kSmmCPackages` and `dc refresh`. From Tquilla's preferences: bells `0000000`, demon counters 0, `hpAutoRecovery` −0.05, jar r29557.

| Claim | Plan | Mine |
|---|---|---|
| Workshed list entries; IoTMs from 9104 on | 16; 6 | 16; 6 (no other id above 9104) |
| Left bells at Barf: 0000, 0001, 0010; 1000, 1001 | family, garbage, angry; angry, family | the same (MD5 order over location 442) |
| `hellsbells none` also clears the left bells, and sends nothing when the setting matches | yes | yes. A non-binary setting is read as `0000000` |
| `refresh status` copies `hellsbells` unchecked; an absent field leaves the setting alone | yes | yes |
| `hells_bells_demon_replacement` throws on a bad setting | yes | yes (`substring`, `parseInt`) |
| A hook that only sets `smmDStopRun` still lets the first task run | yes | yes (`smmDRunStep` checks it after the task) |
| Model conditions can test an empty daily flag | yes | yes (`name=` matches an unset property) |
| `smm.envy.minGain` 0 casts on every monster; the default is 9,000 | yes | yes |
| The locket's "already a photo" is not logged | yes | yes (only "warm light" and "too painful" are) |

## Findings

1. **Minor. Follow-up 8 (and 3.4 *The free test first* and *Then*): the heal before each demon fight skips its first step while choice 1643 is open.** The plan says `hellsbells` opens choice 1643 (section 4.1), and it leaves that choice only after `hellsbells none`. The worker sets the bells for each demon and then heals with `smmDPrepareMonster(<demon>)`. That calls `smmDCombatPrepare`, which returns at once when `handling_choice()` is true, so the heal does nothing and no error is raised. The pre-adventure script calls the same function. KoLmafia still lets the fight start, because 1643 is a walk-away choice. `smmSpendRestoreOwnedHP` and the check that HP is at maximum still run, so the block still stops if HP is short. What is lost is the debuff clean-up in that path, and the worker would rely on the last step alone without anyone noticing. *Fix:* in follow-up 8, after "one fight for each missing demon with the bells set and checked", add: "after every `hellsbells` change, leave choice 1643 (load `main.php` when `can_walk_from_choice()` is true) and check that `handling_choice()` is false before the heal and the fight, because `smmDCombatPrepare` and the pre-adventure script do nothing while a choice is open". In 3.4 *Then*, change "set the right bells, fight once" to "set the right bells, leave choice 1643, restore HP, fight once".

2. **Nit. Follow-up 9: "treats the Choir as it does the Asdon ... whatever the target says" contradicts itself.** For the Asdon, `smmWorkshedDefaultFallback` returns the installed workshed when `smm.workshed.target` is `keep` or `none`, and it honours any allowed target. Copying the Asdon branch would therefore let `keep` leave a silenced Choir in all day. *Fix:* "`smmWorkshedDefaultFallback` returns the train set whenever the Choir is installed, before it reads the target, so `keep`, `none` or any other target cannot keep the Choir in."

## Not verified

- That r29557 has the same Choir code as main. The amendment's sources checked the jar.
- That the game page after `hellsbells` still shows choice 1643. The plan assumes it does, and finding 1 holds only if it does. If it does not, finding 1 is moot.
- Where the locket line appears in the fight. `run_combat()` returns only the last page. If "already a photo" appears in an earlier round, the extra fights' check would read it as unknown. The first extra fight would show this.
- Whether the locket accepts the demons, whether a one-monster zone gives only demons, and whether the bells survive removal. These need the live tests the plan names.
