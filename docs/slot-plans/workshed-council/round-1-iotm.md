# Round 1: IoTM completionism

**Score: 7.8 / 10.** The schedule does not depend on section 6, but section 6 misses one permanent unlock, gives a tattoo recipe that would fail, and frames the Choir decision with a trigger that will not fire.

## Checked

- Section 6 against the completion audit, `smmCompletion.ash` and the tattoo scripts.
- The live completion file and `completion.read` report (2026-12-23), and the 12-05 state capture.
- KoLmafia `main` data, the LOATHERS Choir analysis and pricegun.

**Confirmed:** all seven demons are missing from the locket; only the vibrating demon is `NOWISH`; no faxbot list on disk has any; the Jolly Roger tattoo is unlocked; the Profane Parrot is owned and the Golden Pet Rock was not (12-05). I found nothing permanent tied to the train set, Asdon, cabinet or cube.

## Findings

1. **Major: a TakerSpace tattoo is missing.**
   - KoLmafia outfit 172, Governor's Daughter's Fancy Finery (hairpin, petticoats, lace collar), has its own tattoo, `govtat`. The 12-23 report lists it as not unlocked.
   - The pieces come from the packaged luxury garment. On 12-05 Tquilla held the hairpin and one unopened garment, so at least one more garment is needed (12,456). The pieces share a zap group, so a duplicate can be zapped.
   - **Fix:** add this to section 6 and follow-up 6. Leave the 31 garments in the Display Case alone. Check first whether a garment gives a choice or a random piece.

2. **Major: the Cenobite Tattoo needs four pieces, not three.**
   - KoLmafia outfit 192 is mask, harness, chaps **and Hellish face-knife**; LOATHERS also says 4 pieces. The av-snapshot list accepts any of the seven Hellish accessories, but `smmTattooOutfitOwned` uses KoLmafia's list, so the existing worker waits for the face-knife.
   - **Fix:** 902 + 3,902 + 1,890 + 4,670 = **about 11,400**, not 6,700. Correct `sources.md`.

3. **Minor: the Choir decision is not put fairly to Sacha.**
   - "Look again below about 10 million" will not fire. The box (58.4M) tracks a Mr. Accessory (59.4M), and older workshed boxes cost more: TakerSpace 80M, cabinet 97M, train set 192M.
   - The audit listed three unopened IoTM packages as "Use the package", and Sacha opened them on 2026-11-28. The plan omits this precedent.
   - **Fix:** cite the precedent, drop the trigger, and offer plain options: open now, keep it boxed as a recorded exception to the goal, or decide by a date. Say what opening gives: a prepared Choir and the demons met in natural fights. Keeping it boxed until Sacha answers is right.

4. **Minor: the wish route skips cheaper routes and existing limits.**
   - A photocopy costs a turn, not a 45,000 wish, and might supply all seven. The owned Chest Mimic may be another source.
   - Wished fights also cost a turn each, about 27,000 for six.
   - `completionLocketDaily` is 2, so six take three days, not two. `completionLocketValue` is 10,000 a monster, far below the price of a wish.
   - **Fix:** try photocopies first, then the Mimic, then wishes as an explicitly funded choice of about 300,000.

5. **Minor: `completion.fax` does not fetch a clan mate's copy.** It requests only monsters a faxbot offers, or fights a photocopy already held. **Fix:** say that a clan mate must load the fax and Sacha must take the copy by hand.

6. **Minor: follow-up 6 ties free-standing steps to the decision.** The pet rock, both tattoos and the locket monsters do not need the box. **Fix:** give them their own issue.

7. **Nit: the cabinet was in Hagnk's storage.** Section 5 should pull it first.

8. **Nit: stale figures.** The locket held 1,279 with 205 missing on 12-23, not 1,277 and 206. The audit still says the TakerSpace is installed; add its update to the follow-ups.

## Not verified

- The wiki refused my fetches, so what a garment gives and which accessories the Artist accepts are unconfirmed.
- Whether the demons can be photocopied or are in the Mimic DNA bank; `monsters.txt` only shows no `NOCOPY` flag.
- That a wished fight costs a turn: from memory, not a source.
- Holdings after 12-05, including the box.
- The sunglasses rate: LOATHERS says only "very rarely".
