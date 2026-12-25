# Amendment round 3: IoTM completionism

**Score: 9.7 / 10.** I approve after minor fixes. The owned list, the completion items and recommendation (a) are right, and every round 2 fix is in. If the locket refuses a demon, the plan draws too much from one fight, and nothing in the scripts would keep a refusal from coming back.

## What I checked

- **Ownership range.** KoLmafia `main`, `CampgroundRequest.workshedItems`: 16 entries. Read against `items.txt`, only 9508 (the Asdon keyfob, now named "(on ring)"), 10335, 10815, 11045, 11687 and 12397 are numbered above the Time-Spinner (9104). The DNA lab (7382) and Mayo Clinic (8260) are older. The replica DNA lab (11225) is a Legacy of Loathing item and is not on the list. Section 2.1 is right.
- **Box state.** Prefs now: `hellsBellChoirBells=0000000`, both daily counters 0, `_workshedItemUsed=false`. Session logs from 12-01 to 12-24 mention the Choir only in KoLmafia data-file updates. No log uses the box.
- **Completion items.** `outfits.txt`: Hellish Leathers (192, `cenotat.gif`) is the mask, harness, chaps and face-knife. Governor's Daughter's Fancy Finery (172) is the hairpin, petticoats and collar. Items 12398 to 12413 are the 16 products, 12414 the untradeable sunglasses, 12453 the case and 11703 the golden pet rock. All match sections 6.1 and 6.2. `questM02Artist=unstarted`, as 6.1 says. loathers.net's analysis names no unlock, skill, tattoo or familiar for the Choir beyond the outfit.
- **Locket mechanics.** `FightRequest` treats "warm light" or "already a photo" as remembered and "too painful" as refused. `get_locket_monsters()` returns `LocketManager.getMonsters()`. Section 3.4's checks are the right ones.
- **Completion scripts.** In `smmCompletion.ash`, `smmCMissing` counts every monster that is `copyable` and not a boss. No setting can exclude a monster from that count or from `smmCFaxCandidates`.
- **Round 1 and 2 dispositions.** All 21 of round 2 are applied, including September 2016, the follow-up 6 audit wording and "record as refused".

| Claim | Plan | Mine |
|---|---|---|
| Owned workshed IoTMs | 6 | 6 |
| Choir demons missing from the locket | 7 | 7 |
| Workshed outfit tattoos still open | 2 | 2 |

## Findings

1. **Minor, section 3.4 (*free test*) and section 8 (locket row): one refusal is applied to all seven demons.** The plan says the locket "accepts or refuses a monster by its kind". That means by which monster it is, not by how it was met. So a refused vibrating demon shows that the vibrating demon is refused. It does not show that the other six are. The three productive demons are fought anyway, so their own results settle them. But the plan then skips the knife-faced, collector and attentive demons and records all seven as refused, whatever those three fights showed.
   *Fix:* in 3.4, replace "and skip the other three ... record the demons as refused" with: "Fight the three productive demons and check each one for 'warm light'. If any of them is added, the refusal belonged to the vibrating demon alone: fight the other three as usual. If all four are refused, skip the other three. Record the four as refused and the three as presumed refused, which a later block could test for about 13,800." In section 8, change "record the seven as refused" to match.

2. **Minor, sections 3.4 and 7 and follow-up 10: a refusal is recorded only in the visit ledger.** `smmCMissing` would still count a refused demon as missing. The completion report would show it as a gap for good. And `completion.fax`, which takes the hardest monster first, would go on offering the vibrating demon every morning. Follow-up 10's exclusion lasts only "while #615 is open" and then hands the demons on.
   *Fix:* add to follow-up 10: "A persistent list of monsters the locket has refused (for example `smm.completion.locketRefused`), written by the block. `smmCMissing` and `smmCFaxCandidates` leave those monsters out, so neither the report nor `completion.fax` counts them again. Rule 0 reads the same list."

3. **Nit, follow-up 6: the audit does not record Sacha's word on the DNA lab and Mayo Clinic.** Section 2.1 says Sacha confirmed on 12-24 that neither is owned. `iotm-completion-audit.md` (Workshed line) still says only that the statement "does not cover them, and no file shows either".
   *Fix:* add to follow-up 6's audit correction: "and record that Sacha confirmed on 2026-12-24 that neither the DNA lab nor the Mayo Clinic is owned."

## Not verified

- Whether the locket accepts the demons at all. The free vibrating fight tests this.
- Anything on the KoL wiki (automated fetches are refused), including whether opening the box gives anything besides the Choir. loathers.net says nothing of it.
- Sacha's confirmation about the DNA lab and Mayo Clinic. It rests on the plan and the source paper, and the 12-05 capture agrees.
- That every encounter in a zone with one monster kind becomes the demon. Section 2 labels this untested.
