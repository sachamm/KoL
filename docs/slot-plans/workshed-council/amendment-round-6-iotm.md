# Amendment round 6: IoTM completionism

**Score: 9.8 / 10.** I approve after two minor fixes. The owned list, the completion items for each workshed and recommendation (a) are right, and the round 5 dispositions are in the plan. Two loose ends are left: a promised Heartstone issue that exists nowhere, and a demon skipped in two blocks, which no rule picks up again.

## What I checked

- **Ownership range.** KoLmafia `main` is at `02f3e33b92` (12-24). `CampgroundRequest.workshedItems` has 16 entries. Six are numbered above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382) and the Mayo Clinic (8260) are older. #626's comments record Sacha's two exceptions to the statement, the Horsery (9527) and the Portable Laughing Stock (12269). Neither is a workshed.
- **Locations.** The 12-17 log has `use 1 model train set`. The 12-05 capture holds the boxed Choir and the cabinet. On 12-24 the prefs read bells `0000000`, both demon counters 0, `_workshedItemUsed=false` and `questM02Artist=unstarted`. No log uses the box.
- **Completion items.** In `outfits.txt`, the only workshed outfits are Hellish Leathers (192: mask, harness, chaps, face-knife) and the Fancy Finery (172). `smmTattooOutfits()` reads KoLmafia's `outfits.txt`, so the tattoo step will find the Cenobite Tattoo once the quest is finished and all four pieces are in inventory. Nothing else is needed. The TakerSpace's recipes add no permanent item beyond those in 6.1. In `monsters.txt` (2547 to 2553), none of the demons is `NOCOPY`, and only the vibrating demon is `NOWISH`. `defaults.txt` has no permanent Choir setting. Only `hellsBellChoirBells` and two daily counters exist. The audit (line 170) still finds the locket to be the only personal per-monster copier.
- **Dispositions.** Round 5's items 16 to 18 (presumed refusals listed, the face-knife exception, the #641 link) are applied. Item 9 is applied in the plan, but its promised issue is missing (finding 1).

| Claim | Plan | Mine (pricegun, 12-24) |
|---|---|---|
| Owned workshed IoTMs / missing demons | 6 / 7 | 6 / 7 |
| Box average / latest | 58.5M | 58,499,845 / 59.0M |
| Cenobite set, latest sales | 5,900 to 7,600 | 5,901 to 7,568 |
| Sunglasses case, latest | 40M (12-23) | 40.0M (12-23) |

## Findings

1. **Minor: amendment-dispositions.md round 5 item 9 and plan section 10. The promised Heartstone issue was never filed.** The disposition says the mismatch "is outside this plan; filed as an issue with the follow-ups". No issue mentions it (I searched all issues created since 12-24), and section 10 does not list it. The mismatch is real and matters to the goal, which names Heartstone letters. `smm.completion.heartstoneSpelled` lists BOOM, BUFF, BUDS, STUN, GONE and LUCK. Yet `heartstoneBuffUnlocked`, `heartstoneLuckUnlocked` and `heartstonePalsUnlocked` are all false. If the record is wrong, the completion report may hide up to three missing Heartstone skills.
   *Fix:* add to section 10: "11. (to be filed) **Heartstone record:** the spelled record lists six words, but KoLmafia marks BUFF, LUCK and PALS as not unlocked. Read the Heartstone page, then correct either the record or the report. This is outside the slot. Round 5 found it." Alternatively, file it now and put its number in the disposition.

2. **Minor: section 4.1 rule 0. A demon skipped in two blocks has no route.** Rule 0 runs "once", and "a demon skipped that morning keeps rule 0 open for one more block". The knife-faced demon is the likeliest to be skipped (melee misses, HP not restored). Suppose it is skipped again in the second block. It is then neither in the locket nor on the refusal list. Follow-up 10 still hands it "to the block if the box is opened", but rule 0 has closed. The goal stays open with no step that will close it. This is the round 4 fix (I1) left incomplete.
   *Fix:* append to rule 0: "A demon still missing after the second block goes to Sacha as a question: a third Choir morning (about 32,000 plus its turns) or one wish (about 50,000). `smmCMissing` keeps listing it until then."

3. **Nit: header, 2.1 and 6.4. The ownership statement omits its two exceptions.** Each of these says that Sacha confirmed ownership of "every IoTM from the Time-Spinner onward". Section 6.4 then speaks of "a collection Sacha has just described as complete". After that, Sacha excluded the Horsery and the Portable Laughing Stock (#626 comments). No workshed is affected, but the absolute wording is not accurate.
   *Fix:* in the header and in 2.1, add "(except the Horsery and the Portable Laughing Stock, neither a workshed)". In 6.4, change "described as complete" to "described as complete apart from two exceptions".

## Not verified

- Whether the locket accepts the demons, and whether every encounter in a one-monster zone becomes the demon. Both are labelled untested, and the block tests them first.
- Whether opening the box gives anything besides the Choir. The wiki refuses automated fetches.
- The Time-Spinner's release month. #626 says October 2016, while the plan and earlier rounds say September 2016. The month does not change which items are in range.
- Why the Heartstone record and KoLmafia's unlock settings disagree.
