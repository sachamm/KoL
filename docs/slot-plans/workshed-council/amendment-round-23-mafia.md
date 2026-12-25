# Amendment round 23: KoLmafia and ASH

**Score: 9.7 / 10.** I would approve after one minor fix. Round 22's dispositions are applied, and every KoLmafia claim I rechecked holds. But the new pre-adventure bells guard covers less than follow-up 9 says. The IoTM route turns the between-battle script off for its run, and the unrestricted script, when run by hand, starts its garbo sink directly.

## What I checked

I read the r29557 jar (`RuntimeLibrary`, `defaults.txt`, `items.txt`, `monsters.txt`, `combats.txt`) and KoLmafia main's `HellsBellsCommand`, `HellsBellChoirManager`, `ChoiceControl` (1643), `ApiRequest`, `CampgroundRequest.workshedItems`, `LocketManager`, `FightRequest` (the locket lines), `DisplayCaseCommand`, `RelayRequest` and `RecoveryManager`. In this repository I read `smmWorksheds.ash`, `smmPreAdventure.ash`, `smmDRun` and its hooks, the heal and Feel Envy paths, `smmIRRunPlan`, the Sword seed, the completion fax path, the smmdaily task list and the overdrunk locket, fax and garbo sinks. I also read Tquilla's prefs, read-only.

| Claim | Plan | Mine |
|---|---|---|
| `can_walk_from_choice()` exists in r29557 | yes | yes (jar) |
| `hellsbells familiar vibrating` sets 1001 010; `none` clears all seven | yes | yes |
| "warm light" and "too painful" are logged; "already a photo" is not | yes | yes (`FightRequest`) |
| `display put 2 <item>` places two | yes | yes (`ItemFinder` reads the count) |
| 16 workshed items, none newer than the Time-Spinner except the six | yes | yes |
| Noob Cave is 100% combat with one monster, the crate | yes | yes |
| `hpAutoRecovery` is −0.05 and the combat settings are as stated | yes | yes |
| No overdrunk locket or fax task can pick a demon | implied | yes (fixed list; clan fax) |

## Findings

1. **Minor. Follow-up 9, section 4.3 and section 8: the pre-adventure guard does not cover the route or a hand-run garbo sink.** Follow-up 9 says the `smmPreAdventure.ash` check "covers hand play and every script but garbo". Three gaps remain:
   - `smmIRRunPlan` sets `betweenBattleScript` to empty for the whole route (`smmIotmRoute.ash` line 708). So `iotmroute run` and `free`, and the route passes of `smmUnrestricted.ash` (lines 5912, 5998, 8226, 8321), fight with no bells check. Section 3.4 expects Sacha to run `iotmroute run` by hand.
   - A hand run of `unrestricted` starts its overdrunk garbo sink with a plain `cli_execute` (`burnOverdrunkSinkRun`, lines 5926 to 5929). That never reaches `smmDTGarboRunFor`, and garbo clears the between-battle script.
   - In the relay browser, an abort in the between-battle script only shows KoLmafia's "Between battle actions failed" page, and one click goes past it (`RelayRequest` lines 4271 to 4285). It does that only while `relayRunsBeforeBattleScript` and `relayWarnOnRecoverFailure` are true, as they are on this machine.

   Once follow-up 9 is merged, the interim rule of 6.4 lapses, and these paths are left with no guard. *Fix:* in follow-up 9, after "a stop in that hook and again in `smmDTGarboRunFor`", add: "and the same check at the start of `smmIRRunPlan` (which empties `betweenBattleScript` for the route, so the pre-adventure check never sees its fights) and in `burnOverdrunkSinkRun` when no runner is set". Replace "every script but garbo" with "hand play in the relay browser while `relayRunsBeforeBattleScript` is true (as a warning a click can pass), and every script except garbo and the IoTM route". In 4.3 and section 8, add: "With the Choir installed, never start garbo by hand. Start it only through `smmdaily`."

2. **Nit. Section 3.4 *Finish* and follow-up 7: the morning flag.** *Where* says to clear `smm.workshed.choirMorning` "in *Finish*". The *Finish* bullet does not list it, and *Safety*'s abort path points to *Finish*. Also, "today's game date" is `smmGameDate()`: yyyyMMdd, the Arizona date of the game day's last minute. That is not the local date, so a value typed by hand in the evening after rollover can be a day off, and the free test then aborts. *Fix:* in *Finish*, add "clear `smm.workshed.choirMorning` (once follow-up 9 is merged)". In *Where*, write "set to `smmGameDate()` (yyyyMMdd, the game day's Arizona date)". In follow-up 7, add "with the morning flag of section 3.4".

3. **Nit. Section 6.1, black sunglasses row: the case price.** Round 22's disposition 6 says 6.1 gives the 36.9 million average of 12-25. The row still says "about 33 to 38.6 million (latest sale and average)". *Fix:* "about 33 to 36.9 million (latest sale and average, 12-25)".

## Not verified

- Whether the page after `hellsbells` still shows choice 1643, and whether the locket accepts the demons. Also whether Noob Cave gives only demons and whether the bells survive removal. These need the live tests the plan names.
- The format of the game's `hellsbells` status field, beyond KoLmafia's test.
- Tquilla's class abort lines and miss limit (`smmDailyClassHpAbortPercent`), which I did not recompute.
