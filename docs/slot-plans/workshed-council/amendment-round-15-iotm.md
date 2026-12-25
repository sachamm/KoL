# Amendment round 15: IoTM completionism

**Score: 9.9 / 10.** I approve, with two nits. The owned list and its exclusions are right. So are the Choir's completion rows (opened, seven demons in the locket or on the refusal list, the Cenobite Tattoo) and recommendation (a). All ten round 14 dispositions are in the plan.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` still has 16 entries. In `items.txt`, six are numbered above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382) and Mayo Clinic (8260) are older. No other entry is an IoTM.
- **State, read-only.** The prefs are unchanged since round 14: bells `0000000`, both demon counters 0, `_workshedItemUsed=false`, `questM02Artist=unstarted`. No session log after 12-02 mentions the Choir, so nothing shows the box used. The 12-01 and 12-02 lines are only item data.
- **Choir data.** Items 12398 to 12413 are the 16 products, 12414 the sunglasses (not tradeable) and 12453 the case. Outfit 192 (Hellish Leathers) is the mask, harness, chaps and face-knife. Monsters 2547 to 2553: only the vibrating demon is `NOWISH`, and none is `NOCOPY`. No product teaches a skill.
- **Other copiers.** `mimicEggMonsters` is marked reset on ascension, and the audit treats the Mimic DNA bank as shared. So the locket is still the only lasting per-monster collection. Familiar weight resets too (audit, "IoTM familiars").
- **Fax.** OnlyFax's live XML still lists `[2548]vibrating demon` and no other Choir demon.
- **Tattoo path.** `smmIotmTattoos.ash` claims outfit tattoos only when `questM02Artist` is `finished`, which matches 6.1.
- **Sums.** I rechecked the decision figures:

| Claim | Plan | Mine |
|---|---|---|
| Owned workshed IoTMs / older ones left out | 6 / 2 | 6 / 2 |
| Block cost with visit and risk | about 62,000 | 30,000 + 22,000 + 10,000 |
| Wishes and fax | about 290,000 | 6 × (42,946 + 4,600) + 4,600 = 289,876 |
| Block goods | about 111,000 | 46,966 + 33,000 + 30,900 |
| Box latest (pricegun, now) | 56–59M | 59.0M (12-24) |
| Milestones from the sale | 29 to 33 | 52.6M / 1.79M = 29.4; 58.5M / 1.79M = 32.7 |
| Pet rock latest / Cenobite latest | 30,650 / 5,900–7,600 | 30,655 / 394–4,660 per piece, same total |

- **Round 14 dispositions.** All are in place: "about 9,000 at drop rates" in 6.3; the belt's spike in 3.4; "five of the six" last sold 12-22 or 12-23; "0.5% to 1% of the box"; "+70,000 to +175,000" in sections 1, 3, 3.5 and 6.4; the combat-settings check in 3.4 *Where*; 4.1's reworded read-back; the arming date; the package map's use in 4.3; the diet's stale ranks in 6.2.

## Findings

1. **Nit: follow-up 10, the exclusion.** The plan says Sacha's box decision "clears or keeps" the exclusion, but not which answer does which. Under (a), clearing it at the answer would let `completion.fax` offer the vibrating demon before the block. That fax would cost a turn and that day's garbo Witchess fax. The plan avoids this cost elsewhere (6.3, section 7).
   *Fix:* "which stays under (a) and (c) until each demon is in the locket, is on the refusal list, or Sacha has chosen its wish or fax (rule 0), and is cleared under (b) and (d)".

2. **Nit: follow-up 6, the Choir row in `completion.read`.** The row reads only `item_amount`, as the generic package rows do. If the box is moved to the closet or Hagnk's, the row disappears, and the report then hides an unprepared IoTM. That is a reasonable way to guard the box, and #641 still has to confirm where it is.
   *Fix:* after "It reads only `item_amount`", add "plus `closet_amount` and `storage_amount`, none of which is a rank lookup".

## Not verified

- Whether the locket takes the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both untested, and the free vibrating fight tests them first.
- Whether an outfit tattoo needs the Artist quest finished in this ascension or only once. The wiki refuses automated fetches.
- Whether special diabolic pizzas give any lasting unlock, and whether the Choir has a trophy.
- OnlyFax's looking-for list (not in its XML). Whether the box and the two Choir foods are still held today (#641).
