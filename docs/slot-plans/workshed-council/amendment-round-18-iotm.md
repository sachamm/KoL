# Amendment round 18: IoTM completionism

**Score: 9.8 / 10.** I approve after one minor fix. The owned list, the Choir's completion rows and recommendation (a) are right, and all round 17 dispositions are in the plan. One gap is left: the shut-box route of 6.3 does not keep the Sword of S Words out of its demon fights.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`. `workshedItems` has 16 entries. Six are numbered above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382) and the Mayo Clinic (8260) are older. The other eight are not IoTMs. "September 2016" matches the completion audit's Mr. Store reading.
- **Permanent progress.** `outfits.txt` has only two workshed outfits: Finery (`govtat.gif`) and Hellish Leathers (192, `cenotat.gif`: mask, harness, chaps, face-knife). The TakerSpace items 11686 to 11711 hold no skill book. The pirate items make no outfit. The Choir's items 12396 to 12415 hold no skill book. The Choir (12397) is untradeable, so opening is final. `smmTattooOutfits()` reads KoLmafia's `outfits.txt`, so it will see Hellish Leathers. The claim still waits for `questM02Artist=finished`, as 6.1 says.
- **Demons.** 2547 to 2553: only the vibrating demon is `NOWISH`, and none is `NOCOPY`. Only the overdressed demon has plain drops.
- **State, read-only.** No session log after 12-24. Bells `0000000`, both demon counters 0, `_workshedItemUsed=false`, `questM02Artist=unstarted`, `_feelEnvyUsed=0`.
- **Round 17 dispositions.** All applied: two reminiscences and two turns in 1 and 3.5; both Sword figures; 6.4 "not a difference between the options"; 6.3 at about autosell; the `my_familiar()` check in 3.4 *Dress*; re-seeding by hand; "one to four days" in section 7; one Cenobite set kept on the Sword path.

| Claim | Plan | Mine (pricegun, now) |
|---|---|---|
| Owned / excluded workshed IoTMs | 6 / 2 | 6 / 2 |
| Box sales 12-22 to 12-24 | 13, 56M to 59M | 13, 56.0M to 59.0M |
| Box average | 58.5M | 58,499,845 |

## Findings

1. **Minor: section 6.3 (steps 1 and 2) and follow-up 6. The Sword check does not cover the shut-box demon fights.** Round 17's K1 fix put the check in 3.4 *Dress*, the extra fights, the first repeats and follow-up 8. It did not reach 6.3. Under (b) or (d), the overdressed wish is the test of "whether the equipment drops without the Choir". If the Sword is the familiar with kills left, the demon drops the Sword target's loot instead (3.4 *Dress*). The test would then read a false "nothing", lose the Cenobite set and about 30,900 of pieces, and by step 3's rule ("If step 1 drops nothing, step 2 waits as well") stall the abdominous and boozehound wishes. The same holds for their wishes and first locket repeats, where the foods and drinks would read as not dropping.
   *Fix:* in 6.3, before step 1, add: "In every wished, faxed or locket demon fight, the familiar is not the Sword of S Words (check `my_familiar()`, as in section 3.4 *Dress*)." Add the same check to follow-up 6's wish steps.

2. **Nit: section 6.4, *What opening gives*, third bullet.** It lists the block's 111,000 of goods as a gain of opening. But 3.4 *Against the wishes* says 6.3 "gets the same demons and the same goods". Round 17 corrected the same overstatement for the Sword's gaps, but not for the goods. The real difference is the cost in bullet 2, plus the risk that the demons cannot be wished for.
   *Fix:* after "...with the Cenobite set from Feel Envy." add: "The wishes of 6.3 would bring the same goods if the demons can be wished for (untested), so the difference is their cost and that risk (bullet 2)."

3. **Nit: section 6.1, Cenobite Tattoo row.** "If it stays shut, buy the four" disagrees with the bullet below it ("see first whether that demon drops the set"), with 6.3 step 1 (buy only "if the wish is refused") and with follow-up 6.
   *Fix:* "If it stays shut, buy the four only if the overdressed wish of 6.3 is declined, refused or misses them."

## Not verified

- Whether the locket takes the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both untested.
- Whether the Sword replaces the drops of a wished monster as it does for other copyable monsters. I took this from the plan and round 17's KoL paper.
- Whether the Choir or any other workshed has a trophy or other lasting unlock outside KoLmafia's data. The wiki refuses automated fetches.
- Whether the box and the two Choir foods are still held today (#641).
