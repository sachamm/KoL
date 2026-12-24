# Round 3: IoTM completionism

**Score: 8.9 / 10.** The list of permanent progress is complete and the schedule is unaffected, but one fact behind sections 6.3 and 6.4 is wrong: a faxbot does list the vibrating demon.

## Checked

- **Permanent progress:** section 6 against KoLmafia's outfit, familiar, item, monster and zap-group data, the av-snapshot tattoo list, and the completion and tattoo scripts.
- **Account:** the 12-23 locket and Display Case files, the 12-05 capture and the December logs.
- **Faxbots:** the stored lists, and OnlyFax's live list on 12-24.
- **Prices:** individual pricegun sales.

**Confirmed**

- Nothing permanent is tied to the train set, Asdon, cabinet or cube. No other missing locket monster comes from a workshed IoTM.
- Both outfit tattoos were still missing on 12-23. No Finery piece, Choir product or boxed Choir is in the case.
- The Cenobite, garment, pet rock, wish and break-even sums are right. One of each Choir product comes to about 115,000.
- Round 2's IoTM findings were all acted on.

## Findings

1. **Major: OnlyFax lists the vibrating demon (6.3, 6.4, `sources.md`).**
   - The plan says no faxbot lists any of the seven demons. `onlyfax.xml` (stored 12-23, and live on 12-24) has `[2548]vibrating demon`, category "Unwishable". The other six are absent.
   - So all seven demons have a route without the box: this one by fax, six by wish. Only a prepared Choir needs it.
   - `completion.fax` can already request it, but it takes the lowest monster number first. About 117 other missing monsters on the two active bots' lists come before it, at one fax a day, so it would wait months.
   - **Fix:**
     - Correct `sources.md` and 6.3: request this demon from OnlyFax with the normal clan-chat question, fight it with the locket on, and accept that garbo loses that day's Witchess fight.
     - In 6.4, drop "only if a photocopy or the Mimic works" and "six of the seven".
     - Give follow-up 6 the ordering change: monsters that cannot be wished for first, or a named target.

2. **Minor: the break-even rate rests on one unstable price (6.4).**
   - Cases sold for 14 to 85 million in two weeks, with four at 14–15 million on 12-20. At 15 million the break-even is about one in 5,700 fights, or one in 2,100 with paid turns, not 14,600 and 5,300.
   - No measured rate turned up in a search; LOATHERS says only "very rarely". Option (c) may therefore reach 2027-01-31 without one.
   - **Fix:** give both ends of the range, and say the decision is made on that date with or without a rate.

3. **Minor: some figures in section 6 have no source.**
   - The plan says the source paper cites every price it uses. It lacks the 80 to 192 million for older boxes, the Mr. Accessory comparison and the pet rock's sale history.
   - **Fix:** add them to `sources.md`.

4. **Nit: crafting the pet rock is the dear route (6.1).** Seven gold would make seven anchor bombs, worth about 76,000, against 30,650 to buy. **Fix:** say "do not craft it; wait for the cap or approve one purchase".

5. **Nit: zaps are shared (6.1).** The unrestricted script already zaps once on most days. **Fix:** say the Finery takes that day's zap.

6. **Nit: conditions for option (a) (6.4).** Demons replace only naturally met monsters, not mapped or Peridot ones. Collecting all seven needs the locket worn, the bells changed between fights and that day's workshed change. **Fix:** one sentence.

7. **Nit: the 2.5 million for Choir visits is a ceiling.** It assumes every change goes to the Choir. The conclusion stands.

## The Choir decision

Handled correctly: the box stays shut, nothing waits for it, and the precedent, four options and a date are given. Recommendation (c) still holds, and finding 1 strengthens it.

## Not verified

- Whether OnlyFax delivers the demon, and whether the other six can be photocopied or are in the Mimic bank.
- Which accessories the Artist accepts; the face-knife is the safe choice.
- Holdings after 12-05, including the box, garment and hairpin.
