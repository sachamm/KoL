# Round 6: IoTM completionism expert

Score: 9.9/10

The unlock list is complete as far as I can check. Each unlock has a cheap route, a sensible place in the order and a check. The round 5 completionism finding is really in the plan. One small gap is left: the Black Thorn proposal is meant to state "keys per piece", but the plan never opens a chest before the proposal, and it sends any key already held to the Display Case.

Evidence, read 2026-12-24: KoLmafia data files; this repo's item lists, tattoo worker and goals; the ranking store; the session logs of 2026-11-23..12-24 and the 2016–2026 archive; the 2026-12-05 capture; the 2026-12-23 locket file; the current preferences; pricegun and museum.loathers.net. The KoL wiki was not contacted.

## Findings

### 1. P3 (-0.1): the trial cannot measure what the proposal needs, and a held key is given away first (5.4 steps 2–4, section 7's pause table, F5, F8)

- Step 4 promises Sacha "measured chests per day, keys per piece". Step 4 also says to buy keys only after approval. So no chest is opened before the decision, and the chest odds stay the plan's assumption.
- A key costs nothing if the golem dropped it, and one drop is in the logs (2026-11-23). But F8 gives keys the `top10` pause with `keepItem` 0, and a full pause only "during the campaign". Five copies beat tenth place, so while the case holds fewer, the route deposits a held key as soon as F8 looks the item up. That is weeks before F5.
- Round 5's note asked for the full pause on both items when the trial **or** the campaign starts. The plan did that for the pass only.
- One key opened in the trial gives a first look at a chest's contents. If the plan's equal-odds assumption holds, it also has an 80% chance of the first Black Thorn piece. The key would only be a fifth of a place in the case, and a replacement costs about 40k.

**Fix:** pause the key in full from F8 until the trial is decided. In 5.4 step 3 add: "open a chest with a key already held, and record the result". In step 4 say "keys per piece, estimated from the chests opened so far". Extend F5's check to the held key.

## Notes (no deduction)

- **The artist quest costs about 11 turns, not "a few" (section 7, F6(a)).** In the six archived ascensions with a complete record (2022 to 2024), its three items took 5 to 16 zone visits in all, 11 on average; some of those may have been free fights. At 4,500 Meat a turn that is about 50k of turns. It is still the right first step. The plan should give the figure, because it is about as large as the cost of the statue.
- **Chunks, if F0 has to wait for them.** Section 7 allows waiting for garbo's fights to bring the 23 chunks. If F8 ships during that wait, the chunk's `top10` pause would send the first dozen to the case. Keep chunks on a full pause until the statue is hatched. This does not matter if F0 combines them at once, as intended.
- **Nine slabs after an ascension (5.2, F3).** Folded pieces are lost then. Once Mushroom Masquerade is claimed, the target should drop to the five for the top ten, or the rule would grow four slabs again.

## What holds up

- **Round 5 disposition.** Combining the chunks comes first. Buying the statue is now a one-time exception for Sacha to grant, up to 45k, and section 10 lists it. Ordinary sales since 12-19 were 35,000 to 44,999, against an average of 12,571, so the reason given is right. F0's total under 60k is right too.
- **Locket.** The rose golem, gnome and ghost are still the only garden monsters missing. The 12-24 log has no rose fight yet. My recount gives 14, 10 and 6 days of 29 for the golem, ghost and gnome, so 14 visits give the gnome a 96% chance.
- **Rose demon.** `demonName15` is still empty and the quest is at step7. `GrandpaRequest` needs only breathing gear and saves the name from the reply.
- **Familiars.** The Weeping Cherub Statue is the only one missing from the owned gardens. Its harp sold for 372 to 400.
- **Item list.** The repo's lists for the garden IoTMs still match the plan's 24 unranked items in every case I sampled, and the split into 14 paused and 10 unpaused adds up.
- **Tattoos.** `questM02Artist` is `unstarted`, and the ascension in the 2026-11-21 log confirms that it resets. The worker claims only when the quest is finished, wears the outfit, and checks a fresh tattoo page, so F6(a) before F6(b) is right.
- **Nine slabs.** Slabs are not in the pieces' fold group (`foldgroups.txt`), so a folded slab cannot be turned back for the top ten. Four plus five is the right count. Folding only when all four are held and the quest is done is also right.
- **Slab supply.** Giants and bulkies grown through immense bring the slabs as a by-product. If Sacha refuses breakdowns, F6(b) still has the purchase route with its own budget.
- **Black Thorn.** Today's rankings still give 3 crowns, 3 whips, 2 necklaces and 2 sarongs to beat tenth place. Keeping one of each until the tattoo is claimed fits the worker, which reads only inventory and equipment.
- **Other thresholds.** House-sized mushroom 4, slab 5, bomb 6 and cornucopia 797 are unchanged.
- **Ascension and unowned seeds.** Both rows cover the unlocks that would be lost or gained.
- **Order and acceptance.** Free and nearly free unlocks come first, the locket photos ride on the daily schedule, and the costly parts wait for a budget. Each unlock has a check in section 9, and F4 adds the rows to the completion audit.
