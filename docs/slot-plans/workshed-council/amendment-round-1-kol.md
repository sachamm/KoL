# Amendment round 1: KoL game rules

**Score: 9.5 / 10.** I would approve after minor fixes. The Choir mechanics, the Barf hash order, the drop arithmetic and the workshed visit structure are right. The weak points are one unlabelled assumption (the locket accepts the demons), the safety reasoning for the knife-faced demon, and the overdressed fight in the block, which can be made certain.

## What I checked

- KoLmafia `main`: `HellsBellChoirManager`, `HellsBellsCommand`, `FightRequest` (demon counters), `ApiRequest` (KoLmafia reads the bells from the status API), `AreaCombatData`, plus `monsters.txt`, `combats.txt`, `adventures.txt` and `outfits.txt`. I also read the loathers.net analysis and the 12-05 state capture and 12-06 log (derived figures only).
- I recomputed the MD5 order for Barf (zone 442): family, garbage, angry. So 1000 picks the angry tourist and 1001 the family, as the plan says.
- Noob Cave: one monster (crate), combat rate 100, wanderers allowed. The Dire Warren is `nowander` but its bunny is in the ice house. No other always-open single-monster zone is `nowander`, so Noob Cave is the right pick.
- The demons: Init −10000, no Meat. Knife-faced cap 10,000, the others 250. Only the vibrating demon is NOWISH. Hellish Leathers is outfit 192, with the face-knife.

| Figure | Plan | Mine |
|---|---|---|
| Item drop for a certain c30 drop | +234% | 30% × 3.34 = 100.2% |
| Overdressed pieces at +800% | about 6 | 3 × 0.9 + 7 × 0.45 = 5.85 |
| Six wishes plus turns | 285,000 | 285,276 |
| Break-even rate at 38.6M (two columns) | 1/14,600, 1/5,300 | 1/14,640, 1/5,330 |
| Break-even rate at 15M | 1/5,700, 1/2,100 | 1/5,690, 1/2,070 |
| Full Cenobite set from one fight | "probably" | 0.9³ × 0.45 = 33% |

## Findings

1. **Minor, sections 2 and 3.4: locket acceptance is assumed.** No source says the combat lover's locket can photograph these demons. KoLmafia's fight parser handles a refusal ("too painful") for monsters the locket will not take. The block's main return (285,000 of avoided wishes) depends on it. *Fix:* add a row to section 2: "The locket accepts the Choir demons | untested | The free vibrating fight tests it. If it is refused, fight only the abdominous, boozehound and overdressed demons, for their goods (about 95,000 for 13,800 of turns), and drop the other three."

2. **Minor, section 3.4: the safety reasoning is wrong, though the conclusion holds.** Init −10000 only means Tquilla acts first. Tquilla's combat opens with Sing Along, and the 12-06 log shows tourists (also Init −10000) hitting back in round 1 before the kill. The knife-faced demon scales to its 10,000 cap, because buffed Muscle is about 46,000. Moxie is only about 1,200, so it hits every time, for roughly 9,000 to 12,000 before damage reduction. Max HP was about 81,000, so one hit is safe. Muscle far above the demon's 10,000 defence means the follow-up attack connects. *Fix:* "The demons act only after Tquilla's first action. The knife-faced demon then hits for about 10,000, against about 81,000 HP, and dies to the next attack (33,000 to 39,000). Check that maximum HP in the item-drop outfit is above 25,000."

3. **Minor, sections 3.4, 6.1 and 6.4: the overdressed fight can be certain.** Section 6.3 already uses Feel Envy (or a yellow ray, which loathers.net confirms works) on a wished overdressed demon. The block does not. Without it, the full set comes one time in three, and section 6.4 calls it "probably". *Fix:* in the block's *How*, add "Use Feel Envy on the overdressed demon (a yellow ray if none is left)". All ten pieces then drop, about 38,000 at the averages instead of about 15,000 expected, and the Cenobite set is certain. Change "probably the Cenobite set" to "the Cenobite set", and add the step to follow-up 8.

4. **Nit, section 2: "every natural encounter becomes the demon" is labelled documented.** The hash rule only says which monster kind is picked. No source says every encounter of it is replaced. *Fix:* label it "inferred (hash rule, the 66 cap and 'transforming 7 delay turns into 7 free fights'); the first fight confirms it".

5. **Nit, sections 3.4 and 8: wanderers versus misses.** Noob Cave allows wanderers, but the stop rule "after two misses" does not tell a wanderer from a zone monster. *Fix:* "Count only a crate as a miss. A wanderer is retried. Before the block, check that no wanderer counter (Digitize, voting, Kramco, Enamorang) is due."

6. **Nit, sections 3.4 and 6.1: the sunglasses table and the "free try".** Column 1 is labelled "at Barf", but at Barf every demon also loses a tourist, so only column 2 applies there. Column 1 needs 66 natural free fights a day, and Tquilla has far fewer. Section 6.1 calls the attentive demon "one free try", but it is one of the six paid turns. *Fix:* label column 1 "only in free-fight zones, which give far fewer than 66 a day", and write "one try within the block's cost".

## Not verified

- Whether the game replaces every encounter of the chosen monster, and whether demons in free-fight zones stay free.
- Whether the demons can be wished for, faxed (OnlyFax) or locketed, and whether the conditional foods and drinks drop from locket fights.
- Whether the bells survive removal, and whether Noob Cave is excluded from replacement in the game, as opposed to KoLmafia's model.
- The KoL wiki was not read. The black sunglasses drop rate is unpublished.
