# Amendment round 16: IoTM completionism

**Score: 9.8 / 10.** I approve after one minor fix. The owned list, the Choir's completion rows and recommendation (a) are right, and all eight round 15 dispositions are in the plan. The fix: round 15's Sword of S Words text says how the Sword gets onto the overdressed demon, but not how it is kept off or moved off again.

## What I checked

- **Owned worksheds.** KoLmafia `main` is still `02f3e33b92`, so round 15's reading holds. `workshedItems` has 16 entries. Six are above the Time-Spinner (9104): 9508, 10335, 10815, 11045, 11687 and 12397. The DNA lab (7382) and the Mayo Clinic (8260) are older. No workshed number falls between 8260 and 9508, so the cut-off month does not change the list.
- **State, read-only.** Bells `0000000`, both demon counters 0, `_workshedItemUsed=false`, `questM02Artist=unstarted`, `_feelEnvyUsed=0`, Sword target 733 (urchin urchin). No session log to 12-24 mentions the Choir.
- **Demon data.** In `monsters.txt`, only the overdressed demon has plain drops. The boozehound and abdominous drops are `c30` and the case is `c0`. So `smmIRSimpleLoot` passes only the overdressed demon, as 3.4 says. Only the vibrating demon is `NOWISH`, and none is `NOCOPY`.
- **Sword code.** I read `smmIRGenerateSwordSeed`, `smmIRSwordSeedEligible`, `smmDTSwordSeed` and the route's generator.
- **Round 15 dispositions.** All eight are in the plan: the Sword paragraph and section 7 row, the by-hand restore of the combat settings, follow-up 8's hot tub, the source wording, the Cenobite figure at about 11,000, follow-up 10's rule for (a)/(c) versus (b)/(d), and follow-up 6's closet and storage counts. The parenthesis fix (M3) is only half done (finding 2).

| Claim | Plan | Mine (pricegun, now) |
|---|---|---|
| Owned / excluded workshed IoTMs | 6 / 2 | 6 / 2 |
| Box average; latest | 58.5M; 56–59M | 58.50M; 59.0M (12-24) |
| Pet rock average; latest | about 18,000; 30,650 | 17,994; 30,655 |
| Sunglasses case average | 38.6M (to 12-23) | 36.9M, with a 33M sale on 12-25 |

The lower case price does not matter now, because the sunglasses no longer decide the box (6.4).

## Findings

1. **Minor: sections 3.4 (*Extra overdressed fights*, *The Sword of S Words*) and follow-up 8. There is no way to keep the Sword off the demon, or to move it off.**
   - *Moving it off.* `smmIRGenerateSwordSeed` sets `old_value` to the loot of the current target. It then skips every candidate with `value<=old_value`. Once the Sword is on the demon (about 15,200), no other locket monster beats it. If the exclusion only drops the demon from the shortlist, the Sword stays on the demon. Each day it stays there costs about 55,000 of urchin loot (100 kills at about 550) on goods the market cannot absorb.
   - *Keeping it off.* Before follow-up 8 exists, the plan's fallback is a by-hand re-seed. But the next day's `sword.seed` task would put the Sword back on the demon. The standalone route also seeds unless `smmIRSkipSwordSeed` is set. So "Sacha keeps the Sword off" has no mechanism behind it. That affects both the extra fights and the later Choir mornings.
   - *Fix:* in follow-up 8, after "read by `smmIRGenerateSwordSeed`", add: "an excluded current target counts as worth 0, so the seed moves off it." In 3.4, after "until it exists, Sacha re-seeds the Sword by hand on another monster, one locket fight", add: "and sets `smm.daily.task.sword.seed` to `off` and runs no standalone IoTM route, which would seed it again." Add the same clause where the extra fights require the Sword to be kept off.

2. **Nit: section 3.4 *Where*.** The M3 fix added the parenthesis "(it also covers phylum banishes such as Patriotic Screech)" after `is_banished`, but left the old copy after the combat settings ("…after an interrupted route) (it also covers…)").
   *Fix:* delete the second copy.

3. **Nit: section 1, item 7.** "Fill within about a day, for nothing" contradicts 3.4 and 3.5. Both say "for one reminiscence and one turn".
   *Fix:* "fill within about a day, for one reminiscence and one turn".

## Not verified

- How the game applies Sword drops to a demon target, and garbo's item drop at Barf. Both decide "about a day".
- Whether the locket takes the demons, and whether every Noob Cave encounter becomes the demon. The plan marks both untested.
- Whether an outfit tattoo needs the Artist quest finished in this ascension. Whether special diabolic pizzas or the Choir give any lasting unlock or trophy. The wiki refuses automated fetches.
- The Time-Spinner's month. The plan and the audit say September 2016, and my brief says October. It does not change the list (see above).
- Whether the box and the two Choir foods are still held today (#641).
