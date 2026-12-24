# Round 14: IoTM completionism

**Score: 9.8 / 10.** Every permanent item I could find for the owned worksheds has a route, and round 13's changes are correct. What remains is one sentence that claims more than the plan has shown, with no branch for the case where it is wrong, and one gap in what happens after 2027-01-31.

## Checked

Section 6, the matching parts of section 1, and follow-ups 1, 6 and 7. I checked them against the saved KoLmafia data, the saved Choir overview article, the OnlyFax list on disk, current preferences, the log of 12-23, the tattoo code and KoLUtils' `saveAmount`. I read the earlier IoTM papers after forming my view.

**Confirmed**

- **Demons:** only the vibrating demon is `NOWISH`. The overdressed demon has three pieces at 10% and seven at 5%. Foods and drinks are 30% and marked conditional; the equipment is not. The article also says that +234% makes the foods and drinks certain, and that the equipment can be yellow-rayed.
- **Tattoos:** the outfit file lists the pieces the plan names, and the three Finery pieces form one zap group. The Artist quest is still `unstarted`. The 12-23 log lists the Scorched Skeleton Suit tattoo as claimable once that quest is finished.
- **Pet rock:** `saveAmount` keeps no hatchlings, so the `keepItem.11703` setting is needed.
- **Sums:** all eight sunglasses rates and the 32 #1 finishes recompute.
- **Rightly left out:** the Hellish Leathers' +6 familiar experience (familiar training resets on ascension, so the audit excludes it) and the "Hellish tattoo" item (`c26tat.gif`, a Crimbo item).
- **Round 13's IoTM findings** were all done: the wish after January 2, the cost of repeat fights, and skills in 6.1.

## Findings

1. **Minor: the Choir recommendation treats untested wishes as settled (6.4, 6.3).**
   - Section 6.4 says: "The tattoo and all seven demons can be had without it, so only a prepared Choir needs the box." Section 6.3 calls the wishes untested, and also the other two sources, another player's photocopy and the Chest Mimic. No faxbot list on disk has these six demons.
   - Section 6.3 says what to do if the wished demon drops nothing. It does not say what to do if the wish is refused. The box would then be the only proven route to six locket entries, which are part of the completionism goal. That is a real argument for option (a) and against (d).
   - The missing `NOWISH` mark makes a refusal unlikely, so the recommendation stands.
   - **Fix:** in 6.4, write "The tattoo can be had without it, and so can all seven demons if the wishes and the fax work." In 6.3 step 1, add: "If the wish is refused, buy the Cenobite set as in section 6.1, try a photocopy or the Mimic, and count the six locket entries as a reason to open the box."

2. **Nit: it is not clear when the waiting wishes go ahead (6.3 step 3, 6.4).**
   - Steps 2 (if step 1 drops nothing) and 3 wait "until the box is decided". The default on 2027-01-31 is "(b) until one is published", meaning a drop rate. That can be read as still undecided, so up to five locket entries could wait for ever.
   - **Fix:** add to 6.4: "Under (b), including the default, or (d), ask Sacha on that date for the remaining wishes, about 50,000 each."

## The Choir decision

Recommendation (c) is right. Options, costs, precedent, date and default are stated, and finding 1 only corrects one of its reasons.

## Not verified

- Whether the six demons can be wished for, whether they then drop anything, and whether OnlyFax delivers the vibrating one.
- Whether a refused wish uses up one of the day's three.
- The "about 117" fax candidates ahead of the vibrating demon.
- The Artist quest's real cost, a sunglasses drop rate (the article says only "very rarely"), and what a garment contains.
- Holdings after 12-05, including the box, hairpin and garment.
