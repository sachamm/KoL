# Amendment round 9: KoLmafia and ASH

**Score: 9.8 / 10.** I would approve after one small fix. All of round 8's KoLmafia dispositions are in the plan and are right. Every command, preference and function it names exists. What is left is one gap in the new silencing retry and three nits.

## What I checked

I read KoLmafia main: `HellsBellsCommand`, `HellsBellChoirManager`, `ChoiceControl` (1643), `ChoiceManager`, `CampgroundRequest`, `RuntimeLibrary`, `DisplayCaseCommand`, and `defaults.txt`, `combats.txt`, `monsters.txt` and `items.txt`. In this repository I read `smmWorksheds.ash`, `smmDailyCore.ash` (`smmDRun`, `smmDLeaveKnownChoice`), `smmDailyTasks.ash`, `smmDailyGate.ash`, `smmConsult.ash` and `smmCompletion.ash`. I also read one setting in Tquilla's prefs.

| Claim | Plan | Mine |
|---|---|---|
| Workshed list; IoTMs from 9104 on | 16; 6 | 16; 6 (9508, 10335, 10815, 11045, 11687, 12397) |
| `hellsbells` with the Choir out; with no change; with `unread` | refuses; sends nothing; reads as `0000000` | yes, yes, yes (`getCurrentBells`) |
| 1643 sets the bells from the form it sent; can be walked away from | yes | yes (`setBells(form)`; `canWalkFromChoice` lists 1643) |
| One-argument `hells_bells_demon_replacement` throws on `unread` | yes | yes (`substring(0,4)`, `parseInt`) |
| Noob Cave, Dire Warren, Barf | crate; bunny; three tourists | yes |
| Demons: `Scale: 0`, caps, vibrating `NOWISH`, none `NOCOPY` | yes | yes; foods and drinks `c30`; face-knife is an accessory |
| Run-start hook runs for `smmdaily run garbo` | yes | yes (called whatever the selector) |
| Feel Envy leaves out conditional drops | yes | yes (`type` must be "", n or f) |

## Findings

1. **Minor. Section 4.1: the second `hellsbells none` cannot be confirmed from the setting alone.** Round 8's retry ends with "run `hellsbells none` once more and confirm again". The command opens choice 1643 again, and on success KoLmafia writes `0000000` from the form it sent, not from the game's answer. That is why the first attempt sets `unread` and refreshes. Read literally, "confirm again" re-reads the form's value, so it passes even if the game ignored the request. The retry also does not leave choice 1643. Step 3's install would then fail inside the choice, and the Choir would stay in. *Fix:* "run `hellsbells none` once more with its result checked, leave choice 1643, and repeat the confirmation (`unread`, status refresh, workshed page if still `unread`, then leave choice 1643)."

2. **Nit. Section 3.4 *Extra overdressed fights*: "each a paid turn" is wrong for one of the seven.** The vibrating demon is a free fight (section 2). A worker built to this text would see a free fight, conclude that the block had not gone as expected, and never run the extra fights. *Fix:* "(each a demon, the vibrating demon free and the other six each a paid turn, the locket's line read)".

3. **Nit. Follow-up 9: the stage 3 backstop keeps a Choir in.** `smmWorkshedDefaultFallback` returns the current workshed when `smm.workshed.target` is empty, `keep`, `none` or a name not on the keeper list. Only the Asdon falls back to the train set. On a machine where the target is unset, which section 6.2 warns about, a missed return leaves the Choir in all day. If the bells are silenced, that costs a day's train income. *Fix:* add to follow-up 9: "`smmWorkshedDefaultFallback` treats the Choir as it does the Asdon and falls back to the train set, whatever the target says."

4. **Nit. Section 3.4: the extra fights spend the day's last two Feel Envy casts.** With `smm.envy.minGain` cleared, the combat script casts whenever the gain reaches 9,000. At +800%, by the plan's own prices, the overdressed demon's gain is about 15,700 (seven accessories at 55% missing, about 2,200 each). So the first two extra fights take the two casts that "This leaves two casts for the day" sets aside. A locket repeat of the overdressed demon later that day then has none. The net value is about the same. *Fix:* after "This leaves two casts for the day", add: "The combat script will spend them on the first two extra fights (about +8,000 each). That day's overdressed locket repeat is then valued at drop rates, as follow-up 8 already allows."

## Not verified

- Whether submitting the bells shows choice 1643 again, and whether the status JSON always carries `hellsbells` while the Choir is in. Finding 1 holds either way.
- Feel Nostalgic: `smmConsult.ash` casts it when the last copyable monster is worth over ten turns. `monsterCurrentItemMeatValue` lives outside this repository, so I could not tell whether it counts the abdominous demon's conditional foods. If it does, the next demon fight may take a cast that adds no food past the cap. The cost is small.
- Whether garbo or KoLUtils ever uses a "usable" item such as a dropped black sunglasses case. No script in this repository does.
- Locket acceptance, the replacement rate, the bells after removal and the food and drink caps on locket fights all need a live check, as the plan says.
