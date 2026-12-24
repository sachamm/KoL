# Round 4: IoTM completionism

**Score: 9.6 / 10.** I would approve this. The list of permanent progress is complete, every route holds up on the evidence, and the Choir box is handled correctly. One small cost is missing and two lines should be clearer.

## Checked

- **Permanent progress:** section 6 against KoLmafia's outfit, familiar, item, monster and zap-group data, the av-snapshot lists, and the completion and tattoo scripts.
- **Account:** the 12-23 locket list, the 12-05 capture, and the December logs and preferences.
- **Sums:** recalculated from the prices in `sources.md`.

**Confirmed**

- **Nothing permanent** is tied to the train set, Asdon, cabinet or cube. The Asdon's combat skills need it installed, so they are not learnable skills.
- **TakerSpace:** the jolly roger tattoo is unlocked and the parrot owned. Only the pet rock and the Finery tattoo are missing.
- **Choir:** the Cenobite Tattoo, the seven locket demons and the sunglasses are the only gaps. The separate "Hellish tattoo" is a Crimbo item, rightly left out.
- **Locket:** no other missing monster comes from a workshed IoTM.
- **Fax:** OnlyFax lists the vibrating demon and none of the other six. Exactly 117 faxable missing monsters have a lower number, as the plan says.
- **Costs:** Cenobite pieces 11,364, six wishes with turns 298,000, Finery without zaps 44,000, and all eight sunglasses rates match.
- **The box:** no December log shows it opened, and the Choir preferences are at their defaults. This supports "still boxed" but does not prove it.
- **Round 3's IoTM findings** were all acted on, correctly.

## Findings

1. **Minor: the zap for the Finery is not always free (6.1).**
   - The plan prices the zap route at about 12,500 and says it takes that day's zap, but gives that zap no value.
   - The hairpin and two garments need 1.7 zaps on average (simulated, assuming each garment gives one random piece). At one zap a day, that is often two days.
   - The daily zap already goes to tiny plastic figurines. By the script's own estimate, its net value from 12-10 to 12-21 ran from −7,000 to 87,630 Meat. On 12-23 it declined to zap.
   - On a dear day the zap costs more than the 44,000 route without it.
   - **Fix:** "Zap for the Finery only on a day when the script's own zap is declined or worth less than another garment (about 12,500); it may take two such days."

2. **Nit: nobody is named to pay for the Cenobite pieces and the garment (6.1, follow-up 6).**
   - The tattoo worker claims an outfit tattoo only when every piece is held, and buys nothing. The route's collection budget (`smm.IR.collectionBudget`) is zero by default and not set in the shared or live preferences.
   - The pet rock and the wishes name Sacha's approval; these purchases do not.
   - **Fix:** ask for one approval covering all three, about 55,000 Meat (pet rock 30,650, garment 12,456, Cenobite pieces 11,364). After the claim, the Cenobite pieces can go to the Display Case if the rank lookups support it.

3. **Nit: finished progress is not listed (6.1).**
   - The jolly roger tattoo and the parrot familiar appear only in `sources.md`. Section 6.2 then lists the tattoo kit as "none held", which can read as a missing tattoo.
   - **Fix:** add the row "Jolly roger tattoo, profane parrot familiar: done", and say in 6.2 that the kit is for the Display Case only.

## The Choir decision

Handled correctly. The box stays shut, nothing waits for it, and Sacha decides. The plan gives the precedent, what opening gives and costs, four options including selling, and a date that does not depend on finding a sunglasses rate. Only a prepared Choir needs the box, so recommendation (c) is sound.

## Not verified

- Whether OnlyFax delivers the demon, and whether the other six can be photocopied or are in the Mimic bank.
- What each garment gives, and which accessories the Artist accepts. av-snapshot lists any Hellish accessory; the face-knife is the safe choice.
- Holdings after 12-05, including the box, garment and hairpin.
- Current mall prices.
