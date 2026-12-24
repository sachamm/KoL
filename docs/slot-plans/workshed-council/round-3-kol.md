# Round 3: KoL game rules

**Score: 9.2 / 10.** The mechanics are right or labelled untested. One untested step in the evening order is not labelled; the rest are nits.

## What I checked

I read the KoLmafia, garbo and libram sources, the game data and the LOATHERS Choir overview. I replayed the December logs and recomputed the main sums.

**Confirmed**

- **Change rule:** one a day; KoLmafia sets the flag only when a shed was already filled.
- **Asdon:** 37 fuel for 30 turns, +50% Meat, 250 base Meat on all three tourists. 65–110 net a turn recomputes.
- **Cabinet:** 11 of the last 20 paid `adventure.php` fights, frozen at the fifth consult; tied buffs of 6 or more give the Special Reserve Wine. The last 20 paid zone fights were indoor on every day from 12-01 to 12-15.
- **TakerSpace:** a delivery gives 3/3/3/3/1/1, and an anchor bomb takes one gold, so gold is the limit.
- **Choir:** three foods and three drinks a day; both break-even rates (1 in 14,600 and 1 in 5,300) recompute.

## Dispositions

Round 2 rows 3, 6, 7, 14 and 15 came from my role's paper. All are done and right. In section 5, up to nine stray paid fights after the 11 underground ones still leave Breathitin on offer, so the test has some margin.

## Findings

1. **Minor: every evening install happens while overdrunk, and nothing shows that this works (2, 4.1, 8).**
   - The install follows the nightcap, so the character is past the drunkenness limit when it installs an appliance, fuels and drives the Asdon, or takes a consult. The game refuses some item uses when drunk: KoLmafia handles a "too drunk" message for BRICKO, for example.
   - One partial precedent exists. On 2026-12-01 a TakerSpace product was crafted after the nightcap. The only logged install (12-17) was in stage 3, before the nightcap. No fuelling, driving or consult has been logged overdrunk.
   - The whole ordinary-day gain of 45,000 depends on this step.
   - **Fix:** add an untested row to section 2 and a line to section 8. Read the result on the first visit. If any step is refused, install just before the nightcap drink instead, and charge the visit for the overdrunk fights that follow (usually 0 to 7 paid ones, 40 on 12-19, plus free fights) at 245 each.

2. **Nit: longer cabinet visits are not considered (3.2, follow-up 5).**
   - Installing 20 turns earlier adds a consult and costs about 26 train fights: 6,400 cash, or 6,900–9,000 with items.
   - That is break-even for Extrovermectin (about 8,800), but ahead for the wine (13,500–24,000) or a cream, within the daily sale caps.
   - **Fix:** one line in follow-up 5: if the wine or a cream proves out, compare a third consult.

3. **Nit: the Treasury step costs slightly more than stated (5, day A step 3).** KoLmafia lists Cobb's Knob Treasury at 85% combat, so 11 fights take about 13 turns, or 60,000, unless +combat is up. The Meat those fights drop offsets part of it.
   - **Fix:** say "with +combat up", or "about 11 to 13 turns".

4. **Nit: the Choir's seven free fights a day are left out of "what it earns" (6.4).** The first seven vibrating demons each day are free. They drop no Meat, so this does not change the recommendation.
   - **Fix:** mention them. Also say that demons replace only natural encounters, one monster per zone, so a zone with a single monster gives a demon every fight.

5. **Nit: "the only untradeable workshed products that last" is too broad (6.2).** The black sunglasses are also untradeable and permanent, although their case can be bought.
   - **Fix:** say "of the worksheds in use", and list the sunglasses as a target reachable at the price of the case.

## Not verified

- Wiki text beyond the quotations in `sources.md`.
- Whether the game blocks a workshed install, Asdon fuelling or a consult when overdrunk. I found no source either way.
- The mechanics the plan labels untested. It gates each with a cheap check.
- The sunglasses drop rate. LOATHERS says only "very rarely".
