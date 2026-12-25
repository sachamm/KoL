# Amendment round 26: efficiency and valuation

**Score: 9.8 / 10.** I approve after one minor fix. Every Meat figure I recomputed holds, and round 25's seven dispositions are in the text. But the Sword's fill time on labyrinth days rests on the best day, not the usual one.

## What I checked

I fetched pricegun again, sending item IDs only: the box, the 16 products, the case and the pocket wish. The latest sales match the 12-25 snapshot. The box sold 13 times from 12-22 to 12-24, at 56 to 59 million. The case averages 36.9 million and last sold at 33 million. The wish averages 42,320. From 12-22 to 12-24 the six foods and drinks sold 11 copies. Each equipment piece averaged 5.7 to 6.7 sales a day. So the 15% share is still about one consumable every two days and one of each piece a day. I read Tquilla's preferences and session logs, read only. The Choir settings are at their defaults. Feel Envy has not been cast since 12-16, so the block's casts cost nothing elsewhere. I counted the Sword's daily kills from the logged `_swordOfSWordsKills` changes.

| Figure | Plan | Mine |
|---|---|---|
| Block goods (after 10%) | 111,000 (100,000) | 110,900 (99,810) |
| Block costs / net | 62,000 / +40,000 to +50,000 | 61,300 to 62,300 / +37,500 to +49,600 |
| Wishes and fax / advantage | 290,000 / 225,000 | 289,900 / 228,000 |
| Keeper day | 15,000 to 30,000 | 16,100 to 30,300 |
| Stop at +330% | clears | 6,548 against 6,533 |
| Feel Envy on an extra fight | +10,600 to +14,000 | +10,600 to +14,100 |
| Later morning, half prices, sole first / buffer | loss of 14,000 to 34,000 / +7,000 | 12,400 to 33,000 / +8,200 |
| Sunglasses at 33.2M, keeper / visit | 1 in 4,050–4,450 / 6,120–6,200 | 4,050–4,454 / 6,121–6,207 |
| Sunglasses at 13.5M, keeper / visit | 1 in 1,650–1,810 / 2,490–2,520 | 1,647–1,811 / 2,489–2,524 |
| Two of each product, latest / average | 222,000 / 340,000 | 221,800 / 335,900 |
| Box after discount; option (c) a day | 52.6M; 8,000 to 17,000 | 52.65M; 8,100 to 16,200 |

The valuation logic is sound. Case copies count at recent sales, sales count less 10% and at the 15% share, and the buffer past sole first place is shown apart. Opening is rightly outside the spending rules, because it spends no Meat and no turn. The ranking still serves the goals. Rule 0 gives way only to a short Asdon load, and the Sword stays the default route to the equipment gaps.

## Findings

1. **Minor. Sections 1 (item 7), 3 (Choir row), 3.4 (*The Sword of S Words*), 3.5 and 7: "one to four days" understates the fill time on labyrinth days.** Section 3.4 says garbo made "0 to 46 [Sword kills] on the labyrinth days of 12-16 to 12-24, when it would take two to four days". The logs give 0, 0, 5, 46, 12, 5, 1, 0 and 0 kills on those nine days: 69 in all, under 8 a day. The gaps need about 47 kills (sole first place at +800%) to 100 (the buffer at +520%). At the usual labyrinth rate that is six days or more. Two to four days holds only near the one 46-kill day. A block before about January 2 would therefore fill the gaps mostly on the first ordinary Barf days. The value does not change, because the Sword's cost is per kill. But Sacha keeps `sword.seed` off by hand for longer, until follow-up 8 is merged.
   *Fix:* in 3.4, replace "but 0 to 46 on the labyrinth days of 12-16 to 12-24, when it would take two to four days (likely, untested)" with "but 0 to 46 on the labyrinth days of 12-16 to 12-24 (69 in nine days, under 8 a day), so a block before the labyrinth closes fills them mostly on the first ordinary Barf days, a week or more later (likely, untested)". In sections 1, 3, 3.5 and 7, replace "within about one to four days" (or "in about one to four days") with "within about a day of ordinary Barf days (later while the labyrinth lasts)".

2. **Nit. Section 4.1, *Morning return*: the armed-morning exception is missing.** Round 25's disposition 4 put the rule in "4.1 and follow-up 9". The text is in 4.3 and follow-up 9. But 4.1 still says that "whenever the Choir is installed at run start ... the run-start hook silences it". Read alone, that silences and removes the Choir on the block's morning, which wastes the block's visit (about 32,000) and two days' changes.
   *Fix:* after "the run-start hook silences it" in 4.1, add "(except on an armed block morning before any demon is fought, when the hook stops the run and changes nothing: section 4.3, follow-up 9)".

## Not verified

- The leader counts behind the gaps (5 to 21 and 15 to 31 copies), the 70% to 85% share and the Sword's 420,000 to 560,000. I took them from the Museum papers.
- The price history before 12-22 (the harness and lip coil easing, the 12-20 spike). Pricegun returns only each item's last 20 sales.
- The value of the route's locket fights that the repeats and the Sword's two reminiscences displace. The plan names it but does not price it.
- The basis of option (c)'s 0.3 to 0.6 million. Case copies filled later also cost less to buy, so it is probably an upper bound. No recommendation rests on it.
