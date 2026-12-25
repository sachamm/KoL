# Amendment round 2: IoTM completionism

**Score: 9.8 / 10.** I approve after minor fixes. Every owned workshed IoTM is found and handled, the round 1 fixes are in, and recommendation (a) follows from the goal and the precedent. One fallback path could still spend wishes on monsters the locket has already refused.

## What I checked

- **Ownership range.** KoLmafia `items.txt` (main): Time-Spinner 9104; Asdon Martin keyfob (on ring) 9508, pizza cube 10335, cabinet 10815, train set 11045, TakerSpace 11687, box 12396, Choir 12397. DNA lab 7382 and Mayo Clinic 8260 are older. Issue #626 records Sacha's second correction: only the Horsery and the Laughing Stock are excepted, and neither is a workshed. Section 2.1 is right.
- **Box location.** The 12-05 capture has one boxed Choir in inventory. The prefs still read `hellsBellChoirBells=0000000` with both daily counters at 0, and no session log uses the box.
- **Permanent progress per workshed.** `outfits.txt` has only two outfits made from workshed goods: Governor's Daughter's Fancy Finery (`govtat`) and Hellish Leathers (`cenotat`: mask, harness, chaps, face-knife). `familiars.txt` adds only the golden pet rock and the profane parrot. The TakerSpace's other goods are quest items or consumables. Items 12398 to 12414 are the 16 products and the sunglasses. The Hellish tattoo (12426) sits among the Crimbo 2026 goods. No workshed teaches a skill. Section 6.1 is complete.
- **Tattoo gate.** `questM02Artist=unstarted`. `smmIotmTattoos.ash` claims outfit tattoos only when that quest is finished. Section 6.1 says the same.
- **Locket.** `monsters.txt` 2547 to 2553: no demon is `NOCOPY` or a boss. The audit's Mimic DNA bank note still holds, so the locket is the only per-monster collection.
- **Round 1 dispositions.** Feel Envy in the block (10), the free vibrating test (14), the precedent's scale (25), "one try within the block's cost" (26), the six-item lists (27) and `keepItem.12397` (24) are all in the plan.

| Claim | Plan | Mine |
|---|---|---|
| Owned workshed IoTMs | 6 | 6 |
| Choir demons missing from the locket | 7 | 7 |
| Workshed outfits with a tattoo still open | 2 | 2 |

## Findings

1. **Minor, sections 3.4 and 8: if the locket refuses a demon, the plan still keeps the wishes.** The risk row says "keep the wishes and fax of section 6.3 for later". The locket accepts or refuses a monster by its kind, not by how it was met. If it refuses the vibrating demon, a wished or faxed demon will most likely be refused too. The goal only covers copyable monsters, so the seven would then be out of scope, and 290,000 of wishes would buy goods and no locket entries.
   *Fix:* in the section 8 row and the 3.4 free test, replace "keep the wishes and fax of section 6.3 for later" with: "Record the demons as refused by the locket, so they are not copyable for the goal. Do not wish or fax for them unless a cheap test (the vibrating demon's fax, one turn) shows that the locket takes a demon met another way."

2. **Nit, section 8: one risk row was not updated under disposition 22.** The row "The block's zone gives another monster" still says to check the zone with `hells_bells_demon_replacement()`. That function returns the crate for every setting at Noob Cave. Section 3.4 now checks `get_location_monsters()` and counts crates.
   *Fix:* "Check that `get_location_monsters()` holds one monster before the first fight; after two crates stop and put the train set back."

3. **Nit, header and section 2.1: the Time-Spinner's month.** The plan says October 2016. The audit as merged on main (#645, from the wiki's Mr. Store tables) and the #628 note say September 2016. No workshed falls between the two dates, so nothing else changes.
   *Fix:* write "September 2016" in both places, or give only "item 9104". Also rebase on main: the branch does not yet include #645.

4. **Nit, follow-up 6: stale audit gaps.** It says the audit "lacks ... the boxed Choir". Since #645, the audit lists the boxed Choir and points to this plan. It still says the TakerSpace is installed, and it still lacks the pet rock and both tattoos.
   *Fix:* "it still says that the TakerSpace is installed and the train set idle, lacks the pet rock and both tattoos, and should record the box decision once Sacha makes it."

## Not verified

- Whether the locket accepts a demon at all. The free vibrating fight tests this, as the plan says.
- Anything on the KoL wiki (automated fetches are refused). I could not check whether the box gives anything besides the Choir. loathers.net mentions nothing else.
- That every encounter in a one-monster zone becomes the demon. This is still untested, as section 2 labels it.
