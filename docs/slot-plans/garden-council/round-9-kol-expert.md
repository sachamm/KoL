# Round 9 review: Kingdom of Loathing expert

Score: 9.85/10

Lens: game mechanics. I read the whole plan, sources.md, account-evidence.md, the round 5 to 8 dispositions and my earlier papers. I also:

- reread the saved wiki pages and garbo's garden code at `bb3bf55`;
- replayed tall grass growth through the 2018 to 2020 logs;
- counted the missed days in the 2026 logs;
- walked the level rules with a script;
- pulled garden prices from pricegun again (2026-12-24, evening).

I would act on this plan. There is one finding, in the first trigger row. It changes nothing on a normal day at today's prices, but the row is likely to matter within weeks.

## Finding

### 1. P2: the first trigger row doesn't say what a tall grass patch is worth (section 6, rows 1 and "1–2 missed days") — 0.15 points

**What the plan says.** When rock's daily harvest falls below "one cornucopia, or another owned day-1 crop", step 3 harvests that crop instead. "Count every output the same way: its price times the smaller of the copies harvested and our share of its daily sales." The row then gives a special value for the cornucopia, and none for grass.

**Why it matters.** Tall grass is an owned day-1 crop too: planted fresh on a day without a harvest, it gives one patch. There are three ways to value that patch, and they lead to different crops:

| Value of one patch | Meat | Against a 26.6k rock set (today) | Against an 11k–15k rock set (normal market) |
|---|---|---|---|
| The row's formula, with a Mu at 1 in 376 | 31k at a 10M Mu, 88k at the 31.5M average | switch now | switch |
| The price of the fertilizer that buys the same patch | 14.9k | keep rock | **about equal, or switch** |
| Berries only, if question 5 is refused | 3.9k | keep rock | keep rock |

- **The formula gives the wrong answer today.** Followed literally, it swaps a sure 26.6k for a patch that one 14.9k fertilizer also gives with rock planted. That loses about 12k a day.
- **The second line is the right value.** It is the reasoning the plan already uses for cornucopias in this row, and for grass in 3.2 ("which one fertilizer (14.9k) buys as well, so it loses to rock (26.6k)").
- **With that value, the switch may come soon.** The plan expects a rock set to bring in about 11k once gravel sells at its earlier pace. With gravel at 23k and whet stone at its mid-December 11.9k, I get 14.7k. Fertilizer sold at 14k–16k on most days since 12-10. So if question 5 is approved, a grass patch can beat rock by up to about 4k a day, while the row as written compares only the cornucopia by name.

**Fix**

1. Add to row 1: "A tall grass patch counts at the price of one fertilizer when question 5 is approved, and at its berries (about 3.9k) when it is not."
2. When grass wins, skip step 3 and harvest the fresh patch in step 5, before any fertilizer is used. `garden.close` then leaves grass overnight.
3. Name grass in the "1–2 missed days" row as well. It gives two or three patches, 30k or 45k, against 53k or 80k of rock today and about 22k–44k in a normal market. The existing "reprice both rows" sentence then covers it.
4. Add one F1 case: a rock set below one fertilizer, with question 5 approved and refused.

## What holds up

**Rules**

- **R1, R3 to R7, R9, R12** match the saved wiki text. The breakdown table is on the wiki's *Campground patch strategy* page, step by step.
- **R6, the Mu rate.** I checked whether any of the four Mu could have come from very tall grass, which would lower the rate per patch. Three were harvested at a growth of one. In 2020 my growth count is unknown, but that day's log shows single patches before and after. So 4 in 1,504 patches stands. All but two of the 80 very tall harvests came out at a growth of eight in the same count (the other two are unknown), which confirms the growth rule.
- **R10, R11, R13** still mark their unknowns correctly.

**Changes since round 8**

- **Absence rows.** The yields on return are right: two or three of each rock; 8, 11 or 15 cornucopias; seven patches after six missed days; one hatchling after seven or more.
- **Thanksgarden for three to five missed days** still beats grass when a patch counts as one fertilizer: 60k–152k against 60k–89k.
- **Held tall grass.** The author's correction of my round 8 paper is right. garbo's rose and mushroom tasks do dig up standing grass, so `smmGardenEnsureGrass()` must harvest it first, and it now does.
- **Cornucopia at its purchase price.** Sections 4 and 6 agree.
- **Question 5's stake.** 400 patches give a 34.5% chance of no Mu at the logged rate, as stated.

**Mushroom rule (5.2).** I ran levels 1 to 11 against every target, with slabs covered and not. Every level has one action, no level from 6 to 10 is picked early, and 36.2k and 91k a visit reproduce. So do 47k–53k and the 96% chance for the gnome.

**Rock as the overnight crop.** On a normal morning the overnight crop makes no difference, because fresh rock has the same one day of growth. It matters only after a missed day. The 2026 logs have 29 short gaps: 24 of one day, one of two, and four of three to six. Rock is the best crop for most of those at today's prices.

**Schedule**

- **Order.** Rose, rock, mushroom, grass is right under R3, R7 and R9.
- **Drunkenness and adventures.** Both kinds of garden fight run early, sober and with adventures left. Planting and harvesting need neither.
- **Fertilizer.** Using one at a time after the rock harvest keeps the grass far from eight growths.

**Uses I looked for and found covered or not worth adding**

- **Whet stone and gravel as things we use ourselves.** A whet stone adds one adventure to a food, worth 4.5k at the account's setting, and a gravel saves one turn. Both sell for more, and `diet.ash` already weighs whet stones against that value.
- **Pentacle in the fountain, and the mushroom cap.** A pentacle (25.7k) gives Lucky!, which an 11-leaf clover gives for 22.7k, plus five familiar weight. That is about break-even. The cap comes with the tattoo pieces anyway.

**Dispositions.** Both of my round 8 findings are in the plan as claimed.

## Limits

- The wiki was not queried again. I used the saved pages.
- The normal-market rock value rests on six gravel sales in nine days. Whether the switch happens depends on January's prices, which is why the row needs the rule and not a fixed answer.
