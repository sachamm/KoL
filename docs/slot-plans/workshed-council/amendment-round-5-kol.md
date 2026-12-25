# Amendment round 5: KoL game rules

**Score: 9.8 / 10.** I would approve after one minor fix. The game rules hold up against KoLmafia's code and data and against loathers.net, and the round 4 fixes (how the demons scale, full HP before every demon fight) are in 3.4 and follow-up 8. What is left: the plan does not say what to do when a combat script abort leaves a demon fight open. There are also two wording nits.

## What I checked

- KoLmafia `main`: `HellsBellChoirManager` (MD5 order, `value mod count`, over KoLmafia's list of monsters you can meet in the zone), `HellsBellsCommand` (`familiar` = 1001, `vibrating` = 010, `none` silences both, refuses unless the Choir is installed, opens the workshed choice), `LocketManager` and `FightRequest` ("warm light" or "already a photo" adds the monster to the locket list; "too painful" is only logged).
- Data: `monsters.txt` 2547 to 2553 (all `Scale: 0`, `Init: -10000`, no Meat; cap 10,000 for knife-faced, 250 for the rest; only vibrating is `NOWISH`; c30 foods and drinks; 10%/5% equipment; case c0), `combats.txt` (Noob Cave and The Dire Warren have one monster each at 100%; Barf has three), `adventures.txt` (Noob Cave has no `nowander`), `items.txt` (box 12396 and case 12453 tradeable, Choir 12397 not), `outfits.txt` 192 (Hellish Leathers, four pieces, tattoo `cenotat.gif`).
- I recomputed Barf's order myself: MD5 of `hellsbells:442:<id>` sorts family (1759), garbage (1760), angry (1758). So 1001 and 0000 pick the family and 1000 picks the angry tourist.
- loathers.net, read again: natural encounters only, not Peridot or Map the Monsters; 66 a day; first 7 vibrating free; ">234% item drop" for all three consumables; a cap of 3 a day; the overdressed demon can be yellow-rayed; bells can be changed at any time in aftercore.
- `HeartstoneDatabase.middleLetter`: "boozehounddemon" has 15 letters and its middle letter is U. So the *Dress* line is right.
- Read-only prefs: `hpAutoRecovery` −0.05, the bunny in the ice house, the Choir counters at 0, bells at `0000000`.

| Figure | Plan | Mine |
|---|---|---|
| c30 certain at | +234% | 30% × 3.34 = 100.2% |
| Feel Envy overdressed | about 30,900 | 30,934 |
| Block goods | about 111,000 | 110,900 |
| Six wishes plus a fax turn | about 290,000 | 289,876 |
| Sunglasses, keeper / visit at 38.6M | 1 in 4,710–5,180 / 7,100–7,200 | 4,709–5,178 / 7,116–7,217 |

## Findings

1. **Minor (safety, feasibility), 3.4 *Safety* and *Finish*, 4.1 Choir return, follow-up 8.** The plan says that an abort below the HP line "leaves the demon alive and halts the block". In KoL that fight stays open, and every page goes back to `fight.php` until it ends. `smmConsult.ash` aborts with the fight open, by design. So `hellsbells none`, leaving choice 1643 and installing the train set would all fail. Part of *Finish* ("even if silencing failed") assumes they can still run. Nothing is lost, because the 6.4 hold keeps garbo out. But the path is not written down, and a worker would report a failed return instead of a fight it never finished. *Fix:* add to *Safety*: "An abort leaves the fight open, and no workshed step can run until it ends. Finish it by hand: heal with a combat item if needed, then attack. Then silence and return as in *Finish*." In follow-up 8: "after any abort, stop and leave the open fight to Sacha. Do not try the silencing or the return until `fight.php` is closed."

2. **Nit (accuracy), 3.4 *Where*.** "Check that no wanderer counter is due (Digitize, voting, Kramco, Enamorang)": the Kramco goblin comes by chance, not on a counter, and only while the Kramco is worn. *Fix:* "check that no wanderer counter is due (Digitize, Enamorang, voting), and wear no gear that brings wanderers (Kramco, cursed magnifying glass)."

3. **Nit (evidence wording), section 2, the "natural encounters" and "every natural encounter" rows.** loathers.net does not mention copies. On banishing it says only "You also can't banish the base monster", in a passage about the collector, not that banishing "stops its demon". The conclusions follow, and the ice-house exclusion is prudent anyway. *Fix:* "not copies (implied by 'natural encounters')"; and "says 'You also can't banish the base monster', so a banished base monster is taken to give no demon".

## Not verified

- Whether the locket takes the demons, whether locket or wished demons drop the conditional goods, and whether every encounter in a one-monster zone becomes the demon. All three are labelled untested and are checked by the block.
- KoL's real scaling and hit formulas, beyond KoLmafia's model, and Tquilla's buffed stats in the block's outfit.
- Whether Tquilla's unbuffed morning gear reaches +234% item drop. Whether setting the bells works after the nightcap. The KoL wiki, which refuses automated fetches.
