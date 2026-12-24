# Round 2: KoL game rules

**Score: 8.6 / 10.** The core schedule is sound; the Choir figures and one in-game step are not.

## What I checked

I read the KoLmafia, libram and garbo sources and the game data, reran the cabinet and labyrinth replays on the logs, and checked the price snapshot.

**Confirmed:** one change a day; Asdon fuel cost; Barf indoor with 250 base Meat on all three tourists; the 11-of-20 pill rule, which skips free fights; the wine tie rule; gold as the TakerSpace limit; six wishable demons; Extrovermectin at the end of every full Barf day from 11-30 to 12-15.

## Findings

1. **Major: the Choir's value is miscounted (3, 6.2).**
   - **No fights in a visit.** "Say 100,000 a visit" needs two to five demon fights a day. Section 4.1 installs after `goodnight` and returns before the first task, so a visit has none and earns nothing.
   - **The most valuable drop is left out.** The attentive demon drops the black sunglasses case (rate unknown), about 38.6 million on average, with December sales from 14 to 75 million. Up to 66 demons can appear a day. A full Choir day beats the train set's 174,000 if the case drops more often than about 1 in 14,600 fights, or 1 in 5,300 if each demon also displaces a 4,592 Meat turn. "Below the train set" is unproven.
   - **Fix:** say a Choir visit must be installed before the day's last sober fights, and charge the lost train income. Add the case as an unknown with this break-even, and look up a measured rate before Sacha decides. Option (c) can stay the recommendation.

2. **Minor: the evening Missile Launcher use does not work (6.1).** The Asdon goes in after `goodnight`, which follows the nightcap, so the character is overdrunk. Fights then need Drunkula's wineglass, which as I remember allows only plain attacks. The morning return takes no fights.
   - **Fix:** drop the line, or install before the last sober fight and charge the lost train fights.

3. **Minor: labyrinth fights may not count for the pill (2, 5).** A labyrinth turn goes through `crimbo26.php`, not `adventure.php`. "Underground" comes from KoLmafia's zone table, not the game. Check 1 would catch this, but only after up to 50,000 is spent.
   - **Fix:** add an untested row to section 2. The daily task took at most two paid room fights a day from 12-18 to 12-23, so budget the full 50,000 and quote about 140,000.

4. **Minor: staged Breathitin costs less than stated (3).** Most ordinary days already have five paid underground fights in The Old Rubee Mine. With the Mine last, after Barf, only six more are needed: about 27,600, not 50,000. The visit would be worth about 42,000, level with the wine.
   - **Fix:** add this as untested, and check that the realm's zone order allows it.

5. **Minor: the train set makes Asdon fuel (3.1, follow-up 4).** Base booze gives 3 adventures and autosells for 35: about 12 Meat per fuel, against 20–40 for soda bread. At 710 fights a day the Grain Silo gives roughly 130 bottles, or 400 fuel: enough for 320 turns. That saves about 3,000–11,000 Meat a day.
   - **Fix:** burn train booze first, then bread. Do not also count those bottles as sales.

6. **Nit: the pizza cube's reason is incomplete (3).** A pizza eaten in the morning half does not expire, and could give up to 100 turns of +200% Meat (Frosty): about 41,000 at Barf. That needs about 9,900 of ingredient autosell, at least 19,800 in the mall as I recall, plus 3 fullness. "About zero" is still fair.
   - **Fix:** give this sum.

## Dispositions

Rows 4, 6, 7, 9, 11, 13 and 14 are done and right. Row 21's new figure has the fault in finding 1.

## Not verified

- Wiki text beyond the quotations in `sources.md`.
- The sunglasses rate (round 1 cites LOATHERS: "very rarely").
- The wineglass limit and the mall's minimum price, both from memory.
- Whether two stat buffs can be tied.
- The overnight consult reset, late TakerSpace delivery and supplies after removal. The plan gates all three.
