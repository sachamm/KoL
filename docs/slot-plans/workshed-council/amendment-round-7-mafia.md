# Amendment round 7: KoLmafia and ASH

**Score: 9.7 / 10.** I would approve after two minor fixes. All six round 6 dispositions are in the plan, and every KoLmafia fact I checked holds. What remains is in follow-up 8: its `finally` skips silencing in the one case where the bells are most likely on, and the worker has no stated way to read the locket's refusal line.

## What I checked

I read KoLmafia main (the Choir command and manager, `ChoiceControl`, `ApiRequest`, `Try`, `FightRequest`, `LocketManager`, `CampgroundRequest`) and the data files, and searched the local r29557 jar. In this repository I read `smmWorksheds.ash`, `smmDailyCore.ash`, `smmDailyGate.ash`, `smmConsult.ash`, `smmCompletion.ash`, `smmConditionalDrops.ash`, `smmIotmItems.ash`, `smm-target-sources.txt` and the installed garbo. I read Tquilla's prefs without changing them.

| Claim | Plan | Mine |
|---|---|---|
| `hellsbells familiar vibrating`, `hellsbells none` | valid | valid; `none` gives `0000000` |
| Barf: 0000 family, 0001 garbage, 0010 angry | yes | yes (MD5 order for zone 442) |
| `finally` runs after an abort | relied on | yes: r29557's `Try` calls `forceContinue` (round 6 left this open) |
| Feel Envy on the overdressed demon at gain 1 | casts | yes: its drops have no type letter, so the gain is above 0 below +1,900% item drop |
| An empty `name=` condition matches an unset flag | yes | yes (`smmCDConditions`) |
| garbo and the Choir | no bells | listed only as a workshed with no task |
| Box opened by KoLmafia | no | no concoction; no opener in the scripts |
| `ask.fax` reaches `smmCFaxCandidates` | yes | through `smmCFaxTargetNow` and `smmCFaxTarget` |

## Findings

1. **Minor. Follow-up 8 (and 3.4 *Finish*): the `finally` does nothing when choice 1643 is the open choice.** The `finally` silences and returns only "whenever no fight or choice is open". The worker leaves choice 1643 open whenever an abort falls between `hellsbells <demon>` and leaving the choice. An unchecked command failure is one such abort. At that moment the demon bells are on, so this is the case where silencing matters most. The Choir then stays in with a demon set, and a garbo started by hand meets it at Barf. Choice 1643 can be walked away from (`can_walk_from_choice()`). Also, `smm.envy.minGain` stays at 1 if the overdressed fight aborts. *Fix:* "whose `finally`, when no fight is open, first leaves choice 1643 if it is open (load `main.php` when `can_walk_from_choice()` is true), clears `smm.envy.minGain` if the worker set it, then runs the silencing and the return of section 4.1 with a red line; only an open fight, or another choice, is left to Sacha."

2. **Minor. Section 3.4 *Then*, follow-ups 8 and 10: the worker cannot read "too painful" the way the plan says.** `adv1` returns no page text. KoLmafia writes both locket lines to the session log, and on "warm light" it adds the monster to `get_locket_monsters()`. A refusal sets no property. If the worker records every demon that it fought and the locket did not add as a confirmed refusal, a fight without the locket (re-dressed by a script, or not worn) is left out "for good". *Fix:* add to follow-up 8: "Check `have_equipped($item[combat lover's locket])` before each demon fight. Read the locket line from the fight text (`run_combat()`'s return, or today's session log). Record a confirmed refusal only on 'too painful'. A demon fight with neither line is recorded as unknown and stops the block."

3. **Nit. Section 4.1: a stale setting that is still seven digits makes `hellsbells none` send nothing.** If the status leaves the field out, the first refresh keeps a stale value such as `0000000`, and the command sends no request. The check that follows catches it. In the morning, removing the Choir makes this safe. After an evening install, though, the bells stay on and the run stops before garbo when one more attempt would have fixed it. *Fix:* "If that confirmation fails and the workshed page showed demon bells on, run `hellsbells none` once more (the setting now holds the game's value) and confirm again."

4. **Nit. Follow-up 10: `smmCMissing` is a pure function and prints nothing.** The "presumed not copyable" line belongs in `completion.read`'s locket report (`smmCLocketReport`). *Fix:* "`smmCMissing` keeps them, and the locket report lists them on a line of their own."

## Not verified

- Whether the bell submit's answer shows choice 1643 again, and whether the status JSON always carries `hellsbells` while the Choir is installed.
- Whether Tquilla's pre-adventure script re-dresses and drops the locket.
- Locket acceptance, the replacement rate, the bells after removal and the food and drink caps: these need a live check.
