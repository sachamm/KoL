# Round 10: IoTM completionism expert

Score: 10.0/10

I would act on the completionism part as written. I found no missing unlock, no wrong prerequisite and no step out of order. The one finding from round 9, the marshroom, is fixed everywhere it applied.

Evidence, read 2026-12-24: KoLmafia r29557 data files and `GrandpaRequest.java` on `main`; this repo's IoTM item lists, tattoo worker, goals and completion audit; the ranking store; the session logs of 2026-11-23..12-24; the 2026-12-23 locket file; the current preferences; pricegun; and today's pages on museum.loathers.net. The KoL wiki was not contacted. For trophies and one-time unlocks that only its pages mention, I rely on round 7's reading of the saved copies. For owned familiars and outfit pieces I rely on earlier rounds' reading of the 12-05 capture.

## Findings

None. No points deducted.

## What holds up

- **Round 9 dispositions.** The marshroom is in section 1's count, section 4, section 7, and F0 steps 3 and 5. Tenth place still holds 15, so 16 copies is right, and it still sells at 100 Meat. F4 now says the rose garden ghost is immune to physical damage, which `monsters.txt` confirms (`Phys: 100`).
- **Round 9's other changes.** They disturb no unlock. When tall grass wins the day's harvest, `garden.open` still visits the rose first, so the locket fights go on. F7's 180-day limit does not reach the statuary chunks, slabs or keys while their pauses are on.
- **Item list.** I compared the ranking store with the item numbers of the rose and mushroom gardens, and with the named products of the other three. Leaving out what the plan covers elsewhere (Mr. Store items, seed packets, Black Thorn pieces) and quest items, exactly the plan's 25 are unranked. The split also adds up: 14 wait for the pause, and the other 11 are all in F0 step 3.
- **Locket.** The rose golem, ghost and gnome are the only copyable garden monsters missing. My recount of the logs gives 14, 10 and 6 days for them. None of the five rose monsters is marked `NOCOPY`; the piranha plant, moleman and Thanksgolem are. The 12-24 log has no rose fight yet.
- **Familiar.** The Weeping Cherub Statue is the one still to hatch, from 23 chunks. Combine, hatch, buy the harp, then look the statue up is the right order, and the chunks stay fully paused until it is hatched. The latest ordinary sales (39,666 to 44,998, against an average of 12,571) still support the price exception as a fallback only. The harp sells for about 380.
- **Rose demon.** `demonName15` is still empty and the quest is at step7, past Grandpa's rescue. KoLmafia's request checks no quest step; it needs breathing gear and saves the name from the reply. The name is a `user` setting, so it is not cleared by an ascension. Our own worker is fixed only if the command fails, which is right.
- **Tattoos.** `mushtat`, `rosetat` and `sskeltat` match `outfits.txt`. The worker claims only when `questM02Artist` is finished, and it is still `unstarted`, so F6(a) before F6(b) is right. The Mushroom Masquerade pieces are quest items, so folding and claiming in one sitting is right too.
- **Thresholds.** Today's pages give the plan's numbers for copies that beat tenth place: crown 3, whip 3, necklace 2, sarong 2, house-sized mushroom 4, slab 5, bomb 6, plump 6, bulky 5, giant 4 and free-range 33.
- **Slab count.** The rule counts folded slabs only until the tattoo is claimed or declined, and F1 tests it.
- **Skills and unowned gardens.** The [missing skills list](../../missing-skills.md) names none from a garden. The Mini-Skulldozer and the Bronzed Tin Can trophy stay tied to buying those seeds, which fits the goal's scope.
- **Ascension.** The trigger claims tattoos whose pieces are held, and names what would be lost: the Mushroom Masquerade pieces and the artist quest.
- **Order, cost and acceptance.** The free and nearly free unlocks come first (F0, then F6(a) at about 11 turns). The photographs ride on the daily schedule. The slabs and the grown maze wait for a budget. Section 9 checks the photographs, the familiar and harp, the demon name and two tattoos; 5.4 ends the Black Thorn campaign. F4 adds the garden rows to the completion audit.
