# Round 12 review: Kingdom of Loathing expert

Score: 9.95/10

Lens: game mechanics. I read the whole plan, sources.md, account-evidence.md, all eleven disposition files and my papers from rounds 9 to 11. I also:

- scanned the logs from 2020-03 to 2026-12-24 with a new script for any night that left a mushroom above level 1 under another garden;
- reread KoLmafia's handling of the Mushy Center page and garbo's garden code at `bb3bf55`;
- checked rock, tall grass, Thanksgarden, the rose and the breakdown steps against the saved wiki pages;
- checked what the Archaeologist's Spade digs give, and how often the tearaway pants were used;
- pulled the garden prices from pricegun again (2026-12-24, evening).

I would act on this plan. The one finding adds a rule for a trial the plan already has. It doesn't change the schedule, the crop choice or a question to Sacha.

## Finding

### 1. P3: the loam trial on the mushroom level has no rule for a good result, and it comes late (R13; section 6; F3, F5): 0.05 points

**What the plan says.** R13 lists "whether it raises the mushroom level" as unverified. F5 tries one dose on it. Section 6 has a row for loam that grows rock, but none for loam that grows the mushroom.

**Why it matters**

- On rock, a dose gains about 2k at best. On the mushroom, it would replace a visit that the plan values at 36k while slabs are wanted, and at 91k toward a colossal that would sell. A dose costs about 24.6k.
- The best time to use it is the top-ten work in 5.2, up to 76 visits from zero. F5 comes after F1, F2, F4 and F3, so much of that work may be done before the trial.
- It may well not work, because the mushroom garden doesn't grow by itself (R7). One dose settles it.

**Fix**

1. Move the mushroom dose from F5 to F3. Use it just before a visit, at level 1 to 3, and read the size on the page. Don't test at levels 5 to 9: the page shows "immense" both before and after.
2. Add a row to section 6: "Loam raises the mushroom level: buy a dose only when the visit it saves is worth more than the dose. That holds while slabs are wanted, or when a colossal would sell and none is ready. It doesn't hold for surplus visits after that. There is still only one pick a day."
3. KoLmafia's level count doesn't include loam, so take the level from the page after a dose.

## What holds up

**Round 11's change (R8, test night)**

- **The gap is real.** My scan found no night with a mushroom above level 1 under another garden. This agrees with round 11.
- **The test can tell the difference.** KoLmafia's parser distinguishes levels 1 to 4, immense and colossal on the page. A reset from level 2 or 3 to level 1 would show.
- **Waiting is free after a normal night,** as 5.1 says, because fresh rock has the same day of growth.
- **The rest follows it.** `garden.close`, the missed-step table, the absence note, the risk row and F1's tests all use the same rule.

**Rules and yields**

- **R1, R3 to R5, R7, R9** match the saved wiki pages, including all six breakdown steps.
- **Absence rows.** Growth on return is the missed days plus one. That gives two or three of each rock, 8, 11 or 15 cornucopias, seven grass patches after six days, and one hatchling after seven or more.
- **Tall grass and the Mu.** Break-even at about 4.1M, about 15M at the low end, a 35% chance of none in 400 patches, and one about every four months all reproduce.
- **Rose locket odds.** 96% for the gnome in 14 visits is right.

**Mushroom rule (5.2).** The level rules haven't changed since my round 10 script run, and I found no gap on rereading. The 47k–53k blend and the 27k–37k and 31k–50k ranges reproduce, the last two with 1.5 slab sales in 14 days, the middle of "one or two".

**Schedule**

- **Order.** Rose, rock, mushroom, grass is right. garbo's two settings skip every task that would plant the rose, including its monster refresh.
- **Drunkenness and adventures.** Both kinds of garden fight run early, sober and behind a gate. Planting and harvesting need neither.
- **Tearaway pants.** The first try of the day is 50%, and the garden fight is that first try. The skill was used on one day between 11-25 and 12-24, as the plan says.

**Uses I checked and would not add**

- **Digging for ancient items instead of pollen.** These average about 0.4k each, the same as pollen.
- **Loam on a Thanksgarden.** Five doses (123k) turn one cornucopia into 15, worth 112k–152k at purchase prices, and cost the day's rock.

**Prices.** Gravel, whet stone, fertilizer, cornucopia, slab, colossal and loam are within 1% of the plan's figures.

**Dispositions.** Round 11's finding and note are in the plan as claimed.

## Limits

- The wiki was not queried again. I used the saved pages.
- My night scan may miss Thanksgarden plantings, because that packet's name has a hidden character in some sources. Round 11 listed those cases separately.
- No source I have says whether loam affects the mushroom garden.
