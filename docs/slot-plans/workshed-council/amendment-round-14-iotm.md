# Amendment round 14: IoTM completionism

**Score: 9.9 / 10.** I approve, with two nits. The owned list and its exclusions are right. So are the Choir's completion rows (opened, seven demons in the locket or on the refusal list, the Cenobite Tattoo) and recommendation (a). All twelve round 13 dispositions are in the plan.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`. `CampgroundRequest.workshedItems` still has 16 entries. In `items.txt`, six are numbered above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382) and Mayo Clinic (8260) are older. The 12-05 state capture matches 2.1. The Asdon, cube and train set were in inventory, the box in inventory, the cabinet in storage and the TakerSpace installed. The Display Case held none of them, so no owned workshed is cased and unprepared.
- **Choir data.** Items 12398 to 12413 are the 16 products, 12414 the sunglasses (not tradeable) and 12453 the case. Items 12415 to 12452 belong to Crimbo. The newest familiars (the five Souls) are Crimbo's too. Outfit 192, Hellish Leathers (`cenotat.gif`), is the mask, harness, chaps and face-knife. Its fifth field, Cinnabite, is the outfit's Halloween treat and does not bear on completion. Monsters 2547 to 2553: only the vibrating demon is `NOWISH`, and none is `NOCOPY`. The case is `c0`.
- **Other permanent progress.** None of the 18 TakerSpace recipes in `concoctions.txt` is a skill book. The shanty books Tquilla holds unread (items 12156 and later) are not workshed products. They belong to #567. No workshed teaches a skill, so 6.1's sentence holds under the new skills rule.
- **Locket and state, read-only.** The 12-24 completion file gives a locket of 1,281 and 203 copyable monsters missing, including all seven demons. The crate is not on the missing list, so a crate fight adds nothing to the locket. Prefs: bells `0000000`, both counters 0, `_workshedItemUsed=false`, `questM02Artist=unstarted`.
- **Fax and precedent.** OnlyFax's live XML lists `[2548]vibrating demon` and no other Choir demon. The 11-28 log shows `use 1` of the stocking full of bones, the seal-clubbing club loot box and the meat shield toddler, so 6.4's precedent holds.
- **No script opens a box.** `scripts/` has no `use` on 12396. `smmUnrestricted.ash`'s "boxed gumball machine" is only on a Crimbo price list.

| Claim | Plan | Mine (pricegun, now) |
|---|---|---|
| Owned workshed IoTMs / older ones left out | 6 / 2 | 6 / 2 |
| Missing demons / wishable / `NOCOPY` | 7 / 6 / 0 | 7 / 6 / 0 |
| Box average; latest | 58.5M; 56–59M | 58.50M; 57.0–59.0M |
| Cenobite set, latest / averages | 5,900–7,600 / 11,100 | 5,890–7,560 / 10,980 |
| Pet rock average | about 18,000 | 17,994 |
| Sunglasses case average | 38.6M | 38.59M |

- **Round 13 dispositions.** All are in place: both fill times and +70,000 in 3.4; 8,000 to 17,000 a day in 6.4 and rule 0; Sacha's approval for wishes at 49,000; the pet rock at about 18,000; follow-up 6's text under (a); Sing Along reworded; the `finally` clearing `smm.envy.minGain`; arming by `smm.workshed.choirMorning`; `refresh status`; follow-up 8's order; follow-up 1's second Cenobite copy; the older box prices in amendment-sources.md.

## Findings

1. **Nit: sections 1 (item 7), 3, 3.5 and 6.4, the extra fights' range.** Round 13's E1 fix added a low case to 3.4 only: about +70,000 for 20 fights if prices ease 10% a week or more while the repeats lack Feel Envy. The four summaries still give "+110,000 to +175,000", and 6.4's "What opening gives" is what Sacha reads for the box decision. The sum is small beside 58.5 million, so the recommendation stands.
   *Fix:* in 6.4's third bullet and the 3.5 row, after "+110,000 to +175,000", add "(about +70,000 if prices ease 10% a week or more)". Sections 1 and 3 may say "about +70,000 to +175,000".

2. **Nit: section 6.4, *Keeping it boxed*.** "Roughly 0.3 to 0.6 million … about 1% of the box" overstates the low end. 0.3 to 0.6 million of 58.5 million is 0.5% to 1%.
   *Fix:* "about 0.5% to 1% of the box (about 8,000 to 17,000 a day)".

## Not verified

- Whether the locket takes the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both as untested, and the free vibrating fight tests them first.
- Whether an outfit tattoo needs the Artist quest finished in this ascension or only once. The wiki refuses automated fetches.
- Whether a diabolic pizza with special letter combinations gives any lasting unlock. KoLmafia's data has no pizza-special table, and the wiki was not reachable.
- OnlyFax's looking-for list (not in its XML), whether a Choir trophy exists, and whether the box and the two Choir foods are still held today (#641).
