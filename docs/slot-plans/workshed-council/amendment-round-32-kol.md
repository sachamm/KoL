# Amendment round 32: KoL game rules

**Score: 10 / 10.** I approve it as it stands. Every game rule the amendment relies on still matches KoLmafia's code and data, the loathers.net analysis and Tquilla's own files. Round 31's KoL nit (the heal step's wording) is applied as worded, and rounds 30 and 31 changed no game rule.

## What I checked

- **KoLmafia `main` is still `02f3e33b92` (12-24).** No later commit. `HellsBellChoirManager` is unchanged: the zone's encounterable monsters are sorted by the MD5 of `hellsbells:<zone>:<monster>`, and the left four bells pick `value mod count`. Noob Cave has one monster (`combats.txt`: 100, crate), so every setting picks the crate.
- **`FightRequest`.** A vibrating demon raises `_vibratingDemonsDefeated` and `_hellsBellChoirDemonsDefeated`. The other six raise only the second. The locket branch (`lovelocket.gif`) reads "warm light" (added), "already a photo" (known) and "too painful" (refused), as 3.4 and follow-up 8 say.
- **`ApiRequest`.** The status parser copies the `hellsbells` field into `hellsBellChoirBells` without checking it, and only when the field is present. That supports 4.1's double refresh and its `unread` check.
- **`MonsterData`.** For a `Scale: 0` monster, attack follows buffed Moxie and defence and HP follow buffed Muscle, each capped. This matches 3.4 *Safety*.
- **Data files.** `monsters.txt` 2547 to 2553: all `Scale: 0`, `Init: -10000`, no Meat, no boss flag. Only the vibrating demon is `NOWISH`. The knife-faced demon's cap is 10,000 and the others' 250. The drops are as in the 3.4 table. `items.txt`: the 16 products and the case are tradeable, but the Choir and the black sunglasses are not. Autosell is 66 for a base piece and 6 for an accessory, as the Sword paragraph says. `outfits.txt` 192: Hellish Leathers is the mask, harness, chaps and face-knife. `dailylimits.txt`: Feel Envy, three a day.
- **The harness is a shirt.** Wearing the set for the Cenobite Tattoo needs Torso Awareness. Tquilla's 12-05 capture lists it, so this is no obstacle.
- **loathers.net (read again 12-25).** It confirms these rules: natural encounters only, not Peridot or Map picks; the 66 cap; 7 free vibrating demons a day; three foods and three drinks a day, all three from one fight at more than +234%; a yellow ray works on the overdressed demon; bells can be changed freely in aftercore; a base monster cannot be banished.
- **Tquilla's state, read only (12-25).** I read these values. Bells: `0000000`. Both demon counters: 0. `_workshedItemUsed`: false. `_feelEnvyUsed`, `_hotTubSoaks`, `_genieFightsUsed`: 0. `_juneCleaverFightsLeft`: 1. `_mobiusRingPrimed`: false. `questDoctorBag`: `step1`. Habitat and Gregarious fights: 0. `hpAutoRecovery`: −0.05. The fluffy bunny is in the ice house. The Sword's target is urchin urchin (733). The 12-25 session log has no line about the Choir or the box.

| Figure | Plan | Mine |
|---|---|---|
| Item drop for a certain c30 drop | +234% | 30% × 3.34 = 100.2% |
| Knife-faced demon HP, no +ML | at most about 7,500 | 0.75 × 10,000 = 7,500 |
| Overdressed goods at +800% | about 15,200 | 2,615 + 12,613 = 15,228 |
| Six paid demon turns | 27,600 | 6 × 4,600 |
| Keeper-day rate at 36.9M | 1 in 4,050 to 4,450 | 33.2M ÷ (492,000 to 541,000 ÷ 66) = 4,050 to 4,450 |
| Morning-visit rate at 36.9M | 1 in 6,120 to 6,200 | 33.2M ÷ (353,000 to 358,000 ÷ 66) = 6,120 to 6,210 |
| Train lost in a keeper day | 188,000 to 237,000 | 174,000 + 14,000 to 63,000 |

## Findings

None. These rules all hold:

- the bells, the hash rule, and the Barf order;
- natural encounters only, and the 66 cap;
- seven free vibrating demons a day, and a turn for each other demon;
- the drops, the conditional drops, the caps and the item-drop floors;
- Noob Cave as the zone, the ice-house exclusion and the wanderer checks;
- the locket's three reminiscences a day (each monster once) and its three result texts;
- Feel Envy, the yellow ray and the genie's three wished fights;
- one workshed change a game day, with the evening install and the morning return;
- full HP, and no +monster level for the knife-faced demon.

## Not verified

- The rules the plan marks untested:
  - that the locket takes the demons;
  - that every encounter becomes a demon;
  - drops on locket repeats;
  - that the bells survive removal;
  - the steps after the nightcap.
- Whether the other six demons can be wished for, and whether a faxed vibrating demon is free. The plan charges it a turn, which is the cautious side.
- Whether the 66 cap counts the free vibrating demons. The plan assumes it does, which is cautious.
- How much damage a hit does against the knife-faced demon's 10,000 defence. The full-HP rule covers either case.
- The KoL wiki (it refuses automated fetches), OnlyFax's live lists, and holdings since 12-05.
