# Amendment round 3: KoLmafia and ASH

**Score: 9.7 / 10.** I would approve after minor fixes. All six round 2 KoLmafia findings were applied correctly, and every Choir mechanic the plan relies on matches KoLmafia. Two follow-ups still leave a gap an implementer would hit: the cap counter in follow-up 8, and refused demons in follow-up 10.

## What I checked

I read `HellsBellsCommand`, `HellsBellChoirManager`, `ApiRequest.parseStatus`, `ChoiceControl` (1643), `FightRequest`'s locket text, `LocketManager`, `CampgroundRequest.workshedItems` and the data files. The r29557 jar has the same classes and defaults. In this repository I read `smmWorksheds.ash`, `smmDailyCore.ash` (run start, walk-away), `smmPreAdventure.ash`, `smmDailyGate.ash`, `smmConsult.ash` (Feel Envy), `smmCompletion.ash` (missing set, hardness, fax), `smmConditionalDrops.ash`, `smmTargets.ash`, `smmIotmItems.ash`, `dc.ash`, `smmSpend.ash` and KoLUtils' `preAdventureChecks`. I also read Tquilla's prefs, read only.

| Claim | Plan | Mine |
|---|---|---|
| Barf order of the left bells | family, garbage, angry; 1001 is the family | MD5 order at location 442: family, garbage, angry; 9 mod 3 = 0 |
| `hellsbells familiar vibrating` / `none` | 1001 010 / 0000000 | same |
| Setting written from the form, not the game | yes | yes (`postChoice2`); `refresh status` reads the game |
| Noob Cave | one monster, the crate | `combats.txt`: crate only; not banished |
| Locket texts | "warm light" / "too painful" | same, `FightRequest` |
| Vibrating demon cannot be wished for; demons copyable | yes | `NOWISH`; no `NOCOPY`; all in `smmCMissing` |
| Workshed items; owned since 9104 | 16; six | 16; six |
| Prefs on 12-24 | defaults; HP recovery off | bells 0000000, both counters 0, `hpAutoRecovery` −0.05 |

The combat script never casts Feel Envy on the abdominous, boozehound or attentive demon, because `feelEnvyGain` skips conditional drops. On the overdressed demon it gains about 15,700 at +800%, above twice the turn value, so it usually casts Envy by itself. Three casts are enough. KoLmafia lists 1643 in `canWalkFromChoice`, so a pending bells choice does not block the block's fights; only `smmdaily`'s preflight needs the walk-away.

## Findings

1. **Minor. Follow-up 8: the cap counter cannot express "fewer than three".** `smmCDConditions` accepts only exact `name=value` pairs joined by `&`, with no "or" and no "less than". A row with `count=0` stops applying after the first drop. Writing 0 "at its first use each day" is also too late: the route values the locket fight before any drop is counted, sees "", and ignores the model all day, so the first drop never happens. *Fix:* "A script-kept daily flag for each Choir food and drink, `true` while fewer than three have dropped today. Write it at run start (`smmDLRunStart`) before the route values anything. The model's condition tests the flag (or uses one row each for counts 0, 1 and 2)."

2. **Minor. Follow-up 10 and section 3.4: refused demons stay "missing".** If the locket refuses the demons, 3.4 records them as refused in the visit ledger. But `smmCMissing` counts every copyable non-boss monster the locket lacks, so `completion.fax` would go on offering the vibrating demon, and the sweep would go on counting all seven, after #615 closes. *Fix:* add to follow-up 10: "Keep the exclusion for good for any demon recorded as refused. Store that record where `smmCFaxCandidates` and the sweep can read it (a setting or data file, not only the ledger)."

3. **Nit. Follow-up 7: when `keepItem.12397` is set.** Follow-up 8 sets `smm.IR.keepItem.12397`, but the box may be opened by hand under follow-up 7 before that worker exists. The risk is small: the route holds back one copy, and the Choir cannot be traded. *Fix:* follow-up 7, after "open the box": "set `smm.IR.keepItem.12397` to 1."

## Not verified

- Whether a bells submit leaves the account in choice 1643. The command's test fixture shows a plain reply, which suggests it does not, so leaving the choice is harmless insurance.
- Whether `api.php` status sends `hellsbells` as seven bits on the live server. Only the test fixture shows it. A decimal value would trip the stop rule, which is the safe failure.
- The replacement rate, locket acceptance, whether the bells persist after removal, and whether OnlyFax lists the vibrating demon.
- The knife-faced demon's real damage, and whether the combat script's danger estimate aborts that fight.
