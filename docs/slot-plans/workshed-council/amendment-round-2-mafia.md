# Amendment round 2: KoLmafia and ASH

**Score: 9.6 / 10.** I would approve after minor fixes. All eight round 1 KoLmafia findings were applied, and one was applied only in part. Three small gaps remain. Bells are confirmed from the value KoLmafia sent, not the game's answer. The block lacks a precondition check. The hand path has no guard before garbo.

## What I checked

I read the Choir code in KoLmafia `main` and in its status, choice, fight and runtime-library classes. The local r29557 jar has the same command, ASH function, status parsing and preferences. I also read garbo's `worksheds.ts`, the repository's workshed, daily, completion, conditional-drop, target, pre-adventure and CCS scripts, and Tquilla's prefs (read only).

| Claim | Plan | Mine |
|---|---|---|
| `hellsbells familiar vibrating`, `hellsbells none` valid | yes | yes (1001 / 010; `none` sets 0000000) |
| Command refuses without the Choir; no request when the setting matches | yes | yes |
| Workshed items; owned since 9104 | 16; six | 16; six (others at most 8260) |
| garbo sets the bells | no | no (`GarboWorkshed` only, 12-24) |
| Run-start hook, walk-away code | `smmDHookRunStart`, labelled exits only | same |
| Fax order | hardest first, no zone = 3 | same; `completionLocketFax` defaults to true |
| Block arithmetic | 27,600; 62,000; 290,000; about 225,000 | 27,600; 62,000; 289,900; 228,000 |

## Findings

1. **Minor. Section 4.1, section 4.3 and follow-up 9: the confirmation is not independent.** `ChoiceControl.postChoice2` (case 1643) writes `hellsBellChoirBells` from the submitted `bells` form field, not from the game's reply. So "confirm the setting reads `0000000`" right after `hellsbells none` only repeats what was sent, and so does the command's own "Could not set" check. `ApiRequest.parseStatus` reads the game's `hellsbells` value, and `refresh status` calls it. *Fix:* "...leave choice 1643; run `refresh status` again; confirm the demon bits read `000`." The stop before garbo uses that refreshed value.

2. **Minor. Section 3.4 and follow-up 8: preconditions for the block.** The block does not check that today's change is unused before the first paid fight. If the change is used, the train set cannot return, and the Choir stays in for a whole Barf day (190,000 to 240,000). The block's fights also run Tquilla's `betweenBattleScript`, `smmPreAdventure.ash`. Its `smmDRequireActiveDay()` aborts when a stale `smm.daily.active` is left behind, and `check_counters` aborts when a counter is due. The CCS (`smmConsult`) casts Feel Envy by itself when its gain is at least twice the turn value. *Fix:* add to *Where*: "Before the first fight, check that `get_workshed()` is the Choir, `_workshedItemUsed` is false and `smm.daily.active` is empty; otherwise stop. Fights run the usual pre-adventure script and CCS; cast Feel Envy only if the CCS did not."

3. **Minor. Sections 6.4 and follow-up 7: the hand path before follow-up 9.** Recommendation (a) can run by hand before follow-ups 3 and 9 exist. Until then nothing stops garbo. The stage 3 `smmWorkshedSwitch` removes the Choir only after 40 to 106 garbo fights, and it does not silence the bells first. *Fix:* follow-up 7: "Until follow-up 9 is merged, start no `smmdaily` or garbo run after a Choir step until `get_workshed()` is the train set, or the refreshed demon bits read `000`."

4. **Nit. Section 8, zone risk row (round 1 M6 only partly applied).** The row still says to check the zone with `hells_bells_demon_replacement()`, which returns the crate at Noob Cave for every setting. *Fix:* "Check that `get_location_monsters()` holds one monster and `last_monster()` after each fight."

5. **Nit. Follow-up 8: cap counter.** `smmCDConditions` compares exact `get_property` strings. A daily property that has not been set yet reads "", not "0". *Fix:* "write the counter as 0 at its first use each day, or make the condition match the empty value."

6. **Nit. Follow-up 8: package map.** If the untradeable black sunglasses go under the boxed Choir, the tradeable box makes `smmTGAcquire` return `package-buy` and `smmTGKind` return "buyable". *Fix:* "Give the sunglasses' line in `data/smm-target-sources.txt` an explicit kind, so the seed overrides the package."

## Not verified

- Whether `api.php` status still includes `hellsbells` (only a test fixture shows it), and whether the game leaves the account in choice 1643 after a submit.
- The live replacement rate, whether the locket accepts the demons, and whether the bells persist after removal.
- Whether `smmSpend` could ever list the single boxed Choir as surplus. With one copy it looks unlikely, and I did not trace it fully.
- Follow-up 10's exclusion. How many lower-numbered zoneless monsters `can_faxbot` puts ahead of the vibrating demon is unknown.
