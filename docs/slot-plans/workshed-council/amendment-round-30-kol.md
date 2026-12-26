# Amendment round 30: KoL game rules

**Score: 10 / 10.** I approve it as it stands. I checked each game rule the amendment uses against KoLmafia's current code and data, loathers.net and Tquilla's own files, and every one holds. Round 29's changes are in the plan and do not touch any game rule.

## What I checked

- **KoLmafia `main` is still `02f3e33b92` (12-24).** `HellsBellChoirManager` last changed on 12-12. I read it again. The replacement is `value mod count` over the zone's encounterable monsters, sorted by MD5, and the value comes from the left four bells. Noob Cave has one monster, so every setting picks the crate.
- **`HellsBellsCommand`.** `familiar` is 1001 and `meat` is 1000. The right bells are 001 knife-faced, 010 vibrating, 011 collector, 100 boozehound, 101 abdominous, 110 overdressed and 111 attentive. `none` silences both parts. The command refuses unless the Choir is installed, and reports an error if the new setting does not take. So `hellsbells familiar vibrating` and the one-word demon commands are valid.
- **`FightRequest`.** A vibrating demon raises both counters, and the other six raise only `_hellsBellChoirDemonsDefeated`, from any source, as section 9 says. The locket parser sets "warm light" to added, "already a photo" to known and "too painful" to refused, as 3.4 says.
- **Data files.** In `combats.txt`, Noob Cave is 100% combat, with only the crate. In `monsters.txt`, all seven demons are `Scale: 0` and `Init: -10000`, have no Meat, and none is a boss. Only the vibrating demon is `NOWISH`. Foods and drinks are c30, the overdressed demon's three base pieces 10 and its seven accessories 5 (the face-knife is an accessory), and the case c0. In `outfits.txt`, Hellish Leathers is the mask, harness, chaps and face-knife. In `modifiers.txt`, the outfit gives +6 familiar experience and Driving Observantly gives +50% Meat and +50% item drop. The 16 entries of `workshedItems` are as in 2.1.
- **loathers.net (read 12-25).** It confirms: natural encounters only, not Peridot or Map picks; the 66 cap; 7 free vibrating demons a day; the caps of 3 foods and 3 drinks; the yellow ray; bells free to change in aftercore; a base monster cannot be banished; and the cut to Everything Looks effects.
- **Safety, with Tquilla's own stats (12-05 capture).** Tquilla is a Turtle Tamer with buffed Moxie of about 1,200 and buffed Muscle of about 46,000 (base about 11,000). So a demon's attack is at most about 250 plus monster level (about 1,200 for the knife-faced demon), and each hit is a few hundred HP. The knife-faced demon's defence caps at 10,000 plus monster level, below Tquilla's Muscle, so melee hits land. The real risk is the abort line on low current HP, and the plan treats it that way.
- **Tquilla's state (read only, 12-25).** The bells are `0000000`, no demons have been fought, `_workshedItemUsed` is false and `_juneCleaverFightsLeft` is 1 (so the cleaver exclusion is right). The ice house holds the fluffy bunny. No session log for 12-24 or 12-25 mentions the Choir or the box.

| Figure | Plan | Mine |
|---|---|---|
| Item drop for a certain c30 drop | +234% | +233.3% |
| Overdressed copies a fight at +800% | 0.9 and 0.45 | 0.9 and 0.45 |
| Goods a fight at the +250% floor | about 5,900 | 15,200 × 3.5 / 9 = 5,911 |
| Lowest item drop for the extra fights | about +330% | 15,200 × 4.3 / 9 × 0.9 = 6,540, just above the 6,500 stop |
| Six wishes and a fax | about 265,000 | 6 × 43,300 + 4,600 = 264,400 |
| Rate needed, morning visit at 36.9 million | 1 in 6,120 to 6,200 | 1 in 6,120 to 6,210 |
| Box: latest sale and average | 59.0M and 58.5M | 58,999,999 and 58,499,845 |

## Findings

None. These rules all hold:

- the bells and the hash rule;
- natural encounters only, and the 66 cap;
- seven free vibrating demons a day, and a turn for each other demon;
- the drops, the conditional drops and the caps of three a day;
- the +234% and +250% floors;
- Noob Cave as the zone, excluding the ice-house monster and any banished crate;
- the locket: three reminiscences a day, each monster once, and its three result texts;
- Feel Envy, the yellow ray and three wished fights a day;
- one change a game day, with the evening install and the morning return;
- full HP and no +monster level before the demon fights.

## Not verified

- The rules the plan marks untested: that the locket accepts the demons, that every encounter becomes a demon, drops on locket repeats, that the bells survive removal, and steps after the nightcap.
- Whether the six other demons can be wished for, and whether a faxed vibrating demon is free (the plan charges it a turn, the cautious side).
- Whether the 66 cap counts the free vibrating demons. The plan assumes it does, the cautious side.
- The KoL wiki (refuses automated fetches), OnlyFax's live lists, and holdings since 12-05.
