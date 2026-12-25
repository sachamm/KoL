# Amendment round 10: KoL game rules

**Score: 9.8 / 10.** I would approve after one minor fix. The game rules the amendment relies on still match KoLmafia's code and data, and my round 9 findings are applied as worded. One thing is new: Tquilla's own combat script can turn a paid demon fight into a free kill. The plan reads a free paid demon as a failure.

## What I checked

- **KoLmafia `main`.** The head is still `02f3e33b92`. No commit touches `HellsBellChoirManager` after `009979e31a` (12-12). The replacement rule is unchanged: the zone's monsters are sorted by MD5, then the left four bits `mod` the count. A one-monster zone always gives its monster. `monsters.txt` 2547 to 2553 are unchanged: `Scale: 0`, `Init: -10000`, caps 10,000 and 250, only the vibrating demon is `NOWISH`, and the foods and drinks are c30.
- **Round 9 dispositions.** "Already a photo" is in 3.4 *Then* and follow-up 8. The vibrating demon is free in the extra-fight condition. Section 9 now says that `_hellsBellChoirDemonsDefeated` counts every demon, from any source.
- **Read-only state.** Bells `0000000`, `_workshedItemUsed` false, `_feelEnvyUsed` and `_genieFightsUsed` 0. Only the bunny is banished (ice house). `everfullDartPerks` is set, so the Everfull Dart Holster is owned.
- **This repository's combat and dress code.** `smmConsultMayBullseye` (`smmConsult.ash`) adds Bullseye to any fight that is paid and not a boss when the holster is worn and Everything Looks Red is off. In `smmAutomation.ash`, the dress code equips the holster whenever an accessory slot is free and Everything Looks Red is off, or when three darts are left and the outfit is for item or Meat. `feelEnvyGain` at +800% puts the overdressed demon at about 15,700. That is over the 9,000 default, so the script would cast Feel Envy on extra fights by itself, as the plan says.

| Figure | Plan | Mine |
|---|---|---|
| Feel Envy on an extra fight | about +14,000 | 30,934 × 0.9 − 13,705 = 14,136 |
| 20 extra fights | about +175,000 | 20 × (13,705 − 4,900) = 176,100 |
| Break-even item drop, all gaps open | gate at +300% | 4,900 ÷ (0.9 × 1,692 per 100%) ≈ +222% |
| Extra fights within the cap | "about 30 to 60, or at the 66 cap" | at most 59 after the block's 7 |

## Findings

1. **Minor, 3.4 *Dress* and *Extra overdressed fights*, section 9, follow-up 8.** If the block's outfit is put together by the repository's dress code, it will usually include the Everfull Dart Holster. The locket and the item drop gear leave a slot free, and Everything Looks Red is normally off in the morning. The combat script then fires Bullseye, a free kill, at the first paid demon. That saves one turn, which is good. But the extra fights run only if "the other six [are] each a paid turn". So one Bullseye would skip the extra fights and lose about +175,000. Section 9 would also record it as "free paid demons: revalue section 3.4", which is the wrong lesson. Pig Skinner's Free-for-all does the same, if Tquilla is that class. *Fix:* in *Dress*, add: "Do not wear the Everfull Dart Holster (the combat script fires Bullseye, a free kill, at any paid fight when Everything Looks Red is off)." In the extra-fight condition and section 9, add: "A demon fight that ends by a free kill (Bullseye, Free-for-all) counts as paid for this check. Record what killed it, and do not read it as a free demon." Follow-up 8: the worker adds `-equip Everfull Dart Holster` to its dress string.

2. **Nit, 3.4 *Extra overdressed fights*.** The game allows 66 demons a day, and the block has already used seven. So "about 30 to 60 fights, or at the 66 cap" can reach 67. *Fix:* "about 30 to 59 fights, or at the 66 cap (59 after the block's seven)".

3. **Nit, 3.4 *Where*.** The block's gear ban names Kramco and the cursed magnifying glass. It does not name the "I Voted!" sticker, which brings a vote monster every 11 turns. That matters over 30 to 60 extra turns, even though the wanderer check passed before the first fight. `GodLobster.ash` already excludes all three together. *Fix:* "wear no gear that brings wanderers (Kramco, cursed magnifying glass, "I Voted!" sticker)".

## Not verified

- These are still labelled untested, and the block settles them: the locket taking the demons; every encounter in a one-monster zone becoming the demon; locket repeats dropping the conditional foods and drinks; the bells surviving removal; setting the bells after the nightcap.
- Whether a free kill works on a Choir demon, and whether the game's 66 cap counts locket or wished demons.
- Tquilla's class, so whether Free-for-all applies.
- Whether the Chest Mimic can supply a demon Tquilla has never fought. I doubt it, but 6.3 already labels it untested.
- KoL's real hit chance against the knife-faced demon, beyond KoLmafia's model.
