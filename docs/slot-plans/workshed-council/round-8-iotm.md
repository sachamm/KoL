# Round 8: IoTM completionism

**Score: 9.6 / 10.** Section 6 covers every permanent item I could find, and its routes and costs hold. What remains is one missing cost estimate and two places where the Museum and "prepared" are still mixed up.

## Checked

- **Permanent progress:** section 6 against KoLmafia's item, outfit, monster, zap-group and skill data.
- **Account:** the 12-23 locket file, tattoo report and Display Case file, and current preferences.
- **Scripts:** the fax code in `smmCompletion.ash`, the tattoo claim in `smmIotmTattoos.ash`, and storage handling in `smmWorksheds.ash`.
- **Sums:** recalculated from the prices in `sources.md`.

**Confirmed**

- **Skills** (in the goal since 12-24): I found no permanent skill from any of the six worksheds.
- **Locket:** demons 2547–2553 are all missing. Only 2548 is `NOWISH`, and the stored OnlyFax list has it.
- **Tattoos:** `cenotat` and `govtat` are missing. The Scorched Skeleton Suit is still waiting on the Artist quest, which is still `unstarted`.
- **Sums:** Cenobite pieces 11,364; three purchases 54,470; six wishes with turns about 298,000; all eight sunglasses rates; the 2.5 million ceiling for Choir visits.
- **Round 7's two IoTM findings:** the hatch-and-open rule is done. The appliance exception is recorded in 6.2 but not in section 1 (finding 3).

## Findings

1. **Minor: Sacha is asked to approve the Artist quest without a cost (1, 6.1, follow-up 6).** The plan says "number unknown", but the data allows a rough figure.
   - `adventures.txt` lists the palette, paintbrush and paint under their three zones, and `monsters.txt` gives them to no monster. So they probably come from noncombats.
   - `combats.txt` gives all three zones 80% combat. If any noncombat gives the item, that is 5 turns a zone: 15 turns, or about 69,000 Meat at 4,592 a turn. With −25% combat it is about 7 turns (31,000). If only one of several noncombats gives it, the cost is higher.
   - The quest probably costs more than the garment and Cenobite pieces that depend on it (about 24,000).
   - **Fix:** add "probably noncombats in 80%-combat zones: roughly 7 to 15 turns, 31,000 to 69,000 Meat, perhaps more (estimate); wear −combat gear". Give Sacha the combined figure, about 85,000 to 125,000 for the quest and the three purchases.

2. **Nit: 6.4 counts one opened Choir twice.** It lists "a prepared Choir" and "#1 in the Museum whenever it is not installed" as gains from opening. Section 6.2 now says a cased appliance is not prepared, because only Sacha can take it out. The two gains exclude each other, except by moving it by hand each time.
   **Fix:** "or, instead of being kept ready, #1 in the Museum".

3. **Nit: section 1 tells Sacha to place the pizza cube without saying it is an exception to the completionism goal.** Section 6.2 says he can refuse, but section 1 does not.
   **Fix:** in section 1, item 2, add "(an exception to 'prepared' that you can refuse, section 6.2)".

4. **Nit: option (d) has no timing advice (6.4).** Boxes now sell at about the price of a Mr. Accessory (58.4 against 59.4 million), and the plan's own figures put older boxed worksheds at 80 to 192 million. The Choir is this month's item, so its supply should tighten after December. Selling now would probably be the worst time.
   **Fix:** add "if (d), not before the January date; compare the price then". This also supports recommendation (c).

## The Choir decision

Handled correctly. The box stays shut and nothing waits for it. The plan gives what opening brings and costs, the 11-28 precedent, four options, a date and a default. The Cenobite Tattoo and all seven demons have routes without the box, so only a prepared Choir needs it. Recommendation (c) is sound.

## Not verified

- Where the Artist's three items drop. "Noncombats" is inferred from the data files.
- The live quest state.
- Whether OnlyFax delivers the demon, and whether the other six can really be wished for. Try one wish before planning six.
- What a luxury garment contains.
- Future box prices (finding 4 is a judgement).
- Holdings after 12-05, including the box.
