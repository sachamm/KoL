# Round 4: Museum and Display Case

**Score: 9.2/10.** The plan serves the Museum goal and nothing in it is unsafe. The gaps are in section 6.2: one future rule would reverse today's answers, some placements would not happen through the scripts, and one free untradeable placement is missed.

## What I checked

I recomputed the gaps to #1 and the top ten for every cabinet, TakerSpace and Choir product from the stored ranks (mostly 11-23 to 11-28), the 12-23 case file, the 12-05 capture and the prices in `sources.md`. I also read the Museum policy, `dc.ash`, `saveAmount` and the December logs. I opened the earlier Museum papers before finishing my numbers, so overlap with them is not fully independent.

Confirmed: 133 surplus Breathitin; the four "kept" gaps and their costs; star pops and Medical-Grade Wine each reaching a tie for #6; the Sheolive bread and Manhabbadon targets. Round 3's Museum findings were acted on.

## Findings

1. **Minor: the 14-day median would reverse the keep list** (6.2, follow-up 5). The dearest gap logged on each buying day:

   | 12-10 | 12-12 | 12-13 | 12-14 | 12-15 | 12-16 | 12-21 | 12-23 |
   |---|---|---|---|---|---|---|---|
   | 512,000 | 27,600 | 29,400 | 4,100 | 87,420 | 141,716 | 2.76M | 3.58M |

   - Half the median is about 57,000, or 71,000 if values carry forward between buying days: a tenth of the 700,000 line.
   - Anchor bombs, tofu pop and anti-goosebump cream would turn from "keep" to "sell".
   - *Fix:* keep 700,000 until #169 calibrates the milestone value (`tools/calibrate-museum-valuation.cjs` exists for that), and drop the median.

2. **Minor: the scripts' reserve would block several placements.** `smmMuseumKeep` holds back one copy of most items and **three of any equipment**; `dc` and the route both obey it. Unless overridden:

   | Goods | Result |
   |---|---|
   | Stored anti-burn and anti-creep creams | Neither is placed |
   | 2 anti-freeze creams | One is placed |
   | Three Finery pieces | None is placed |
   | 10 of the 16 Choir products (equipment) | A single bought copy stays out of the case |
   | Chili powder cutlass | Three were held on 12-05, and one is in the case now. If three are still loose, placing them gives #9 for nothing, yet the plan lists it as a gap to buy |

   - *Fix:* say in follow-up 1 that these placements set `smm.IR.keepItem.<id>` to 0 (for the Finery, after claiming the tattoo) or are made by hand. Recheck the cutlasses before buying any.

3. **Minor: a free untradeable placement is missed, the pizza cube.** Opened IoTMs can be displayed although untradeable. The stored ranks hold 22 such lists where every listed collector has one copy, such as packet of tall grass seeds (70 holders). One copy ties for first.
   - The plan never schedules the cube, so its copy sits idle. No owned workshed appliance has a rank on file.
   - *Fix:* add the opened appliances to the rank lookups. If the cube's list looks the same, offer Sacha a case place for it, to be taken out by hand when wanted, as 6.4 does for the Choir box.

4. **Minor: two rows of the storage table skip the keep line.**
   - *Anti-freeze creams* (up to 270,000) are to be placed whatever the lookup says. *Fix:* place them if two copies make the top ten or the whole gap passes the line; otherwise sell.
   - *Anti-burn cream:* #2 is already safe (30 against 24) and #1 is 1.1 million away, so the plan's rule says sell (about 27,000). *Fix:* sell it, or state the exception.

5. **Nit: no rule for more Finery** if one of each piece misses the top ten. *Fix:* apply the keep line, pricing a piece at one garment (12,456).

6. **Nit: a cheap #1 is not on the buying list.** After the stored anti-creep cream, three more (about 50,000) give sole #1, for less than the parrots, which are listed. *Fix:* add it.

## Not verified

- Holdings after 12-05, including the loose cutlasses, and rivals' counts since the lookups.
- Ranks for the appliances, Finery pieces, tattoo kit, anti-freeze cream, Choir box and 14 Choir products.
- Whether enough copies are listed to close the gaps at these prices.
