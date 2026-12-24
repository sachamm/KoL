# Round 20: IoTM completionism

**Score: 10 / 10.** I would approve the plan as it is. Every permanent item I could find for the owned worksheds has a route, a cost and a point where Sacha decides. My one nit is optional.

## Checked

I read the plan, sources, snapshot, goals, completion audit and the dispositions of rounds 7 to 19. I compared them with the saved KoLmafia data and Choir code, the Choir article, current preferences, the locket file of 12-23, stored Museum ranks, and the tattoo, Museum and spending scripts. I read my predecessors' papers for rounds 17 to 19 before finishing these checks, so this pass was not fully independent of them.

**Round 19's changes**

- **The block (6.2).** I read the code. An entry dated 99999 is never due, so the item is skipped, and the entry is written back. The item numbers in the command are right (4342 Polka Pop, 787 rum), and its format matches the setting's present content. Neither entry is there yet.
- **Effect on completionism.** The pet rock is not on the list. The Choir products are, but the plan buys missing single copies and the Cenobite set by hand. No permanent step is held up.

**Confirmed again**

- **Locket:** 1,279 held and 205 missing, with all seven demons (2547 to 2553) among the missing. Only the vibrating demon is `NOWISH`, and the stored OnlyFax list has it.
- **Drops:** the overdressed demon's ten pieces are ordinary drops at 10% and 5%. The foods and drinks are conditional at 30%, and the sunglasses rate is unknown. So Feel Envy for the equipment and item drop for the rest is right.
- **Tattoos:** both outfits need the pieces that the plan names, including the face-knife. The Finery pieces form one zap group. `questM02Artist` is still `unstarted`, and the script claims outfit tattoos only when it is `finished`.
- **Pet rock:** it makes a real familiar (Golden Pet Rock). No `keepItem` is set for it today, so section 6.1's instruction is still needed.
- **Sunglasses table (6.4):** all eight rates agree with my own calculation after rounding.
- **Audit:** it still says that the TakerSpace is installed and the train set idle. Follow-up 6 corrects that and adds the missing entries.

## Findings

1. **Nit, optional: two Choir products could join the first block (6.2).** Sheolive bread (12399) and Manhabbadon (12402) already have stored ranks from early December, so the spending step can consider them today, as it can rum.
   - *Prices:* Manhabbadon last sold at 18,000 against an average of 26,871, and Sheolive bread at 12,000 against 19,195. Both can count as on sale.
   - *Effect:* small. The next run would buy at most one copy of each, because the top-ten gap comes first, and the plan wants one of each anyway. Only if the block fails, or several runs pass before the rest of the list is added, could the step go on toward first places based on old leader counts. The round 5 Museum paper put those at 288,000 and 322,000.
   - *Fix:* add `,12399:99999,12402:99999` to the first command, and buy the single copies by hand as planned.

## The Choir decision

Handled properly, with four options, their cost, a date and a default. Recommendation (c) is right while the wishes are untested: if they and the fax work, only a prepared Choir still needs the box. If the first wish is refused, the plan counts the locket entries as a reason to open it. If Sacha opens it, follow-up 7 gives the steps.

The exceptions to "prepared" are sound: Sacha can refuse to have the cube placed, and is asked before any other appliance goes into the case.

## Not verified

- Whether the six demons can be wished for or drop anything without the Choir (both labelled untested), and whether the fax arrives.
- The block in a live run.
- The Artist quest's real cost, the sunglasses rate, and whether a garment lets you choose the piece.
- Current prices, and holdings after 12-05, including the box itself.
- The Asdon, train, cabinet, booze and candy sums. I read them only for conflicts with completionism.
