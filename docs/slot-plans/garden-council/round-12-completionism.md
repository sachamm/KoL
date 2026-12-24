# Round 12: IoTM completionism expert

Score: 10.0/10

I would act on the completionism part as written. I found no missing unlock, no wrong prerequisite and no step out of order. Round 11 had no completionism finding, and the changes it brought for the other reviewers disturb no unlock.

Evidence, read 2026-12-24: KoLmafia r29557 data files, and `GrandpaRequest.java` on `main`; this repo's tattoo and demon-name workers and goals; the session logs of 2026-11-23..12-24; the 2026-12-05 capture; the 2026-12-23 completion read; the current preferences; pricegun; and today's pages on museum.loathers.net. The KoL wiki was not contacted; I used the copies saved for the plan. For trophies I rely on earlier rounds. The [missing skills list](../../missing-skills.md) names no garden.

## Findings

None. No points deducted.

## What holds up

- **Round 11's changes.**
  - *Test night and overnight spores:* whichever crop is left overnight, `garden.open` still plants the rose before any harvest, so the locket fights keep their day-1 maze. Only after a missed day is the harvest taken first, and the plan says the maze may be smaller then. The 14-visit review covers that.
  - *Rewritten F7:* it can no longer deposit unsold copies. The slab stays fully paused until Mushroom Masquerade is claimed or declined, chunks until the cherub statue is hatched, and the key through the trial or campaign. No unlock can lose its ingredients to the case or the market.
  - *Hatchlings in the pause table:* every familiar from the tall grass is owned, so none of these copies is needed for hatching.
- **Locket.** The completion read lists all five rose monsters as missing. The 12-23 log then shows the locket's photograph message after the hollow-eyed angel statue and the giant flamingo statue, so the golem, gnome and ghost remain. The 12-24 log has no rose fight yet. My recount gives the golem, ghost and gnome on 14, 10 and 6 of 29 logged days, as the plan says; the gnome's chance within 14 visits is 96%. None of the five is marked `NOCOPY` in `monsters.txt`. The piranha plant and Thanksgolem are.
- **Familiar.** The Weeping Cherub Statue is the only garden familiar missing from the 12-05 capture. The capture's chunks plus those logged since are more than the 23 the recipe takes, so F0 step 2 should take its free branch. The price exception is a fallback only, and its reasoning still holds: the average is 12,571, the latest sale 39,666. The harp sells for about 380.
- **Rose demon.** `demonName15` is still empty and the quest is at step7. KoLmafia's request accepts "gulrosa the black", checks no quest step, needs breathing gear, and saves the name from the reply. Our worker does wait for step9 or later with the gear already on, so trying the command first is right. `defaults.txt` does not reset the name on ascension.
- **Tattoos.** `mushtat`, `rosetat` and `sskeltat` match `outfits.txt`. The worker offers an outfit tattoo only when `questM02Artist` is finished, and it is still `unstarted`, so F6(a) before F6(b) is right. The Scorched Skeleton pieces were all in the inventory on 12-05. The mushroom pieces are quest items that fold only into each other, so folding and claiming in one sitting is right.
- **Black Thorn.** Today's pages still give 3 crowns, 3 whips, 2 necklaces and 2 sarongs to beat tenth place, ten in all, with the largest collections at 29, 40, 33 and 25. The worker counts only pieces in the inventory or worn, so keeping one of each out of the case until the claim is right. The slab still needs 5.
- **Order, cost and acceptance.** The free and nearly free unlocks come first (F0, then F6(a) at about 11 turns). The photographs ride on the daily schedule at no cost. The slabs and the grown maze wait for a budget. Section 9 checks the photographs, the familiar and its harp, the demon name and two tattoos. Section 5.4 gives the third tattoo its own end condition.
- **Ascension and unowned gardens.** The ascension trigger names what would be lost: the Mushroom Masquerade pieces and the artist quest. The Mini-Skulldozer and the Bronzed Tin Can stay tied to acquiring those seeds, which fits the goal's scope.
