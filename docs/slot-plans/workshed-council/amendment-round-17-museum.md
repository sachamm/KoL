# Amendment round 17: Museum and Display Case

**Score: 9.7 / 10.** I would approve after one minor fix. The round 16 Museum fixes are applied, and every collection figure I recomputed holds. The remaining gap is that the plan still credits the Sword path with the 20 extra fights' net, which understates the equipment gaps by a factor of about three. No decision changes.

## What I checked

- Round 16 dispositions 2 to 6 are in the text: `dc refresh` is now unconditional in *Finish*, the Sword's costs are listed, "one to four days" replaces "a day", and the second parenthesis is gone.
- Pricegun for 12396 to 12413 and 12453, including daily history. museum.loathers.net for 12396 to 12414. KoLmafia `items.txt`: autosell 66 for a base piece and 6 for an accessory; black sunglasses are 12414, untradeable.
- Code: `smmMuseumPause`, `smmMuseumKeep`, `smmSpendPortfolio` (paused items are still listed as surplus), `smmSpendNet` (store sales count once withdrawn), `smmTGKind` (a seed line's kind overrides the package class), `dc iotmtop10` (respects `smmMuseumKeep`).

| Figure | Plan | Mine |
|---|---|---|
| 16 singles, latest / average | 111,000 / 170,000 | 110,890 / 168,017 |
| Lift all pauses, average / latest | 3.8M / 2.5M | 3.75M / 2.47M |
| Dearest item | about 620,000 | Discuit 607,000, Manhabbadon 591,000 |
| Equipment targets | 15 to 31 | 15 to 31 |
| Food and drink sales, 12-22 to 12-24 | 11 or 12 | 11 |
| Equipment sales a piece a day | 5 to 7 | 5.7 to 7.3 |
| Box average; tenth holder | 58.5M; 5 | 58.5M; 5 |
| Box / 1.79M (gross, net) | 29 to 33 | 32.7, 29.4 |
| Sunglasses holders | one with 1 | one with 1 |
| First Sword day's surplus | about 765,000 | 766,000 |
| Older workshed boxes | 80 to 280M | 80M, 97M, 192M, 280M |

## Findings

1. **Minor, sections 1 (item 7), 3 (Choir row), 3.5 and 6.4: the Sword path's gap value.** "+70,000 to +175,000" is the net of 20 *paid* extra fights. Those fights cover only about 18 base pieces and 9 accessories each. The Sword fills every gap to first place plus 11. Those gaps, less the block's one copy each, cost about 622,000 at the latest sales. That is about 560,000 after the 10% discount, or about 420,000 with the 25% easing allowance of the extra fights. Each item passes the 700,000 rule (the dearest is the belt, about 153,000 at the averages), so rule 2 of 4.1 counts them. The Sword's costs are about 55,000 of urchin loot, two reminiscences and two turns, about 65,000 in all. That nets about +350,000 to +500,000. Also, the urchin loot is lost per kill, not per day. The fill takes about 100 kills, so the loss is about 55,000 in total even when the labyrinth spreads it over four days. "About 55,000 a day" overstates the loss on those days. This strengthens (a) and the Sword path. It changes no decision. *Fix:* in the four places, say "the equipment gaps (about +350,000 to +500,000 net when the Sword fills them; about +70,000 to +175,000 from 20 extra fights if the Sword is kept off)". In the Sword paragraph, replace "about 55,000 a day of the current target's loot" with "about 55,000 of the current target's loot for the roughly 100 kills the fill takes".

2. **Nit, 3.4 Sword paragraph.** "It sells at 5 to 7 a day" is the whole market. Our 15% share is about one a day. *Fix:* "the market takes 5 to 7 a day and our share about one".

3. **Nit, 6.2 (Choir bullet).** "The four Cenobite pieces wait until the tattoo is claimed, unless the extra fights ran." On the Sword path, the unconditional `dc refresh` lets the route place every copy past the default keep of three. That is safe, since three are kept for the tattoo, but the sentence is out of date. *Fix:* "unless the extra fights ran or the Sword brings copies; the route then places all but three of each".

4. **Nit, 6.2: "a leader who gains four copies pushes Manhabbadon over."** At today's averages, Discuit is the dearest item: 23 copies at 26,372, with none held. Four more copies push it to 712,000. Manhabbadon, with one held, reaches only 699,000 with four more copies and needs a fifth. *Fix:* "four or five copies push Discuit or Manhabbadon over".

## Not verified

- How the wiki shows ties. Holdings, stored ranks and settings since 12-24: I did not read the preferences.
- Whether `smmTGBestConversion` sees a case-to-sunglasses conversion. The planned seed line's kind overrides it in `smmTGKind` either way.
- The Sword's real yield on a demon target at garbo's item drop.
