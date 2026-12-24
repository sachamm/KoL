# Round 7 review: Kingdom of Loathing expert

Score: 9.3/10

Lens: game mechanics. I read the whole plan, sources.md, account-evidence.md, the round 5 and 6 dispositions and my papers from rounds 3 to 6. I rechecked 5.2's new level rules and the figures behind them. For missed uses of the owned gardens I went back to the archived session logs (2016 to 2026-11-19), the saved wiki pages, KoLmafia source and pricegun.

The rules and the schedule are right. One use of an owned garden is missing, and every earlier round missed it too, including mine.

## Finding

### 1. P1: Poké-Gro fertilizer can be used for extra grass harvests, and the plan rules that out on a wrong value (R6, 3.2, section 4, 5.3, F7) — 0.7 points

**What the plan says.** 5.3: "Fertilizer is never used on the grass, whose patch is worth less." F7 offers only two ends for fertilizer: display it or sell it. No round priced a patch.

**How it works**

- One fertilizer adds one growth, and one growth is one patch, harvested by itself (wiki *Tall Grass*, *Poké-Gro fertilizer*).
- This can be repeated on the same day. On 2020-02-06 the archive shows "use 1 fertilizer, harvest" again and again, for 19 harvests. It takes no turns.
- It does not compete with the rock harvest. Tall grass planted after that harvest starts at zero, and each fertilizer then gives one patch.

**What a patch gave.** The archive has 1,504 single-patch harvests from 2018 to 2020:

| Result | Harvests | Value |
|---|---|---|
| **Mu hatchling** (tradeable) | 4, or 1 in 376 | average 31.5M; last three sales 45M, 20M and 10M (12-16 to 12-22) |
| Egnaro berry | 135 | 37.0k average, latest sales 30k–33k |
| The seven other berries | 844 | 0.2k–2.4k |
| Familiar equipment (quest items) | the rest | nothing |

The berries alone average 3.9k a patch. With the Mu, a patch is worth this much, against **14.9k** for selling the fertilizer:

| Mu sells for | At the low end of the 95% range (1 in 1,380) | At the logged rate (1 in 376) |
|---|---|---|
| 10M | 11k | 31k |
| 20M | 18k | 57k |
| 31.5M | 27k | 88k |

- At the logged rate, using the fertilizer beats selling it whenever a Mu sells for more than about 4.1M. At the low end that takes about 15M.
- Three drops a day at a 20M Mu give about 127k a day more than selling them. That is several times the rock harvest, though it arrives as one large sale every four months or so.

**Museum.** In the stored ranking (2026-11) one Mu ties for ninth place and two tie for fourth. Bought, a copy costs tens of millions.

**Limits**

- Four events are a small sample. The result is a likely gain, not a certain one.
- The last Mu in our logs is from 2020-03-01. Mu still sell, about 20 in the last four and a half months.
- The market gives a reason for doubt. About 9,400 fertilizers were sold in 14 days, but only three Mu. Either most buyers use fertilizer for something else, or the rate is lower now.
- At a 15% share, the Mu market takes about one of ours every 46 days. Three patches a day stay well below that.

**Very tall grass is not better.** Eight growths (119k of fertilizer) give one random hatchling. Of 81 in the archive, 12 were Stoopers, which sell for 0.5M–1.0M this week. With a Stooper at 539k (average) to 850k, the mean is about 113k–160k, so it is near break-even and depends on a price spike. Single patches should be the rule.

**Fix**

1. **R6 and account-evidence.md:** add the repeatable same-day harvest and the counts above. Correct "worth less" in 3.2 and 5.3.
2. **Section 4:** add a row for the patch, with its range and the note that nearly all of it is one rare item.
3. **F7:** give fertilizer a third choice: use, sell or display. I recommend using the three daily drops, buying none, and asking Sacha because the result varies so much. The forgone sales are about 45k a day. Also ask whether the first Mu is displayed or sold. "Fertilizer … sold on either answer" then changes. Record the approval with `smm.IR.museumSpend.<id>`, because the Museum guard refuses the use today.
4. **5.1 step 5, once approved:** after planting grass, use the fertilizer dropped since the last run one at a time, and harvest after each. Do this only when the day's rock harvest is settled. Never let the grass reach eight growths.
5. **Pause and lookup:** Mu already has a stored ranking, so give it a full pause (F8) until Sacha answers. Otherwise the route deposits it at once.
6. **F2:** count patches, berries and Mu. Go back to selling if a Mu sells for less than about 4M, or if about 1,100 patches bring none. At the logged rate, that would happen by chance only 5% of the time.
7. **Rock stays the overnight crop.** A grass garden left overnight adds one patch, and one fertilizer (14.9k) buys the same. That is less than the 26.6k rock set.

The daily schedule can ship as planned. This adds a use for an output it already collects, and the pause from F8 keeps the fertilizer safe until the answer.

## What holds up

**Mushroom rules (5.2)**

- **Levels 6 to 10, growing through an immense, and stopping at the largest open gap** are in the plan as I proposed them in round 6, or better. I walked levels 1 to 11 through both rule lists, with slabs wanted and covered, and found no level without an action and no wasted growth.
- **Breakdown table.** The saved wiki page *Campground patch strategy* states all six steps directly, including the immense, giant and bulky ones. R7 and sources.md can cite it. The check on first use can stay. No points deducted.
- **Figures.** I get the same 25 to 47 days between sales, 56–77% surplus visits, 49k–60k a visit, 31k–50k after our own slabs, and 76k–131k for holding the slot.

**Other rules**

- **R1 to R5 and R7 to R13** match the sources I could read, and their unknowns are marked.
- **R6's drop pattern** is still right. Only the use of the fertilizer is missing.

**Schedule**

- **Order.** Rose, rock, mushroom, grass follows from R3.
- **Drunkenness and adventures.** Both garden fights come early, behind a gate and with healing first. Planting and harvesting need neither sobriety nor adventures.
- **Absence rows.** Growth on return is the number of missed days plus one. Rock for one day, Thanksgarden for two to five and rock from six on are right at the opened cornucopia value.
- **Rose maze.** The pass trial still avoids planting or digging up a rose on a pass day, and the first-day check covers R3's open question.

**Dispositions.** Both of my round 6 findings are in the plan as claimed.

## Limits

- The wiki was not queried again. I used the saved pages.
- The patch counts come from "Harvesting your garden" lines followed by a tall grass result. Every harvest was in 2018 to 2020, so the rate today is not confirmed.
