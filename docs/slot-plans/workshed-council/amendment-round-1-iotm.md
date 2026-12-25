# Amendment round 1: IoTM completionism

**Score: 9.7 / 10.** I approve after minor fixes. The owned list is complete and correct, every completion item for the Choir is named, and recommendation (a) follows from the goal and the precedent. Two cheap safeguards would make the locket block safer and more complete.

## What I checked

- **Workshed list.** I read KoLmafia `CampgroundRequest.workshedItems` and `ItemPool` on `main`. There are 16 entries. Only six have numbers above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The snow machine (7082), spinning wheel (7140), DNA lab (7382) and Mayo Clinic (8260) are all older. Section 2.1 is right.
- **Where they are.** The 12-17 log has the train set used and the TakerSpace letter returned. No log uses the boxed Choir, and its prefs were at their defaults on 12-24.
- **Locket.** The demons (`monsters.txt` 2547 to 2553) have no `NOCOPY` flag, so `smmCompletion.ash` counts them. The live completion file of 12-24 lists all seven as missing, among 203 copyable monsters missing.
- **Other permanent progress.** `defaults.txt` has only three Choir preferences: the bells and two daily counters. The Hellish Leathers outfit (`outfits.txt` 192, `cenotat.gif`) is the four pieces the plan names. `questM02Artist=unstarted`, so the tattoo waits for the quest, as section 6.1 says. The audit already rules out the shared Mimic DNA bank, so the locket is the only per-monster collection. No workshed gives a skill or zone.
- **Case safety.** `saveAmount()` keeps one copy of anything that is not equipment, so the route never puts a removed Choir in the case.
- **Precedent.** Pricegun on 12-24/25 (averages): stocking full of bones 103.5M, seal-clubbing club loot box 85.0M, meat shield toddler 60.0M, boxed Choir 58.5M.
- **loathers.net.** Its analysis says the overdressed demon "can be yellow-rayed".

| Claim | Plan | Mine |
|---|---|---|
| Owned workshed IoTMs | 6 | 6 |
| Demons missing from the locket | 7 | 7 |
| Block goods, latest sales | about 95,000 | agree; about 110,000 with finding 2 |

## Findings

1. **Minor, sections 3.4 and 8: the block pays its turns before it knows the locket takes a demon.** KoLmafia's `FightRequest` shows the locket's reply: "warm light" means the monster was added, and "too painful" means the locket refused it. A demon that replaces another monster has never been seen in the locket. The vibrating demon goes first and is free, so checking it costs nothing.
   *Fix:* in 3.4 *How*, add: "After the vibrating demon, check that the fight text has the locket's 'warm light' line and that `get_locket_monsters()` holds it. If not, stop: no paid turn has been spent. Silence the bells and put the train set back." Add a row to section 8 for this case.

2. **Minor, sections 3.4 and 6.1: the overdressed fight leaves the Cenobite set to chance.** At +800% item drop the face-knife comes 45% of the time. Section 6.3 already casts Feel Envy on the wished demon, and loathers.net confirms that yellow rays work on it. At the morning block all three Feel Envy casts are still unused.
   *Fix:* in 3.4 *How*, add: "Cast Feel Envy on the overdressed demon (or use a yellow ray if Everything Looks Yellow is not active), so all ten pieces drop." In 6.1 and the 3.4 *Return*, say that this makes the set certain, so nothing needs buying, and adds about 15,000 of accessories.

3. **Nit, section 6.4: the precedent leaves out its scale.** The three boxes opened on 11-28 now average 60M to 103M each. Each is worth at least as much as the Choir box.
   *Fix:* append "(those three boxes now sell for about 60 to 103 million each, at or above this one)".

4. **Nit, section 6.1, black sunglasses row:** "one free try" is wrong. Only the vibrating demon is free.
   *Fix:* "The attentive demon's fight in the block, needed for the locket anyway, is one try at no extra cost."

5. **Nit, follow-up 9:** `kSmmWorkshedAllowed` still lists the portable Mayo Clinic, which is not owned. The owned list in the values-file path names only three worksheds and checks inventory and closet, so it misses the cabinet in Hagnk's.
   *Fix:* add "make the allowed and owned lists exactly the six owned worksheds (storage counted), and drop the Mayo Clinic".

## Not verified

- Any KoL wiki page (HTTP 403). I could not see whether opening the box gives anything besides the Choir, or the tattoo's in-game name.
- Whether the locket accepts a demon that replaced another monster, and whether the Choir replaces in Noob Cave as KoLmafia's model says. Finding 1 tests the first at no cost.
- That the DNA lab and Mayo Clinic are not owned. This rests on Sacha's word, and the 12-05 capture agrees.
- The Time-Spinner's month: the plan says October 2016, and #626's status note says September. No workshed falls between the two dates.
