# Amendment round 4: KoLmafia and ASH

**Score: 9.7 / 10.** I would approve after two minor fixes. All 15 round 3 dispositions are in the plan, and every Choir mechanic it relies on matches KoLmafia. One follow-up has a design flaw that would mislead the route on the day of the block. One safety sentence is wrong about the scripts, but its conclusion holds.

## What I checked

From KoLmafia main I read `HellsBellsCommand`, `HellsBellChoirManager`, `ApiRequest.parseStatus` (with its test), `ChoiceControl` 1643 (form and page), the `hells_bells_demon_replacement` tests and `items.txt` 12396 to 12453. From garbo I read `worksheds.ts` and `config.ts`. In this repository I read `smmWorksheds.ash`, `smmDailyCore.ash` (run start, walk-away, epoch check), `smmPreAdventure.ash`, `smmDailyGate.ash` (combat preparation), `smmDailyPolicy.ash`, `smmConsult.ash` (abort lines, Feel Envy), `smmCompletion.ash` (missing set, fax), `smmConditionalDrops.ash`, `smmTargets.ash`, `smmIotmItems.ash` and `dc.ash`. I also read Tquilla's prefs, read only.

| Claim | Plan | Mine |
|---|---|---|
| `hellsbells` sends nothing when the setting matches | yes | yes: it compares with the preference before it visits the shed |
| Setting written from the form | yes | `postChoice` 1643 sets it from `bells=`; the visit to the shed reads `data-value` |
| Status sends the bells | refresh from status | `parseStatus` reads `hellsbells` (the test fixture is binary) |
| Macro HP abort | 20% of maximum | Turtle Tamer: 20 |
| HP recovery | off | `hpAutoRecovery=-0.05` |
| garbo and the bells | workshed only | a plain `GarboWorkshed`; no bells code |
| Product ids | 12398 to 12413, case 12453 | same; sunglasses 12414 cannot be traded |
| Fax candidates | hardest first, so a demon may come first | `smmCFaxTarget` uses `smmCFaxCandidates`, which sorts by hardness |

## Findings

1. **Minor. Follow-up 8 (and the section 7 row): the cap flags are per item, but the cap is a total.** Section 3.4 and both source papers give the limit as "3 foods a day" and "3 drinks a day" in total. Follow-up 8 asks for "a daily flag for each Choir food and drink, `true` while fewer than three have dropped today". On the block day, the abdominous fight drops one of each food, which spends the day's cap. Every per-item flag still reads `true` (1 < 3), so the route values an abdominous locket repeat at about 47,000 that same day and wastes a reminiscence. "Write the flags at run start" also comes after the block, which runs before `smmdaily`, so a blind write would overwrite what the worker recorded. *Fix:* "One flag for each category, empty while the cap is open: `_smm.choir.foodCapped` and `_smm.choir.drinkCapped`. The worker, and anything else that records a Choir food or drink drop, sets the flag to `true` at the day's third drop. The model rows use the condition `_smm.choir.foodCapped=`. `smmCDConditions` accepts an empty exact value, and an unset preference reads "". Daily `_` preferences clear at rollover, so no write at run start is needed."

2. **Minor. Section 3.4 *Safety*: "nothing heals before a fight" is wrong for the block.** `betweenBattleScript` is `smmPreAdventure.ash`. With `smm.daily.active` empty, `smmDCombatPrepare` still calls `haveAtLeastHPWithMPRestore`. It heals to the 20% abort line plus five of the zone's worst expected hits, which in Noob Cave are the crate's, so the target is about 20% of maximum HP and is not set for the demon. The conclusion stands. Follow-up 8 can use the existing helper. *Fix:* in 3.4, replace "so nothing heals before a fight" with "and the pre-adventure script heals only to about 20% of maximum, because it sizes the heal for the crate, not the demon". In follow-up 8, add: "Before each demon fight, call `smmDPrepareMonster(<demon>)` (`smmDailyGate.ash`). It heals to the abort line plus five of that demon's expected hits. Outside a run it does not abort when it falls short, so check `my_hp()` afterwards and skip the knife-faced fight if HP is below full."

## Not verified

- Whether `expected_damage()` uses the knife-faced demon's 10,000 cap, which finding 2's heal depends on, and whether the combat script's danger check aborts that fight.
- Whether a bells submit leaves the account in choice 1643. Leaving it is harmless insurance.
- The replacement rate, locket acceptance of the demons, whether the bells survive removal, and whether OnlyFax lists the vibrating demon.
- Whether the food and drink caps really are totals, not per item. Section 3.4 and the source papers say totals, and finding 1 follows them.
- The Time-Spinner's release month. The brief says October 2016 and the plan says September 2016. That is outside this role.
