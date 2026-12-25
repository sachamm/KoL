# Amendment round 24: IoTM completionism

**Score: 9.8 / 10.** I approve after one minor fix. The six owned worksheds, the excluded older items and the Choir's three completion rows (opened, seven demons in the locket or on the refusal list, Cenobite Tattoo) are right. Recommendation (a) follows from the goals, and all round 23 fixes are in the plan. One gap remains: what happens to the three productive demons once the fax exclusion is cleared under (b) or (d).

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` has 16 entries. Six are numbered above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. New this round: Tquilla's `av-snapshot-mritems.txt` (the Mr. Store list) has the DNA lab (entry 137), the Mayo Clinic (151) and the six owned worksheds' packages (182 to 308). It has neither the snow machine nor the spinning wheel. So 2.1's "not IoTMs" holds, and no Mr. Store workshed is missing from KoLmafia's list.
- **Lasting unlocks.** The only Choir outfit is Hellish Leathers (192: mask, harness, chaps, face-knife). The other worksheds' only lasting items are the TakerSpace rows of 6.1. No workshed opens a zone or teaches a skill.
- **Demons.** In `monsters.txt` (2547 to 2553), only the vibrating demon is `NOWISH`. None is `NOCOPY` or a boss. `HellsBellsCommand` maps the bells as the plan uses them.
- **Account, read-only.** The 12-24 prefs still show the bells at `0000000`, both demon counters at 0, `_workshedItemUsed` false and `questM02Artist` unstarted. The 12-25 log so far has no Choir, box or workshed step. No `smm.IR.museumPause` is set yet for 12396 to 12413 or 12453, which matches section 1's "set now".
- **Round 23 dispositions.** All seven are in the plan.

| Claim | Plan | Mine (pricegun, now) |
|---|---|---|
| Owned / excluded worksheds | 6 / 2 | 6 / 2 |
| Box average / latest | 58.5M / 56–59M | 58,499,845 / 58,999,999 |
| Case average / latest (12-25) | 36.9M / 33M | 36,866,234 / 33,000,000 |
| Cenobite set, latest / average | 5,900–7,600 / 11,000 | 5,890–7,574 / 10,976 |
| Pet rock, latest / average | 30,650 / about 18,000 | 30,655 / 17,994 |

## Findings

1. **Minor: follow-up 10 and 6.3. Clearing the whole exclusion under (b) or (d) lets `completion.fax` fight the productive demons without 6.3's preparation.** Follow-up 10 says the exclusion "is cleared under (b) and (d)" for all seven. OnlyFax is looking for all but the knife-faced demon, so it may list the overdressed, abdominous or boozehound demon later. `smmCFaxFight` puts on only the locket (`smmCWear("locket")`), then `use`s the photocopy and calls `run_combat()`. It does not check the familiar, dress for item drop or set `smm.envy.minGain`. 6.3 requires all three for "every wished, faxed or locket demon fight". With the Sword of S Words out, the overdressed demon's ten pieces (about 30,900, the Cenobite set included) would go to the Sword's target. Without +234% item drop, the foods and drinks are not certain, and their first drop test would be spoiled. The ask.fax dialog names the monster but not these needs. 6.3's vibrating bullet already says "clear *its* exclusion", per monster.
   *Fix:* in follow-up 10, write "is cleared under (b) and (d) for the vibrating, knife-faced, collector and attentive demons; the overdressed, abdominous and boozehound demons stay excluded until each is fought as 6.3 says (wish, or a fax by hand with its familiar, item-drop and Feel Envy checks)". In 6.3's second bullet, add "by hand" after "fax instead".

2. **Nit: follow-up 6. The completion row's text depends on Sacha's answer, but no setting records it.** The row says one thing while #615 is open, another for each of (a) to (d). A script cannot read #615. Follow-up 10's exclusion does not tell (a) from (c), or (b) from (d). Round 15's M4 settled the same point for the fax only.
   *Fix:* add to follow-up 6: "Sacha's answer is recorded in one setting (for example `smm.completion.choirBox`: empty while #615 is open, then `open`, `keep`, `decide` or `sell`), which the row and follow-up 10's exclusion both read."

## Not verified

- Whether the locket accepts the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both untested and tests them first with the free fight.
- Whether the Choir has a lasting unlock that neither KoLmafia's data nor loathers.net shows. The wiki refuses automated fetches.
- Which familiar is out when `completion.fax` runs on a given morning.
- Whether the box and the two Choir foods are still held today (#641 covers the live check).
- OnlyFax's current lists of demons held and wanted.
