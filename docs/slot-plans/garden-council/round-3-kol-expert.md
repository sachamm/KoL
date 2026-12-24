# Round 3 review: Kingdom of Loathing expert

Score: 9.1/10

Lens: game mechanics. I rechecked section 2 and the schedule against:

- the saved wiki page texts (I did not contact the wiki);
- KoLmafia `main` source, data and test pages;
- garbo at `bb3bf55` and libram;
- the session logs of 2026-11-23 to 2026-12-23, parsed again with my own script.

Round 2's main problem is fixed: planting the rose before any harvest follows the documented growth rule, and the unverified part has a live check and a fallback. One schedule fault remains (finding 1). The other findings are small.

## Findings

### 1. P2: `smmGardenEnsureGrass()` destroys the crop that the safety net relies on (2.1, 5.1) — 0.4 points

**Evidence**

- Section 2.1 calls garbo's `setupGarden()` harvest "the plan's safety net". The missed-step table says that when `garden.open` is missed, garbo "harvests the rock and plants tall grass".
- 5.1 also has `smmGardenEnsureGrass()` run first at **every garbo start**. It "plants tall grass if something else is planted, except a held rose".
- So with `garden.open` missed, the function digs up the overnight rock before garbo starts. garbo then sees tall grass as its starting garden, and `setupGarden()` harvests nothing. The table's row cannot happen as written.
- Replanting returns only the seed packet (R1). The standing crop is lost.
- An absence crop has the same problem, because only a held rose is exempt. If `garden.open` fails on the return day, up to 15 cornucopias or a set of large rocks is dug up unharvested. By the plan's own figures that is 60k–150k or about 31k, against 26.6k for one day's rock.

**Fix**

- Before planting grass, the function harvests any standing rock or Thanksgarden growth if `_smm.garden.harvested` is not set, and then sets it. If the harvest cannot be confirmed, it leaves the crop for garbo's `setupGarden()`.
- Correct the table row, and call garbo's harvest the second net, not the first.
- Add two F1 test cases: `garden.open` missed with rock planted, and missed with a held Thanksgarden.
- 5.1 also says "Overdrunk passes change nothing. Only `garden.close` runs then", but garbo can start overdrunk from the nightcap tasks. Say that the function still runs there.

### 2. P3: the Black Thorn estimate assumes unlimited, well-aimed zaps (5.4) — 0.2 points

**Evidence**

- 12.5 chests is right only if every duplicate becomes a missing piece at once. The plan never mentions the wand.
- The first zap of the day is the safe one; further zaps risk the wand (my own game knowledge; the saved wiki pages do not cover zapping). The repo's `defaultZap()` follows this: it stops once `_zapCount` is above 0.
- That one zap is already spent on most days (21 of the December logs) on a tiny plastic figurine.
- A zap gives a piece from the group, not one you choose.
- I simulated five equally likely chest results, needs of 3, 3, 2 and 2, one zap a day, and a random other piece from each zap:

| Chests a day | Zaps a day | Mean chests | Mean days |
|---|---|---|---|
| 1 | 1 | 14.2 | 14.2 |
| 2 | 1 | 15.8 | 8.1 |
| 1 or 2 | 0 | 21.7 | 21.7 or 11.1 |

So expect 14–16 chests, or about 60k–130k more in keys, plus a day or so of extra passes. That is well inside the plan's stop at twice the estimate, so the decision does not change.

**Fix:** use 14–16 chests, and state that the campaign takes over the daily zap while it runs. Also say that zap results are assumed random.

### 3. P3: the daily mushroom visit can lock in a loss on ascension day (5.2, section 6) — 0.1 points

**Evidence**

- There is one Mushy Center choice a day. Fertilizing and picking exclude each other, and the crop resets on ascension (R7).
- `garden.open` makes that choice early in the day. If it fertilizes and Sacha ascends that evening, the mushroom can no longer be picked. Up to a colossal's worth of growth is lost.
- The section 6 row says to pick first, but nothing tells `garden.open` that an ascension is planned. An absence has a setting; an ascension has none.

**Fix:** let the same kind of dated setting cover an ascension. On that date `garden.open` picks at any level. Add a line to the ascension checklist: "set this before that day's `smmdaily`".

### 4. P3: loam on rock does not depend on the after-harvest question (R13, sections 4 and 6, F5) — 0.1 points

**Evidence**

- The trigger waits for "a trial [that] shows loam works after a harvest".
- By R4, rock with two days' growth gives two of each small rock. One loam used on fresh rock **before** the harvest should therefore give the same second set, and a second loam a third.
- KoLmafia describes loam as "a day's worth of campground garden growth", and the wiki confirms it grows a planted rose. Only its effect on rock is untested.

**Fix:** make the trial "one loam on fresh rock, then read the plots, then harvest". Drop the after-harvest condition from the trigger.

### 5. P3: two statements in section 2 do not match the logs (R2, R6) — 0.1 points

- **R6** says the fertilizer drops seen "were at Barf Mountain". The second drop on 2026-12-03 came at **South of the Border**, after a turn-spending fight with an irate mariachi. This helps the plan: the drop is not tied to one zone, so labyrinth fights are more likely to count. They are still untested. account-evidence.md repeats the error ("all three drops came during garbo's Barf Mountain turns").
- **R2** says garbo changed the garden "every day from 2026-11-23 to 2026-12-23". There were no swaps on 11-29 or 12-16, when garbo did not run. Say "every day garbo ran".

**Fix:** correct both sentences and the evidence page.

## What holds up

**Rules**

- **R1, R3, R4, R5, R7, R12** match the saved wiki text. R3 now separates the documented rule, the inference for the rose and the evidence on mushroom picks. The logs for 12-08 and 12-20 show a pick, then two normal rose fights later that day.
- **R6 counts.** My own parse gives the same ranges of paid tall-grass fights: 7–48, 103–134 and 194–217. The 60-fight test is safe, since the first drop never took more than 48.
- **R8.** The level rose through days of repeated swaps, and the 12-20 pick gave a colossal.
- **R9.** The bug-report reply on the wiki and KoLmafia's comment agree. Point positions differ from day to day in the logs, as a rollover reset predicts.
- **R10.** The two test mazes hold what the plan says: 4 fights, 1 item and 1 chest, and 8 fights, 5 items and 2 chests. Every chest is behind a monster. Neither page states its age.
- **R11.** It now says a pass is refused while the rose is planted, and lists the reverse case and a skipped day as unknown. The wiki lists the skipped day as open too.

**Schedule**

- **Order.** Rose, then fresh rock, then mushroom, then grass works under R3. If looting the rose turns out to count as a harvest, the plot check and the first risk row catch it.
- **Growth overnight.** Rock planted at the close, after a harvest, has one day of growth next morning. The absence table (1–2, 3–5, 6 or more missed days) is right.
- **Drunkenness and adventures.** The rose and piranha fights come early, sober and with adventures left. Rock is planted only after the last fights.
- **Mushroom arithmetic.** A size-*k* mushroom takes *k* visits, and the pick rule wastes no growth.
- **Locket rates.** I get the same 14, 10 and 6 days out of 29, and about 96% for the gnome in 14 visits.
- **Loam on the rose.** Nine doses, or ten after a harvest, is consistent with R3.
- **Blood Fountain.** Leaving it out of the daily steps is fine: its cheap effects are only HP, MP and initiative.

**Dispositions.** All four of my round 2 findings are in the plan as claimed. From round 1, only the zap limit was left out (finding 2).
