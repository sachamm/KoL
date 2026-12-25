# Amendment round 5: KoLmafia and ASH

**Score: 9.6 / 10.** I would approve after minor fixes. The round 4 dispositions are in the plan and the cap flags and HP steps are correct, but the round 4 Heartstone fix does nothing. Two block steps also depend on script behaviour the plan does not control: Feel Envy and the bells read-back.

## What I checked

KoLmafia main: `HellsBellsCommand`, `HellsBellChoirManager`, `ApiRequest.parseStatus` and the data files. garbo: `index.ts` and the workshed tasks. Here: `smmWorksheds.ash`, `smmDailyCore.ash`, `smmDailyGate.ash`, `smmConsult.ash`, `smmHeartstone.ash`, `smmCompletion.ash` and `smmConditionalDrops.ash`. Also Tquilla's prefs (read only) and pricegun for items 12398 to 12413.

| Claim | Plan | Mine |
|---|---|---|
| `_smm.choir.foodCapped=` as a condition | works | yes: an empty value matches an unset setting |
| `smmDPrepareMonster` outside a run | short of full | yes; an empty run marker passes the epoch check |
| `restore_hp` spends no turn | assumed | yes: skills for HP; nuns, lilies and juice for MP |
| Guard against garbo | stop before it | right: garbo clears `betweenBattleScript` |
| Feel Envy gain | "usually casts" | 15,700 at +800%, 11,200 at +1,100%, 5,600 at +1,500%; threshold 9,000 |

## Findings

1. **Minor. Section 3.4 *Then*, 6.1 (Cenobite row), follow-up 8: Feel Envy is not certain.** `smmConsult.ash` casts Envy only when `feelEnvyGain` is at least `smm.envy.minGain`, which defaults to 9,000 (two turns at 4,500). The gain falls as item drop rises: the 10% pieces are certain from +900%. At +1,500% it is about 5,600 at the latest sales, and prices are falling. "Cast Feel Envy if the combat script did not" cannot be done either, because the consult macro runs the whole fight. Without Envy the face-knife drops 80% of the time at +1,500%, so "the set is certain" is not guaranteed. *Fix:* "Before the overdressed fight, set `smm.envy.minGain` to 1, and clear it straight after. Not 0, which casts Envy on every monster. Afterwards, check that `_feelEnvyUsed` rose by one." Add the same to follow-up 8.

2. **Minor. Sections 4.1, 4.3 and follow-up 9: the second status refresh cannot tell a missing field from a confirmed `000`.** `parseStatus` writes `hellsBellChoirBells` only if `hellsbells` is in the JSON. If the live status leaves it out, the setting keeps the value KoLmafia wrote from the form. That is the same false confirmation the second refresh was meant to remove. *Fix:* "Before the second refresh, set `hellsBellChoirBells` to `unread`. If the refresh leaves `unread`, read the bells from `visit_url("campground.php?action=workshed")`: KoLmafia parses `data-value` there. Then leave choice 1643. Anything that does not end in `000` counts as a failure. Never set `unread` before `hellsbells none`: the command treats a malformed setting as `0000000` and would send nothing."

3. **Minor. Section 3.4 *Dress*: the Heartstone line (round 4, I2) does nothing.** `smmHWanted` takes only a letter that continues a locked word. `heartstoneLetters` is `LUCK`, a finished set of four, so the next wanted letter is L or B, never U. In any case `smm.completion.heartstoneSpelled` lists all six words, so `smmHLocked()` is empty and the script steals nothing. A U taken by hand without a B before it would be wasted. *Fix:* "Wear the Heartstone for the boozehound fight only if `heartstoneLetters` is exactly `B`." Separately, file an issue: the spelled record lists LUCK, BUDS and BUFF, but their `heartstone*Unlocked` settings are `false`.

4. **Nit. Follow-up 10: a script cannot read "while #615 is open".** *Fix:* "An exclusion setting (for example `smm.completion.faxExclude`) that lists the seven demons, cleared or kept by Sacha's box decision." An exclusion in `smmCFaxCandidates` alone also covers `ask.fax`, which calls it through `smmCFaxTarget`.

5. **Nit. Follow-up 9: in `kSmmWorkshedAllowed`, the Choir could become the keeper.** Through `smm.workshed.target` or a values file, the stage 3 switch could then install it for the whole day. *Fix:* "The Choir may be installed only as a visitor: never as `smm.workshed.target` and never picked from the values file."

6. **Nit. Follow-up 8: "at the day's third drop" needs a count.** *Fix:* add "with a daily count beside each flag (`_smm.choir.foodDrops`, `_smm.choir.drinkDrops`)".

## Not verified

- Whether the live status sends `hellsbells` (finding 2 guards against it).
- `can_faxbot()` for the vibrating demon (the list is fetched online).
- The replacement rate, locket acceptance, bells after removal, 1643 after a submit, and whether the caps are totals.
- Why the Heartstone record disagrees with KoLmafia.
