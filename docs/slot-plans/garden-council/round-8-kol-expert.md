# Round 8 review: Kingdom of Loathing expert

Score: 9.7/10

Lens: game mechanics. I read the whole plan, sources.md, account-evidence.md, the round 5 to 7 dispositions and my papers from those rounds. I counted the tall grass harvests in the archived session logs again, reread the saved wiki pages, and pulled the garden prices from pricegun again (2026-12-24).

The rules, the daily schedule and the mushroom rule are right. Both findings are in section 6 and concern which crop to plant when rock is not the obvious choice. Neither changes a normal day at today's prices.

## Findings

### 1. P2: a home-grown cornucopia is worth its purchase price, not its opened value (section 6, first row and absence rows; section 4) — 0.2 points

**What the plan says.** A cornucopia counts at "the better of its sale price (7.5k–10k now) and 3.43 cashews (18k–23k now)", within our share of the cashew market. So the daily harvest is likely to switch from rock to Thanksgarden once rock falls by 15–30%. The absence rows use the same value.

**Why that is wrong**

- Cornucopias can be bought: 503 sold in 14 days, the latest at 7.4k–7.5k. Opening a bought one gives the same cashews as opening a grown one.
- Our share of the cashew market (54 in 14 days) takes about 16 cornucopias. Buying those costs 7.5k–10k each and needs no garden.
- Growing one therefore saves only its purchase price. The opened value belongs to the opening, which we can have with rock planted too.
- The plan already reasons this way about tall grass: a night's growth "adds one patch, which one fertilizer (14.9k) buys as well, so it loses to rock" (3.2). Section 7 also buys cornucopias at 7.5k–10k to get cashews.

**What it changes**

| Case | Plan | At the purchase price |
|---|---|---|
| Daily switch from rock | once a rock set falls to about 18k–23k | once it falls below about 7.5k–10k |
| The plan's own estimate for rock after the holiday, about 11k a set | switch to Thanksgarden | keep rock |
| 1 missed day | near tie (53k against 54k–69k) | rock, clearly (53k against 22k–30k) |
| 2 missed days | Thanksgarden (90k–114k against 80k) | rock (80k against 37k–51k), until a rock set falls below about 12k–17k |
| 3–5 missed days | Thanksgarden | Thanksgarden still (60k–152k against 3k–8k) |

A switch at a 20k rock set would give up about 10k a day.

**The gap itself is a small opportunity without a garden.** At these prices, opening a bought cornucopia gains about 8k–15k, or roughly 125k–240k per 14 days at our share. The cashew market is thin and had a run of sales at 100 Meat on 12-22, so the gain is not certain. If it turns out not to be real, the opened value was not real for grown ones either, and the table above still holds.

**Fix**

1. In the first row, count a cornucopia at its purchase price, or at its opened value if that is lower.
2. Change the absence rows to rock for 1–2 missed days and Thanksgarden for 3–5, repriced when the absence is declared.
3. In section 4, say the same beside the opened figures of the daily and six-day Thanksgarden rows. The six-day hold is then 19k–25k a day.
4. Optional: add one test batch of bought cornucopias to F7's question 2, opened in one sitting and with the cashews listed within our share. It needs Sacha's approval because it spends Meat.

### 2. P3: for six or more missed days, tall grass beats rock (section 6) — 0.1 points

**What the plan says.** "6 or more missed days: Rock: the large rocks, about 31k." Round 7 gave grass patches a value, but this row was not compared again.

**Evidence.** Tall grass gains a patch a day, up to seven, and becomes very tall grass on day 8 (R6). Growth on return is the number of missed days plus one:

| Missed days | Tall grass on return | Value | Rock |
|---|---|---|---|
| 6 | 7 patches | 77k–126k at the plan's low end (11k–18k a patch); 104k at the price of seven fertilizers; about 27k from berries alone | 31k |
| 7 or more | 1 hatchling | about 105k–150k on average, with a Stooper at 520k–850k; about 34k if Stoopers count as nothing | 31k |

- I counted 80 very tall harvests in the archive: 22 Disgeist (51k), 17 Cornbeefadon (81k), 17 Unspeakachu (8k), 13 Bowlet (5k) and 11 Stooper.
- Grass matches or beats rock in every line, usually by three times or more. Rock's 31k is mostly one lodestone, a reusable item.
- It is also the safest crop to leave. garbo never uproots tall grass, so a missed `garden.open` on the return day loses nothing. `garden.close` only has to leave the grass in place.
- For 3–5 missed days Thanksgarden stays ahead: 60k–152k against four to six patches at 14.9k each (59k–89k).
- Long absences do happen. The archive has a six-day gap in March 2026.

**Fix:** make tall grass the default for six or more missed days. On return, step 1 harvests every patch, or the one very tall grass, and skips step 3. The rose stays the choice under an approved Black Thorn campaign with keys held.

## What holds up

**Round 7 changes**

- **Fertilizer on the grass.** The four Mu harvests are in the logs: 2019-02-11, 2019-02-19, 2019-03-15 and 2020-03-01. The 31k and 57k a patch, the 4.1M break-even and the 1,100-patch stop rule are right. The 10M–20M Mu price is cautious: most sales since August were at 33M–47M.
- **Step 5's order.** Waiting until the rock harvest is settled, using one fertilizer at a time and stopping short of eight growths are all right. Our logs have no fertilized patch harvested after *another* crop on the same day. It follows from R3 and R6, and the first use will show it. If it fails, that day's rock is already in hand, so nothing needs to change now.
- **Colossals.** 47k–53k a visit, 27k–37k once our slabs are covered, 31k–50k with a spare, and 74k–124k for holding the slot all reproduce.
- **Slab count.** Folded pieces fold only into each other in KoLmafia's data, so not counting them after the tattoo is right.

**Mushroom rule (5.2).** I walked levels 1 to 11 through both lists again, with slabs wanted and covered, and with a colossal and a spare held or not. Every level has exactly one action. All six breakdown steps match the saved wiki page.

**Other rules.** R1 to R13 agree with the sources I could read, and what is unknown is marked as unverified.

**Schedule**

- Rose, rock, mushroom, grass is the right order under R3, R7 and R9.
- Both garden fights come early, sober and with adventures left. Planting and harvesting need neither.
- The missed-step table gives the right growth in each case.

**Rose maze.** The pass trial, the loam limits, the chance of about 96% for the gnome in 14 visits and the first-day check are right.

**Dispositions.** My round 7 finding is in the plan as claimed, in all the places listed.

## Limits

- The wiki was not queried again; I used the saved pages.
- Prices are one day's snapshot during a holiday. Finding 1 depends on cornucopias staying cheaper than their contents, and finding 2 on nothing beyond the plan's own patch values.
