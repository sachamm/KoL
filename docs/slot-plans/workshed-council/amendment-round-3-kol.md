# Amendment round 3: KoL game rules

**Score: 9.7 / 10.** I would approve after one minor fix. The rules the amendment uses are right, and the round 1 and 2 dispositions are applied. One safety point is left: the HP floor for the knife-faced fight does not allow for Tquilla's own combat script.

## What I checked

- KoLmafia `main`: `HellsBellChoirManager` (MD5 order, `value mod count`), `HellsBellsCommand` (bell names: `familiar` = 1001, `vibrating` = 010), `LocketManager` and `FightRequest` (locket "warm light", "already a photo", "too painful"; the demon counters), `CampgroundRequest.workshedItems`, and `monsters.txt`, `combats.txt`, `adventures.txt` and `items.txt`.
- loathers.net's Choir page, read again. It says "an extra 10 meat per fight", natural encounters only, 66 a day, the first 7 vibrating demons free, and the 3-a-day caps. It also advises banishing a zone's other monsters to meet the demon more often.
- Read-only: Tquilla's preferences, the 12-05 state capture and the 12-24 session log (derived figures only), and `smmConsult.ash` and `smmDailyPolicy.ash` for how the fights would be run.

| Item | Plan | My check |
|---|---|---|
| Barf order | family, garbage, angry | MD5 recomputed: 1759, 1760, 1758. Same |
| Workshed list | 16, six owned IoTMs | 16; Choir 12397 not tradeable, box and case tradeable |
| Noob Cave / Dire Warren | crate only, wanderers / bunny, `nowander` | same; bunny is in the ice house |
| Item drop for c30 | +234% | 30% × 3.34 = 100.2% |
| Six wishes plus fax turn | about 290,000 | 289,876 |
| Sunglasses rate at 38.6M | 1 in 4,710 to 5,180 | 1 in 4,709 to 5,178 |
| Locket per day | three, each monster once | `_locketMonstersFought`; yes |
| Wished fights per day | three | yes |

## Findings

1. **Minor (safety), section 3.4 *Safety*, and follow-up 8.** The 25,000 HP floor assumes the knife-faced demon answers once. That is not certain. The `[ default ]` section of `unrestricted.ccs` runs `smmConsult.ash`, which builds the opener for each monster: Sing Along (cast 241 times on 12-24, song Food Vibrations), the Heartstone steal when it is worn, debuff rounds when a monster's stats outrun Tquilla's, and Feel Envy. Against attack 10,000 and Moxie about 830, every round that does not stagger costs about 10,000 to 12,000. Also, every consult macro starts with `abort hppercentbelow 20` (the Turtle Tamer line in `smmDailyClassHpAbortPercent`, seen in the 12-24 log). With a 96,000 maximum, one hit from 25,000 crosses that line, so the fight stops with the demon alive and the block halts. The morning block also comes before `smmdaily`'s own heal: on 12-24 Tquilla was at 2,337 of 59,030 until the run restored 56,693. *Fix:* in *Safety*, write: "Before the knife-faced fight, restore HP to full by hand, without spending a turn. The combat script may act more than once before it attacks, and it aborts below 20% of maximum HP. If full HP cannot be reached, skip the knife-faced demon that day." Add the same check to follow-up 8.

2. **Nit, section 2, row "Installing, fuelling, driving and consulting work after the nightcap drink".** The evening Choir install also needs its bells silenced after the nightcap, and that step is not listed. *Fix:* add "and setting the Choir's bells" to that row. If silencing is refused that evening, the morning return silences the bells before removing the Choir (section 4.1). No fight comes before that.

3. **Nit, section 2, row "Every natural encounter with the picked monster becomes the demon".** loathers.net supports this more directly than the row says. It advises banishing a zone's other monsters to meet a demon more often, and it says that banishing the base monster stops its demon. That is also why the ice-house zone is excluded. *Fix:* add both points to the row's evidence, and keep the "untested" label until the first block.

## Not verified

- Whether the "10 Meat" bell is flat or multiplied by Meat drop. If it is multiplied (about +1,700%), the keeper figure rises to about 140,000 to 160,000. That is still under the train set's 188,000 to 237,000 with items, so "never the keeper" still holds.
- Whether the locket accepts the demons, whether locket or wished demons drop the conditional foods and drinks, and whether demons that replace monsters in free-fight zones stay free. The plan labels all three untested.
- How many rounds the consult script actually uses against a knife-faced demon. I read the code but did not run it. The KoL wiki was not read, and no sunglasses rate has been published.
