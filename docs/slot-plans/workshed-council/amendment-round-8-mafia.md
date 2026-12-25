# Amendment round 8: KoLmafia and ASH

**Score: 9.9 / 10.** I would approve with only nits. All four round 7 KoLmafia dispositions are in the plan and are right. Every command, preference, ASH function and repository hook that follow-ups 8 to 10 name exists and behaves as the plan says. What is left are three small edge cases.

## What I checked

I read KoLmafia main: the Choir command and manager (no change since 12-12, so r29557 has the same code), `ApiRequest`, `ChoiceControl`, `RuntimeLibrary`, `FightRequest`, `LocketManager`, `BanishManager`, `DisplayCaseCommand` and the data files. In this repository I read `smmWorksheds.ash`, `smmDailyCore.ash`, `smmDailyGate.ash`, `smmPreAdventure.ash`, `smmConsult.ash`, `smmCompletion.ash`, `smmConditionalDrops.ash`, `smmMuseumPolicy.ash`, `smmIotmRouteCore.ash` and `smmIotmItems.ash`. I read Tquilla's prefs without changing them.

| Claim | Plan | Mine |
|---|---|---|
| Follow-up 8: locket line from `run_combat()` after `adv1` | works | yes: with no fight open it returns the last round's page, and the locket line is on the win page (KoLmafia's test fight) |
| `is_banished($monster[crate])` covers phylum banishes | yes | yes (`BanishManager.isBanished` checks the phylum) |
| Status JSON sets the bells | yes, and may leave the field out | yes, only when `hellsbells` is present |
| Feel Envy at gain 1: overdressed casts, abdominous does not | yes | yes: the foods are `c30`, which the gain leaves out |
| Empty `name=` condition matches an unset daily flag | yes | yes (`smmCDConditions`, `smmCDProperties`) |
| Box: no opener, no autosell, no zap group | safe | autosell 0; not in `zapgroups.txt`; no script uses a package |
| `kSmmCPackages` row text | needs a special row | yes: today's generic row says "use it by hand" |
| `smmDPrepareMonster` with `smm.daily.active` empty | heals to the line only | yes: `haveAtLeastHPWithMPRestore` to the fight target |

## Findings

1. **Nit. Section 4.1: the second `hellsbells none` waits for the workshed page only.** The retry runs only "if the workshed page showed demon bells on". But the second status refresh can also return the game's real value, with demon bells on and no page read. Then the setting is right, a retry would send the request, and it is not tried. The morning removal still makes this safe. After an evening install it stops the next run, when one more attempt would have fixed it. (This was my own wording in round 7.) *Fix:* "if not, and the setting now holds the game's value (from the second status refresh or the workshed page), run `hellsbells none` once more and confirm again."

2. **Nit. Section 4.1 and follow-up 9: `unread` breaks `hells_bells_demon_replacement`.** The one-argument form reads `hellsBellChoirBells` and parses its first four characters as binary, with no check. On `unread` (or an empty value) r29557 throws, and that stops the script. If the workshed page cannot be read at the end of the silencing (for example, the Choir is already gone), the setting stays `unread` until the next workshed page read or ascension. No script calls the function today. *Fix:* add to 4.1: "If the setting still reads `unread` at the end, set it back to the value of the first refresh and count the silencing as failed." Add to follow-up 9: "Any code that calls `hells_bells_demon_replacement` first checks that the setting is seven binary digits, or passes the bells explicitly."

3. **Nit. Section 3.4 *Then* and follow-up 8: a wanderer can take the Feel Envy cast meant for the overdressed demon.** `smm.envy.minGain` is 1 for "the fight". If a wanderer comes instead ("fight it and try again"), the combat script casts Envy on any wanderer with a tradeable uncertain drop. Then `_feelEnvyUsed` still rises by one and the check passes, but the demon is not the one that got the cast. The counter check before the block makes this rare. *Fix:* "Count the cast only if `last_monster()` was the overdressed demon. If it was not, check that a cast is left before the retry, and value the retry at drop rates if none is."

## Not verified

- Whether the bell submit's answer shows choice 1643 again, and whether the status JSON always carries `hellsbells` while the Choir is installed.
- Whether `restore_hp(my_maxhp())` reaches full from about 2,300 HP (about 57 Cannelloni Cocoons) without help to restore MP. The plan stops the block if it does not, which is safe.
- Locket acceptance of the demons, the replacement rate, the bells after removal and the food and drink caps on locket fights: these need a live check.
