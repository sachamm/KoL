# Round 14: Museum and Display Case

**Score: 9.6/10.** The rule, the verdicts and nearly every figure in section 6.2 hold against today's public Museum pages. The two minor findings concern selling the base booze.

## What I checked

- I read the public Museum pages of 12-24 for the plan's workshed products, boozes, ores, Finery pieces and 16 Choir products, and compared them with the 12-23 case file and the 12-05 capture.
- **Booze:** the tenth place is still 19,669 for gin and 12,648 for boxed wine, so 19,700 and 12,650 bottles each take #10. Rum is still #4.
- **Free placements:** all the stated places are right, and one copy of each Choir product still makes the top ten.
- **Vinyl ore:** the leader has 3,075, so the bulk purchase of 12-13 was not placed. First place stays at about 320,000.
- I recomputed the main sale sums, and read `smmSpend.ash` and `smmMuseumPolicy.ash` as merged today (#583). The plan agrees with both.

## Findings

### 1. Minor: waiting for #579 keeps the vodka and tequila risk open (6.2, follow-up 1)

The plan holds every booze sale until the do-not-buy list exists, because the step might buy the missing vodka or tequila and put the held bottles in the case. But the held bottles are what make those gaps affordable, since `smmMuseumStock` counts them toward the target:

| | Gap to the top ten now | With the stock sold or hidden |
|---|---|---|
| vodka | about 10,900 bottles, 1.13 million | 27,158 bottles, 2.8 million |
| tequila | about 11,800 bottles, 1.18 million | 27,382 bottles, 2.7 million |

The milestone value of 12-23 puts the dearest gap bought that day at 1.79 million. Counting the held bottles at autosell, either purchase would cost about 1.7 million, against the plan's line of 700,000. Whiskey and spare gin need no wait either: their next gaps are far beyond the step.

*Fix:* once Sacha agrees to sell the booze, sell it without waiting. Until then, set `smm.IR.keepItem.238` and `.1004` above the numbers held, which hides the stock and stops deposits. Keep both on the #579 list.

### 2. Minor: the two-week trial can only pass for vodka (6.2)

The trial lists 1,000 of each and autosells what does not sell. At the plan's 15% share, two weeks would sell about:

| Booze | Median daily market sales | Our two weeks |
|---|---|---|
| vodka | 2,050 | 4,300 |
| gin | 146 | 300 |
| whiskey | 103 | 215 |
| tequila | 12 | 25 |

The 3.22 million whiskey sold on 12-23 probably went to the #1 holder, whose count rose by 3.2 million.

For whiskey, tequila and spare gin, the trial delays about 2.3 million Meat (66,300 bottles at 35) for a gain of about 35,000.

*Fix:* autosell those three once Sacha agrees. List about 4,000 vodka, and repeat while it sells.

### 3. Nit: nobody is assigned to extend #579

The issue names only the Apron meal kit. Section 6.2 adds more than 30 items, but no follow-up does so.

*Fix:* follow-up 1 starts by adding them to #579.

### 4. Nit: much of the stock was not in Hagnk's (1, follow-up 1)

On 12-05 all the booze, the Polka Pop, the groggles, the Goldschlepper, the cutlasses and most of the vinyl, velcro, cardboard and styrofoam ore were in inventory, where the route can deposit them.

*Fix:* write "in Hagnk's or inventory", as section 6.2 does.

### 5. Nit: the booze ranks are now known (6.2, snapshot)

*Fix:* replace the 11-23 ranks with the counts above. Keep the recheck for gin: the next place up is 22,800, so one new large holder would push it over the 20,000 limit.

## Not verified

- Holdings after 12-05, except the case file and rum in the shop.
- Whether enough vodka or tequila is listed at or under the average for a whole gap. It did buy 13,777 BRICKO studs on 12-21.
- The pizza cube page.

I read the dispositions and the round 13 Museum and efficiency papers during the review, and no other round 14 paper.
