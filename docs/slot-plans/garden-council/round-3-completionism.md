# Round 3: IoTM completionism expert

Score: 9.3/10

The unlock list is complete as far as I can check, and all eight round 2 completionism findings are really in the plan. One real problem is left: F0 looks up rankings before it uses the items, and that lookup makes the route put the ingredients of two unlocks into the Display Case.

Evidence, read 2026-12-24: this repo's code, KoLUtils `saveAmount`, KoLmafia `main` data files, pricegun, museum.loathers.net, the session logs of 2026-11-23..12-24, the 2026-12-05 capture and the current preferences. The KoL wiki was not contacted.

## Findings

### 1. P2 (-0.4): looking up a ranking makes the route deposit what the unlocks need (F0, F5, F6, section 7)

- `smmIRGenerateMuseumDeposits` (`smmIotmRoute.ash`) skips an item with no stored ranking. Once there is one, it deposits every inventory copy above the operating keep, milestone by milestone, up to first place plus the buffer. The keep comes from `saveAmount`: 1 for most items and **0 for hatchlings**. The route never takes copies back out.
- F0's first bullet runs `dc refresh` on all eleven rose products. The hatching step is fifth.
- **Statuary chunks.** The logs show no chunk leaving since 11-23, because chunks have no ranking. First place holds 3,421, so after the lookup the next route runs would deposit all but one. The 23 for the Weeping Cherub Statue would be gone, and with them about 49k of chunks.
- **The cherub statue itself.** If it is bought or combined and not hatched at once, the keep of 0 sends it to the case.
- **Later steps have the same trap.** F5's day passes and black thorn keys are in the same F0 lookup, so all but one of those bought would be deposited before use. F6(b) collects four mushroom slabs over weeks, and nothing holds them once they are ranked (finding 2).

**Fix:** in F0, get, combine and hatch the cherub statue first, and buy and keep its harp. Refresh the rose rankings after that. Add one rule to section 7: before an item's ranking is looked up, set `smm.IR.keepItem.<id>` to the number an open unlock still needs, and clear it when the unlock is done. That means 4 slabs until Mushroom Masquerade is claimed, and the approved number of passes and keys during F5. Add "still holds the pieces it needs" to the F5 and F6 checks.

### 2. P3 (-0.2): the mushroom slab is a fourteenth untracked item, and its copies have three claims (sections 4, 5.2.1, 7, F0)

- The slab (10490) is tradeable and displayable and has no entry in the ranking store. Section 7 and F0 leave it out.
- Tenth place on museum.loathers.net holds 4 and first holds 11. So 5 beat tenth place and 12 beat first, which is close for a garden item.
- The plan gets slabs free from surplus colossals but counts them only as Meat (the 181k breakdown) or as outfit pieces.

**Fix:** add it to section 7 and to F0's lookups, with the hold from finding 1. State the order for slabs: four for the outfit, then five for the top ten, then F7's rule. Say "fourteen" in sections 1 and 4.

### 3. P3 (-0.1): six bombs would put only five in the case (F0, section 7)

F0 pastes "up to six" bombs of unknown origin, because six beat tenth place. But the bomb is not in F0's `keepItem` 0 and `dc addall` line, and its default keep is 1. Five would be deposited, which only ties the current tenth place (5).

**Fix:** add the bomb to that line.

## What holds up

- **Round 2 dispositions.** All eight are done as claimed: the cherub price and combine route, the bomb, the ascension row, the F6 split, the demon name in F0, the day-pass conflict (R11 and F5 step 2), the house in the deposit step, and the audit rows in F4.
- **Locket.** The current completion file lists exactly the rose golem, rose garden gnome and rose garden ghost as missing from the gardens. The 12-23 log shows the other two photographed. No rose fight has happened since. The five rose monsters carry no `NOCOPY` flag; the piranha plant, moleman, Thanksgolem and skulldozer do. Section 9's check (14 visits, then review) is a real one.
- **Cherub statue.** Chunks logged since the 12-05 capture bring the account past 23, so combining is free apart from their sale value. The last five ordinary sales were 39,666 to 44,998, and the price cap would still refuse them. Combining is therefore the likely route. The harp is 372 to 383.
- **Rose demon.** `GrandpaRequest` sends the topic, stores `demonName15`, and reports clearly when breathing gear is missing. `demonName15` is still empty and the quest is at step7. Breathing gear is owned. Section 9 records the result either way.
- **Tattoos.** `mushtat`, `rosetat` and `sskeltat` are right, and all three wait on `questM02Artist`, still `unstarted`. The worker in `smmIotmTattoos.ash` already claims an owned outfit once the quest is finished, so doing the quest and the free tattoo first is the right order. The advice to fold the slabs only when all four are held is right: the pieces are quest items and share one fold group.
- **Slab price.** The last ten ordinary sales were all at 100,000, just above today's cap of about 99,000, because dozens were dumped at 100 Meat on 12-06. That will correct itself as those sales age, and breakdowns come first, so F6(b) needs no change.
- **Familiars.** The six tall grass hatchlings and the Piranha Plant with its pot are owned. The Weeping Cherub Statue is the only one missing. The Mini-Skulldozer is correctly tied to an unowned garden.
- **Thanksgarden.** Its one other product is the Thanksgolem's giant pilgrim hat, a dwelling. It is a quest item that cannot be displayed and is used up when moved into, so leaving it out is right.
- **Rock and tall grass.** Nothing is left to unlock.
- **Trophies.** The snapshot list has one garden trophy, the Bronzed Tin Can, and it is in the unowned-seed row.
- **Order.** F0 and F6(a) first, then the locket with the schedule, then the grown maze and the slabs, is cheapest first. The parts that cost real Meat wait for Sacha's budget.
