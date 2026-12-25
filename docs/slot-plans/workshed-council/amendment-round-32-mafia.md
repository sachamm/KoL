# Amendment round 32: KoLmafia and ASH

**Score: 9.9 / 10.** I would approve with two wording nits. All ten of round 31's dispositions are in the plan. The KoLmafia and repository behaviour the Choir steps rely on matches the code.

## What I checked

- **Round 31 dispositions.** All ten are applied. I recomputed the wish comparison in 3.4 *Against the wishes*: 200,000, 230,000 and 228,000 to 264,000 all follow from the stated inputs.
- **KoLmafia (main, against the r29557 jar in the local folder).** `HellsBellsCommand`: it refuses without the Choir installed, sends nothing when the setting already matches, and reads anything that is not seven binary digits as `0000000`. `ChoiceControl`: choice 1643 writes the bells from the form field, parses `data-value` when the choice is shown, and is in `canWalkFromChoice`. `ApiRequest`: copies `hellsbells` unchecked. `FightRequest`: both demon counters, and the locket lines (only "warm light" and "too painful" are logged). `BanishManager.isBanished`: covers phylum banishes. `monsters.txt`: the demons' caps, drops and types. `defaults.txt`: the properties the block checks. `locketMonstersKnown` was added on 12-24 (#4079), after r29557.
- **This repository.** `smmWorksheds.ash` in full, `smmUnrestricted.ash:8468`, `smmDRun` and its hook and `finally`, `smmDLeaveKnownChoice`, `smmDRestoreCombatScript`, `smmSpendRestoreOwnedHP`, `smmDPrepareMonster`, `feelEnvyGain` and `smm.envy.minGain`, Feel Nostalgic's threshold, `smmIRGenerateSwordSeed`, `smmIRSimpleLoot` and `smmIRLoot`, `smmCDConditions` (an empty-value condition such as `_smm.choir.foodCapped=` parses), `smmLocketRefusals.ash`, `smmCMissing`, `dc refresh` and `dc iotmtop10`, `smmOwnership.ash`. KoLUtils: `smmGameDate`, `smmMuseumSaleQuantity` and `wantsToNotEquip`, which resolves names with `to_item`, so `™` and `&trade;` both work.
- **Box safety.** No script uses the box. The box is not in `concoctions.txt`, so `use` or `retrieve_item` of the Choir cannot open it by itself.

| Claim | Plan | Mine |
|---|---|---|
| `hellsbells` with a stale setting | sends nothing | yes: compares with `hellsBellChoirBells` before it visits |
| `unread` before `hellsbells none` | read as `0000000` | yes (`getCurrentBells`) |
| Feel Envy at minGain 0 | casts on every monster | yes (`envyGain >= 0`) |
| Default threshold | 9,000 | 2 x `smm.TurnValue` 4,500 |
| Setting `smmDStopRun` in the hook | first task still runs | yes: cleared at the start of the step unless it is a fence problem |

## Findings

1. **Nit. 6.2, *Set the pause now*: `dc iotmtop10` does not reach the box.** The plan says the command "reaches the box and the case once follow-up 8 adds them to the package map". `dc.ash:657` loops over `iotmItems()[anItem]`, which holds the package's products, not the package. With follow-up 8's entry, `dc iotmtop10 boxed Hell's Bell Choir` reaches the opened Choir (12397), the 16 products and the case, but not the box (12396). The box is reached only by commands that name it, such as `dc top10`, `dc addall` or `dc refresh`. The keeps are still right: 12397's keep of 1 comes with the opening (follow-ups 7 and 8). *Fix:* "(`dc iotmtop10` among them, which reaches the opened Choir and the case once follow-up 8 adds the box's entry to the package map; `dc top10` and `dc addall` reach the box when they name it)".

2. **Nit. 4.3: what `hells_bells_demon_replacement` returns.** The plan says it "names the monster the bells would replace there". `HellsBellChoirManager.getDemonReplacement` reads only the first four bits. It names a monster even when the demon bells are `000`, when nothing is replaced. A follow-up 9 check that uses it to mean "a demon is active here" would be wrong. r29557 also has a two-argument form that takes the bells as a string. *Fix:* "which names the monster the left four bells pick there. It ignores the demon bells, so it names a monster even at `000`; a second form takes the bells as a string".

## Not verified

- Whether the page after `hellsbells` still shows choice 1643, and whether the live status always carries `hellsbells`. The plan's silencing handles both cases.
- Whether the locket takes the demons, whether Noob Cave gives only demons, whether the bells survive removal, and whether Choir steps work after the nightcap. These need the plan's live tests.
- Whether the maximizer resolves `-equip "I Voted!" sticker`. `ParsedTerm` strips the quotes and leaves `i voted! sticker` to ItemFinder's fuzzy match. The repository already uses this form in many dress strings.
