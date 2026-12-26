# Amendment round 28: IoTM completionism

**Score: 9.8 / 10.** I would approve it after one minor fix. The six owned worksheds, the two older ones left out, the Choir's completion rows and recommendation (a) are right, and the round 27 fixes are in the plan. But the change to keep one Hellish Leathers set out of the case was made only in 6.2. Section 6.1 and follow-up 1 still assume two copies of each Cenobite piece is enough.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` has 16 entries. Six are above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382), the Mayo Clinic (8260), the snow machine (7082) and the spinning wheel (7140) are below it. The six warbear appliances are the rest. Section 2.1 matches. `smmOwnership.ash` (#641) lists every owned workshed's box, the Choir's included, and reads `get_workshed()`.
- **Choir monsters and items.** `monsters.txt` 2547 to 2553 are the seven demons. Only the vibrating demon is `NOWISH`, and none is `NOCOPY`. Monsters 2554 to 2579 are also demons, but `combats.txt` puts them in the Endless Hell Labyrinth (Crimbo), not the Choir. `items.txt` 12398 to 12413 are the six foods and drinks, the four Cenobite pieces (12404 to 12407) and the six other accessories (12408 to 12413), as in 6.2. Outfit 192 (`cenotat.gif`) is the four pieces.
- **Lasting unlocks.** loathers.net, read today, still names no skill, familiar, tattoo, trophy, zone or collection from the Choir. The TakerSpace's 18 recipes in `concoctions.txt` give one familiar each for the pet rock and the parrot and one tattoo kit. The plan covers all of them, plus the Finery outfit tattoo.
- **Account, read-only.** The bells are `0000000`, both demon counters are 0, `_workshedItemUsed` is false and `questM02Artist` is `unstarted`. None of the Choir pauses, keeps or completion settings is set yet. The 12-25 log is the latest.
- **Round 27 dispositions.** 1, 3, 4, 5, 6 and 7 are in the plan. Disposition 2 is in 6.2 only (finding 1).
- **Route keep.** `smmMuseumKeep` makes `smm.IR.keepItem.<id>` replace the default keep. With 1 set and two copies held, the route places one.

| Claim | Plan | Mine (pricegun) |
|---|---|---|
| Box average / latest | 58.5M / 56–59M | 58,499,845 / 58,999,999 |
| Case average / latest | 36.9M / 33M | 36,866,234 / 33,000,000 |
| Cenobite set, latest / average | 5,900 / 11,000 | 5,890 / 10,976 |
| Pet rock average | about 18,000 | 17,994 |

## Findings

1. **Minor: sections 6.1 and 10 (follow-up 1). Keeping one set to wear means a third copy of each Cenobite piece, and two texts still leave it out.** Section 6.2 now keeps one mask, harness, chaps and face-knife out once the tattoo is claimed. The visible top ten needs two copies in the case (6.2, "Two of each"). So without the Sword path's extra copies, three of each are needed. Follow-up 1 still buys "up to two of each Choir product" and says the first copy comes from follow-up 6 and the second from follow-up 1. With a keep of 1, the case then holds one copy of each piece. That ties with 15 to 20 one-copy holders at about row 18 to 23, not in the visible top ten. Section 6.1's Cenobite row still says "Claim the tattoo, then place the four pieces", and its first question says "place it" after 2027-01-31. Done by hand, either one cases the only set, which is the outcome round 27 disposition 2 was meant to prevent. A third set costs about 5,900 at the latest sales, or 11,000 at the averages.
   *Fix:* in follow-up 1, replace "up to two of each Choir product; for the four Cenobite pieces, follow-up 6 supplies the first copy (the tattoo set) and this follow-up the second" with "up to two of each Choir product in the case; for the four Cenobite pieces, three, because one set stays out to wear (6.2): follow-up 6 supplies the first (the tattoo set) and this follow-up the other two, unless the Sword or the extra fights already supplied them". In 6.1's Cenobite row, replace "Claim the tattoo, then place the four pieces" with "Claim the tattoo, then place the pieces beyond one wearable set (`smm.IR.keepItem` 1, 6.2)". In its first question, replace "place it" with "place the copies beyond one wearable set". In section 1 item 5 and 6.1's first question, add about 6,000 to 11,000 for the third set where the Sword path does not supply it.

## Not verified

- Whether the locket takes the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both untested and tests them first with the free fight.
- Whether the Choir has a lasting unlock that neither KoLmafia's data nor loathers.net shows. The wiki refuses automated fetches.
- Whether the box, the two Choir foods and the five other worksheds are still where 2.1 says. The last state capture is from 12-05, and #641's report covers the live check.
- How the wiki shows ties, which decides whether two copies really are the visible top ten.
