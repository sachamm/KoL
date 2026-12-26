# Amendment round 27: KoL game rules

**Score: 9.9 / 10.** I would approve. Every game rule the amendment relies on still matches KoLmafia's code and data, and round 26's fixes are in the plan. I found one nit: round 26's Lil' Doctor bag fix, and round 25's Möbius check, reached section 3.4 but not the worker spec in follow-up 8.

## What I checked

- **KoLmafia `main` is still `02f3e33b92` (r29560).** `HellsBellChoirManager` has not changed since `009979e31a` (12-12). The locket preference commit (#4079) is r29559, which matches follow-up 10's "r29559 or later".
- **Data files, downloaded again.** `combats.txt` gives Noob Cave 100% combat with one monster, the crate. `adventures.txt` gives it no `nowander` flag, so wanderers can come, as 3.4 says, and The Dire Warren is `nowander`, as section 5 says. All seven demons are `Scale: 0`, `Init: -10000` and phylum demon, with no Meat. Only the vibrating demon is `NOWISH`. The knife-faced cap is 10,000 and the rest 250. Foods and drinks are c30, base pieces 10, accessories 5 and the case c0. Hellish Leathers (outfit 192) is the mask, harness, chaps and face-knife. Driving Observantly is +50% Meat and +50% item drop.
- **Sword of S Words in `FightRequest`.** Kills are counted to a cap of 100 a day (`_swordOfSWordsKills`), which matches garbo's 99 to 100. "Kill a lot of these guys" sets the target from inside a fight, so a seed needs a fight with the demon, as 3.4 says. `dailylimits.txt` allows 3 target changes a day.
- **The combat script.** `smmConsult.ash` has no banish and no monster replacement (no Macrometeorite, Back-Up or CHEAT CODE). It olfacts only in the targeted helpers, not in the default kill. Spikes and Avalanche are armed only by callers. So nothing in the script turns a demon into another monster.
- **Tquilla's settings (read only).** Bells `0000000`, `_mobiusRingPrimed` false, `mappingMonsters` false, `questDoctorBag` `step1`, `_workshedItemUsed` false, Habitats and Gregarious fights 0.
- **Round 26 dispositions.** All seven are in the plan as recorded.

| Figure | Plan | Mine |
|---|---|---|
| Item drop for a certain c30 drop | +234% | +233.3% |
| Overdressed copies a fight at +800% | 0.9 and 0.45 | 0.9 and 0.45 |
| The same at +520%; largest gap in 100 kills | 0.6 and 0.3; about 31 | 0.62 and 0.31; 31 |
| Overdressed goods at the +234% floor | about 5,650 | about 5,640 |
| Block cost with visit and risk charge | about 62,000 | 27,600 + 1,715 to 2,000 + 22,000 + 10,000 = about 62,000 |
| Demons left after the block, at the 66 cap | 59 | 59 (the 7 include the free vibrating demon) |

## Findings

1. **Nit. Follow-up 8 (#646): two of 3.4's pre-fight checks are missing from the worker spec.**
   - Section 3.4 *Dress* checks that `_mobiusRingPrimed` is false before the first fight, and that `questDoctorBag` is not `unstarted`, or else excludes the Lil' Doctor bag. Both stop a noncombat (choice 1562 or 1340) from landing inside the block.
   - Follow-up 8 spells out the dress string's exclusions and names `mappingMonsters` checked false. It does not name either check. Round 26's finding K2 asked for the bag's conditional exclusion in follow-up 8 too, and the disposition applied it to 3.4 only.
   - It matters for the worker: `smmAutomation.ash` (line 1248) adds `equip Lil' Doctor™ bag` to the dress whenever `questStage("questDoctorBag") <= -1`. Today the quest is active, so the risk is very small.
   - *Fix:* in follow-up 8, after "`mappingMonsters` checked false before the first fight", add: "and `_mobiusRingPrimed` false; when `questDoctorBag` is `unstarted`, also `-equip Lil' Doctor™ bag` in the dress string."

Nothing else needs correcting. These rules all hold: the bells and the hash replacement rule, natural encounters only, the 66 cap, the free vibrating demons and the paid others, drops, caps and conditional drops, the +234% floor, the Noob Cave choice and the ice-house exclusion, the locket rules (three a day, each monster once), Feel Envy and the three wished fights a day, the one change a game day and the evening and morning visit, and the full-HP stops.

## Not verified

- The rules the plan marks untested: locket acceptance, every encounter becoming a demon, drops on locket repeats, the bells surviving removal, and steps after the nightcap.
- Whether the Sword swaps a fight's drops or adds its target's. The plan's dress check (no Sword in the block) is safe either way.
- Whether a Lucky! adventure or a Crimbo or holiday wanderer can come in Noob Cave. The plan already treats any wanderer as not a miss.
- Whether a faxed vibrating demon is free. The plan charges it a turn, which is the cautious side.
- The KoL wiki, which refuses automated fetches, and OnlyFax's lists.
