# Round 5, reviewer 5: IoTM completionism

**Score: 10.0 / 10**

I would act on the plan unchanged. I found no defect in my specialty.

## Must fix

None.

## Optional polish (no points taken off)

- **Name the skill check's source.** Section 4 says Self-Esteem "is not in the captured skills". The state captures do contain the name, but only in the list of restricted skills, not in the known or permed lists. The statement is right. *Fix, if wanted:* say "not in the captured list of known skills".

## Round 4 fixes checked

- **Skill arrival.** Section 8's first check now adds: "If it is 21 or more, Incredible Self-Esteem arrived too."
- **Cookie evidence.** Section 4 now gives 221 cookies in the Display Case on 2022-05-09 and calls it "good evidence, not proof". I reread the April to June 2022 logs: the only buying is a standing order at 10 Meat, repeated about 80 times, against listings of 8,300 to 10,000. It cannot have filled. The 221 matches the stored ranking line in that day's log.
- **Limit comparison.** "Pass 100 turns, held to 40 only by the daily budget" is right: (500,000 + 7,000) ÷ 4,500 is about 113, and 180,000 ÷ 4,500 is 40.
- **Late switch.** Follow-up 1 switches away from New-You in a late task, after the completion phase, so a quest is not abandoned.

## Verified afresh

- **Paid-quest limits.** At a turn value of 4,500 and a 7,000 Meat cookie:
  - 14 to 21 points: 500,000 ÷ 7 + 7,000 = 78,400, about 17 turns.
  - 21 to 30 points: 500,000 ÷ 9 + 7,000 = 62,600, about 14 turns.
  - At 50,000: about 3 turns.
  - The 50,000 and 500,000 bounds and the 180,000 budget match `smmCompletion.ash`.
- **Worst case.** 16 quests at 5 to 40 casts is 80 to 640 turns, or 0.36M to 2.88M Meat.
- **Ownership.** The preferences show no New-You quest this ascension, so a missing skill does not contradict 21 points. No printer recipe is unlocked.
- **Skills goal.** Self-Esteem is absent from the known and permed skills in every capture. Two repository scripts cast it when known. Follow-up 4 adds it to issue #567's list. The ascension trigger covers the fact that it is given again only by a New-You message.
- **Self-Esteem's value.** KoLmafia's modifiers give Always be Collecting +100% Meat and +50% items, and Work For Hours a Week +5 familiar weight. That supports 62.5 Meat a turn.
- **Locket and copiers.** All five Video Game monsters and the Xiblaxian political prisoner are marked NOCOPY.
- **Fit with the goals.**
  - Completionism covers owned IoTMs, so buying none is right.
  - Ride-alongs come first and paid turns go through the value test and both caps, as section 3.4 of the daily-goals plan requires.
  - The audit still lists New-You and Xi as not owned. Follow-up 4 corrects it and adds the VIP row to `completion.read`.
- **Done at 30 points.** The source notes support it.

## Could not verify

The live VIP total, the Options page list, the true schematic odds, and whether VIP points survive a switch. The plan states and guards against all four.
