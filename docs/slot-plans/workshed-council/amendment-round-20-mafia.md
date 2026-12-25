# Amendment round 20: KoLmafia and ASH

**Score: 9.8 / 10.** I would approve after two small fixes. Round 19's dispositions are applied and correct, and every KoLmafia and script claim I rechecked holds. The round 19 fix to leave choice 1643 reached only one of the three places where the block changes the bells, and the wanderer list names the VHS tape wrongly.

## What I checked

In KoLmafia main: `HellsBellsCommand`, `HellsBellChoirManager`, choice 1643 in `ChoiceControl`, the `hellsbells` field in `ApiRequest`, `run_combat()`, the locket and wanderer code in `FightRequest`, and the data files. In this repository: `smmWorksheds.ash`, `smmDRun`, `smmDLeaveKnownChoice`, `smmDCombatPrepare`, `smmDPrepareMonster`, `smmPreAdventure.ash`, `smmSpendRestoreOwnedHP`, `smmConditionalDrops.ash`, the completion fax path, `kSmmCPackages` and `dc refresh`; also the installed `smmUtils.ash` (`preAdventureChecks`, `check_counters`). From Tquilla's preferences: bells `0000000`, `stopForFixedWanderer` false, `_hotTubSoaks` 0, `beGregariousFightsLeft` 0.

| Claim | Plan | Mine |
|---|---|---|
| `hellsbells familiar vibrating` sets 1001 and 010 | yes | yes (two arguments: passive, then demon) |
| `display put 2 <item>` is valid | yes | yes (`put ` prefix, count and item) |
| `dc refresh` with a number renews stale ranks; a name looks up one item | yes | yes |
| Demon drops: foods and drinks `c30`, ten equipment pieces plain, case `c0`, vibrating `NOWISH` | yes | yes |
| `run_combat()` after `adv1` returns the last fight page | implied | yes (`lastDecoratedResponseText`) |
| The hook runs inside `smmDRun`'s `try`, so an abort reaches the `finally` | yes | yes (line 1271) |
| `smmSpendRestoreOwnedHP` buys nothing and never rests | yes | yes |
| An empty daily flag matches a `name=` condition | yes | yes |
| Monster Habitats is not a counter | yes | yes |
| The Spooky VHS Tape is not a counter | yes | **no**: it starts an 8-turn `type=wander` counter |

## Findings

1. **Minor. Section 3.4, *The free test first* and *Extra overdressed fights*: neither leaves choice 1643 after changing the bells.** `HellsBellsCommand` opens the workshed and sends the form through `processChoiceAdventure`, and round 19 accepted that the choice then stays open. Round 19 finding 1 named the free test as well as *Then*, but the disposition changed only *Then* ("set the right bells, leave choice 1643, restore HP, fight once"). The free test still reads "`hellsbells familiar vibrating`, then one fight", and the extra fights "set the right bells to overdressed again and fight on". While the choice is open, `smmDCombatPrepare` returns at once, so the pre-adventure script's heal and debuff clean-up do nothing for these fights. The block by hand still restores HP by itself, so this is a gap in the hand path, not a loss. Follow-up 8 already covers the worker ("after every `hellsbells` change"). *Fix:* in *The free test first*, write "`hellsbells familiar vibrating`, leave choice 1643, restore HP, then one fight". In *Extra overdressed fights*, write "set the right bells to overdressed again, leave choice 1643, and fight on".

2. **Nit. Section 3.4 *Where*: the VHS tape is counted, and Be Gregarious is missing.** `FightRequest` starts the counter "Spooky VHS Tape Monster" 8 turns ahead with `type=wander` (`loc=*` while `stopForFixedWanderer` is false, as it is for Tquilla). `check_counters` in the pre-adventure script sees every counter. So the tape is not among "the ... fights that KoLmafia does not count as counters". The property check still works. Be Gregarious is not a counter either: it sets `beGregariousFightsLeft` to 3, with no location, like Monster Habitats. It is 0 today, and a wanderer is already handled ("fight it and try again"). *Fix:* "(Digitize, Enamorang, voting and the Spooky VHS Tape, which KoLmafia counts, and the Monster Habitats and Be Gregarious fights, which it does not: `_monsterHabitatsFightsLeft` and `beGregariousFightsLeft` 0, and `spookyVHSTapeMonster` empty)".

## Not verified

- That r29557 has the same Choir code as main. The amendment's sources checked the jar.
- That the page after `hellsbells` still shows choice 1643, and whether the locket line appears in the final fight page. Both are assumed by round 19 and settled by the first block.
- garbo's handling of the Choir, which I did not reread.
- Whether the locket accepts the demons, whether Noob Cave gives only demons, and whether the bells survive removal. These need the live tests the plan names.
