# Amendment round 25: KoLmafia and ASH

**Score: 9.9 / 10.** I would approve with one nit. All nine of round 24's dispositions are in the plan. Every KoLmafia and script claim I rechecked holds, including the new waiver for the armed morning, which works as written.

## What I checked

I read these from KoLmafia main: `HellsBellsCommand`, `HellsBellChoirManager`, choice 1643 in `ChoiceControl`, `FightRequest` (the demon counters and the locket lines), `KoLAdventure.run` and `RelayRequest` (where `nextAdventure` is set), `run_combat` and `hells_bells_demon_replacement` in `RuntimeLibrary`, `CampgroundRequest.workshedItems`, `MaximizerExpression`, `ItemFinder`, `StringUtilities` matching, and `items.txt`, `concoctions.txt`, `outfits.txt` and `defaults.txt`. In this repository I read `smmPreAdventure.ash`, `smmDCombatPrepare` and `smmDPrepareMonster`, `smmSpendRestoreOwnedHP`, the run-start hook call in `smmDRun`, `smmDRequireEpoch`, `smmWorksheds.ash`, the Feel Envy gate in `smmConsult.ash`, `kSmmCPackages` and the completion fax functions. In the runtime folder I read `smmGameDate()` and KoLUtils' `preAdventureChecks()`. I read Tquilla's prefs and the 12-25 session read-only.

| Claim | Plan | Mine |
|---|---|---|
| `nextAdventure` holds the zone when the pre-adventure script runs | implied by the waiver | yes: `adv1` and relay clicks both set it before `runBetweenBattleChecks` |
| `hellsbells familiar vibrating` and `hellsbells none` | valid | yes. A malformed setting is read as `0000000`, so it sends nothing |
| `smm.envy.minGain` 0 casts on every monster | yes | yes (`gain >= minGain`, tradeable drops only; all ten pieces are tradeable) |
| Nothing can open the box as a side effect | yes | yes: no concoction makes the Choir, no script uses packages, and `afterAdventureScript` is empty |
| `-equip "I Voted!" sticker` parses | not verified in round 24 | yes: the parser strips the first quoted part, and the fuzzy match finds item 9990 |
| The pre-adventure path does not change familiar or gear | assumed by *Dress* | yes: the stillsuit goes only on a familiar that is not active |
| `smmGameDate()` gives the game day's Arizona date | yes | yes |
| Choir 12397 untradeable; box and case tradeable | yes | yes |
| State today | boxed, bells at default | `hellsBellChoirBells=0000000`, no Choir use in the 12-25 log |

I also checked the order of the dispositions. Readiness checks `usedToday` first, so the new rule that `smmWorkshedTarget` returns the train set cannot make an evening switch try a second change.

## Findings

1. **Nit. Section 4.1 and follow-up 9: an early `smmdaily` run wastes an armed block.** When the Choir is installed at run start, the hook silences it, and the return then removes it, even when `smm.workshed.choirMorning` is today. If a run starts before the block, for example by habit or a scheduled run turned back on, the block is lost with nothing to show for it. That costs two days' changes and the displaced visit (about 32,000), and rule 0 waits for another evening. Stopping is just as safe as silencing, because no task runs, and it keeps the block. *Fix:* in follow-up 9, after "the run-start hook silencing the Choir whenever it is installed", add: "except when `smm.workshed.choirMorning` is today and `_hellsBellChoirDemonsDefeated` is 0: then the hook stops the run before the first task, changing nothing, and prints 'Choir block armed for this morning: run the block, or `smmdaily choir disarm` and start again'". Add one sentence to section 4.1 saying the same.

## Not verified

- Whether the page after `hellsbells` still shows choice 1643. `run_combat()` with no fight open returns `lastDecoratedResponseText`, the last fight page, so the locket line should be on it, but the first block settles both.
- Whether the game's status always includes `hellsbells`.
- Whether the locket accepts the demons, whether Noob Cave gives only demons, whether the bells survive removal, and whether the Choir's steps work after the nightcap. These need the live tests the plan names.
- Whether `smmDPrepareMonster`'s MP restore buys anything when `smm.daily.active` is empty. Follow-up 8's later `smmSpendRestoreOwnedHP` call does not buy, but the first call uses `smmRestoreMP`'s own sources, and I did not trace them.
