# Round 5: IoTM completionism

**Score: 9.2 / 10.** The list of permanent progress is complete and the Choir box is handled correctly. One prerequisite is missing: both tattoo routes in 6.1 need a quest that KoLmafia records as not started this ascension. Sacha could buy the pieces and still get no tattoo.

## Checked

- **Permanent progress:** section 6 against KoLmafia's outfit, item, monster, familiar and zap-group data, av-snapshot's tattoo list, and the completion and tattoo scripts.
- **Account:** the 12-23 locket file and `completion.read` output, the 12-05 capture, stored preferences and the logs since 11-21.
- **Sums:** recalculated from the prices in `sources.md`.

**Confirmed**

- **Nothing permanent** turned up for the train set, Asdon, cabinet or cube: no outfit, tattoo, familiar or locket monster.
- **TakerSpace:** parrot and jolly roger tattoo done; pet rock and Finery tattoo missing.
- **Choir:** Cenobite Tattoo, sunglasses and demons 2547–2553 missing.
- **Fax:** OnlyFax lists the vibrating demon and none of the other six. 117 faxable missing monsters have a lower number.
- **Costs:** Cenobite pieces 11,364; the three purchases 54,470; six wishes with turns 298,000; Finery without zaps 44,000; all eight sunglasses rates.
- **Round 4's IoTM findings** (zap value, one approval, finished progress) were done, correctly.

## Findings

1. **Major (section 6 only): the Finery and Cenobite tattoos need the Pretentious Artist quest finished (6.1, follow-up 6).**
   - **Evidence, account:** `questM02Artist` went from finished to unstarted in the 11-21 log, when KoLmafia recorded the new ascension. No later change is logged, and it is still `unstarted` in the preferences.
   - **Evidence, scripts:** `smmIotmTattoos.ash` offers and claims outfit tattoos only when that preference is `finished` (lines 70 and 137). The [completion audit](../../iotm-completion-audit.md) says the same.
   - **Evidence, effect:** `completion.read` has reported a third outfit, the Scorched Skeleton Suit, as fully owned but waiting on this quest in every logged report from 12-05 to 12-23. The two workshed outfits would stall too.
   - **What the quest takes:** a palette from The Haunted Pantry, a paintbrush from The Outskirts of Cobb's Knob and a pail of paint from The Sleazy Back Alley (KoLmafia `adventures.txt`). I found no script that does it. It costs paid turns, at 4,592 Meat each. I found no drop rate, so I cannot give a total; ten turns would be 46,000, nearly as much as the three purchases.
   - **Fix:**
     - Add a 6.1 row: "Pretentious Artist quest: needed once this ascension before either outfit tattoo; stored as unstarted; three low-level zones, turn cost not known". Check the quest log first.
     - Buy the Cenobite pieces and the garment only once the quest is finished or approved.
     - Put the quest first in follow-up 6, and say that its turns come on top of the 55,000.
     - Note that finishing it also lets the existing worker claim the Scorched Skeleton Suit tattoo at no further cost.

2. **Nit: "It may take two such days" is a little low (6.1).** Assuming each garment gives one random piece, the hairpin and two garments need 1.7 zaps on average, and more than two in 22% of cases (simulated). **Fix:** "usually one or two such days, sometimes more".

## The Choir decision

Handled correctly. The box stays shut, nothing waits for it, and the choice is Sacha's. The plan states what opening gives and costs, the 11-28 precedent, four options including selling, and a fixed date. The demons and the tattoo have routes without the box (the tattoo subject to finding 1), so only a prepared Choir needs it. Recommendation (c) is sound.

## Not verified

- The quest's live state. KoLmafia's record could be wrong if the quest was finished outside it, but the unclaimed Scorched Skeleton tattoo fits an unfinished quest.
- The quest's turn cost, and the prerequisite on the current wiki. A web search summary agrees with the scripts; I could not open the wiki pages.
- Whether OnlyFax delivers the demon, and whether the other six can be photocopied.
- What a garment gives, and whether the Artist accepts another Hellish accessory in place of the face-knife. av-snapshot lists any of seven; the existing worker needs the face-knife.
- Holdings after 12-05, including the box.
