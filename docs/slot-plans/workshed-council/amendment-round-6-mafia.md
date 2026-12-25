# Amendment round 6: KoLmafia and ASH

**Score: 9.6 / 10.** I would approve after minor fixes. The round 5 dispositions are in the plan, and every KoLmafia fact I checked holds. What is left are gaps in follow-ups 8 and 9: the round 5 "visitor only" fix contradicts its own list change, a worker abort with no fight open leaves the bells on, and two route valuations have nothing to make them happen.

## What I checked

KoLmafia main (`02f3e33b`): the Choir command and manager, `ChoiceControl`, `ChoiceManager`, `ApiRequest`, `RuntimeLibrary`, `FightRequest` and the data files. The local r29557 jar has the command, the ASH function and `can_walk_from_choice`. In this repository: the workshed, daily, consult, completion, conditional-drop, target and spending scripts, plus KoLUtils `preAdventureChecks` in the runtime folder. I read Tquilla's prefs without changing them.

| Claim | Plan | Mine |
|---|---|---|
| `workshedItems` entries | 16 | 16 |
| `unread` read as `0000000` | yes | yes (`getCurrentBells`) |
| 1643 left through `main.php` | yes | yes: `canWalkFromChoice` lists 1455, 1485, 1537, 1643 |
| Noob Cave | one monster | `crate` only |
| Box opened or sold by a script | no | no opener; no listing without a known rank |

## Findings

1. **Minor. Follow-up 9: the "visitor only" fix (round 5, M5) contradicts the list change.** `kSmmWorkshedAllowed` is read only by `smmWorkshedDefaultFallback`, which turns `smm.workshed.target` into the keeper. The `owned` map in `smmWorkshedTarget` is read only for values-file picks. If "the allowed and owned lists become exactly the six owned worksheds", the Choir can be named as keeper and picked from the values file, which is what the same sentence forbids. *Fix:* "The keeper list (`kSmmWorkshedAllowed`) and the values-file `owned` map become the five owned non-Choir worksheds, counting storage, without the Mayo Clinic. The Choir goes on a separate visitor list that only the visit scheduler reads."

2. **Minor. Follow-up 8: a stop or abort with no fight open leaves the Choir installed with its demon bells set.** The pre-adventure script aborts with no fight open when a counter is due (`check_counters`), when the epoch check fails, or when `smmDCombatPrepare` cannot heal. An ASH abort also ends the worker, so *Finish* never runs. "After any abort, leaving the open fight to Sacha without trying the silencing or the return" covers only the open-fight case. A `garbo` started by hand then meets live bells at Barf (up to about 304,000), and nothing stops it outside `smmdaily`. *Fix:* "Wrap the fights in `try`/`finally`. In the `finally`, if no fight or choice is open, run the silencing and the return of section 4.1 and print a red line. Only an open fight is left to Sacha."

3. **Minor. Sections 3.4 (*Later visits*), 6.3 step 2 and follow-up 8: the overdressed locket repeat is valued with Feel Envy, but nothing casts it.** The route's locket fights use the combat script, which casts Envy only at 9,000 or more (`feelEnvyMinGain`). No route file mentions Envy, and Spacegate may use all three casts first. *Fix:* add to follow-up 8: "For the route's overdressed locket repeat, set `smm.envy.minGain` to 1 for that fight and clear it after. Check `_feelEnvyUsed`. If no cast is left, value the repeat at its ordinary drop rates."

4. **Minor. Follow-up 8: the conditional-drop rows cannot work as written.** `smm.IR.conditionalDropsFile` is unset on Tquilla, so no row loads. `smmCDValid` also drops a row 30 days after its `measured` time (`smm.IR.conditionalDropMaxAgeDays`), so the food and drink repeats would stop counting after a month. *Fix:* "Create the model file and set `smm.IR.conditionalDropsFile`. Refresh each row's `measured` and `evidence` after every repeat that drops the item, and drop the row after a repeat that does not."

5. **Nit. Section 4.1: silencing can do nothing when the setting is malformed.** If an earlier check left `hellsBellChoirBells` at `unread` and the status leaves the field out, the first refresh keeps `unread`, and `hellsbells none` sends nothing. Removing the Choir still makes this safe in the morning, but after an evening install the bells stay on. *Fix:* "If the first refresh leaves anything but seven binary digits, read the workshed page before `hellsbells none`."

6. **Nit. Section 4.1 (*Open choices*), follow-up 9:** r29557 has `can_walk_from_choice()`. *Fix:* "The new branch loads `main.php` only when `can_walk_from_choice()` is true."

## Not verified

- Whether the bell submit's response shows choice 1643 again, and so whether the form or the game's `data-value` writes the setting last.
- Whether ASH `finally` runs after a between-battle abort (the repository relies on it).
- Locket acceptance, the replacement rate, the bells after removal and the locket caps: these need a live check.
