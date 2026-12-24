# Round 12: KoLmafia and ASH review

**Score: 9.8/10.** The plan matches what the scripts, KoLmafia and garbo do, and its follow-ups can be built safely. One small gap remains, in the text added after round 11: it names two KoLUtils hooks, but the Asdon is refuelled from more places than that.

## What I checked

I read the plan, sources, snapshot and dispositions, then the code, and only then the earlier KoLmafia papers (rounds 7 to 11).

**Confirmed in the code**

- **Switch:** the live `smmWorksheds.ash` is the same as this worktree's. After one trial drive it wants 740 more fuel or aborts, as section 1 says. A pending TakerSpace delivery is collected first.
- **Route order:** the IoTM route (stage 2) can craft TakerSpace goods before stage 3 swaps it out, so "if a run starts first, it does this itself" holds.
- **Return:** `smmDTRunStart` is registered as the run-start hook.
- **Halt:** `smm.daily.halt = garbo` stops once and clears itself.
- **Plain KoLmafia fights in section 5:** `afterAdventureScript` is empty, so no consult is taken. `betweenBattleScript` runs `smmPreAdventure.ash`, which does nothing to a cabinet.
- **Wish order in 6.3:** `diet.ash` looks up held food and drink. Equipment dropped by a wish made by hand is not looked up while it stays in inventory. Letting only the food and drink demons wait for #579 is therefore consistent.

**Sums recomputed and agreed:** train cash and items a day, Asdon net per turn and per load, the late-return cost, the Crimbo range and its 40% break-even, and the horizon.

**Round 11 dispositions:** row 1 (my area) is done, but see the finding. Rows 2 to 7 are present in the text; I did not recheck their market or Museum inputs.

## Findings

1. **Minor (small): the switch in follow-up 3 would leave other refuelling paths open, and "at any price" is wrong (4.3, follow-up 3).**

   *More paths.* Besides `preAdventureChecks()`, these act whenever the Asdon is installed:

   | Where | What it does |
   |---|---|
   | KoLUtils `chooseInstaKillSkill()`, line 10932 | fills to 100 fuel |
   | KoLUtils `banishToUse()`, line 10697 | fills to 50 when a paid banish is allowed |
   | KoLUtils `prepForYellowRay()`, line 11084 | fills to 100 for the missile |
   | `buffForMeatDrop()` and `buffForItemDrop()` in `smmAutomation.ash`, and several grinds in `smmUnrestricted.ash` | buy fuel and drive |

   All of them end in `ensureAsdonMartinFuel()`, which aborts when fuelling fails. The first is reachable in the plan's own fallback (section 2, install just before the nightcap drink): `good_night()` then calls `burnInstaKills()`, which calls `chooseInstaKillSkill()`. The others matter after a missed return. A switch on the two named hooks alone would pass its test and still let `goodnight` buy fuel or abort.

   *The price.* `asdonFuel()` accepts only fuel whose stored price is under 100 Meat for each adventure it gives, and pays at most 5% more. So 150 fuel costs at most about 16,000 Meat.

   *Effect:* small. The default evening visit is not touched, and one fill is cheap. The abort is the larger harm.

   *Fix:*
   - In 4.3, replace "fills the Asdon to 150 fuel at any price and aborts if that fails" with "fills the Asdon to 150 fuel, at up to about 105 Meat a fuel, and aborts if that fails. Its free-kill, banish and yellow-ray helpers and this repository's buff functions refuel in the same way."
   - In follow-up 3, replace "keeps the two hooks in 4.3 off a scheduled visitor" with "keeps every automatic refuel, drive and consult off a scheduled visitor". One guard in the shared fuel function and one in the consult function would cover the refuelling and the consults; the drive functions need to return quietly when the guard is on. The planned loader uses its own path.

## Not verified

- The mechanics labelled untested. Each has a check and a fallback.
- The current state of issue #579; I relied on round 11.
- Whether the fallback evening would really reach `burnInstaKills()` with a free kill left. The refuelling comes before that test, so it does not depend on one.
- Stock outside the case since 12-05, and market or Museum figures from earlier papers.
