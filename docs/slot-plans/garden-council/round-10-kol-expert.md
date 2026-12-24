# Round 10 review: Kingdom of Loathing expert

Score: 9.9/10

Lens: game mechanics. I read the whole plan, sources.md, account-evidence.md, all nine disposition files and my papers from rounds 5 to 9. I also:

- reread the saved wiki pages and garbo's garden and free-fight code at `bb3bf55`;
- ran 5.2's level rules and section 6's absence rows through a script;
- checked the December session logs for how the garden fights are fought;
- pulled the garden prices from pricegun again (2026-12-24, evening).

I would act on this plan. Both findings are small additions to F1. Neither changes the schedule, the crop choice or a question to Sacha.

## Findings

### 1. P3: the garden's plant fights can give a free adventure, and the plan doesn't use it (5.1 "Fights", section 4 "visit extras", F1) — 0.05 points

**The mechanic.** With tearaway pants worn, "Tear Away your Pants!" against a **plant** can give one adventure. libram puts the chance at 1 in (2 + adventures already gained that way today), so the first try is 50% (`TearawayPants.plantsAdventureChance`). The piranha plant and the rose golem are both plants (`monsters.txt`, `P: plant`).

**What happens now**

- The account has the pants. On 2026-12-17 garbo fought the piranha plant itself, wore them and used the skill. That try failed, but four of the six leaf fights after it gave an adventure.
- On every other day from 12-01 to 12-23 the route fought the piranha plant before garbo, in other pants, and the skill was never used. No script in the repo uses the skill.
- `garden.open` keeps the piranha plant fight ahead of garbo, so the plan makes that loss permanent.

**Value.** Half an adventure at the account's 4,500 setting is about 2.2k a day, or 31k over 14 days, at no cost. That is more than the "visit extras" row (about 1.3k a day). Days when step 2 fights the rose golem add a second try.

**Fix**

1. In 5.1 "Fights": wear the tearaway pants for the piranha plant, and for the rose golem when step 2 fights it. Use the skill first, then the normal combat. The locket is an accessory, so the two don't conflict.
2. Add it to the visit extras row and to F1, with one test: pants owned and not owned.

### 2. P3: once grass wins the first trigger row, a missed day loses its patches (section 6 row 1; 5.1 step 1, `garden.close` and `smmGardenEnsureGrass()`) — 0.05 points

**What the plan says.** When a grass patch beats a rock set, "skip step 3, take the fresh patch in step 5 …, and leave the grass overnight". The plan expects this may happen from January if question 5 is approved.

**What goes wrong.** The rest of the schedule only knows grass as a crop held for an absence:

- Step 1 harvests a crop named in `smm.IR.gardenHeld`, or rock with two or more days' growth. Grass left overnight as the daily crop is neither.
- After one unplanned missed day that grass has two patches. Step 2 plants the rose over it, and fresh grass in step 5 has one. Each missed day therefore loses a patch, worth 14.9k by the plan's own value.
- If `garden.open` itself is missed, `smmGardenEnsureGrass()` harvests only rock or the absence crop. The standing patch is then lost when garbo plants its rose.

The 2026 logs have 24 single missed days, so this would cost about 30k a month. Nothing is lost while rock is the daily crop.

**Fix**

1. Step 1: harvest **any** standing crop with two or more days' growth, not only rock.
2. `smmGardenEnsureGrass()`: harvest any standing crop with growth if nothing was harvested today, whether or not it is recorded as held.
3. `garden.close`: plant "the day's chosen overnight crop (rock, or grass when it wins)".
4. Add one F1 case: grass as the daily crop, returning after one missed day.

## Note, no points deducted

**Snow machine and grass patches (section 6).** The row was written before the plan used fertilizer on the grass. The wiki says the machine pays out whenever a garden other than rock "is harvested". If each patch counts as a harvest, one fresh patch and three fertilizer patches would give four sets a day, about 31k at today's 7.9k a set, and not one. No source or log settles it, and the account has never used the machine. The workshed plan (#548) should know the figure is either 7.9k or 31k before it dismisses the machine. One added sentence in the row would do.

## What holds up

**Rules**

- **R1 to R7, R9, R11 and R12** match the saved wiki text. The archive's cases for R3 and the breakdown steps still stand.
- **R10 and R13** mark their unknowns correctly.
- **garbo.** `setupGarden()`, `canSwapGarden()`, `restoreGarden()` and the rose tasks do what section 2.1 says. The two `_garbo_` settings skip the tasks the plan names.

**Round 9 changes**

- **Value of a grass patch.** My finding is in row 1, the absence row, the acceptance line and F1's tests, as claimed. The figures are right: 30k–45k for one or two missed days, against 53k–80k of rock.
- **Colossal and Mu.** The rule that a zero sales rate means "unknown" keeps both out of the case.
- **Ghost.** It is immune to physical damage in KoLmafia's data, as F4 now says.

**Mushroom rule (5.2).** I ran levels 1 to 11 against targets of 1, 2, 3, 4, 5 and 11, with slabs covered and not. Every combination has exactly one action, and no crop at levels 6 to 10 is picked early.

**Absence rows.** Growth on return is the number of missed days plus one. Rock for one or two days, Thanksgarden for three to five and grass from six on are the best crops at today's prices.

**Drunkenness and adventures.** Both garden fights run early, sober and behind a gate. Planting and harvesting need neither, so `garden.close` works after the nightcap.

**Chances.** 96% for the gnome in 14 visits, 34.5% for no Mu in 400 patches, and one Mu about every four months all reproduce.

**Prices.** Gravel, whet stone, fertilizer, cornucopia, slab and colossal are within 1% of the plan's figures.

## Limits

- The wiki was not queried again. I used the saved pages.
- The 50% chance comes from libram. The logs hold only 13 tries, of which 8 gave an adventure, so they fit a rate at least that good but don't prove it.
