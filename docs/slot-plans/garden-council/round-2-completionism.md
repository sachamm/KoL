# Round 2: IoTM completionism expert

Score: 8.1/10

Round 1's completionism findings are really in the plan, and the unlock list is now nearly complete. What is left: the cherub statue price is wrong by a factor of three, so its purchase step would be refused; one unbuyable Thanksgarden item is missing; and nothing protects the tattoo work from an ascension.

Evidence: KoLmafia `main` data files and `GrandpaRequest.java`; pricegun and museum.loathers.net, read 2026-12-24; the saved wiki pages the plan was built from; this repo's code; and the account's session logs (2026-11-23..12-23), 2026-12-05 capture and current preferences.

## Findings

### 1. P2 (-0.4): the cherub statue does not cost 12.6k, and F0's "buy" would be refused (sections 1, 7, F0)

- 12,571 is pricegun's average, but it mixes two prices. On 12-16, 12-18 and 12-20 dozens sold at 222 Meat. Nearly every other sale since 12-12 was at 35,000 to 49,000. The last five were 39,666, 44,980, 44,998, 44,997 and 44,998.
- The repo's price cap is 10% above the average (`smmPriceCap`, `smmDailyPolicy.ash` 163), so about 13.8k. A guarded buy refuses every ordinary listing.
- "Buy it rather than combine 23 statuary chunks (about 49k)" therefore rests on a false gap. The two routes cost about the same.
- garbo's rose fights have dropped chunks all month, and the logs show none leaving. By the 12-05 capture plus later drops, the account should already hold enough.

My round 1 finding gave the same wrong price. This corrects it.

**Fix:** F0: check the mall. If a statue is listed under the cap, buy it. Otherwise combine 23 owned chunks and use the result. Correct the price in sections 1 and 7. Add the familiar's equipment, the tiny stone harp (about 380 Meat), so it is fully prepared.

### 2. P2 (-0.4): the Thanksgarden's own unbuyable item is missing (sections 5.2.1, 7, F0)

- The **bomb of unknown origin** (9188) is in the repo's Thanksgarden list (`smmIotmItems.ash` 640). `items.txt` gives it no trade flag, and collectors display it. The capture shows none owned, and the ranking store has no entry for it.
- `concoctions.txt`: it is a bread mold pasted to a fire of unknown origin. Both are tradeable: the fire is 100 Meat, and the mold's recent single sales were 20,000 to 26,000.
- Tenth place on museum.loathers.net holds 5, so 6 beat it: about 125k to 155k for one top-ten place. The plan's Black Thorn estimate is about 250k to 275k a place.
- The target register will not raise it, because it files a craft from buyable parts as `craft-buy` and does not list it.

**Fix:** add it to section 7. F0: refresh its ranking and paste one, since the parts for the first are on hand. Buy molds for five more at or under the cap. No garden time is needed.

### 3. P2 (-0.3): an ascension would wipe the tattoo work, and the plan does not say so (sections 6, 7, F6)

- The four Mushroom Masquerade pieces are quest items (`items.txt` flag `q`). The saved wiki page *Campground patch strategy* says they "will be lost upon ascension". Slabs are tradeable and are not marked that way.
- The Pretentious Artist quest is tracked per ascension, so finishing it now helps only until the next one.
- F6 buys slabs "over several weeks". The "Ascension planned" row covers only the mushroom and the rocks.

**Fix:** in F6, fold nothing until all four slabs are held and the artist quest is finished, then fold and claim in one sitting. Add to the ascension row: claim any tattoo whose pieces are held, and do not start F6 if an ascension is near.

### 4. P3 (-0.2): F6 puts a nearly free tattoo last and overlooks its own slab supply (sections 7, 10)

- Scorched Skeleton needs only the artist quest, a few turns. Those turns also prove the claiming worker. Nothing in F1 to F5 is needed first.
- 5.2.1 breaks down colossals to get houses. Each one also gives two slabs, so two breakdowns supply the whole outfit. F6 buys all four without mentioning this.

**Fix:** split F6. F6a, straight after F0: the artist quest and Scorched Skeleton. F6b, later: slabs from breakdowns first, then purchases for the rest.

### 5. P3 (-0.2): the demon name needs no code (sections 1, 7, F4)

KoLmafia's own `grandpa <topic>` command sends this request, and `GrandpaRequest` saves `demonName15` from the reply. The repo already uses the command (`smmSeaFamily.ash` 129, `smmUnrestricted.ash` 7385). An owned diving helmet or SCUBA tank covers the breathing check.

**Fix:** move it to F0: equip the gear, run `grandpa Gulrosa the Black`, check `demonName15`. Keep the worker's gate fix in F4 only if this fails.

### 6. P3 (-0.2): R11 leaves out when a day pass is refused (sections 2, 5.4)

The saved wiki page *Pressed black garden rose* says a pass cannot be used while the rose is planted ("You've already got a black rose garden, so this is of no use to you"), and only one works per day. `garden.open` step 2 plants the rose each morning until the locket is done, and also for the census. A trial that overlaps it can fail or mix up two mazes. The same page says a pass maze has two monsters on its first day, so a pass also gives two more locket chances.

**Fix:** add both rules to R11. In F5 step 2, use the pass while another crop is planted, read and fight its maze with the locket on, and skip `garden.open` step 2 on trial days.

### 7. P3 (-0.1): owned house-sized mushrooms are not in the deposit step (section 5.2 step 2, F0)

Step 1 refreshes the house's ranking, but step 2 and F0 deposit only the five mushroom sizes. The house is untradeable and displayable too, and four beat tenth place.

**Fix:** add it to both lists and to the `keepItem` settings.

### 8. P3 (-0.1): no issue updates the completion audit (section 10)

[iotm-completion-audit.md](../../iotm-completion-audit.md) is the list the completionism phase works from. It files the garden under "Checked, nothing to do", because each seed is owned. This plan finds three locket monsters, a familiar, a demon name and two tattoos missing.

**Fix:** have F4 and F6 add those rows to the audit, and close each one when its check in section 9 passes.

## What holds up

- **Round 1 dispositions.** All ten completionism findings were handled as claimed: the cherub statue, the Grandpa gate, the artist quest first, day-pass detection, census and absence return, campaign cost, acceptance lines, the split of F4 from F5, the unowned gardens' unlocks, and the golem's key.
- **Locket.** I recounted the logs: 29 days, with the rose golem on 14, the ghost on 10 and the gnome on 6. The waits of 2, 3 and 5 days and the 96% for 14 visits are right. None of the five rose monsters is marked `NOCOPY`. The other garden monsters are.
- **Locket method.** Fighting only the missing monster and leaving the rest to garbo costs nothing, because the day's maze is kept.
- **Grandpa.** The account is at step7, past his rescue (step4 and step5 in `questslog.txt`). `demonName15` is not reset by ascension in `defaults.txt`.
- **Familiars.** All six tall grass hatchlings and the Piranha Plant are owned. The Weeping Cherub Statue is the only one missing from the owned gardens.
- **Tall grass equipment.** The amulet coin, luck incense and the other four vanish at rollover (`modifiers.txt`), so they are daily items and not a missing unlock. The plan is right not to grow grass for them.
- **Rock.** Nothing is left to unlock. All three day-7 rocks are owned, and one of each is enough.
- **Trophies.** The av-snapshot trophy list has one garden trophy, the beer garden's Bronzed Tin Can, and the plan has it.
- **Black Thorn.** The outfit gives `rosetat`. I checked the crown and sarong thresholds (3 and 2) on the Museum. Holding one of each back until the tattoo is claimed is right, and so is stopping for Sacha's budget.
