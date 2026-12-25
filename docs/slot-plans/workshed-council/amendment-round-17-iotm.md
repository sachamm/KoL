# Amendment round 17: IoTM completionism

**Score: 9.8 / 10.** I approve after one minor fix. The owned list, the Choir's completion rows (opened, seven demons in the locket or on the refusal list, the Cenobite Tattoo) and recommendation (a) are right. All six round 16 dispositions are in the plan, but two are only partly carried into the summary sections.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`. `workshedItems` has 16 entries. Six are numbered above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382) and the Mayo Clinic (8260) are older. The other eight are the six warbear appliances, the snow machine and the spinning wheel.
- **Other permanent progress.** The TakerSpace recipes in `concoctions.txt` hold only two lasting unlocks: the jolly roger tattoo kit and the two familiars, as 6.1 says. The pirate items make no outfit in `outfits.txt`. The Choir's only outfit is Hellish Leathers (`cenotat.gif`): mask, harness, chaps and face-knife, as 6.1 says. The black sunglasses (12414) are untradeable. The box is 12396, the products 12398 to 12413 and the case 12453, as in 6.2.
- **Demon data.** Only the vibrating demon is `NOWISH`, and none is `NOCOPY`. Only the overdressed demon has plain drops. The others' drops are `c30` or `c0`.
- **State, read-only.** Bells `0000000`, both demon counters 0, `_workshedItemUsed=false`, `questM02Artist=unstarted`, `_feelEnvyUsed=0`, Sword target 733. No new session log since 12-24.
- **Round 16 dispositions.** All are in 3.4: the seed moves the Sword off by its own valuation, the exclusion as a fallback with `sword.seed` set to `off` until it exists, the cost list, "one to four days", `dc refresh` in every case, and the repeat at autosell. The second phylum-banish note is gone.

| Claim | Plan | Mine (pricegun, now) |
|---|---|---|
| Owned / excluded workshed IoTMs | 6 / 2 | 6 / 2 |
| Box average; latest | 58.5M; 56–59M | 58.50M; 59.0M (12-24) |
| Pet rock average; latest | about 18,000; 30,650 | 17,994; 30,655 |
| Harness; lip coil, latest | 1,994; 3,500 | 1,994; 3,500 |

## Findings

1. **Minor: section 6.4, *What opening gives*. The Sword's gap fill is listed as a gain from opening, but the shut-box route gets it too.** Section 7's Sword row starts "once the overdressed demon is in the locket". Under (b) or (d), 6.3's first wish puts that demon in the locket, and the same `sword.seed` follows. Round 16's efficiency paper (finding 2) raised this, and disposition 2 covered only the costs. The recommendation rests on the goal, so the decision stands. But the list overstates what Sacha gives up by not opening.
   *Fix:* after "...with the Cenobite set from Feel Envy." add: "The shut-box route of section 6.3 gets the same gaps through the Sword if its first wish works, so this is not a difference between the options. The difference is the wishes' cost and risk (3.4, *Against the wishes*)."

2. **Nit: section 7, the Sword of S Words row.** It still says garbo's kills "fill the equipment gaps in about a day". Disposition 3 limited that to ordinary Barf days, with one to four days elsewhere.
   *Fix:* "...fill the equipment gaps in about a day on ordinary Barf days, or two to four on labyrinth days (section 3.4)."

3. **Nit: sections 1 (item 7) and 3.5, the Sword's cost.** Both say "one reminiscence, one turn". Section 3.4 also counts "a second reminiscence and turn when it moves back". Section 3.5's "about 55,000 a day" over "one to four days" reads as up to 220,000. That would be more than the low gap figure. But the cost is per kill. The gaps need about 70 to 100 Sword kills, roughly 40,000 to 55,000 of urchin urchin's loot, however many days that takes.
   *Fix:* in both places, "for two reminiscences and two turns (on and off) and about 100 Sword kills of the current target's loot (about 55,000 in all)".

## Not verified

- Whether the locket takes the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both untested.
- How the Sword applies drops to a demon target, and garbo's item drop at Barf.
- Whether an outfit tattoo needs the Artist quest finished in this ascension, and whether the Choir has any trophy or other lasting unlock. The wiki refuses automated fetches.
- Whether the box and the two Choir foods are still held today (#641).
