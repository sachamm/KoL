# Amendment round 31: KoL game rules

**Score: 9.9 / 10.** I would approve. Every game rule the amendment uses still matches KoLmafia's code and data, loathers.net and Tquilla's own files. Round 30's changes touch no game rule. I found one wording nit, in the heal step of follow-up 8.

## What I checked

- **KoLmafia `main` is still `02f3e33b92` (12-24).** No commit since touches the Choir. I read `HellsBellChoirManager` again. It sorts the zone's encounterable monsters by the MD5 of `hellsbells:<zone>:<monster>`, and the left four bells, read as a number, pick `value mod count`. So in Noob Cave every setting picks the crate. At Barf the order is family, garbage, angry. So 1000 (8 mod 3 = 2) picks the angry tourist and 1001 (9 mod 3 = 0) the family, as 3.4 says.
- **Demon stats (`MonsterData.java`).** HP is 0.75 × (min(Muscle + scale, cap) + ML), attack is min(Moxie, cap) + ML, and defence is min(Muscle, cap) + ML. With scale 0 and no +ML, an ordinary demon has about 187 HP and the knife-faced demon at most 7,500. Tquilla is a Turtle Tamer at level 105 with a melee weapon. Base Muscle is about 11,000, above the 10,000 cap on defence, so a melee hit lands. This matches 3.4 *Safety*.
- **Tquilla's state on 12-25 (read only).** Bells `0000000`. `_hellsBellChoirDemonsDefeated` and `_vibratingDemonsDefeated` are 0. `_workshedItemUsed` is false, `_feelEnvyUsed` 0, `_hotTubSoaks` 0. `_juneCleaverFightsLeft` is 1 and `_mobiusRingPrimed` false, so the cleaver and Möbius exclusions are right. `questDoctorBag` is `step1`, so the bag is harmless today. `hpAutoRecovery` is −0.05. The ice house holds the fluffy bunny. The 12-24 and 12-25 session logs have no line about the Choir or the box.
- **Heal path.** `smmSpendRestoreOwnedHP` (`smmSpend.ash` line 598) turns off mall, NPC and coinmaster buying, removes rests from the recovery lists, and returns false if a rest was used anyway. So it heals without a turn, as 3.4 requires.

| Figure | Plan | Mine |
|---|---|---|
| Item drop for a certain c30 drop | +234% | 30% × 3.34 = 100.2% |
| Knife-faced demon HP, no +ML | at most about 7,500 | 0.75 × 10,000 = 7,500 |
| Overdressed goods at +800% | about 15,200 | 2,615 + 12,613 = 15,228 |
| All ten pieces with Feel Envy | about 30,900 | 30,934 |
| 66 tourists lost at Barf | about 304,000 | 66 × 4,600 = 303,600 |
| Six paid demon turns | 27,600 | 6 × 4,600 = 27,600 |
| Base Muscle | about 11,000 | 10,991 (12-05), level 105 |

These rules all hold:

- the bells, the hash rule, and the 1001 safety setting;
- natural encounters only, and the 66 cap;
- seven free vibrating demons a day, and a turn for each other demon;
- the drops, the conditional drops and the caps of three a day;
- the +234% and +250% floors, and the +330% floor for the extra fights;
- Noob Cave as the zone, and the exclusion of the ice-house monster;
- the locket: three reminiscences a day, each monster once, and its three result texts;
- Feel Envy (three a day), the yellow ray, and three wished fights a day;
- the five hot tub soaks;
- one workshed change a game day, with the evening install and the morning return;
- full HP, and no +monster level for the knife-faced demon.

## Findings

1. **Nit. Follow-up 8, the heal step: "which turns off buying and rests" can be read as "turns off buying, then rests".** The function does the opposite. It takes rests out of KoLmafia's recovery and reports a rest as a failure. Read the wrong way, the step would look like it spends a turn, because a rest costs one once the free rests are gone, and the scripts save free rests for the Cincho. That would contradict 3.4's "restore HP to full without spending a turn". The behaviour is right; only the wording is unclear.
   *Fix:* replace "`smmSpendRestoreOwnedHP(my_maxhp())`, which turns off buying and rests, not a raw `restore_hp`" with "`smmSpendRestoreOwnedHP(my_maxhp())`, which allows neither buying nor resting (a rest would cost a turn), not a raw `restore_hp`".

## Not verified

- The rules the plan marks untested: that the locket takes the demons, that every encounter becomes a demon, drops on locket repeats, that the bells survive removal, and steps after the nightcap (opening the box included).
- Whether the six other demons can be wished for, and whether a faxed vibrating demon is free. The plan charges it a turn, which is the cautious side.
- Whether the 66 cap counts the free vibrating demons. The plan assumes it does, which is cautious.
- How much a hit loses against the knife-faced demon's 10,000 defence. The plan's "one to three hits" and its full-HP rule cover either case.
- The KoL wiki (it refuses automated fetches), OnlyFax's live lists, and holdings since 12-05.
