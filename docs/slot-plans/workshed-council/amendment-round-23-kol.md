# Amendment round 23: KoL game rules

**Score: 9.8 / 10.** I would approve after one small fix. The Choir rules still match KoLmafia's code and data and the loathers.net analysis, and round 22's fixes are in the plan. One gap is left: the block's dress does not exclude the June cleaver. The repository's own dresser equips it at the start of every day, so the block's second adventure would be a noncombat.

## What I checked

- **KoLmafia `main` is still `02f3e33b92`.** `HellsBellChoirManager` sorts the zone's encounterable monsters by MD5 and uses the left four bells modulo the count. So a one-monster zone always gives its one monster.
- **Bell order at Barf.** I hashed `hellsbells:442:<id>` with `md5sum` myself. The order is family (1759), then garbage (1760), then angry (1758). So 1001 picks the family and 1000 the angry tourist, as the plan says.
- **`monsters.txt`.** All seven demons are `Scale: 0` and `Init: -10000`. Six are capped at 250 and the knife-faced demon at 10,000. Only the vibrating demon is `NOWISH`, none is `NOCOPY` and none drops Meat. Foods and drinks are c30, base pieces 10, accessories 5 and the case c0. The crate has HP 1 and no drops. `combats.txt` gives Noob Cave and The Dire Warren 100% combats. `adventures.txt` marks only the Dire Warren `nowander`.
- **`MonsterData`.** HP is 0.75 × (min(buffed Muscle, cap) + ML). Attack is min(buffed Moxie, cap) + ML, and defence is min(buffed Muscle, cap) + ML. Round 22's rewording of *Safety* is right.
- **`FightRequest`.** Choir demon wins raise `_hellsBellChoirDemonsDefeated`. The locket lines are read as the plan says.
- **Tquilla's settings (read only).** The bells are `0000000`, the ice house holds the fluffy bunny, no phylum is banished, and the Habitats, Gregarious and VHS counters are clear.
- **Round 22 dispositions.** All eight are applied as recorded.

| Figure | Plan | Mine |
|---|---|---|
| Six wishes + turns + fax turn | about 290,000 | 289,876 |
| Block vs wishes | about 225,000 better | 227,876 |
| Sunglasses rate, visit at 38.6M | 1 in 7,100 to 7,200 | 1 in 7,116 to 7,217 |
| Rate, keeper day at 38.6M | 1 in 4,710 to 5,180 | 1 in 4,709 to 5,178 |

## Findings

1. **Minor. Section 3.4 *Where* and *Dress*, and follow-up 8: the June cleaver is not excluded, and the wanderer gear needs explicit `-equip` terms.**
   - The repository's dresser (`smmAutomation.ash`, lines 1103 to 1113) adds `equip cursed magnifying glass` while `cursedMagnifyingGlassCount` is under 13. It adds `equip June cleaver` while `_juneCleaverEncounters` or `_juneCleaverSkips` is under 5. Each is skipped only when the string has its own `-equip` term. Kramco is added the same way when a goblin is likely.
   - The session logs show the cleaver as Tquilla's usual weapon. KoLmafia's `defaults.txt` resets `_juneCleaverFightsLeft` to 1 at rollover. While the cleaver is worn, `JuneCleaverManager` counts that down one per fight.
   - So on the block's morning, the free vibrating fight brings the cleaver's counter to 0. The next adventure, meant for the abdominous demon, becomes a cleaver noncombat. It takes a turn and has no fight text.
   - After that noncombat, `last_monster()` still names the vibrating demon. The worker then records an "unknown" locket line and stops the block, or a hand player misreads it.
   - The repository already excludes the cleaver in similar controlled fights (`GodLobster.ash`, and the labyrinth's `maxSpec` in `smmDailyCrimboLabyrinth.ash`). "No wanderer gear in the dress string" can be read as leaving these terms out, but leaving them out is not enough, because the dresser adds them by itself.
   - *Fix:* in *Dress*, after "with the combat lover's locket", add: "Exclude the June cleaver too: its noncombat comes after the day's first fight." In follow-up 8, replace "no wanderer gear in the dress string" with "`-equip June cleaver, -equip Kramco Sausage-o-Matic™, -equip cursed magnifying glass, -equip "I Voted!" sticker` in the dress string, because the repository's dresser otherwise adds the cleaver and the glass by itself". In *Then*, after "check `last_monster()`", add: "and that `_hellsBellChoirDemonsDefeated` rose by one, because `last_monster()` is not updated by a noncombat".

Nothing else needs correcting. The replacement rule, natural encounters only, the 66 cap, free and paid demons, drops and caps, the +234% floor, the zone choice and ice house, the locket rules, the change rules, the evening and morning visits, and the HP safety stops all hold.

## Not verified

- The rules the plan marks untested: locket acceptance, every encounter becoming a demon, drops on locket repeats, the bells surviving removal, and steps after the nightcap.
- Whether a cleaver noncombat can appear in Noob Cave at all. It is a superlikely, and I found no zone exception. Also any Crimbo 2026 holiday wanderers there.
- What happens if the demon phylum is banished. None is banished now.
- The KoL wiki (it refuses automated fetches) and OnlyFax's lists.
