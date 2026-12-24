# Round 18: KoL game rules

**Score: 9.9 / 10.** The workshed rules, timers, zones and visit schedule are right, and Feel Envy is the right skill for the first demon wish. One nit: Feel Envy is described as stronger than Tquilla's own logs show.

## What I checked

I read the plan, sources, dispositions, snapshot and the round 17 changes. I tested the game claims against the saved KoLmafia data and code, the Choir article, `smmConsult.ash`, KoLUtils, today's stored preferences and the December session logs. I read the KoL papers of rounds 13 to 17 before the log checks. While searching the folder I saw one line of the round 18 IoTM paper. It said that the overdressed demon's gear can be yellow-rayed, which I already had from the Choir article, and I did not open the paper.

- **Round 17 change for my role: done and right.** Section 6.3 uses Feel Envy, and the January deadline is gone from sections 1 and 6.3.
- **Feel Envy on ordinary drops: confirmed in play.** On 12-05 it was cast on a sponge, and all four drops came at once. They have fixed rates of 10%, 9%, 1% and 5%, about 1 in 220,000 by luck. The overdressed demon's pieces are plain 10% and 5% drops, so they should behave the same way.
- **Account state on 12-24:** the Artist quest, the ice house bunny and the TakerSpace supplies are as the plan states.
- **Zones:** The Dire Warren (no wandering monsters) and Menagerie Level 1 are underground and always a fight. Barf Mountain is indoor. The labyrinth is underground.
- **Asdon sums:** 13 bottles for the first drive, 1,234 for 3,000 turns, 224 a Barf day, and 740 fuel for today's switch all recompute.

## Findings

1. **Nit: Feel Envy does not make a monster drop "everything it has" (6.3 step 1, sources).**
   - **Evidence:** from 12-01 to 12-03 it was cast on eight hostile intelligent aliens. KoLmafia lists five drops for each, at a fixed 0.1%, and none of the 40 chances paid. On 12-16 it was cast on two moai. Both gave the 15% drop and neither gave the 0.1% one. So it works on ordinary drops, but apparently not on the very rare ones.
   - **Why it matters:**
     - The attentive demon carries the 38.6 million sunglasses case, with a "very high rejection chance". Read literally, the sentence suggests that one 50,000 wish would produce it.
     - The consult script makes the same mistake. It valued an alien's drops at about a trillion Meat, and on 12-01 and 12-03 it spent all three casts in the Spacegate. On such a day none is left for a demon fought later.
   - **Fix:**
     - In step 1, write "which makes a monster drop all its ordinary items (not very rare ones such as the sunglasses case)".
     - Add "on a Spacegate day, fight the demon first, because the consult script may spend all three casts there".
     - In step 3, add "cast a spare Feel Envy on the attentive demon, since it costs nothing, but do not wish for that demon in the hope of the case".
     - In `sources.md`, add the sponge, alien and moai results.

**Better uses considered:** following Feel Envy with a free kill, to save the demon's turn. The three main kinds of free kill were fully used on all nine December days I sampled, so this only moves the saving from another fight. I found no better use of an owned workshed.

## Not verified

- Feel Envy on one of these demons, and whether a wished demon drops anything without the Choir. The first wish tests both.
- Why the aliens dropped nothing. A rejection of very rare drops is my inference. KoLmafia's 0.1% may also stand for an unknown rate.
- The mechanics that the plan labels untested: evening steps after the nightcap, the late TakerSpace delivery, the overnight consult wait, mining turns and the cabinet's timer, labyrinth rooms and the pill, and what picks the cream. Each has a cheap check or a way round it.
- The sunglasses drop rate, stock since 12-05, and today's prices. I fetched none.
