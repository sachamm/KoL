# Amendment council: scores and dispositions

The amendment for [#628](https://github.com/sachamm/KoL/issues/628) (Hell's Bell Choir owned, every owned workshed compared) was reviewed by fresh five-member councils, as the original plan was. Each reviewer had the plan, [amendment-sources.md](amendment-sources.md), [sources.md](sources.md) and the earlier papers, but not the author's conclusions. Each round's papers are `amendment-round-N-<role>.md`.

| Round | Efficiency | KoL | KoLmafia | Museum | IoTM | Mean |
|---|---|---|---|---|---|---|
| 1 | 9.4 | 9.5 | 9.5 | 9.2 | 9.7 | **9.46** |
| 2 | 9.6 | 9.7 | 9.6 | 9.6 | 9.8 | **9.66** |
| 3 | 9.7 | 9.7 | 9.7 | 9.7 | 9.7 | **9.70** |
| 4 | 9.7 | 9.6 | 9.7 | 9.8 | 9.8 | **9.72** |
| 5 | 9.7 | 9.8 | 9.6 | 9.8 | 9.8 | **9.74** |
| 6 | 9.7 | 9.9 | 9.6 | 9.8 | 9.8 | **9.76** |
| 7 | 9.8 | 9.8 | 9.7 | 9.6 | 9.8 | **9.74** |
| 8 | 9.7 | 9.8 | 9.9 | 9.7 | 9.8 | **9.78** |

## Round 1

Reviewers: efficiency (E), KoL (K), KoLmafia (M), Museum (Mu), IoTM (I). Numbers are the finding numbers in each paper.

| # | Finding (reviewers) | Done |
|---|---|---|
| 1 | The purchase block uses portfolio and rank workarounds that the merged `smm.IR.museumPause.<id>=buy` (cc7c74e2) replaced (Mu1) | 6.2 and follow-up 1 rewritten to pause buying now for the do-not-buy list, the 16 Choir products (review 2027-01-31), the box and the case; fallbacks removed |
| 2 | 1.79 million is one milestone (a top-ten place or a #1), not one #1; 58.5 million is undiscounted (Mu2, E6) | 6.4: "about 29 to 33 milestones at the marginal price of 1.79 million on 12-23, fewer as that price rises"; 52.6 million after the discount; "or more of the cheaper ones" removed |
| 3 | No rule for a dropped sunglasses case (Mu3) | 6.1: one pair ties for #1; a case fails the 700,000 rule; never buy one; sell any dropped case unless Sacha decides to open it |
| 4 | "Never look up the boxed Choir" cannot be enforced, because ranks get stored by themselves (Mu4) | The pause on the box and the case makes a stored rank harmless; 6.2 and 7 say so |
| 5 | The route keeps one copy of each item, so the block's singles would never be placed (Mu5) | 3.4 *Finish* and 6.2: place one of each by hand with `display put 1 <item>` before the next run; the Cenobite pieces wait for the tattoo |
| 6 | Sale paces out of date (Mu6, E6) | 3.4 *Markets* restated: consumables 11 to 12 sold in three days, our share about one every two days; equipment 5 to 7 a day each; keeper value revised down |
| 7 | 116,000 should be about 111,000; review date for the Choir pause; an opened Choir would still be a sole #1 (Mu7, E6) | All three applied (6.2, 6.4) |
| 8 | Rule 0's Asdon cut-off of 600 turns is too low, since a visit uses two days' changes (E1) | Rule 0 now yields to rule 1 (fewer than 2,200 turns): the Asdon loads first and the block takes the next evening that qualifies |
| 9 | The wish comparison is gross on one side and net on the other (E2) | Like-for-like: the block's costs (turns, visit, risk charge, about 62,000) against the wishes' 290,000; about 225,000 better (3, 3.4, 3.5, 6.4) |
| 10 | The block does not use Feel Envy on the overdressed demon, so the Cenobite set is left to chance (E3, K3, I2) | Feel Envy added to the block; the set is certain; 6.1 Cenobite row and 6.1 pet rock bullet say nothing is bought if the box is opened |
| 11 | The sunglasses table counts the train set as cash only, and column 1 ("at Barf") does not apply at Barf (E4, K6) | Recomputed with items; one Barf column (1 in 4,710 to 5,180 for 38.6 million); free-fight zones noted as not lower, since they give far fewer than 66 a day |
| 12 | The horizon row omits the 10,000 risk charge (E5) | 3.5 subtracts it |
| 13 | "33% to 81%" and "80 to 192 million" (E6) | 33% to 67%; 80 to 280 million |
| 14 | Locket acceptance of the demons is assumed (K1, I1) | Labelled untested in 2 and 3.4; the free vibrating fight comes first and is checked ("warm light", `get_locket_monsters()`); if refused, fight only the three productive demons; new risk row in 8 |
| 15 | The safety reasoning is wrong (Init only sets who acts first) though the conclusion holds (K2) | 3.4 rewritten: Sing Along lets a demon answer once; knife-faced hits about 10,000 against about 81,000 HP; check maximum HP over 25,000 |
| 16 | "Every natural encounter becomes the demon" is labelled documented (K4, M4) | Relabelled implied and untested; the first block counts crates |
| 17 | The stop rule does not tell a wanderer from a miss (K5) | Only a crate counts as a miss; a wanderer is fought and does not count; two crates stop the block |
| 18 | `completion.fax` takes the hardest monster first since d39ef6b0, counting a monster with no zone as hardest, so it may offer the vibrating demon any morning (M1) | 6.3, 7 and follow-up 10 corrected: answer no until follow-up 10 adds an exclusion in `smmCFaxCandidates` and `ask.fax`; amendment-sources.md corrected |
| 19 | Silencing: `hellsbells` errors unless installed, an uncaptured `cli_execute` aborts, the setting can be stale, and the command opens choice 1643 (M2) | 4.1: refresh from status, `hellsbells none` with the result checked, leave 1643, confirm `0000000`, then install the train set even if silencing failed; silence straight after any Choir install; follow-up 9 |
| 20 | A warning is too weak against a 304,000 loss (M3) | 4.3 and 8: the run stops before garbo if the Choir is installed and the demon bells are not `000` after one attempt |
| 21 | The three-a-day caps cannot be expressed as property equalities, and KoLmafia keeps no drop counter (M5) | Follow-up 8 adds a script-kept daily count of each Choir food and drink |
| 22 | `hells_bells_demon_replacement()` reads only KoLmafia's data and returns the crate for every setting at Noob Cave (M6) | 3.4 checks `count(get_location_monsters())` is 1 and still counts crates |
| 23 | The hook is `smmDHookRunStart` (runs `smmDLRunStart`); `smmDLeaveKnownChoice` leaves only by a labelled exit (M7, pre-existing) | 4.1 corrected; walk-away needs a new branch that loads `main.php` (follow-up 9) |
| 24 | Set `smm.IR.keepItem.12397` to 1 once opened (M8) | Follow-up 8 |
| 25 | The precedent leaves out its scale (I3) | 6.4: the three boxes opened on 11-28 now sell for about 60 to 103 million each |
| 26 | "One free try": only the vibrating demon is free (I4, K6) | "One try within the block's cost" |
| 27 | `kSmmWorkshedAllowed` lists the Mayo Clinic, which is not owned; the owned list checks three worksheds in inventory and closet only (I5) | Follow-up 9: the allowed and owned lists become exactly the six owned worksheds, counting storage |

## Round 2

Main was merged in first: #643 and #645 had landed, and the audit now lists the boxed Choir.

| # | Finding (reviewers) | Done |
|---|---|---|
| 1 | The section 8 zone row still names `hells_bells_demon_replacement()` (E5, K3, M4, I2) | Row now checks `can_adventure()`, one monster in `get_location_monsters()`, `last_monster()` after each fight, crates only as misses |
| 2 | The danger is current HP, not maximum: about 2,300 HP on 12-24 with HP recovery off (`hpAutoRecovery` −0.05, checked in the prefs); "about 81,000" out of date (K1) | 3.4 *Safety* and *Dress*: check `my_hp()` above 25,000 before the knife-faced fight and restore by hand; maximum 32,000 to 96,000 by outfit; follow-up 8 |
| 3 | Peridot of Peril and Map the Monsters picks are not replaced (K2) | 3.4 *Dress* excludes both |
| 4 | Only the free fight is checked for the locket (K4) | 3.4 *Then*: each fight is checked and any refusal recorded in the visit ledger |
| 5 | If the locket refuses, wishes for the same kinds would be refused too (I1) | 3.4 and 8: record the seven as refused, outside the goal's copyable monsters; wish or fax for none unless a one-turn fax test shows the locket takes a demon met another way |
| 6 | Reading `0000000` back only repeats the form KoLmafia sent (M1) | 4.1, 4.3 and follow-up 9: refresh the status again after leaving 1643 and confirm the refreshed demon bells read `000`; the stop before garbo uses that value |
| 7 | No precondition check before the block; pre-adventure script and combat script behaviour (M2) | 3.4 *Where*: `get_workshed()` is the Choir, `_workshedItemUsed` false, `smm.daily.active` empty, otherwise stop; Feel Envy only if the combat script did not cast it; follow-up 8 |
| 8 | The hand path before follow-up 9 has nothing stopping garbo (M3) | 6.4 and follow-up 7: no `smmdaily` or garbo run after a Choir step until the train set is back or the refreshed demon bells read `000` |
| 9 | An unset daily counter reads "" (M5) | Follow-up 8: write it as 0 at first use each day |
| 10 | Sunglasses in the package map would be classed as buyable (M6, Mu3) | Follow-up 8: left out of the package map; their `smm-target-sources.txt` line has kind `oneoff` |
| 11 | The milestone figure assumes all the sale Meat is spent; the step spends at most half a day's net (Mu1) | 6.4: about 15 come by themselves on the day of the sale; the rest need purchases by hand that Sacha approves |
| 12 | The scripts place every copy until first place is held, then sell; not share-then-case (Mu2) | 3.4 *Markets* rewritten; sales below first place need a listing by hand |
| 13 | All 16 Choir first places pass the 700,000 rule (Mu4) | 6.2: about 2.1 million together; lift the pause on 2027-01-31 unless a leader's count pushed one over |
| 14 | Box sales 56 to 59 million; an Asdon voucher sold for 2.11 billion (Mu5) | 6.4 corrected; the outlier is named rather than folded into the range |
| 15 | The cost of waiting (option c) is not stated (E1) | 6.4: roughly 0.2 to 0.5 million, under 1% of the box, nothing lost for good; (a) stays the call on the goals |
| 16 | "225,000 better" is a floor (E2) | "At least 225,000 better", with the 12-25 wish sales and the lost Witchess fax |
| 17 | The block's net is understated (E3) | Range kept; 3.4 explains the cautious charges and the +49,000 to +59,000 alternative |
| 18 | A mixed day with free-fight zones lowers the sunglasses rate a little (E4) | 3.4 sentence corrected |
| 19 | Figures that disagree with 3.4: 38,000, 32,000, repeats "up to 40,000", "20,000 a morning", pet rock and set 40,000, keeper without Feel Envy (E5) | 30,900; 33,000; only the overdressed repeat pays (about 23,000); "usually under the 10,000 floor"; pet rock alone about 31,000 if opened; keeper 15,000 to 30,000 |
| 20 | Time-Spinner month is September 2016 (I3) | Header, 2.1 and amendment-sources.md corrected |
| 21 | Follow-up 6 says the audit lacks the boxed Choir, which #645 added (I4, Mu6) | Follow-up 6 corrected |

## Round 3

| # | Finding (reviewers) | Done |
|---|---|---|
| 1 | The sunglasses table prices only a keeper day; a morning visit of 66 attentive demons in a one-monster zone costs about 30% less a try (E1) | 3.4 adds a visit column (1 in 7,100 to 7,200 at 38.6 million; 1 in 2,770 to 2,800 at 15 million); the 4.2 trigger tries a visit first, a keeper day only if the rate also beats the keeper column |
| 2 | Four of the six consumables last sold on 12-22 or 12-23 (E2) | 3.4 opening line names pricegun's 12-25 snapshot (sales of 12-22 to 12-25) |
| 3 | The 25,000 HP floor assumes one answer; the combat script may act several times and aborts below 20% of maximum HP; the block comes before `smmdaily`'s heal (K1) | 3.4 *Safety* and *Dress*: restore HP to full by hand before the knife-faced fight, or skip it that day; follow-up 8 |
| 4 | The nightcap row omits setting the Choir's bells (K2) | Section 2 row extended; a refused evening silencing is handled by the morning return before any fight |
| 5 | loathers.net's banishing advice supports the "every encounter" row (K3) | Added to the row's evidence; still untested |
| 6 | One refusal is applied to all seven demons (I1) | 3.4 and 8: the locket decides each demon by itself; skip the last three only if all four tested are refused, and record those three as presumed refused |
| 7 | Refusals recorded only in the visit ledger leave the completion scripts chasing them (I2, M2) | Follow-up 10: a persistent refusal list (for example `smm.completion.locketRefused`) that `smmCMissing`, `smmCFaxCandidates` and rule 0 read |
| 8 | The cap counter cannot express "fewer than three", and writing 0 at first use is too late (M1) | Follow-up 8: a daily true/false flag per food and drink, written at run start before the route values anything |
| 9 | `keepItem.12397` should be set when the box is opened by hand (M3) | Follow-up 7 |
| 10 | Lifting the Choir pause buys to the leader's count plus 11, about 3.8 million, up to about 620,000 an item (Mu1) | 6.2: lift each item's pause only if that figure is under the line on the day |
| 11 | Food and drink repeats are worth their goods until first place is held (Mu2) | 6.3 step 2: about 47,000 and 33,000 a repeat until 12 to 14 copies; after that only the overdressed repeat keeps paying |
| 12 | One pair of sunglasses reaches only the top ten; place by hand; the Everything Looks bonus sits in the case (Mu3) | 6.1 row rewritten |
| 13 | The sunglasses' register kind should be `repeatable` (Mu4) | Follow-up 8: kind `repeatable`, with the case as source and its price over the rule |
| 14 | "Holds back one copy" should say three for equipment; "block" means two things in 6.2 (Mu5) | 6.2: "(three of any equipment)"; the Choir bullet now says "locket morning" |
| 15 | Follow-up 6 should record Sacha's word on the DNA lab and Mayo Clinic (I3) | Added |

## Round 4

| # | Finding (reviewers) | Done |
|---|---|---|
| 1 | The demons scale to Tquilla (`Scale: 0`, checked in KoLmafia's monsters.txt): the knife-faced demon hits for far less than 10,000, and the risk is melee misses (K1) | 3.4 *Safety* rewritten: attack from Moxie, defence from Muscle, HP from Muscle, each plus monster level, capped before it; no +monster level for that fight; a few rounds expected (untested) |
| 2 | "Nothing heals before a fight" is wrong: the pre-adventure script heals to the abort line plus five of the crate's hits, so every demon fight starts just over the abort line (K2, M2) | 3.4: restore HP to full before every demon fight, without a turn, or stop the block; follow-up 8 uses `smmDPrepareMonster(<demon>)`, then `restore_hp(my_maxhp())` and a `my_hp()` check |
| 3 | The cap flags must be per category, and a run-start write would overwrite the worker's record (M1) | Follow-up 8: `_smm.choir.foodCapped` and `_smm.choir.drinkCapped`, empty while open, set at the day's third drop, cleared at rollover |
| 4 | The keeper's reason is the market, not the tourists: sixty overdressed fights would make about 910,000 (E1) | 3.4 *As the keeper* corrected |
| 5 | Rule 2 would count equipment first-place gaps that the locket's free repeat fills anyway (E2) | 3.4 *Later visits* and rule 2: for the Choir, count only copies beyond what the locket's daily repeats supply before the next visit |
| 6 | "About 13,800" for a later test leaves out the visit's costs (E3) | Plus about 32,000 unless it rides on another Choir morning |
| 7 | The route places to first place plus the buffer of 11, not first place (Mu1) | 3.4 *Markets* and 6.3 step 2: set `keepItem` above the count held and list by hand, or the route places about ten more of each |
| 8 | Manhabbadon and Sheolive bread held since 12-06 and 12-10 should be placed by hand; stale ranks refreshed before the pause is lifted (Mu2) | 6.2: once the pause is set and they are confirmed held, place them by hand and buy neither; refresh the 16 ranks before any pause is lifted |
| 9 | Four copies, not three, push Manhabbadon over (Mu3) | Corrected |
| 10 | "After the block" in 6.2 means the pause; "Value both" covers three candidates (Mu4) | "After the pause"; "Value each" |
| 11 | One box holds no Display Case place either (Mu5) | Added to 6.4 |
| 12 | Rule 0 does not say what happens to presumed refusals and skipped demons (I1) | Rule 0 and follow-up 10: skipped demons keep rule 0 open for one more block; presumed refusals go on the list marked as presumed; a test block waits for Sacha's yes |
| 13 | The boozehound demon gives the Heartstone letter U, needed for BUDS and BUFF (I2) | 3.4 *Dress* |
| 14 | Follow-up 6 should add the Choir's completion rows to the audit (I3) | Added |

## Round 5

| # | Finding (reviewers) | Done |
|---|---|---|
| 1 | A locket repeat is a paid turn; a Choir morning mostly fights without Feel Envy (E1) | 3.4 *Later visits* restated; 6.3 step 2 values food and drink repeats at about 42,000 and 28,000 after the turn |
| 2 | If the 12-06 Manhabbadon and 12-10 Sheolive bread are held, the block's copies of those two are surplus (E2) | 3.4 *Return*: list them by hand or count the block at about +11,000 to +22,000 |
| 3 | Rule 0's "worth about the same a few days later" contradicts 6.4 (E3) | A delay costs about 5,000 to 14,000 a day, far less than a day without Observantly |
| 4 | An abort leaves the fight open, so no workshed step can run until it ends (K1) | 3.4 *Safety*: finish the fight by hand, then silence and return; follow-up 8 leaves an open fight to Sacha |
| 5 | The Kramco goblin is not on a counter (K2) | 3.4 *Where*: counters Digitize, Enamorang, voting; no wanderer gear (Kramco, cursed magnifying glass) |
| 6 | loathers.net does not mention copies or say banishing stops the demon (K3) | Section 2 evidence reworded: copies implied by "natural encounters"; "You also can't banish the base monster" quoted |
| 7 | Feel Envy is not certain: the combat script casts it only above `smm.envy.minGain` (9,000 by default), and the macro runs the whole fight (M1) | 3.4 *Then*, 6.1, 6.3 step 1 and follow-up 8: set `smm.envy.minGain` to 1 for the overdressed fight, clear it after, check `_feelEnvyUsed` |
| 8 | The second refresh cannot tell a missing field from a confirmed `000` (M2) | 4.1: set `hellsBellChoirBells` to `unread` before the second refresh; if it stays, read the workshed page; anything not ending in `000` fails; never set `unread` before `hellsbells none` |
| 9 | The Heartstone line does nothing: `heartstoneLetters` is `LUCK` and the spelled record lists all six words (M3, checked in the prefs) | Line removed. The mismatch between the spelled record and the `heartstone*Unlocked` settings is outside this plan; filed in round 6 as #649 (follow-up 11) |
| 10 | "While #615 is open" cannot be read by a script (M4) | Follow-up 10: an exclusion setting (for example `smm.completion.faxExclude`) that the box decision clears or keeps; `smmCFaxCandidates` covers `ask.fax` |
| 11 | The Choir could become the keeper through `smm.workshed.target` or a values file (M5) | Follow-up 9: visitor only |
| 12 | "The day's third drop" needs a count (M6) | Follow-up 8: `_smm.choir.foodDrops` and `_smm.choir.drinkDrops` |
| 13 | Even the first pair of sunglasses fails the rule, and rule 3 would keep one case as a top-ten copy (Mu1) | Rule 3: only places already reached; a place not yet reached is a milestone (rule 1). 6.1: list a dropped case by hand or set `smm.IR.museumSell.12453=true` |
| 14 | The pause review should use rule 4's 840,000 line for placed items and re-pause if over (Mu2) | 6.2 |
| 15 | An opened Choir could be a sole #1, like the idle appliances (Mu3) | 6.2 *Appliances* and 6.4 |
| 16 | Presumed refusals would vanish from the report, hiding the test question (I1) | Follow-up 10: confirmed refusals left out for good; presumed ones skipped by the fax step and rule 0 but listed by `smmCMissing` on their own line with the test's cost |
| 17 | "One of each accessory" includes the face-knife (I2) | 6.2: except the face-knife |
| 18 | The live location check has an issue (I3) | 2.1 links #641 |

## Round 6

Follow-ups 8 to 11 were filed during this round as #646, #647, #648 and #649, and the plan now links them.

| # | Finding (reviewers) | Done |
|---|---|---|
| 1 | A Choir morning before the equipment first places are held adds sales over the horizon, not just a shift: about 300,000 for about 130,000 (E1) | 3.4 *Later visits*, the section 3 table and 6.4: may pay while the case gaps fill, so measure one morning; after that usually under the floor |
| 2 | The horizon row and 6.4 omit the 12-06 and 12-10 caveat (E2) | Superseded by item 7: the caveat no longer lowers the figure |
| 3 | The HP cap applies before the three quarters, so the knife-faced demon has at most about 7,500 HP (K1) | 3.4 *Safety* |
| 4 | Follow-up 9's six-item lists would let the Choir be keeper (M1) | Keeper list and values-file `owned` map: the five other owned worksheds, counting storage, without the Mayo Clinic; the Choir on a separate visitor list read only by the visit scheduler |
| 5 | An abort with no fight open leaves the Choir in with bells on (M2) | Follow-up 8: fights in `try`/`finally`; the `finally` silences and returns whenever no fight or choice is open |
| 6 | The overdressed locket repeat is valued with Feel Envy that nothing casts (M3) | Follow-up 8: `smm.envy.minGain` set to 1 for the route's repeat, `_feelEnvyUsed` checked, ordinary rates when no cast is left |
| 7 | Conditional-drop rows need `smm.IR.conditionalDropsFile` (unset) and expire after 30 days (M4) | Follow-up 8: create and name the model file; refresh rows after each dropping repeat; drop a row after a repeat that does not drop |
| 8 | A malformed setting makes `hellsbells none` send nothing (M5) | 4.1: if the first refresh leaves anything but seven binary digits, read the workshed page first |
| 9 | The walk-away branch should check `can_walk_from_choice()` (M6) | 4.1 and follow-up 9 |
| 10 | The pause on the case stops buying, not deposits (Mu1) | 6.2 and follow-up 1: `smm.IR.keepItem.12453` set to 99 |
| 11 | `museumSell.12453` does nothing, and no script lists a case (Mu2) | 6.1 row corrected |
| 12 | KoL's mall takes no fee (Mu3) | 6.4: "the plan's 10% sale discount" |
| 13 | The block's Manhabbadon and Sheolive bread stay stock toward passing first places (Mu4) | 3.4 *Return*: the figure stands; list them only if the 2027-01-31 review keeps their pauses. 6.2: place one of each "not already placed" |
| 14 | The Heartstone issue promised in round 5 was not filed (I1) | Filed as #649; section 10 item 11 |
| 15 | A demon skipped in two blocks has no route (I2) | Rule 0: it goes to Sacha as a question (a third morning or one wish); `smmCMissing` keeps listing it |
| 16 | The ownership statement omits the Horsery and the Portable Laughing Stock (I3) | Header, 2.1 and 6.4 |

## Round 7

| # | Finding (reviewers) | Done |
|---|---|---|
| 1 | Rule 2's Choir sentence subtracts the repeats' supply, contradicting 3.4 (E1) | Rule 2: count each copy that fills a gap still open on the morning, after the repeats' placed copies; beyond the gaps, only copies that would sell within 30 days |
| 2 | 20 fights is not the best size (E2) | 3.4: size the measured morning to the open accessory gaps, or the 66 cap; stop early if prices have halved |
| 3 | The later morning needs about +800% item drop; at the +234% floor it loses money (K1) | 3.4 *Later visits* and follow-up 8: later overdressed mornings dress for maximum item drop |
| 4 | The vibrating demon cannot be wished for (K2, I2) | Rule 0: the fax of 6.3 for it |
| 5 | A banished crate, including by a phylum banish, gives no demon (K3) | 3.4 *Where*: `is_banished($monster[crate])` false |
| 6 | The `finally` does nothing while choice 1643 is open, and leaves `smm.envy.minGain` at 1 (M1) | Follow-up 8: the `finally` leaves 1643 when it can, clears the setting, then silences and returns |
| 7 | The worker cannot read "too painful" from `adv1`; a fight without the locket could be recorded as a refusal (M2) | Follow-up 8: check the locket is worn; read the fight text; a confirmed refusal only on "too painful"; neither line is unknown and stops the block |
| 8 | A stale seven-digit setting makes `hellsbells none` send nothing (M3) | 4.1: one more `hellsbells none` if the workshed page showed demon bells on |
| 9 | `smmCMissing` prints nothing (M4) | Follow-up 10 and rule 0: the locket report of `completion.read` lists them |
| 10 | One copy only joins a tie of 15 to 20 holders ordered by name, which the wiki probably does not show; two copies reach #3 to #8, matching the step's own rule (Mu1) | 6.2, 3.4 and 6.4: two copies per product for the visible top ten (about 222,000 at the latest sales); the block gives the first, the first locket repeat the second; check one wiki page first |
| 11 | The appliances' "tie for #1" is among 13 to 44 holders; only the TakerSpace would probably show (Mu2, original text) | 6.2 *Appliances* corrected; the cube leaves "Place now" and section 1 until the wiki check |
| 12 | Equipment first place plus the buffer is 15 to 31 copies (Mu3) | 3.4 |
| 13 | The completion report's package list omits the boxed Choir (I1) | Follow-up 6: add it to `kSmmCPackages` with a "Sacha's decision (#615): do not open" row |

## Round 8

| # | Finding (reviewers) | Done |
|---|---|---|
| 1 | The block morning should also be the measured overdressed morning: about +175,000 for 20 extra fights, with no second visit's costs, into a falling market (E1) | 3.4 *Dress* (maximum item drop) and a new *Extra overdressed fights* step after the seven, once section 2's untested rules have held; rule 2 counts it as the measured morning; 3.5 row |
| 2 | "Which the step would otherwise buy": the 16 products are paused (E2, Mu3) | "Would otherwise be bought by hand" |
| 3 | OnlyFax is looking for five of the six wishable demons (K1) | 6.3: check its faxable list before each wish; 6.4: the 290,000 may fall |
| 4 | +234% is the bare threshold, with no plan if the morning outfit cannot reach it (K2) | *Dress*: at least +250% from turn-free sources; otherwise fight every demon for the locket, count the goods as uncertain and skip the extra fights |
| 5 | The second status refresh can also return the real value (M1) | 4.1: retry `hellsbells none` whenever the setting holds the game's value |
| 6 | `unread` makes `hells_bells_demon_replacement` throw (M2) | 4.1: restore the first refresh's value if `unread` remains; follow-up 9: callers check the setting or pass the bells |
| 7 | A wanderer can take the Feel Envy cast (M3) | 3.4 *Then* and follow-up 8: count the cast only if `last_monster()` was the overdressed demon |
| 8 | Nothing schedules the first abdominous and boozehound repeats (Mu1) | 6.2 and follow-up 8: one repeat of each by hand or by the worker on a later day than the block; record the drops for the model rows; buy the second copies if nothing drops |
| 9 | The box's completion row has no wording for (c) or (d) and could fall back to "use it by hand" (Mu2) | Follow-up 6: never the generic text; each answer but (a) named |
| 10 | The route still places repeat copies toward first place; the keep-and-list step was only in 6.3 (Mu4) | 6.2 Choir bullet, whichever way the box goes |
| 11 | #614 and #615 bodies carry the pre-amendment text (I1) | Section 10: both scopes replaced on merge, a withdrawal comment on #615, and #646 to #648 refreshed |
| 12 | KoLmafia r29559 adds `locketMonstersKnown` (I2) | Follow-up 10 |
