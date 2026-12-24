# Round 7: IoTM completionism expert

Score: 9.9/10

The unlock list is complete as far as I can check. Each unlock has a cheap route, a sensible place in the order and a check. The round 6 completionism finding and its three notes are in the plan. One slip is left, in a line added in round 6: once the Mushroom Masquerade tattoo is claimed, the slab count still includes the four folded slabs.

Evidence, read 2026-12-24: KoLmafia data files; this repo's tattoo worker, completion audit and goals; the session logs of 2026-11-23..12-24; the 2026-12-23 locket file; the current preferences; the wiki pages saved for the plan; and pricegun. The KoL wiki was not contacted. I did not fetch the Museum rankings again; the thresholds for the Black Thorn pieces, house, slab and bomb rest on earlier rounds.

## Findings

### 1. P3 (-0.1): folded slabs count toward the slab's own top ten (5.2, last paragraph; F1, F3)

- 5.2 says: "*Covered* counts slabs held, displayed or folded, plus those inside held immense mushrooms. The number wanted is nine until Mushroom Masquerade is claimed, and five after that."
- The five wanted after the claim are for the slab's top ten in the case (5.2.1). The four folded pieces cannot serve there. `foldgroups.txt` lets the cap, shield, pants and badge fold only into each other, not back into a slab, and `items.txt` marks all four as quest items.
- After the claim the four pieces are still held, so the count starts at four. One more slab makes five, and rule 3 stops growing sizes through an immense mushroom. The case then has one slab of the five it needs.
- The slab's pause ends at the claim, so the portfolio may buy the missing four at about 90k each, although breakdowns were meant to supply them.
- The pause table lets the tattoo be "claimed or declined", but the count only drops from nine when it is claimed. If Sacha declines, the rule keeps growing four slabs nobody wants.
- F1 and F3 test "just below and at the number wanted", so the tests would confirm the wrong count.

**Fix:** "Until Mushroom Masquerade is claimed or declined, nine are wanted and folded slabs count. After that, five are wanted and only unfolded slabs count (held, displayed or inside held immense mushrooms)." Add one F1 case: tattoo claimed, four pieces folded, one slab held, so slabs are not covered.

## What holds up

- **Round 6 disposition.** The key is fully paused until the trial ends, or the campaign if it is approved. 5.4 step 3 opens a chest with a key already held and records the contents. Step 4 calls keys per piece an estimate, and F5 checks that the held key is still there. The quest's cost, the full pause on chunks and the lower slab target after the claim are in too; finding 1 is about how that target is counted.
- **Locket.** The 2026-12-23 file lists all five rose monsters as missing. That day's log then shows two photographs. The rose golem, ghost and gnome remain, and the 12-24 log has no rose fight yet. My recount of the logs gives 14, 10 and 6 days for them, as the plan says, so 14 visits give the gnome a 96% chance. `monsters.txt` marks none of the five `NOCOPY`.
- **Familiars.** The Weeping Cherub Statue is still the only one missing from the owned gardens. The recipe is 23 chunks. The statue's average is still 12,571, so the price exception is needed if it must be bought. The harp averages 378.
- **Order for the statue.** Combining comes first, the statue is hatched before its lookup, and chunks stay fully paused until then. No step can send the ingredients to the case.
- **Rose demon.** `demonName15` is still unset and the quest is at step7. Asking Grandpa through KoLmafia's own command comes first, and the worker is fixed only if that fails.
- **Tattoos.** `mushtat`, `rosetat` and `sskeltat` match `outfits.txt`. `questM02Artist` is still `unstarted`, and the worker claims only once it is finished. It counts only pieces in inventory or equipped, so keeping one of each Black Thorn piece out of the case until the claim is right.
- **Fold and claim in one sitting.** This is right, because the pieces are quest items, are lost on ascension and cannot be turned back into slabs.
- **Nothing else to unlock.** The saved wiki pages for the five owned gardens mention no other tattoo, trophy, skill or one-time unlock. The two for unowned seeds, the Mini-Skulldozer and the Bronzed Tin Can, are in the trigger table.
- **Lookups.** The pause table holds 14 of the 24 untracked items. The other ten match F0 step 3: seven rose products, the house, the bomb and the loam.
- **Acceptance.** Section 9 checks the three photographs, the familiar and harp, the demon name and the two tattoos. The Black Thorn tattoo has its own end condition in 5.4, which fits a campaign that still needs approval. F4 adds the garden rows to the completion audit, which lists the garden as done today.
- **Order and cost.** Free and nearly free unlocks come first (F0, F6(a)). The photographs ride on the daily schedule. The slabs and the grown maze wait for a budget.
