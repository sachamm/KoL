# Amendment round 10: KoLmafia and ASH

**Score: 9.7 / 10.** I would approve after two small fixes. Round 9's KoLmafia dispositions are all in the plan and are right. What is left is a backstop that comes too late in the day, and a block fight with no rule for the wrong demon.

## What I checked

I confirmed that the local `KoLmafia-29557.jar` (build `fdcfe14`, 12-23) contains `HellsBellsCommand` and `HellsBellChoirManager`, and that KoLmafia main is only three commits ahead. One of those adds `locketMonstersKnown` (r29559). I read `HellsBellsCommand`, `HellsBellChoirManager`, `ApiRequest.parseStatus`, `ChoiceControl` (1643: form, page, `canWalkFromChoice`), `RuntimeLibrary` (`hells_bells_demon_replacement`, `run_combat`), `FightRequest` (the locket lines), `RefreshStatusCommand`, ASH `Try`, `defaults.txt`, `monsters.txt`, `outfits.txt`, `combats.txt`, `items.txt` and `concoctions.txt`. In this repository I read `smmWorksheds.ash`, `smmDailyCore.ash` (`smmDRun`, the hook, `smmDLeaveKnownChoice`), the task list in `smmDailyTasks.ash`, `smmDPrepareMonster`, `smmConsult.ash` (Feel Envy), `smmConditionalDrops.ash`, `smmCompletion.ash` and `data/smm-target-sources.txt`, plus garbo's workshed table. I read five settings in Tquilla's prefs.

| Claim | Plan | Mine |
|---|---|---|
| `refresh status` reads the bells | status refresh | yes (`ApiRequest.updateStatus`, raw `hellsbells` string) |
| Locket line after `adv1` | `run_combat()` or log; "already a photo" not logged | yes (last decorated page; only added or refused is logged) |
| `finally` runs after an abort | yes | yes (`Try` forces continue) |
| Model condition `_smm.choir.foodCapped=` matches an unset flag | yes | yes |
| `smm.envy.minGain` 0 casts on every monster | yes | yes (gain >= 0) |
| The box is no concoction, so `retrieve_item` cannot open it | n/a | yes, not in `concoctions.txt` |
| `smm.workshed.target`; `valuesFile` | train set; unused | `model train set`; unset |

## Findings

1. **Minor. Sections 4.1, 4.3, 6.4, 8, follow-ups 7 and 9: the Choir stop comes too late.** The `workshed` task is in phase 3. The 40 to 106 fights before it are phases 1 to 3: `cyber.free`, `route`, NEP, Spacegate, FantasyRealm, PirateRealm and the Daily Dungeon. They are not garbo fights, as 6.4 calls them. They are natural encounters, so demon bells would replace monsters there. Today the stop applies only "before garbo". The return also silences only when today's change is unused. Picture a Choir installed by hand that morning with its bells on, or a train set install that fails. Phases 1 to 3 would then fight with demons before anything stops. *Fix:* in 4.1 and follow-up 9, write: "For the Choir, the run-start hook silences whenever the Choir is installed, whether or not today's change is used. If the confirmed demon bells are not `000`, the run stops in the hook, before the first task, and again before garbo." In 6.4 and follow-up 7, write "after 40 to 106 fights (the route's, free fights and the realms)", not "garbo fights".

2. **Minor. Section 3.4 *Then* and follow-up 8: no rule for a fight that gives a different demon from the one set.** "Bells set and checked" cannot mean reading the setting. After `hellsbells`, KoLmafia writes the setting from the form it sent, which is round 9's own point. If the game kept the old bells, `last_monster()` shows the last demon. That costs a paid turn, and the locket shows "already a photo". The plan defines a crate and a wanderer, but not this. A worker that retries until the demon is missing no more could repeat it. *Fix:* "If `last_monster()` is a demon other than the one set, record it, confirm the bells as in section 4.1 (`unread`, status refresh, workshed page). Stop the block if they differ from those set, or the second time it happens."

3. **Nit. Follow-up 7 shortens the silencing.** "End with `hellsbells none`, leave choice 1643 and put the train set back" leaves out the first refresh and the independent check. Before follow-up 9 is merged, Sacha may do this step by hand from this text. *Fix:* "End by silencing and returning in the order of section 4.1."

## Not verified

- Whether the status JSON carries `hellsbells` while the Choir is out, and whether a bells submit shows choice 1643 again. The plan works either way.
- Feel Nostalgic in the block. `monsterCurrentItemMeatValue` lives outside this repository. If it counts the abdominous demon's conditional foods, the boozehound fight may spend a cast on foods that are past the cap. The cost is small.
- Whether `restore_hp(my_maxhp())` reaches about 59,000 HP from Tquilla's MP and the three recovery skills allowed. The plan stops the block if it does not.
- Locket acceptance, replacement in a one-monster zone, bells after removal and the caps on locket fights all need a live test, as the plan says.
