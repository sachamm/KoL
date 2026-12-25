# Amendment round 19: KoL game rules

**Score: 9.9 / 10.** I would approve. Every game rule the amendment relies on still checks out against KoLmafia's code and data and the loathers.net analysis. Round 18's two KoL findings are applied. One nit remains.

## What I checked

- **KoLmafia `main`, still `02f3e33b92` (2026-12-24).** No commit since touches the Choir. I re-read `HellsBellChoirManager` and `HellsBellsCommand`. The zone's encounterable monsters are sorted by MD5 of `hellsbells:<zone>:<monster>`, and the left four bits pick one, modulo the count. `hellsbells familiar vibrating` sets 1001-010. The command sends nothing when the setting already matches. It reads a non-binary setting as `0000000`. Both facts back section 4.1's order (never set `unread` before `hellsbells none`).
- **Barf hash order, recomputed.** MD5 of `hellsbells:442:1759` starts `1492`, 1760 `5dd1`, 1758 `cc5b`. That gives family, garbage, angry. So 1001 picks the family and 1000 the angry tourist, as section 3.4 says.
- **Demons (`monsters.txt` 2547 to 2553).** All have `Scale: 0`, `Init: -10000`, phylum demon and no Meat. The cap is 250, or 10,000 for the knife-faced demon. Only the vibrating demon is `NOWISH`, and none is `NOCOPY` or `FREE`. So "free" for the first 7 vibrating demons comes from the game, not the data, as the plan says. The foods and drinks drop at c30. The base pieces drop at 10, the accessories at 5, and the case at c0.
- **Zones.** Noob Cave is `adventure=240`, underground, wanderers allowed, and its only monster is the crate (100% combat). The crate has HP 1 and Atk 0, and it is not `NOCOPY`. The Dire Warren's only monster, the fluffy bunny, is in the ice house (`banishedMonsters`, prefs read-only, 12-24 15:52). `_workshedItemUsed` is false and `hpAutoRecovery` is −0.05. No phylum banish is active, and no script screeches the demon phylum.
- **loathers.net, read again today.** It confirms natural encounters only, no Peridot or Map picks, the 66 cap, and the first 7 vibrating demons free. It also confirms the three-a-day caps, ">234%" for all three, the yellow ray on the overdressed demon, "can't banish the base monster", and that bells can change at any time in aftercore.
- **Round 18 dispositions.** All of K1 and K2 are in the plan: the familiar check in 6.2's first repeats, in 6.3 and in follow-up 6, and the "turn the bells off" quotation in section 2.

| Figure | Plan | Mine |
|---|---|---|
| Food or drink certain at | +234% | 30 × 3.34 = 100.2% |
| Overdressed fight at the +234% floor | about 5,650 | 15,228 × 3.34 / 9 = 5,651 |
| Six wishes plus the fax | about 290,000 | 6 × 47,546 + 4,600 = 289,876 |
| Sunglasses rate, keeper day, 38.6M | 1 in 4,710 to 5,180 | 66 × 38.6M / 541k to 492k: 4,709 to 5,178 |
| Sunglasses rate, morning, 15M | 1 in 2,770 to 2,800 | 66 × 15M / 358k to 353k: 2,765 to 2,805 |

## Findings

1. **Nit. Section 3.4 *Where*: the wanderer check names only Digitize, Enamorang and voting.** Two wanderer sources that garbo uses are not KoLmafia counters, so a counter check would miss them. One is Monster Habitats from the Book of Facts (`monsterHabitatsFightsLeft`), which `claude-4-garbo-expert.md` lists in garbo's copy chain. The other is the Spooky VHS Tape (`spookyVHSTapeMonsterTurn`). Either could leave a wanderer that comes due in Noob Cave the next morning. That costs one paid turn and no locket entry, and the plan already says "a wanderer is not a miss". Both were clear on 12-24. *Fix:* change the parenthesis to "(Digitize, Enamorang, voting, a Spooky VHS Tape monster (`spookyVHSTapeMonsterTurn`) or Monster Habitats fights left (`monsterHabitatsFightsLeft`))".

Nothing else needs correcting. These are right: the replacement rule, the free vibrating test, the turn cost of the paid demons, the conditional drops and their caps, and the item drop floors. So are the one-monster zone and the ice-house exclusion, the locket rules (once a day per monster, three a day, "warm light", "too painful", "already a photo"), and the one change a day with its evening and morning steps. The HP and knife-faced safety rules are right too.

## Not verified

- Whether the 10-Meat bell is raised by Meat drop. "Never the keeper" holds either way.
- Whether the Hell's Bowels effect's +66% food drop (and the drink's booze drop) adds to item drop for the c30 drops. The block does not rely on it.
- The rules the plan already marks untested: whether the locket takes demons, whether every encounter in a one-monster zone becomes a demon, conditional drops on locket repeats, whether the bells survive removal, and whether steps work after the nightcap.
- The KoL wiki (it refuses automated fetches), OnlyFax's lists, and Crimbo 2026 holiday wanderers.
