# Round 9: IoTM completionism

**Score: 9.7 / 10.** Section 6 covers every permanent item I could find, and its routes, costs and Choir decision hold. One purchase route can miss its familiar without anyone noticing. The rest are missing words.

## Checked

Section 6 against KoLmafia's data files, the 12-23 locket and Display Case files, December tattoo log lines, current preferences, and the fax, tattoo, spending, deposit and workshed scripts. Sums were recalculated from `sources.md`.

**Confirmed**

- All seven demons (2547–2553) are missing. Only 2548 is `NOWISH`, and the stored OnlyFax list has it.
- `govtat` and `cenotat` were still missing in the logs of 12-20 and 12-21. The Artist quest is still `unstarted`.
- Cenobite pieces 11,364; three purchases 54,470; six wishes with turns 298,464; one of each Choir food and drink 125,896; all eight sunglasses rates; the 2.5 million ceiling on Choir visits; about 32 #1 finishes for the box.
- **Round 8's four IoTM findings** were all done, and correctly.

## Findings

1. **Minor: "wait for the cap" can put every golden pet rock in the case and leave the familiar unowned (6.1, 6.2).**
   - The item has a stored rank (29 in the case, leader 45), so it is already a candidate for the spending step. The step buys once the price falls to its cap.
   - `smmSpendPortfolio` then calls `smmSpendDeposit` straight after buying. `saveAmount` keeps 0 hatchlings, and no `smm.IR.keepItem.*` preference is set. No script hatches this one.
   - The advice to hatch before the next `smmdaily` run therefore covers only a purchase by hand. The scripts never take copies out.
   - **Fix:** in 6.1, add "set `smm.IR.keepItem.11703` to 1 now, and clear it once one is hatched". Put it in follow-up 6.

2. **Nit: the Artist quest row does not say to talk to the Artist first (6.1).**
   - The quest is unstarted. A search excerpt of the wiki's paint page says the paint comes from the Sleazy Back Alley "after speaking to the Pretentious Artist, as a one-time adventure". Turns spent before that would be wasted.
   - **Fix:** replace "check the quest log first" with "check the quest log, then talk to the Artist before spending a turn". Cite the page in `sources.md`.

3. **Nit: "Ask for it by name" has no matching control (6.3).**
   - `completion.fax` takes no monster name. It picks the lowest-numbered candidate.
   - It does fight a photocopy already held, if the locket lacks that monster, without asking anything.
   - **Fix:** "After asking in clan chat, fetch the vibrating demon's photocopy by hand before `smmdaily`; `completion.fax` then fights it with the locket on. Or wait for the ordering change in follow-up 6."

4. **Nit: the Cenobite pieces have two purchase rules (6.1, 6.2, follow-ups 1 and 6).**
   - Section 6.1 buys the four only once the Artist quest is finished or approved. Follow-up 1 stores the ranks of all ten Choir equipment pieces, which starts buying the same four regardless.
   - This does no harm: the scripts keep three of any equipment, so a set stays out of the case for the tattoo.
   - **Fix:** say that the four are also part of the 490,000 in 6.2, so the quest condition applies only if they are bought for the tattoo alone.
   - Follow-up 6 also puts the pet rock after the quest. The pet rock and the demons do not depend on it and can go first.

## The Choir decision

Handled correctly. The box stays shut and nothing waits for it. The tattoo and all seven demons have routes without it, so only a prepared Choir needs the box. Recommendation (c) is sound.

## Not verified

- A sunglasses drop rate: one public search found none.
- Where the palette and paintbrush come from, and the quest's real turn cost.
- Whether OnlyFax delivers the demon, and whether the other six can really be wished for. Try one wish before planning six.
- What a luxury garment contains.
- Holdings after 12-05, including the box.
- Finding 1 is read from the code. I found no logged purchase of a pet rock.
