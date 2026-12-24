# Round 3: Museum and Display Case

**Score: 8.8/10.** The plan serves the Museum goal: Meat from the train set first, stored goods next, untradeable Finery named. The main gap is the keep rule in section 6.2, which rests on a number that swings widely.

## What I checked

I recomputed gaps for every cabinet, TakerSpace and Choir product from the stored ranks (mostly 11-23 to 11-28), the 12-23 case file, the 12-05 capture and pricegun (12-24). I also read the Museum and spending scripts and session logs.

Confirmed: 133 surplus Breathitin (182 in the case against 171); Extrovermectin 1,158 short of #1; anchor bombs 61 short (661,000); stored star pops and Medical-Grade Wine each reach a tie for #6; 116,000 for one of each Choir product; the Finery costs. My round 2 findings were all acted on.

## Findings

1. **Minor, but fix first: the keep rule has no stable threshold.** `smmMuseumRankValue` is half of `smm.museum.placePrice`, the dearest gap bought that day. Last logged values:

   | Day | Place price | Milestone (half) | Keep anchor bombs? |
   |---|---|---|---|
   | 12-14 | 4,100 | 2,050 | no |
   | 12-16 | 141,716 | 71,000 | no |
   | 12-21 | 2,755,400 | 1.38M | yes |
   | 12-23 | 3,580,000 | 1.79M | yes |

   The answer can reverse overnight. The 4.2 trigger that uses the place price has the same fault.
   - *Fix:* state the value used, and give the visit worker a fixed or smoothed figure, such as the highest of the last 14 days.

2. **Minor: at 1.79M the keep list is incomplete.** These also pass the plan's own test:

   | Product | Short of sole #1 | Cost |
   |---|---|---|
   | anti-creep cream | 4 | 67,000 |
   | anti-goosebump cream | 22 | 194,000 |
   | frozen tofu pop | 319 | 300,000 |
   | prescription candy | 168 | 917,000 |
   | luxury garment | 99 | 1.23M |

   - *Fix:* give anchor bombs and anti-burn cream as examples only, and test each product. Add anti-creep cream to the 3.2 offers: at 16,759 it beats Extrovermectin.

3. **Minor: section 6.2 skips stored goods listed in `sources.md`:** 59 tofu pops, 47 anti-pain creams (about 184,000), 4 Homebodyl, and one anti-burn cream. One anti-creep cream was also in storage.
   - *Fix:* add a row: place the tofu pops, anti-burn and anti-creep creams; put the rest through the keep rule.

4. **Minor: the cheap gaps have no follow-up issue, and several are missing.** The spending portfolio considers only items with a stored rank, so it cannot see the tattoo kit. Also cheap for sole #1, in thin markets: profane eye patch (12,000), silky pirate drawers (91,000), pirrrate's currrse (96,000), harpoon (143,000).
   - *Fix:* add these, and put the lookups and list in follow-up 1.

5. **Minor: a free placement is missed while the Choir box waits.** The box is tradeable, has no rank on file, and sits in inventory under options (b) and (c). In the case it might earn a place for nothing, and Sacha can take it out by hand.
   - *Fix:* look up its rank; if one copy makes the top ten, offer this with (b) and (c).

6. **Minor: the box decision omits its Museum price.** At 1.79M a milestone, 58.4M buys about 32, spread over many days by the spending cap.
   - *Fix:* add this to "What it costs" in 6.4, with finding 1's caveat.

7. **Minor: "wait before going for #1" on Choir products is too broad.** On the 12-06 and 12-10 lists, sole #1 takes 2 Manhabbadon (36,000) or 5 Sheolive bread (60,000).
   - *Fix:* apply the keep test after the lookup.

8. **Nit:** black sunglasses are also untradeable and lasting, so the Finery pieces are not "the only" ones. *Fix:* reword.

9. **Nit:** untradeable gaps have first claim, yet the Finery rank lookup sits in follow-up 6. *Fix:* move it to follow-up 1.

## Not verified

- Holdings after 12-05, and rivals' counts since the lookups.
- Ranks for the Finery pieces, tattoo kit, anti-freeze cream, Choir box and 14 of 16 Choir products.
- Whether enough copies are listed to close these gaps at these prices.
