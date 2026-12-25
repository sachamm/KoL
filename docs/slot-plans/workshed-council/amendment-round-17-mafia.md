# Amendment round 17: KoLmafia and ASH

**Score: 9.9 / 10.** I approve. Round 16's Sword of S Words fixes are in and match the code. Every KoLmafia and script claim I rechecked holds. Two nits remain: one about another path that can seed the Sword, and one cost left out of the summary lines.

## What I checked

In KoLmafia main I read `HellsBellsCommand`, `HellsBellChoirManager`, the `hellsbells` status field in `ApiRequest`, choice 1643 in `ChoiceControl`, `hells_bells_demon_replacement` in `RuntimeLibrary`, `monsters.txt`, `combats.txt`, `items.txt` and `defaults.txt`. In this repository I read `smmIRGenerateSwordSeed`, `smmIRLocketRanked`, `smmIRLoot`, `smmIRRewardValue`, `smmDLRoutePaid` and `smmDLRouteAll`, the route task's profile modes, `iotmroute.ash`, `smmDRun` and its `finally`, `smmDLeaveKnownChoice`, `smmWorksheds.ash`, `smmSpendRestoreOwnedHP`, `smmDPrepareMonster`, `feelEnvyGain` and `feelEnvyMinGain`, `smmConditionalDrops.ash`, `smmCFaxCandidates` and `smmCFaxTarget`, `kSmmCPackages` and `dc refresh`.

| Claim | Plan | Mine |
|---|---|---|
| Barf order: 0000 family, 0001 garbage, 0010 angry | yes | yes (MD5 of `hellsbells:442:<id>`, sorted; value mod 3) |
| Noob Cave has one monster kind | crate | crate (`combats.txt`) |
| `hellsbells none` silences both halves, sends nothing if unchanged, refuses with no Choir | yes | yes; non-binary settings read as `0000000` |
| A status refresh copies the field unchecked; choice 1643 writes the bells from the form sent | yes | yes |
| `can_walk_from_choice()` is true for 1643 | assumed | yes (`canWalkFromChoice`) |
| `hells_bells_demon_replacement` throws on non-binary bells | yes | yes (`substring(0,4)`, `parseInt(...,2)`) |
| Only the vibrating demon is `NOWISH`; none is `NOCOPY` | yes | yes |
| Autosell: base pieces 66, accessories 6 | yes | yes |
| `smm.envy.minGain` 0 casts on every monster, 1 only when the gain is positive | yes | yes (`envyGain >= feelEnvyMinGain()`) |
| An empty condition value (`_smm.choir.foodCapped=`) works in a model row | implied | yes (`(.*)` and an exact compare) |
| In `smmdaily` only `sword.seed` seeds | implied | yes under the default `plan` profile: `route` is free-only, and `route.paid` sets `smmIRSkipSwordSeed` |
| `dc refresh <item name>` looks up one item; a number renews the stalest | yes | yes |

## Findings

1. **Nit. Section 3.4 *The Sword of S Words* and section 7: `sword.seed` is not the only path that seeds the Sword.** `iotmroute run` calls `smmIRDailyRoute(false,true)` with `smmIRSkipSwordSeed` false. So do the `route` task in `legacy` mode and the unrestricted script's main pass (`smmUnrestricted.ash`, line 8321). Each can seed the demon again. `collection-objective.md` lists `iotmroute run` as an ordinary command. This matters only on the fallback path, where the seed's own valuation has not moved the Sword off. *Fix:* after "Sacha sets `smm.daily.task.sword.seed` to `off`", add "and runs neither `iotmroute run` nor the unrestricted script's main pass (both can seed)". Use the same words in section 7's row.

2. **Nit. Sections 1 (item 7) and 3.5: the Sword's cost reads "one reminiscence, one turn".** Section 3.4 counts a second reminiscence and turn when the seed moves the Sword back, as round 16 finding 2 asked. *Fix:* in both places, replace "one reminiscence, one turn" with "two reminiscences and two turns (seeding and moving back)".

## Not verified

- That r29557 itself, rather than main, has the code I read. Earlier rounds checked the version.
- Locket acceptance of the demons, replacement in a one-monster zone, bells after removal, and steps after the nightcap. These need the live tests the plan names.
- garbo's Sword kills per day and its outfit when the demon is the target (taken from the plan's logs).
