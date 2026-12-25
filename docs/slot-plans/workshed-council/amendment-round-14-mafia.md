# Amendment round 14: KoLmafia and ASH

**Score: 9.7 / 10.** I would approve after one minor fix. Round 13's four KoLmafia dispositions are applied and are right. One gap is new: the morning block runs before `smmdaily`, so nothing puts the combat settings back before its first fight.

## What I checked

I read KoLmafia main and the local `KoLmafia-29557.jar`: `HellsBellsCommand`, `HellsBellChoirManager`, `ChoiceManager.postChoice2`, `ChoiceControl` (1643), `ApiRequest`, `RefreshStatusCommand`, `BanishManager.isBanished`, `LocketManager`, the locket lines in `FightRequest`, `run_combat`, `CampgroundRequest.workshedItems`, `DisplayCaseCommand`, `monsters.txt`, `combats.txt`, `items.txt` and `concoctions.txt`. In this repository I read `smmWorksheds.ash`, `smmDRun`, `smmDLeaveKnownChoice`, `smmDRestoreCombatScript`, `smmDCombatPrepare`, `smmSpendRestoreOwnedHP`, the Feel Envy code in `smmConsult.ash`, `smmIotmCombat.ash`, `smmConditionalDrops.ash`, the fax and package code in `smmCompletion.ash`, and every user of `iotmItems()`. I also read garbo's workshed list and its property overrides, and a few of Tquilla's settings.

| Claim | Plan | Mine |
|---|---|---|
| 16 workshed items, six from item 9104 on | yes | yes |
| Barf left bells: 0000 family, 0001 garbage, 0010 angry; 1000 angry, 1001 family | yes | yes (MD5 order recomputed for adventure 442) |
| `is_banished` covers phylum banishes | yes | yes, unless the monster is NOBANISH |
| A locket line ("warm light", "already a photo") is on the win page | implied | yes (test fixture), so `run_combat()` after `adv1` shows it |
| An empty `name=` condition works in a model row | yes | yes (the pattern allows an empty value) |
| Feel Envy at `smm.envy.minGain` 1 casts while any piece is under 100% | yes | yes (gain 0 only near +1,900%) |
| No concoction turns the box into the Choir, so no automatic open | implied | yes |
| garbo clears `betweenBattleScript` | not stated | yes, so a pre-adventure guard could not protect garbo; the plan's check before garbo is the right place |

## Findings

1. **Minor. Section 3.4 *Where* and follow-up 8: the block does not check the combat settings.** The plan relies on "Tquilla's usual pre-adventure script and combat script". `smmdaily` resets them at every task (`smmDRestoreCombatScript`), because garbo leaves its blank `grimoire_macro` combat script behind when it stops early (the 2026-12-04 ourk). garbo also sets `betweenBattleScript` to empty while it runs. An interrupted route leaves `smm-iotm-route`, whose script aborts outside a route, and may leave an auto-attack set. The block runs before `smmdaily`, so none of this is reset for it. The free vibrating fight would then open with an empty macro or an abort, or skip the pre-adventure counter check and heal. *Fix:* add to the checks before the first fight: "`customCombatScript` is `unrestricted`, `battleAction` is `custom combat script`, `betweenBattleScript` is `smmPreAdventure.ash` and `get_auto_attack()` is 0. If any differs, put it back first, as `smmDRestoreCombatScript` does, or run `iotmroute reset`." Add the same to the worker in follow-up 8.

2. **Nit. Section 4.1: "KoLmafia writes the setting from the form it sent, not from the game's answer" is only half true.** `ChoiceManager.postChoice2` first writes the setting from the form. If the answer page still shows choice 1643, it then calls `visitChoice`, which reads the game's `data-value`. The plan needs to leave 1643 afterwards, so that page is probably the choice. The confirmation steps remain right and harmless. *Fix:* "KoLmafia writes the setting from the form it sent, and reads the game's value only if the answer page still shows the choice."

3. **Nit. Follow-up 9: the arming date is ambiguous.** The evening install runs on day A and the worker on day B. "Set to the game date" does not say which date. *Fix:* "set to the game date of the block's morning; the evening install accepts it when it is tomorrow's date, and the worker only on that date."

4. **Nit. Section 4.3: the package map is not "used only to classify Display Case items".** `smmTargets.ash`, `smmDailyEudora.ash` and `smmMayam.ash` read it too. None of them opens a box, so the conclusion stands. *Fix:* "is used only to list and classify products, never to open a box".

## Not verified

- Whether the answer page after a bell change still shows choice 1643, and whether `api.php` gives `hellsbells` as seven binary digits.
- Tquilla's MP on a block morning. A first heal from about 2,300 HP takes about 57 Cannelloni Cocoons. The nuns and the owned MP items should cover it, but I could not check stock.
- Locket acceptance, replacement in a one-monster zone, bells after removal, and steps after the nightcap. These need a live test, as the plan says.
