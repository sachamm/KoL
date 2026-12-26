# Amendment round 4: KoL game rules

**Score: 9.6 / 10.** I would approve after two minor fixes. The rest of the game rules check out, and the round 1 to 3 dispositions are in the plan. Both fixes are in the *Safety* paragraph of 3.4. It gets wrong how the knife-faced demon scales, and it misses that Tquilla's pre-adventure heal brings each demon fight only up to the abort line.

## What I checked

- KoLmafia `main`: `HellsBellChoirManager` (MD5 order, `value mod count`), `HellsBellsCommand` (`familiar` = 1001, `vibrating` = 010, `none` silences both, refuses unless installed), `FightRequest` (demon counters go up on a win; locket "warm light", "already a photo", "too painful"), `MonsterData` (scaling formulas) and the data files `monsters.txt`, `combats.txt`, `adventures.txt` and `items.txt`.
- I read loathers.net again: natural encounters only, not Peridot or Map the Monsters; 66 a day; the first 7 free; at most 3 a day; the overdressed demon can be yellow-rayed; a flat 10 Meat; the base monster cannot be banished.
- Read-only: Tquilla's preferences (`hpAutoRecovery` −0.05, `betweenBattleScript=smmPreAdventure.ash`, the bunny in the ice house, Choir counters at 0), the 12-06 log (Sing Along, then a melee hit for 33,004), and `smmPreAdventure.ash`, `smmDailyGate.ash`, `smmDailyPolicy.ash` and `smmConsult.ash`.

| Item | Plan | My check |
|---|---|---|
| Barf picks (1001, 1000) | family, angry | 9 mod 3 = 0, 8 mod 3 = 2. Same |
| Noob Cave | crate only, wanderers allowed | `combats.txt` 100 crate; no `nowander` |
| Item drop for c30 | +234% | 30% × 3.34 = 100.2% |
| Block cost | 6 × 4,600 = 27,600 | same |
| Six wishes plus a fax turn | about 290,000 | 289,876 |
| Sunglasses visit, 38.6M / 15M | 1 in 7,100 to 7,200 / 2,770 to 2,800 | 7,116 to 7,217 / 2,765 to 2,805 |
| Item numbers in 2.1 and 6.2 | as listed | all match; 12398 to 12413 are the 16 products |

## Findings

1. **Minor (accuracy, safety), 3.4 *Safety*.** The plan says the knife-faced demon, "at its 10,000 cap, can then hit for about 10,000". But it scales to Tquilla. KoLmafia's `MonsterData` gives a `Scale: 0` monster attack equal to buffed Moxie, defence equal to buffed Muscle, and HP of 0.75 × Muscle, each plus ML. The cap of 10,000 limits the stat before ML is added. With Moxie about 830 (round 3), it hits for hundreds, not 10,000. The real risk is the other way round. Its defence equals Tquilla's own Muscle plus ML, so the melee attack (the 12-06 log shows a plain attack) may miss for several rounds. The Turtle Tamer macro aborts after 8 misses. *Fix:* replace the second and third sentences with: "The knife-faced demon scales to Tquilla: by KoLmafia's model its attack is buffed Moxie, its defence buffed Muscle and its HP three quarters of Muscle, each plus ML, capped at 10,000 before ML. So it hits far less hard than 10,000, but a melee attack may miss it. Wear no +ML for that fight, and expect a few rounds (untested)." Keep the full-HP rule.

2. **Minor (safety, feasibility), 3.4 *Safety* and *Where*, and follow-up 8.** "Nothing heals before a fight" is wrong, and the actual heal is a problem. `betweenBattleScript` is `smmPreAdventure.ash`. When `smm.daily.active` is empty, it heals to `smmDFightHpTarget`. That target is the abort line (25% under `unrestricted` for Tquilla's class), plus five rounds of the zone's worst `expected_damage`, plus 1. At Noob Cave that worst monster is the crate (attack 0), because KoLmafia's zone data has no demons. So every demon fight, the free vibrating test included, starts about 1 HP over the line. The demon answers Sing Along. `smmConsult`'s attack loop (`mark; if !times N; <aborts>; action; goto`) then checks the abort again before its first attack. Even a 7-HP hit stops the fight with the demon alive, and the block halts at its first fight. *Fix:* in *Safety*, replace "so nothing heals before a fight" with "and the pre-adventure script heals only to the combat script's abort line, because KoLmafia's zone data has no demons". Change "before the knife-faced fight, restore HP to full by hand" to "before every demon fight, restore HP to full by hand (Cannelloni Cocoon, no turn)". In follow-up 8, have the worker call `restore_hp(my_maxhp())` before each fight.

## Not verified

- KoL's real scaling and hit formulas, as opposed to KoLmafia's model of them. Also Tquilla's buffed Muscle and ML in the block's outfit, so how many rounds the knife-faced fight takes.
- Whether the locket accepts the demons, whether locket or wished demons drop the conditional foods and drinks, and whether every encounter in a one-monster zone becomes the demon. The plan labels all three untested.
- The KoL wiki, which refuses automated fetches. No sunglasses rate has been published.
