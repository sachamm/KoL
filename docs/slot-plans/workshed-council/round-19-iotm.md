# Round 19: IoTM completionism

**Score: 10 / 10.** I would approve the plan as it is. Round 18's changes to the demon wishes and the buying block are right for completionism, and I found nothing that needs a fix.

## Checked

I read the plan, sources, snapshot, goals, completion audit and dispositions. I compared them with the saved KoLmafia data, the saved Choir article, the current preferences, the locket file of 12-23, the December logs, and the tattoo and spending scripts. I read the round 18 IoTM paper before making these checks, so this pass was not fully independent of it.

**Round 18's changes**

- **Feel Envy limits (6.3).** The overdressed demon's ten pieces are ordinary 5% and 10% drops. The six foods and drinks are marked conditional (`c30`), and the sunglasses case has no known rate (`c0`). So Feel Envy for the equipment, item drop for the foods and drinks, and no wish for the attentive demon in hope of its case are all consistent with the data.
- **Repricing the food and drink wishes (6.3).** The latest sales add up to 46,966 for the foods and 31,000 to 33,000 for the drinks. At those prices the drinks are already under the 40,000 limit, so the boozehound demon would be put to Sacha as a locket purchase.
- **The block through `smm.spend.portfolioMiss` (6.2).** I read the code. An entry dated 99999 is never due, so the item is skipped, and the entry is written back each time. The block does not touch the pet rock, which is not on the list. All 16 Choir products are on it, and the plan buys the missing ones by hand, so completion is not held up.
- **Wish 1 before the block.** The first wish may go ahead before the Choir products are blocked. This does little harm: by the snapshot, first place in each equipment piece passes the 700,000 rule anyway.

**Confirmed again**

- **Locket:** 1,279 held and 205 missing, with all seven demons (2547 to 2553) among the missing. Only the vibrating demon is `NOWISH`, and the stored OnlyFax list has it.
- **Tattoos:** the outfit data needs three Finery pieces, and four Hellish Leathers pieces including the face-knife. The Finery pieces form one zap group. `questM02Artist` is still `unstarted`, and the script claims outfit tattoos only when it is `finished`.
- **Pet rock:** the hatchling makes a real familiar, and the plan protects one copy until it is hatched.
- **Costs:** pet rock and Cenobite set 38,650 (plan: about 40,000); Artist quest 32,000 to 69,000 for 7 to 15 turns; with one garment 45,000 to 81,000; last three wishes about 149,000. All agree.
- **Sunglasses table (6.4):** I recomputed all eight rates. All agree after rounding.
- **Audit:** it still says that the TakerSpace is installed and the train set idle. Follow-up 6 corrects that and the four missing entries.

## Findings

None.

## The Choir decision

Handled properly. The plan gives four options with their cost, Sacha's precedent, a date and a default. Recommendation (c) is right while the wishes are untested: if they and the fax work, only a prepared Choir still needs the box. If the first wish is refused, the plan counts the locket entries as a reason to open it. If Sacha opens it, follow-up 7 covers the bells, the locket, choice 1643 and cancelling the open wishes and fax.

The exceptions to "prepared" are also sound. Sacha can refuse to have the cube placed, and is asked before any other appliance goes into the case.

## Not verified

- Whether the six demons can be wished for, whether they drop anything without the Choir, and whether the fax arrives. The plan labels the first two untested and gates the later wishes on the first.
- The block in a live run. The plan tries it on Polka Pop first.
- The Artist quest's real cost, the sunglasses rate, and whether a garment lets you choose the piece.
- Current prices, and holdings after 12-05, including the box itself.
- The Asdon, train, cabinet, booze and candy sums, which I read only for conflicts with completionism.
