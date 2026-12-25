# Amendment round 24: KoLmafia and ASH

**Score: 9.7 / 10.** I would approve after one minor fix. Round 23's dispositions are applied, and every KoLmafia and script claim I rechecked holds. One gap is left: after a failed silencing, the guards can read the bells as silent when nobody knows their state.

## What I checked

The Choir code (`HellsBellChoirManager`, `HellsBellsCommand`, the `hellsbells` field in `ApiRequest`, choice 1643 in `ChoiceControl`) is unchanged on KoLmafia main since 12-12, so it matches the local `KoLmafia-29557.jar`. I also read `canWalkFromChoice`, `FightRequest` (demon counters, locket lines), `BanishManager.isBanished`, `run_combat`, `get_locket_monsters`, `hells_bells_demon_replacement`, `monsters.txt`, `items.txt` and `defaults.txt`. In this repository I read `smmWorksheds.ash`, `smmPreAdventure.ash`, `smmDRun` and its hook, `smmDLeaveKnownChoice`, `smmDTGarboRunFor`, `burnOverdrunkSinkRun`, `smmIRRunPlan`, the Sword seed, `smmConditionalDrops.ash`, the Feel Envy gate, the class abort lines, `dc refresh` and the completion fax path. I read Tquilla's prefs read-only.

| Claim | Plan | Mine |
|---|---|---|
| 1455, 1485, 1537 and 1643 are walk-away choices | yes | yes (`canWalkFromChoice`) |
| `is_banished` covers phylum banishes | yes | yes |
| The demon counters rise for a demon from any source | yes | yes (`FightRequest` matches by name) |
| `locketMonstersKnown` arrives in r29559 | yes | yes (2c463d7e, released 12-24) |
| The abort line is 20% to 25%; the macro allows 8 misses | yes | yes (Turtle Tamer: 20%; `unrestricted`, at least 25%) |
| A condition `_smm.choir.foodCapped=` matches an unset flag | yes | yes (`smmCDConditions`) |
| Nothing in the repository knows the Choir | yes | yes |

## Findings

1. **Minor. Sections 4.1 and 4.3, follow-up 9: after a failed silencing, the guards can read "silent".** If the setting still reads `unread` at the end, 4.1 sets it back to the first refresh's value. If the status left the field out, that value is whatever this machine held before. It can be a stale `0000000`, for example if the bells were last set on another computer or in a plain browser. The check in `smmPreAdventure.ash` (and possibly the ones in `smmDTGarboRunFor`, `smmIRRunPlan` and `burnOverdrunkSinkRun`, which follow-up 9 does not say re-confirm) then reads that value as silent. This matters on the evening of an install, when the change is used and the Choir cannot be removed. Setting the value back is right for `hellsbells`, which reads `unread` as `0000000`. But the guards need to know the silencing failed. *Fix:* in 4.1, after "count the silencing as failed", add: "and set `smm.workshed.choirBellsUnconfirmed` to `true`. A later confirmed `000` clears it." In follow-up 9, add: "Every bells check (run-start hook, `smmDTGarboRunFor`, `smmPreAdventure.ash`, `smmIRRunPlan`, `burnOverdrunkSinkRun`) treats the Choir as unsilenced when that flag is set, or when the setting is not seven binary digits."

2. **Nit. Sections 4.3 and 8: round 23's rule on starting garbo by hand reached only follow-up 9.** Round 23 asked for "With the Choir installed, never start garbo by hand" in 4.3 and section 8. Disposition 1 put it in the follow-up only. Once follow-up 9 is merged, the interim rule of 6.4 lapses, and garbo clears the between-battle script. So this rule is the only guard for a garbo started by hand, and it should be in the operating sections. *Fix:* add the sentence to the 4.3 paragraph *A Choir left in with its bells on* and to the Control column of section 8's first row.

3. **Nit. Section 3.4 *Where*, follow-ups 7 and 9: no command arms the morning.** `smmGameDate()` lives in `smmResourcePlanner.ash` in the KoLmafia scripts folder, not in this repository's `scripts/`. Sacha would have to type `ash import <smmResourcePlanner.ash>; set_property("smm.workshed.choirMorning", smmGameDate())`, and work out tomorrow's Arizona date for the evening arm. *Fix:* in follow-up 9, add "an arm and disarm command (for example `smmdaily choir arm today|tomorrow` and `smmdaily choir disarm`) that writes dates from `smmGameDate()`". 3.4 and follow-up 7 then name it.

4. **Nit. Follow-up 9: the waiver covers every zone.** On the armed morning, the pre-adventure check is off everywhere until the flag is cleared. A hand fight elsewhere before *Finish* would meet the demon. *Fix:* "except on the armed block morning, and then only when `nextAdventure` is the block's zone (Noob Cave)".

## Not verified

- Whether the page after `hellsbells` still shows choice 1643, and whether the locket line is on the last fight page `run_combat()` returns. The first block settles both.
- Whether the game's status always includes `hellsbells`. KoLmafia's test has a binary value.
- Whether the locket accepts the demons, whether Noob Cave gives only demons, and whether the bells survive removal. These need the live tests the plan names.
- Whether the maximizer accepts `-equip "I Voted!" sticker` with the quotes in the name.
