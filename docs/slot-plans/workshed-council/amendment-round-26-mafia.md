# Amendment round 26: KoLmafia and ASH

**Score: 9.7 / 10.** I would approve after one minor fix. The KoLmafia claims hold and round 25's dispositions are in. But origin/main has moved: follow-up 10 is already merged (#652), and in one place it contradicts the plan.

## What I checked

From KoLmafia main (02f3e33, 12-24; the Choir files are unchanged since 12-12) I read `HellsBellsCommand`, choice 1643, the demon counters and Möbius priming in `FightRequest`, `getCanonicalName` and `defaults.txt` (every setting the plan names exists). In this repository I compared the branch with origin/main, 11 commits ahead (#590, #641, #648 merged), and read `smmLocketRefusals.ash`, the #648 changes to `smmCompletion.ash`, the #590 pause levels and `smmOwnership.ash`. I read Tquilla's prefs, the global prefs and the 12-24 and 12-25 sessions, all read-only.

| Claim | Plan | Mine |
|---|---|---|
| `_mobiusRingPrimed` exists; the ring primes on any fight and its noncombat comes 4 turns later | yes | yes: it primes only while the ring is worn, and the first delay is 4 |
| `-equip Möbius ring` parses | implied | yes (names are entity-encoded) |
| `hellsbells <demon>` keeps the left bells | implied | yes; `none` sets them to 0000, also the family |
| `relayRunsBeforeBattleScript` true | yes | yes (global prefs) |
| Box still unused, bells at default | yes | yes: `hellsBellChoirBells=0000000`, no Choir line in the 12-24 or 12-25 logs |
| Follow-up 10 still to build | yes | **no**: merged in #652 on 12-25 (#648 stays open for the writer) |

## Findings

1. **Minor. Sections 6.3 and 7, follow-ups 6 and 10: follow-up 10 has shipped, and the merged code goes against the plan for answers (b) and (d).** PR #652 added `smm.daily.completionLocketExclude`, not the example name `smm.completion.faxExclude`, and its description says "#628 can use this name". Its default is the seven demons. But the setting's help text and the `completion.read` row both say "set it to none under answers (b) and (d)". Round 24's disposition 2 says the opposite: under (b) and (d), the overdressed, abdominous and boozehound demons stay excluded until each is fought as 6.3 says. Otherwise `completion.fax` (`smmCFaxFight` puts on only the locket) could fax one without item drop, Feel Envy or the Sword check, once OnlyFax lists it. Follow-up 6 also says the exclusion reads `smm.completion.choirBox`. The merged exclusion does not read it. On top of that, 6.3 and section 7 still say "until follow-up 10 adds an exclusion", although the exclusion is now on by default. *Fix:* in 6.3 and section 7, replace "until follow-up 10 adds … answer no" with "`smm.daily.completionLocketExclude` (#652) holds the seven demons by default, so `completion.fax` and `ask.fax` leave them alone". In follow-up 10, write "Done in #652 as `smm.daily.completionLocketExclude`; the refusal list and its reader as `smm.completion.locketRefused` (`smmLocketRefusals.ash`). Left on #648: the help text and the `completion.read` row say 'under (b) and (d), set it to `overdressed demon|abdominous demon|boozehound demon` until each is fought as 6.3 says, then none', or the default reads `smm.completion.choirBox` (the three for `keep` or `sell`, otherwise the seven)." In follow-up 6, drop "and follow-up 10's exclusion both read", unless that default is built. In 6.3, "clear its exclusion" becomes "take the vibrating demon off `smm.daily.completionLocketExclude`".

2. **Nit. Sections 2.1 and 6.2: #590 and #641 have merged.** Section 6.2 still says "#590 will add a level that also stops deposits". `smm.IR.museumPause.<id>=all` now exists (33dc9eec), and `buy` works as before. Section 2.1 says "#641 adds this check". It is merged (5854803f), and its box map already lists `boxed Hell's Bell Choir` as read-only. The branch is also 11 commits behind origin/main, so a two-dot diff shows main's script changes as deletions. *Fix:* "#590 (merged 12-24) adds `all` and `top10`; `buy` plus `keepItem` stays the plan's choice", and "#641 (merged) reports this in `completion.read`". Rebase onto origin/main before the PR.

3. **Nit. Section 4.1: the armed-morning exception is missing.** Round 25's disposition 4 says 4.1 got the exception. It is only in 4.3 (line 252) and follow-up 9. Section 4.1 still says the hook silences the Choir "whenever the Choir is installed at run start, whether or not today's change is used". *Fix:* after that sentence in 4.1, add "except on an armed block morning (`smm.workshed.choirMorning` is today and `_hellsBellChoirDemonsDefeated` is 0), when the hook stops the run before the first task and changes nothing (follow-up 9)".

## Not verified

- Whether the page after `hellsbells` still shows choice 1643, and whether the status always carries `hellsbells`.
- Whether the locket takes the demons, whether Noob Cave gives only demons, whether the bells survive removal, and whether Choir steps work after the nightcap. These need the live tests the plan names.
- Whether the Möbius noncombat needs the ring worn. If it does, the `_mobiusRingPrimed` check is redundant but harmless.
