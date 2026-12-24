# Round 10: KoLmafia and ASH review

**Score: 9.7/10.** The slot itself (return, evening install, interrupted visits, visits by hand, Asdon load, Crimbo test) matches the code and is safe to build. One control in section 6.2 cannot work as written, because the scripts store Museum ranks by themselves. One step for the vibrating demon's fax can fail quietly.

## What I checked

I read the plan, sources, snapshot, dispositions and my seat's round 9 paper, then the workshed, daily-run, completion, route, Museum, spending and `dc` code, KoLUtils' fuel and ranking functions, and KoLmafia's `ChoiceControl.java`. I compared them with the stored ranks, daily Museum files and logs of 12-12 to 12-23.

**Confirmed**

- **Switch:** after one drive, today's switch wants 570 more turns, so 20 drives or 740 fuel, as section 1 says.
- **Return:** `smmDTRunStart` runs for every selector, but after the open-choice check. The plan's walk-away choices are needed, and KoLmafia allows leaving all three.
- **Halt:** `smm.daily.halt = garbo` stops after garbo and clears itself, so day A can be resumed.
- **Loaded Observantly turns:** neither the repository nor garbo changes a driving effect unless the Asdon is installed.
- **Pet rock:** hatchlings have a default keep of 0, so `keepItem.11703 = 1` is needed and works.
- **Round 9 dispositions:** rows 1, 3, 6 and 8 are done and right. Row 2 is done, but see finding 1.

## Findings

1. **Minor: "do not store new ranks" is not something Sacha can hold to (6.2, script settings, follow-up 1).** The plan relies on it to keep the spending step away from Polka Pop, velcro ore, cardboard ore and the Choir's equipment. None of these has a stored rank today, but three ordinary paths store one:
   - *The daily close:* `smmDTMuseumReport` fetches the rank of items whose case count rose that day, up to 10 (`museumVerifyLookups`). It made 9 or 10 such lookups on each of 12-19, 12-20, 12-21 and 12-23. Placing velcro or a Choir piece by hand after `day.open` qualifies.
   - *The route:* after each action, `smmMuseumRetainGains` looks up any displayable item gained that has no rank. Teflon ore got its rank this way on 12-21, right after a route fight. The train drops velcro and cardboard ore daily and Polka Pop on most days.
   - *`dc refresh`:* it covers every item in the case, never-checked ones first.

   Once a rank is stored, the step may buy toward the top ten and then first place plus 11, at up to the average price. By the plan's figures, first place costs about 2.3 million for velcro, 950,000 for cardboard and 490,000 for the ten Choir pieces. For Polka Pop it could buy toward the top ten (about 250 copies, 470,000) while Sacha sells his 791, and the route would put pulled copies in the case. Supply and the daily allowance limit this.

   *Fix:* replace the "do not store new ranks" bullet with: "Put Polka Pop, velcro ore, cardboard ore and the Choir's equipment on the #579 list too. The daily close, the route or `dc refresh` will store their ranks sooner or later." Take Polka Pop out of the exception in the bullet above it. Set `keepItem` for Polka Pop above the number held before pulling it, without the condition "if its rank is stored". Until #579 exists, either leave the velcro, cardboard and Choir placements waiting or accept some early purchases, and say which.

2. **Nit: a photocopy fetched by hand can be sent back unfought (6.3).** `completion.fax` is skipped when `completion.locket`, which normally runs earlier, has already added the day's two new monsters (`completionLocketDaily`, as on 12-18). It is also skipped in a KoLmafia without a window. Garbo then returns the photocopy for its own target.
   *Fix:* "fetch it, then run `smmdaily run completion.fax` from the KoLmafia window before the day's full run".

## Not verified

- Mechanics labelled untested; each has a check and a fallback.
- How soon a route fight will drop velcro, cardboard or Polka Pop.
- Mall supply at or under the average for the items in finding 1.
- Stock outside the case since 12-05, and costs taken from earlier papers.
