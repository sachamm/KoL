# Amendment round 18: KoL game rules

**Score: 9.9 / 10.** I would approve. Every game rule the amendment relies on checks out. Round 17's Sword finding is fixed. Two nits remain: one about wording and one about evidence.

## What I checked

- **KoLmafia `main`, still `02f3e33b92` (2026-12-24).** No commit since round 17 touches the Choir. I re-read `HellsBellChoirManager`: the hash is `hellsbells:<location>:<monster>`, sorted, and indexed by the left four bells modulo the number of monsters that can be met there. I also re-read the `monsters.txt`, `items.txt`, `combats.txt` and `adventures.txt` rows.
- **Barf hash order, recomputed.** I took the MD5 of `hellsbells:442:<id>` for 1759, 1760 and 1758. Sorted, they give family, garbage, angry. So 0000 and 1001 pick the family, 0001 the garbage tourist, and 0010 and 1000 the angry tourist. That matches section 3.4.
- **Demons.** All seven have `Scale: 0`, `Init: -10000` and no Meat. The cap is 250, or 10,000 for the knife-faced demon. Only the vibrating demon is `NOWISH`. The foods and drinks drop at c30. The mask, harness and chaps drop at 10, and the accessories at 5. The case is c0. Item numbers 12396 to 12413 and 12453 match 6.2. Autosell is 66 for a base piece and 6 for an accessory.
- **Noob Cave.** Its only monster is the crate (`combats.txt`: 100, crate). The crate is not `NOCOPY` and has no drops, so the collector demon gives nothing there.
- **Read-only prefs (12-24 15:52).** The bells are `0000000`. `_workshedItemUsed` is false. The ice house holds the fluffy bunny. The Sword's target is 733, with 0 kills. `hpAutoRecovery` is −0.05.
- **loathers.net, read today.** It confirms the 66 cap, natural encounters only, no Peridot or Map the Monsters picks, the first 7 vibrating demons free, ">234%" for all three, the yellow ray, "can't banish the base monster", and bells changeable at any time in aftercore.
- **Sword.** `smmIRFamiliarBonus` and `smmIRExpectedOutputs` give a copyable non-boss foe the target's item drops while kills are under 100, and keep the foe's own Meat. The seed needs fewer than 3 locket fights used that day. The block uses none, because its fights are natural. `smmIRSimpleLoot` rejects the abdominous and boozehound demons (c drops), so the route never brings the Sword to their repeats.
- **Round 17 dispositions.** All ten are in the plan: two reminiscences and two turns, both Sword figures, the `my_familiar()` check, the +520% wording, re-seeding after any run, and "one to four days" in section 7.

| Figure | Plan | Mine |
|---|---|---|
| Food or drink certain at | +234% | 30 × 3.34 = 100.2% |
| Sword drops per kill at +800% / +520% | 0.9 and 0.45 / 0.6 and 0.3 | 0.90, 0.45 / 0.62, 0.31 |
| Knife-faced HP, KoLmafia model | at most about 7,500 | 0.75 × 10,000 |
| Kill cap after the block's 7 / 4 | 59 / 62 | 66 − 7 / 66 − 4 |
| Block cost | about 30,000 | 27,600 + about 2,000 |

## Findings

1. **Nit. Section 6.2, the first abdominous and boozehound repeats by hand.** The rule that the familiar must not be the Sword of S Words lives only in a parenthetical in 3.4 *Dress* ("here and in the extra fights and first repeats"). The 6.2 step that tells Sacha to "fight one locket repeat of each by hand" does not repeat it. A morning repeat is where kills are 0, so a Sword left out from the day before would swap the foods and drinks for urchin urchin's loot. The plan would then read that as "nothing drops", remove the model rows and buy the copies. The route itself is safe (see above), so this affects only the hand step. *Fix:* in 6.2, after "at +250% item drop or more", add "with a familiar other than the Sword of S Words (section 3.4 *Dress*)".
2. **Nit. Section 2, the row "Every natural encounter with the picked monster becomes the demon".** The row's evidence can be stronger. loathers.net also says that in aftercore "you can turn the bells off to ensure you can still encounter the desired monster". That means the picked monster cannot be met at all while the bells are on, which is the rule the block relies on. It stays untested for a one-monster zone. *Fix:* add that quotation to the row's evidence, and keep the status "implied, untested".

Nothing else needs correcting. The free vibrating test, the 66 cap, the turn cost of paid demons, the conditional drops and their caps, the item drop floors, the zone choice and the ice-house exclusion are right. So are the wanderer checks, the locket rules (one reminiscence per monster a day, "warm light", "too painful", "already a photo"), the one-change-a-day rule with the evening and morning structure, and the HP safety rules.

## Not verified

- Whether the 10-Meat bell is raised by Meat drop. "Never the keeper" holds either way.
- Whether the Sword's swap also covers conditional drops and the c0 case. The block keeps the Sword out, so this does not matter there.
- The 99 to 100 Sword kills a day on 12-04 to 12-15, and garbo's item drop at Barf. Neither is in the daily data files I read.
- Whether Crimbo 2026 has holiday wanderers in ordinary zones. The plan's "a wanderer is not a miss" covers it either way.
- The rules the plan already marks untested: whether the locket takes demons, whether every encounter in a one-monster zone becomes a demon, conditional drops on locket repeats, whether the bells survive removal, and whether steps work after the nightcap.
- The KoL wiki (it refuses automated fetches) and OnlyFax's lists.
