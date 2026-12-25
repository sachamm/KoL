# Amendment round 30: KoLmafia and ASH

**Score: 9.8 / 10.** I would approve after one minor fix. Both of round 29's KoLmafia dispositions are in the plan and hold against the code. The one remaining problem is that the new pause check in 3.4 *Where* accepts levels that do not do what the block needs.

## What I checked

KoLmafia main (02f3e33): `HellsBellChoirManager` and `HellsBellsCommand` have had no commits since 12-12. I reread both, plus `ChoiceControl` (1643 writes the bells from the form sent, parses `data-value` on the page, and is in `canWalkFromChoice`), `ApiRequest` (copies `hellsbells` unchecked), `FightRequest` (both demon counters; "warm light" and "too painful" logged, "already a photo" not), `RuntimeLibrary` (`hells_bells_demon_replacement` with one or two arguments; the one-argument form reads the setting, and `substring(0,4)` throws on anything shorter), `CampgroundRequest.workshedItems`, `monsters.txt`, `items.txt`, `defaults.txt` and `cup_of_13s.txt`. I also read garbo's `worksheds.ts`.

In this repository I checked origin/main (no new commits since the round 29 merge), `smmWorksheds.ash`, `smmUnrestricted.ash` line 8468, `smmDRun` and its hooks, `smmDLeaveKnownChoice`, `smmPreAdventure.ash`, `smmDCombatPrepare`, `smmDRequireActiveDay`, `smmSpendRestoreOwnedHP`, the Feel Envy gate in `smmConsult.ash`, the Sword seed (`smmIRGenerateSwordSeed`, `smmIRSimpleLoot`, `smmIRLoot`), `smmLocketRefusals.ash`, `smmCFaxFight`, `kSmmCPackages`, `smmOwnership.ash` (read-only) and `smmMuseumPause` with its `kSmmMuseumPauseDefaults`. I also read Tquilla's prefs, read-only.

| Claim | Plan | Mine |
|---|---|---|
| 16 workshed items; six from item 9104 on | yes | yes |
| `hellsbells familiar vibrating` sets 1001010; one demon name keeps the left bells | yes | yes |
| `smmWorkshedReady` decline stops `unrestricted` without the assert firing | yes | yes: `if (Ready()=="") assert(...)` |
| The hook's abort still clears `smm.daily.active`; `smmDTRunEnd` takes no game action | implied | yes |
| The Cup of 13s route cannot eat the box | not stated | yes: no Choir item has a tier |
| `smmOwnership.ash` only reads the box | implied | yes: it opens nothing |
| garbo never sets the bells | yes | yes: the Choir is only a plain `GarboWorkshed` |
| Abdominous and boozehound drops are `c30`; the case is `c0`; the overdressed drops are plain | yes | yes |
| State on 12-24 | boxed, defaults | bells `0000000`, counter 0, `_feelEnvyUsed` 0, KoLmafia r29557 |

## Findings

1. **Minor. Section 3.4 *Where*: "anything but `off` pauses" is wrong for this check.** In `smmMuseumPolicy.ash`, `smmMuseumPauseBlocksBuy` is false for `top10` and `all`. Under `top10` the portfolio still buys the gap to the top ten, which is two copies of each product (about 222,000 to 340,000) before the block has supplied the first. Under `all`, or a mistyped value (which counts as every level), deposits stop too. *Finish* then fails, because the route no longer places the copies past the hand-placed ones. Only a blank or `buy` gives what the block needs: no buying, with deposits allowed. *Fix:* replace the parenthesis with "(the effective level must be `buy`: blank, which uses #659's default, or `buy`; if it reads `top10`, `all` or anything else, clear it first)".

2. **Nit. Follow-up 8 leaves out the knife-faced demon's no +monster level rule.** Section 3.4 *Safety* says to wear no +monster level for that fight. Follow-up 10 cites the rule for the fight by hand. Follow-up 8's dress string and checks do not carry it. Monster level comes from effects and the mind-control device as well as gear, and it adds to the demon's defence. *Fix:* add to follow-up 8: "before the knife-faced fight, check that `monster_level_adjustment()` is 0 or less; if not, take off the +monster level gear for that fight or run `mcd 0`, or else stop and leave that demon for a fight by hand."

## Not verified

- Whether the page after `hellsbells` still shows choice 1643, and whether the live status always carries `hellsbells`. The plan's silencing handles both cases.
- Whether the locket takes the demons, whether Noob Cave gives only demons, whether the bells survive removal, and whether Choir steps work after the nightcap. These need the plan's live tests.
- Whether the maximizer accepts `-equip "I Voted!" sticker` with its quotation marks.
- KoLUtils' refuel and consult hooks beyond `preAdventureChecks`. I reread that function; nothing in it touches the Choir.
