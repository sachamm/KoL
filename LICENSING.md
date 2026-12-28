# Licensing and attribution

The README's existing CC BY 4.0 statement applies to contributions that their
rights holders can license on those terms. It is not a grant of rights in
third-party material. No existing public license grant is revoked or replaced
by this clarification.

## Existing license declarations

- Repository default: [CC BY 4.0](LICENSES/CC-BY-4.0.txt), as already stated in
  the README. Retain author attribution, source references, and change notices
  required by that license.
- `scripts/dc.ash` carries its own help-text notice: CC BY-SA version 4.0 or any
  later version. That file-specific declaration is preserved; the complete
  [CC BY-SA 4.0 text](LICENSES/CC-BY-SA-4.0.txt) is included here. Do not describe
  the whole repository as uniformly CC BY without this exception.

Sacha Mallais (TQuilla) is identified as the repository author. Existing file
credits remain in place. This document does not assign other contributors'
copyrights or resolve conflicting historical grants.

## External sources requiring further clearance

| File                        | Existing source credit                                                                                   | Status                                                                                                                                    |
| --------------------------- | -------------------------------------------------------------------------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------- |
| `scripts/smmHallo.ash`      | `tricktreat.ash` by guyy                                                                                 | Applicable source version and reuse terms still need confirmation.                                                                        |

`scripts/endGameSummary.js` (an empty stub that loaded jQuery from a remote
URL) was removed on 2026-12-10, so its starter-repository credit no longer
applies.

## Ported code

`scripts/smmDietOptimizer.ash` is an ASH port of tehtmi's
[lethe.xyz calculator](https://www.lethe.xyz/kol/diets.php), which also credits
Eleron/houeland. It replaces `scripts/diet.js` (removed 2026-11-25), which
carried the same code in JavaScript. The credit stays in the file and in
[docs/diet.md](docs/diet.md). The rest of the diet (`smmDiet.ash`, `diet.ash`)
is the repository's own.

## Separately installed dependencies

- [Voting-Booth](https://github.com/Ezandora/Voting-Booth) and
  [Bastille](https://github.com/Ezandora/Bastille) are installed separately through
  `dependencies.txt`. Their upstream LICENSE files use the Unlicense.
- [KoLmafia](https://github.com/kolmafia/kolmafia) is a separate runtime under
  BSD 3-Clause. Its license does not automatically apply to independent scripts.
  Retain its required notices if incorporating protected code or data.
- Other imports, including `smmUtils.ash`, `smmResourcePlanner.ash`, and
  `zlib.ash`, require their own source and license records.

Game names, text, and any independently protected data remain subject to their
owners' rights. An attribution or import statement is a provenance lead, not a
blanket permission grant. This document records known terms and open questions;
it does not certify all repository content for redistribution.

## KoLmafia recipe data

[KoLmafia r29564](https://github.com/kolmafia/kolmafia/tree/4647b358) supplies
the item and concoction records transformed by `tools/generate-craft-data.cjs`
into `data/smmFreeCraftingMethods.txt`, `data/smmCraftYields.txt`,
`data/smmCraftRecipes.txt` and `data/smmCraftZero.txt`. Retain the [BSD 3-Clause notice](LICENSES/BSD-3-Clause-KoLmafia.txt)
with these tables.
