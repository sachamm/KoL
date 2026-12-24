# Round 17: KoL game rules

**Score: 9.7 / 10.** The workshed rules, timers, zones and visit schedule are right. One minor finding: section 6.3 overlooks a skill Tquilla already has, so its deadline and its Barf-day value for the overdressed demon are wrong.

## What I checked

I read the plan, sources, dispositions, snapshot and round 16 changes. I tested the game claims against the saved KoLmafia data and code, libram, garbo, KoLUtils and the November and December session logs. I then read the round 16 paper and searched the older ones.

- **Choir bells (round 16): right.** I recomputed KoLmafia's formula for Barf Mountain (zone 442). 0000 replaces the tourist family, 0001 the garbage tourist and 0010 the angry tourist. Choice 1643 is the Choir's and can be walked away from.
- **Rum: right.** Without vodka the train adds about 145 bottles a day against 224 burned, so 25,000 last about 315 Barf days.
- **Zones:** the Dire Warren and Menagerie Level 1 are underground and always give a fight. The Dire Warren has no wanderers. Barf Mountain is indoor. The labyrinth is underground.
- **Pill record:** 11 underground fights survive nine others, by KoLmafia's "more than 10 of 20" rule.
- **Demon drops:** the rates match `monsters.txt`. +900% item drop gives about 22,000 of the 38,000, and +234% makes a 30% drop certain.

## Findings

1. **Minor: Feel Envy collects the overdressed demon's drops without a yellow ray, so the January 2 deadline is unnecessary (1, 6.3, follow-up 6).**
   - **The plan says:** make the wish late on a labyrinth day, because garbo keeps Everything Looks Yellow running on Barf days. After that date only high item drop is left, for 22,000 of 38,000.
   - **Evidence:**
     - Tquilla has Feel Envy (Emotion Chip, 3 uses a day). `docs/daily-script.md` says "the monster drops every item it has". The wiki, read in a search excerpt, says that it gets all items from the defeated foe and does not kill it.
     - KoLUtils' `yellowRaySkillData()` checks Everything Looks Yellow for the yellow rocket, but not for Feel Envy.
     - The logs show it cast on 12-16 and on no other day from 12-06 to 12-23.
     - No earlier council paper mentions it.
   - **Effect:** about 16,000 Meat more for each overdressed demon fought on a Barf day, both for the first wish and for each daily repeat from the locket. It also removes the time pressure on a decision that costs about 50,000, in the same week as the Crimbo test.
   - **Limit:** the three foods and three drinks are marked conditional. Do not count on Feel Envy for them. Item drop still covers them if they drop at all.
   - **Fix:**
     - In 6.3 step 1, replace "a yellow ray ready" and the timing sentences with: "with the locket on. Cast Feel Envy (3 a day, no Everything Looks Yellow needed), then win the fight normally. If it is used up, use a yellow ray when Everything Looks Yellow is not running. Any day will do."
     - In section 1, item 5, drop "worth most on a labyrinth day before about January 2".
     - In follow-up 6, keep one Feel Envy for each repeat of this demon. The consult script casts it by itself when the uncertain drops are worth at least two turns, but only in fights it handles. A fight by hand needs the cast by hand.

**Other uses considered:** the Asdon's Missile Launcher on the morning after a load would also collect the ten pieces, and would save the turn. Feel Envy is simpler, because it needs no visit and no fuel. I found no better use of an owned workshed.

## Not verified

- Feel Envy on one of these demons. No log has such a fight. The first wish tests it.
- Whether the equipment drops outside the Choir. The plan already labels this untested.
- That Feel Envy ignores Everything Looks Yellow in the game's own text. This rests on the shared script and the wiki excerpt, which names no such condition.
- The plan's other untested mechanics, and stock since 12-05.
