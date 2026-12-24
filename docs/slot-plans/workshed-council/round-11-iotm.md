# Round 11: IoTM completionism

**Score: 9.7 / 10.** Every permanent item I could find for the owned worksheds is covered, with a workable route, and the Choir advice is sound. What remains is one missing prerequisite on the new wish route, and two missing sentences.

## Checked

Section 6 and its follow-ups, against KoLmafia's data files, the 12-23 locket file, the stored OnlyFax list and Museum ranks, the 12-05 capture, current preferences, the logs of 12-20 to 12-24, and the tattoo, completion and diet code. I read the round 9 and 10 papers before finishing my own view.

**Confirmed**

- All seven demons (2547–2553) are among the 205 missing. Only 2548 is `NOWISH`, and OnlyFax lists it. `smmCFaxCandidates` does take the lowest number first.
- The overdressed demon has exactly the ten equipment pieces. The two food and drink demons have the other six products at 30%, and 30% × 3.34 is just over 100%.
- The Cenobite outfit is the four pieces named. The three Finery pieces form one zap group. The hairpin, one garment and the box are in the 12-05 capture.
- The Artist quest is still `unstarted`, and `smmIotmTattoos.ash` needs it finished.
- Sums: six wishes with turns, 298,464; the two questions, about 40,000 and 43,000 to 81,000.
- **Round 10's four IoTM findings** were done: overdressed demon first, photocopy fought by hand, two questions, one buyer for the Cenobite set.

## Findings

1. **Minor: the food and drink wishes should wait for #579 (6.2, 6.3, follow-up 6).**
   - Section 6.2 says Choir goods are not placed until #579's do-not-buy list exists. Follow-up 6 puts the wishes among the first steps and does not mention #579, which is still open.
   - If the abdominous and boozehound demons do drop their products, all six are then held through a diet run. `smmDietLoadMuseumSpare` calls `smmMuseumSpareCopies` for every held food and drink, which looks up and stores the rank. This is the route round 9 recorded for Manhabbadon and Sheolive bread, the only two Choir ranks stored today.
   - Four more items would then become purchase candidates for the spending step, each 200,000 to 350,000 to #1 by the snapshot. That is what 6.2 wants to prevent. Round 9's remedy, placing each copy at once, was replaced in round 10 by the wait for #579.
   - **Fix:** in 6.3 and follow-up 6, add "make the food and drink wishes only once #579's list holds the Choir products". The overdressed demon can go first, since its drops are not diet candidates; keep them out of the route's reach until then.

2. **Nit: the Choir answer changes the other demon spending, and the plan does not say so (sections 1, 6.3, 6.4).**
   - Option (a) gives all seven demons, and probably the Choir goods, from one block of fights. The fax, about 300,000 of wishes and the single copies would then be unnecessary.
   - Section 1 item 5 lists the Choir box last, as if the questions were independent.
   - **Fix:** put the box first in item 5 and add "if you open it, skip the wishes, the fax and the Choir purchases". Under (b), (c) or (d), nothing changes.

3. **Nit: six wished fights do not fit in one day (6.3).**
   - The game allows three wished fights a day. KoLmafia counts them in `_genieFightsUsed`; the limit of three is from my own knowledge, not a saved source.
   - **Fix:** add "at most three a day, so at least two days".

## The Choir decision

Handled correctly. The box stays shut, nothing waits for it, and options, costs, precedent, date and default are stated. Both the tattoo and the demons have routes without it. Recommendation (c) is right.

## Not verified

- Whether the six demons can be wished for, and whether they then drop anything.
- Whether OnlyFax delivers the vibrating demon.
- The Artist quest's real turn cost, a sunglasses drop rate, and what a luxury garment contains.
- The "about 117" fax candidates ahead of the vibrating demon: 185 missing monsters have lower positive numbers, but I did not recompute which are reachable.
- Holdings after 12-05, including the box.
