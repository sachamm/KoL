# Round 12: KoL game rules

**Score: 9.7 / 10.** The workshed rules and the schedule are right. The demon wishes in 6.3 are valued as a one-off, but the locket can repeat them daily, which changes the question put to Sacha.

## What I checked

I read the plan, sources, dispositions and the change since round 10. I checked them against the saved KoLmafia code and data, the Choir article, December logs and fresh pricegun sales (item IDs only).

- **Round 11 disposition for my role:** the yellow ray's timing is now in 6.3. Done.
- **Confirmed:** the pill rule; The Dire Warren and Menagerie Level 1 (underground, 100% combat); the walk-away choices; only the vibrating demon is `NOWISH`; +234% item drop makes a 30% drop certain; the Asdon, Crimbo and wish sums.

## Findings

1. **Minor: a wished demon can be fought again every day from the locket (6.3, 6.4, follow-up 6).**
   - **Rule:** the locket gives three fights a day, each with a different monster it holds. On the days I sampled, Tquilla spent them on cheap drops or Witchess pieces.
   - **Gap:** 6.3 counts each demon's drops once, so the wishes "cost about 130,000 to 185,000 net".
   - **Value, if the demons drop their items without the Choir** (the unknown the plan already tests with its first wish):
     - *Overdressed:* a full yellow-rayed set is about 36,000 at the latest sales. Each piece sells about 7 a day, so one set a day fits the 15% share. After the discount and a turn, that leaves about 28,000 a day. Without a ray, a demon yields about 12,000 (round 10 efficiency paper).
     - *Food and drink:* about 16,000 a day at the 15% share (finding 2), from a fight each every few days.
     - Together that is roughly 40,000 a day now, less the displaced locket fights. With the plan's own three-week halving it totals about 1.2 million. Those three wishes cost about 150,000 with turns, repaid in under a week.
   - **Effect:** Sacha would decide on the wrong price, and delay costs money because prices are falling.
   - **Fix:** in 6.3 add: "If the first wish drops its equipment, the locket can repeat each demon once a day. Estimate about 40,000 a day at current prices, falling. Wish for the food and drink demons as soon as #579 allows." Say in 6.4 that this income may not need the box. In follow-up 6, add the repeat fights. The route's `smm.IR.conditionalDropsFile` already accepts locket drop models for the foods and drinks, which KoLmafia marks conditional.

2. **Nit: the Choir's food and drink income ignores the 15% share (6.4).**
   - **Evidence:** 78,000–80,000 a day means selling one of each of the six products daily. In the last three days all six together sold 23 copies, under 8 a day. At a 15% share that is about 18,000 a day before discount. The equipment line beside it does apply the share, so "about 125,000 a day" mixes two bases.
   - **Effect:** none on the recommendation; it strengthens (c).
   - **Fix:** add "about 18,000 at a 15% share", and call 125,000 an upper limit.

3. **Nit: the train can copy one Choir food (6.3).**
   - **Evidence:** in the logs of 12-17 to 12-23, all 81 "more of that food you just found" stops were the first Trackside Diner stop after a monster dropped food. None came at a later stop.
   - **Use:** fight the abdominous demon just before the fight that reaches the diner, with the train set in. That is worth about 12,000–18,000.
   - **Fix:** one sentence in 6.3. It is untested for these foods.

## Not verified

- That a wished or reminisced demon drops anything without the Choir. Finding 1 rests on it. KoLmafia marks the foods and drinks conditional, but not the equipment.
- The three-a-day locket limit is from the logs and garbo's code, not the wiki.
- The value of the displaced locket fights and of the yellow ray garbo would give up; I did not price either.
- The three-week halving is the plan's assumption.
- The mechanics the plan labels untested, the sunglasses drop rate and current stock in Hagnk's.
