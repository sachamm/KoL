# Round 7: IoTM completionism

**Score: 9.6 / 10.** Section 6 still finds every permanent item I could find, and the routes and costs hold. One instruction from round 6 cuts across the completionism goal without saying so, and two purchases can end up in the Display Case by accident.

## Checked

- **Permanent progress:** section 6 against KoLmafia's item, outfit, modifier, monster, familiar and zap-group data, and av-snapshot's tattoo list.
- **Account:** the 12-23 locket file, Display Case file and stored ranks; the 12-05 capture; current preferences.
- **Scripts:** `smmIotmTattoos.ash`, the fax part of `smmCompletion.ash`, the deposit and reserve code (`smmIotmRoute.ash`, `smmMuseumPolicy.ash`, `saveAmount` in KoLUtils).

**Confirmed**

- **"Nothing permanent"** is right for the train set, Asdon, cabinet and cube.
- **TakerSpace:** the parrot and pet rock are the only familiars; the Finery is the only outfit.
- **Choir:** one outfit, the sunglasses, and demons 2547–2553, all seven missing from the locket. Only 2548 is marked `NOWISH`, and OnlyFax lists only that one. 117 faxable missing monsters have a lower number.
- **Artist quest:** still `unstarted`, and the tattoo worker needs `finished`.
- **Sums:** three purchases 54,470; Cenobite pieces 11,364; Finery without zaps about 43,600; all eight sunglasses rates.
- **Cenobite and Finery pieces are safe from the daily deposit,** because the scripts keep three of any equipment. Storing the Choir equipment ranks early does not endanger the tattoo.
- **Round 6's three IoTM findings** were done correctly.

## Findings

1. **Minor: putting appliances in the Display Case conflicts with "prepared", and the plan does not say so (1, 6.2).**
   - The goal defines prepared as "ready to use at full strength on any day without further setup". The audit applies it to this slot as owning each workshed "so it can be swapped in".
   - Section 1 tells Sacha to place the pizza cube now, and 6.2 places the cabinet or TakerSpace later. The scripts never take copies out, so a cased appliance cannot be swapped in until he removes it by hand.
   - For the cabinet this also blocks section 5's own fallback, which keeps the notes "for the next event with long noncombat blocks".
   - The Museum gain is probably worth it, but 6.4 treats an unprepared Choir as an exception for Sacha to record, and this is the same kind of choice.
   - **Fix:** add to the appliance bullet: "A cased appliance is not 'prepared' in the goal's sense until Sacha takes it out by hand, so placing one is his recorded exception. Take the cabinet out before a mining event." Add the same few words to section 1, item 2.

2. **Nit: a pet rock or second garment left in inventory goes into the case (6.1, follow-up 6).**
   - The daily route deposits copies above the reserve when an item has a stored rank and is short of #1. Both do: 29 pet rocks against a leader's 45, and 31 garments against 129.
   - The reserve is 0 for hatchlings and 1 for the garment. So the 30,650 hatchling, or one of the two garments, could be cased at the next run, and the plan's own rule leaves case copies there.
   - **Fix:** add "hatch the pet rock and open the garments as soon as they are bought, before the next `smmdaily` run".

## The Choir decision

Handled correctly. The box stays shut and nothing waits for it. The plan gives what opening brings and costs, the 11-28 precedent, four options including a sale, a date, and a default. The tattoo and all seven demons have routes without it. Recommendation (c) is sound.

## Not verified

- The live state and turn cost of the Artist quest.
- Whether OnlyFax delivers the demon, and whether the other six can really be wished for. Try one wish before planning six.
- What a garment contains, and whether the Artist accepts another Hellish accessory. av-snapshot lists any of seven; the existing worker needs the face-knife, so it is the safe choice.
- Holdings after 12-05, including the box.
- The deposit in finding 2 is read from the code. I found no logged case of it for these two items.
