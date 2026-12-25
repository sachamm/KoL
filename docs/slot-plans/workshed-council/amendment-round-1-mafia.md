# Amendment round 1: KoLmafia and ASH

**Score: 9.5 / 10.** I would approve after minor fixes. The Choir mechanics and the script facts mostly hold up. Four points need correcting: how `completion.fax` orders its targets, how `hellsbells` silences, how the bells check before garbo is enforced, and how the three-a-day cap is modelled.

## What I checked

I read KoLmafia `main` (`HellsBellChoirManager`, `HellsBellsCommand`, `ApiRequest`, `ChoiceControl`, `FightRequest`, `CampgroundRequest`, `RuntimeLibrary`) and the r29557 jar's data. I also read garbo's `config.ts` and `worksheds.ts`, the repository scripts, and Tquilla's prefs (read only).

| Claim | Plan | Mine |
|---|---|---|
| Workshed items in KoLmafia | 16 | 16 |
| Barf hash order | family, garbage, angry | same (MD5 recomputed) |
| Demons 2547-2553, only vibrating NOWISH, no zone | yes | yes (not in `combats.txt`) |
| Noob Cave: one monster | crate | crate, rate 100 |
| Choir prefs on 12-24 | defaults | `0000000`, 0, 0 |
| garbo and the Choir | workshed only | yes, no bells code |
| A script uses the box, or the box has a stored rank | no | no |
| 1455, 1485, 1537, 1643 walkable | implied | `canWalkFromChoice` true |

## Findings

1. **Minor. Sections 6.3, 7 and follow-up 10.** `completion.fax` does not take "the lowest monster number first". Since d39ef6b0 (12-24), `smmCFaxCandidates` takes the hardest monster first, then the lowest id. Monsters with no zone count as hardest (`smmCHardness` = 3). All seven demons have no zone, so the vibrating demon is in the first group, and "about 117 come before" is unsupported. The morning `ask.fax` dialog could offer it while #615 is open. No monster-level skip exists; only `completionSkipZones` does. The sweep half of follow-up 10 already holds by construction. *Fix:* "it takes the hardest monster first, and the demons have no zone, so it may offer the vibrating demon any morning." Follow-up 10: "add a monster exclusion to `smmCFaxCandidates` and `ask.fax`. Until it lands, answer no if the dialog names a Choir demon."

2. **Minor. Sections 4.1 and 4.3, follow-up 9: how silencing works.** First, `hellsbells` sets an ERROR unless the Choir is installed. An ASH `cli_execute` whose result is not captured then aborts the script. Second, it sends nothing when `hellsBellChoirBells` already matches, so a stale preference gives a silent no-op. That preference is also set from `api.php` status and from the `/hellsbells` chat command, not only from choice 1643 and the command. Third, it opens choice 1643 and submits option 1, so leaving 1643 must come after silencing, not as step 2 before it. *Fix:* "Refresh status, then `hellsbells none` with its result captured, then leave 1643, confirm `0000000`, and install the train set even if silencing failed (removing the Choir is the safe outcome). Silence again straight after any Choir install." Note: the status refresh can settle "bells survive removal" with no risk.

3. **Minor. Sections 4.3 and 8.** A *warning* is too weak against a 304,000 loss. *Fix:* "If the Choir is installed and the demon bits are not `000` after one silencing attempt, stop the run before garbo." During the block, keep the left bells at `0000` or `1001`. Both pick the family (9 to 11%) at Barf, so a forgotten bell costs the least.

4. **Minor. Section 2.** "Every natural encounter becomes the demon" is labelled documented. `getDemonReplacement` only picks *which* kind. No source gives the replacement rate; loathers.net only implies it ("transforming 7 delay turns"). *Fix:* label it "implied (loathers.net), untested; the first block counts crates". The 304,000 is then an upper bound.

5. **Minor. Follow-up 8.** `SmmCDModel` conditions are property equalities only, and KoLmafia keeps no counter of Choir food or drink drops. The cap of three a day cannot be expressed as written. *Fix:* "add a script-kept daily counter of Choir foods and drinks, and condition the rows on it being 0."

6. **Nit. Section 3.4.** `hells_bells_demon_replacement($location[Noob Cave])` returns the crate for every bell setting, and it reads only KoLmafia's data. *Fix:* check that `count(get_location_monsters())` is 1, then check `last_monster()` after each fight.

7. **Nit. Section 4.1 (pre-existing).** The hook is `smmDHookRunStart`, which runs `smmDLRunStart`; `smmDTRunStart` does not exist. `smmDLeaveKnownChoice` leaves by a labelled exit option, so the four workshed choices need a new branch that loads `main.php`. *Fix:* name both.

8. **Nit. Section 6.1.** Once the box is opened, set `smm.IR.keepItem.12397` to 1, as for 11703, so a stored rank never sends the Choir to the case. It is untradeable, so this carries no buying risk.

## Not verified

- How long the bells persist, and how often demons replace encounters, in the live game.
- Whether OnlyFax still lists the vibrating demon, and how many missing zoneless monsters `can_faxbot` would rank ahead of it.
- KoLUtils `preAdventureChecks` beyond what the plan says.
- Whether the game page stays in choice 1643 after the bells are submitted.
