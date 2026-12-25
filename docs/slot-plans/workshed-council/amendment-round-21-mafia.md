# Amendment round 21: KoLmafia and ASH

**Score: 9.8 / 10.** I would approve after two small fixes. Round 20's dispositions are applied and correct, and every KoLmafia claim I rechecked holds. Two guards are narrower than the plan says: a values file can still keep the Choir in, and the bells checks cover only `smmdaily` and garbo.

## What I checked

The r29557 jar's manifest gives build `fdcfe14` (2026-12-23). KoLmafia main is three commits later, and of the Choir and locket code only `LocketManager` changed (#4079, `locketMonstersKnown`, the second of the three, so r29559). Main's Choir code is therefore r29557's. That settles a point earlier rounds left open. I read `HellsBellsCommand`, `HellsBellChoirManager`, choice 1643 in `ChoiceControl`, `ApiRequest`, `FightRequest`, `LocketManager`, `BanishManager` and `RuntimeLibrary`, plus the jar's `defaults.txt`, `items.txt` and `concoctions.txt`. In this repository I read `smmWorksheds.ash`, `smmDRun`, `smmDLeaveKnownChoice`, `smmDRestoreCombatScript`, `smmPreAdventure.ash`, `smmDCombatPrepare`, `smmSpendRestoreOwnedHP`, the Feel Envy gate in `smmConsult.ash`, `smmConditionalDrops.ash`, `smmIRGenerateSwordSeed`, the completion fax path and `kSmmCPackages`. I also read garbo's property manager.

| Claim | Plan | Mine |
|---|---|---|
| Choices 1455, 1485, 1537 and 1643 are walkable in r29557 | yes | yes (`canWalkFromChoice`; 1643 was there before 12-19) |
| The status field `hellsbells` is binary and copied unchecked | yes | yes (test expects `1000111`) |
| `is_banished(monster)` covers phylum banishes | yes | yes |
| `locketMonstersKnown` exists only from r29559 | yes | yes (absent from r29557 `defaults.txt`) |
| `_hellsBellChoirDemonsDefeated` counts a demon from any source | yes | yes (by monster name) |
| The box can't be crafted into the Choir by `retrieve_item` | implied | yes (no concoction row) |
| The scripts' Feel Envy gain has prices for the 16 products | implied | yes (all 16 in `mallprices.txt`) |
| garbo never sets the bells | yes | yes; it also clears `betweenBattleScript` |

## Findings

1. **Minor. Section 6.4 (interim rule), follow-ups 7 and 9 and section 8: the bells checks cover only `smmdaily` and garbo.** The interim rule says to start "no `smmdaily` or garbo run" after a Choir step, and the stop in follow-up 9 sits in the run-start hook and before garbo. Two other entry points adventure in ordinary zones, and section 3.4 expects Sacha to use them: `iotmroute run` and a hand run of `smmUnrestricted.ash`. The unrestricted script calls `smmWorkshedSwitch` only near the end of its main pass (line 8468), after its grinds. So with the Choir in and bells on, those fights meet demons. `smmPreAdventure.ash` runs before every such adventure and could catch them. garbo sets `betweenBattleScript` to empty for its run, so the hook stays necessary for garbo. *Fix:* in 6.4 and follow-up 7, write "start no script that adventures (`smmdaily`, garbo, `iotmroute run`, `unrestricted`) after a Choir step until ...". In follow-up 9, add: "`smmPreAdventure.ash` aborts the adventure when the Choir is installed and the demon bells are not `000`, except on the armed block morning (`smm.workshed.choirMorning` is today). This covers hand play and every script but garbo, which clears the between-battle script."

2. **Nit. Follow-up 9: a values file bypasses the fallback fix.** `smmWorkshedTarget` returns the fallback only when `smm.workshed.valuesFile` is empty. Otherwise `smmWorkshedPick` returns `none` when the installed workshed has no row, so `smmWorkshedReady` reports "values need a fresh baseline" and the stage 3 switch never removes the Choir. Follow-up 9 keeps the values-file path (it rewrites its `owned` map), and it says no target "can keep the Choir in". The setting is unset on Tquilla, so nothing is at risk today. *Fix:* "`smmWorkshedTarget` returns the train set whenever the Choir is installed, before it reads the values file, and `smmWorkshedDefaultFallback` does the same before it reads the target, so `keep`, `none`, another target or a values file cannot keep the Choir in."

## Not verified

- Whether the page after `hellsbells` still shows choice 1643, and whether the locket's line is in the final fight page. The first block settles both.
- That OnlyFax lists the vibrating demon. Faxbot lists are fetched live.
- Whether the locket accepts the demons, whether Noob Cave gives only demons, and whether the bells survive removal. These need the live tests the plan names.
