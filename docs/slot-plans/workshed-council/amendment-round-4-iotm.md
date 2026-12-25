# Amendment round 4: IoTM completionism

**Score: 9.8 / 10.** I approve after minor fixes. The owned list, the completion items and recommendation (a) are right, and all 15 round 3 dispositions are in the plan. One gap is left: what rule 0 does about demons that are skipped or presumed refused.

## What I checked

- **Ownership range.** KoLmafia `main` is still at `02f3e33b92`, and `CampgroundRequest.workshedItems` has 16 entries. Six are numbered above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382) and the Mayo Clinic (8260) are older, so section 2.1 is right. The plan says the Time-Spinner came out in September 2016, which matches the audit's reading of the Mr. Store page. My brief said October. I could not check the wiki.
- **Locations.** The logs from 12-06 to 12-24 move one workshed: the train set went in on 12-17 and the TakerSpace came back. No log touches the box. Prefs today: bells `0000000`, demon counters 0. `items.txt` marks the box (12396) tradeable and the Choir (12397) not, so opening cannot be undone.
- **Completion items.** `outfits.txt` 192: Hellish Leathers (`cenotat.gif`) is the mask, harness, chaps and face-knife. `monsters.txt` 2547 to 2553: only the vibrating demon is `NOWISH`, none is `NOCOPY`, and the overdressed demon carries all four outfit pieces, so Feel Envy supplies the set. `smmTattoos.ash` reads every outfit from `outfits.txt`, so the Cenobite Tattoo is claimed with no new code once the Artist quest is done (`questM02Artist=unstarted`).
- **Copier collections.** The locket is the only one (audit, line 170).
- **New in KoLmafia.** `2c463d7e19` (12-24) saves the locket's list as `locketMonstersKnown`. Follow-up 10 could use it. This is not a defect.

| Claim | Plan | Mine |
|---|---|---|
| Owned workshed IoTMs / missing demons | 6 / 7 | 6 / 7 |
| Block cost, goods after discount, wishes and fax | 62,000, 100,000, 290,000 | the same |
| Milestones the box would buy | 29 to 33 | 29.4 to 32.7 |

## Findings

1. **Minor, section 4.1 rule 0, section 3.4 (*free test*, *Safety*) and follow-up 10: it is unclear when rule 0 runs again.** Rule 0 is called "once", but it fires while "any of the seven demons is still missing", and it reads the refusal list. Follow-up 10's list holds monsters the locket "has refused". The three presumed refused are not in that list, and neither is a knife-faced demon skipped for low HP. So rule 0 would queue another full block, ahead of every other visitor, and the plan does not say whether that is intended.
   *Fix:* in rule 0, after "still missing from the locket", add: "and is not on the refusal list of follow-up 10. A demon skipped that morning (for example the knife-faced demon for low HP) keeps rule 0 open for one more block. Demons presumed refused go on the list marked as presumed, and a block to test them waits for Sacha's yes." In follow-up 10, add: "including those presumed refused, marked as such."

2. **Nit, section 3.4 (*Dress*): a Heartstone letter is free in the block.** A letter comes from a monster whose name, without spaces, has an odd length. "boozehounddemon" and "abdominousdemon" have 15 letters each, so the boozehound demon gives U and the abdominous demon gives O. Prefs show BOOM, GONE and STUN unlocked and LUCK held, so BUDS and BUFF still need two Us. The combat script already steals when the Heartstone is worn, and *Safety* counts that steal as one more round against the knife-faced demon.
   *Fix:* add to *Dress*: "Wear the Heartstone for the boozehound fight if a slot is free without dropping under +234% item drop (its U is needed for BUDS and BUFF). Take it off before the knife-faced fight, which saves one round at about 10,000 damage."

3. **Nit, follow-up 6: the audit does not list the Choir's completion items.** The audit is what the completion phase "works from" (its line 3). Its line 43 points to #628, and follow-up 6 only records the box decision.
   *Fix:* in follow-up 6, after "record the box decision once Sacha makes it", add: "and its completion rows: the Choir opened, the seven demons in the locket (or on the refusal list) and the Cenobite Tattoo."

## Not verified

- Whether the locket accepts the demons, and whether every encounter in a one-monster zone becomes the demon. Both are labelled untested, and the block tests them first.
- The KoL wiki, because automated fetches are refused. This covers the Time-Spinner's month and whether the box holds anything besides the Choir.
- Sacha's word on the DNA lab and the Mayo Clinic. The 12-05 capture agrees with it.
