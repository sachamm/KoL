#!/usr/bin/env bash
# Offline tests for smmDaily (scripts/smmdaily.ash and scripts/smmDaily*.ash).
#
#   tests/smmdaily-tests.sh
#
# Runs a logged-out, headless KoLmafia in a throwaway directory. Nothing logs
# in and nothing is sent to the game. The first run downloads KoLmafia and
# clones the scripts this repository imports; later runs reuse them.
#
#   SMM_TEST_RUNTIME   where the throwaway KoLmafia lives (default tests/.runtime)
#   SMM_KOLUTILS       an existing KoLUtils checkout to use instead of cloning
#
# Needs java 21+, git, curl and unzip.

set -uo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
RUNTIME="${SMM_TEST_RUNTIME:-$REPO/tests/.runtime}"
REVISION=29462
JAR="$RUNTIME/KoLmafia-$REVISION.jar"
failures=0

fail() { echo "FAIL: $*"; failures=$((failures + 1)); }
pass() { echo "ok: $*"; }

# --- the runtime -------------------------------------------------------------

mkdir -p "$RUNTIME/scripts" "$RUNTIME/data" "$RUNTIME/relay" "$RUNTIME/ext"
# The same checksum CI checks (.github/workflows/ci.yml), on every run. A
# download goes to a .part file and is moved into place only once it matches.
JAR_SHA="$(sed -nE "s/.*echo \"([0-9a-f]{64})  .*KoLmafia-$REVISION\.jar.*/\1/p" "$REPO/.github/workflows/ci.yml" | head -1)"
[ -n "$JAR_SHA" ] || { echo "No KoLmafia r$REVISION checksum in .github/workflows/ci.yml."; exit 2; }
if command -v sha256sum >/dev/null; then sha256() { sha256sum < "$1" | cut -d' ' -f1; }
elif command -v shasum >/dev/null; then sha256() { shasum -a 256 < "$1" | cut -d' ' -f1; }
else echo "Needs sha256sum or shasum to check KoLmafia."; exit 2; fi
if [ ! -f "$JAR" ]; then
	echo "Downloading KoLmafia r$REVISION..."
	curl -fsSL --retry 3 --retry-connrefused -o "$JAR.part" "https://github.com/kolmafia/kolmafia/releases/download/r$REVISION/KoLmafia-$REVISION.jar" \
		|| { rm -f "$JAR.part"; echo "Could not download KoLmafia r$REVISION."; exit 2; }
	[ "$(sha256 "$JAR.part")" = "$JAR_SHA" ] \
		|| { rm -f "$JAR.part"; echo "The KoLmafia r$REVISION download does not match its CI checksum."; exit 2; }
	mv "$JAR.part" "$JAR"
fi
[ "$(sha256 "$JAR")" = "$JAR_SHA" ] \
	|| { echo "KoLmafia r$REVISION does not match its CI checksum; delete $JAR to download it again."; exit 2; }

# The commit CI pins for a dependency (.github/workflows/ci.yml), so a local
# run tests against the same code as CI rather than whatever was cloned first.
pin() { sed -nE "s|.*ext/$1\" checkout --quiet --detach ([0-9a-f]{40}).*|\1|p" "$REPO/.github/workflows/ci.yml" | head -1; }
fetch() { # fetch <directory> <url> [branch]
	local dir="$RUNTIME/ext/$1" want; want="$(pin "$1")"
	if [ ! -d "$dir" ]; then
		git clone --quiet --depth 1 ${3:+--branch "$3"} "$2" "$dir" || { echo "Could not clone $2."; exit 2; }
	fi
	[ -n "$want" ] || { echo "No CI pin for $1 in .github/workflows/ci.yml."; exit 2; }
	[ "$(git -C "$dir" rev-parse HEAD)" = "$want" ] && return 0
	{ git -C "$dir" fetch --quiet --depth 1 origin "$want" && git -C "$dir" checkout --quiet --detach "$want"; } \
		|| { echo "Could not check out $1 at its CI pin $want."; exit 2; }
}
KOLUTILS="${SMM_KOLUTILS:-$RUNTIME/ext/KoLUtils}"
[ -n "${SMM_KOLUTILS:-}" ] || fetch KoLUtils https://github.com/sachamm/KoLUtils.git
fetch Voting-Booth https://github.com/Ezandora/Voting-Booth.git
fetch Bastille https://github.com/Ezandora/Bastille.git Release
fetch Choice-Override https://github.com/Ezandora/Choice-Override.git Release

# Copies, not links: a JavaScript test that loads an ASH file through a link
# fails with "Module not found" on Linux. Each run starts from an empty folder
# and copies afresh, so edits show and a deleted script cannot linger.
find "${RUNTIME:?}/scripts" -maxdepth 1 -type f -delete
for f in "$REPO"/scripts/* "$REPO"/tests/ash/*.ash "$REPO"/tests/ash/*.js "$KOLUTILS"/scripts/*.ash \
	"$RUNTIME/ext/Voting-Booth/Release/scripts/VotingBooth.ash" "$RUNTIME/ext/Bastille/scripts/bastille.ash"; do
	[ -f "$f" ] || continue
	rm -f "$RUNTIME/scripts/$(basename "$f")"
	cp "$f" "$RUNTIME/scripts/"
done
ln -sf "$RUNTIME"/ext/Bastille/relay/* "$RUNTIME/relay/"
ln -sf "$RUNTIME"/ext/Choice-Override/relay/* "$RUNTIME/relay/"
ln -sf "$RUNTIME"/ext/Bastille/data/* "$RUNTIME/data/"
# Copies, so a test that writes a data file can't write through a link into
# the working tree.
for f in "$REPO"/data/*; do rm -f "$RUNTIME/data/$(basename "$f")"; cp -R "$f" "$RUNTIME/data/"; done

# Native user preferences are unavailable logged out. Compile the production
# redirect mood helpers against the fixture's fake mood API instead.
{ printf 'import <smmRedirectMoodFake.ash>\n'
  sed -n '/^void saveRedirectMood()/,/^}/p' "$REPO/scripts/smmAutomation.ash"
  sed -n '/^void restoreRedirectMood()/,/^}/p' "$REPO/scripts/smmAutomation.ash"
} > "$RUNTIME/scripts/smmRedirectMoodUnderTest.ash"

mafia() { # mafia <gCLI command>...   The empty first line answers the login prompt.
	# SMM_TZ=<zone> runs KoLmafia in that time zone.
	( cd "$RUNTIME" && { printf '\n'; printf '%s\n' "$@"; printf 'exit\n'; } \
		| java ${SMM_TZ:+-Duser.timezone=$SMM_TZ} -Djava.awt.headless=true -DuseCWDasROOT=true -jar "$JAR" --CLI 2>&1 )
}

mafia_file() { # Match the production --CLI command-file abort semantics.
 local fixture="zz_smmdaily_refusal_test.txt"
 printf '%s\n' "$@" exit > "$RUNTIME/scripts/$fixture"
 ( cd "$RUNTIME" && printf '\n' | java -Djava.awt.headless=true -DuseCWDasROOT=true -jar "$JAR" --CLI "$fixture" 2>&1 )
 rm -f "$RUNTIME/scripts/$fixture"
}

# --- 1. everything compiles --------------------------------------------------

for entry in smmdaily.ash smmDailyMetrics.ash GodLobster.ash apriling.ash pr.ash smmHallo.ash fr.ash gbc.ash smmRecovery.ash smmUnrestricted.ash dc.ash targets.ash iotmroute.ash diet.ash smmConsult.ash resources.ash; do
 out="$(mafia "verify $entry")"
 if grep -q "Script verification complete" <<<"$out"; then pass "$entry and everything it imports compiles"
 else fail "$entry does not compile"; tail -15 <<<"$out"; exit 1; fi
done


# Exercise the configured hook's production main with a native destination and
# no daily run or wrapper context. Stub the game actions while logged out.
{
 cat <<'ASH'
string [string] hookPrefs;
string fixtureProperty(string name) { return hookPrefs[name]; }
boolean checked;
void smmDPrepareMonster(monster foe, int mp) { if (checked && foe == $monster[Moleman] && mp == 12) print("PASS known item hook"); }
void smmDRequireActiveDay() {}
void preAdventureChecks() { checked = true; }
void smmDCombatPrepare(location loc) {
 if (checked && loc == $location[The Daily Dungeon]) print("PASS native adventure hook");
}
ASH
 sed -n '/^void main()/,$p' "$REPO/scripts/smmPreAdventure.ash" | sed -e 's/void main()/void runHook()/' -e 's/get_property(/fixtureProperty(/g'
 cat <<'ASH'
void main() {
 hookPrefs["nextAdventure"] = "The Daily Dungeon";
 runHook();
 checked = false;
 hookPrefs["smm.nativeItemFoe"] = $monster[Moleman].to_int().to_string();
 hookPrefs["smm.nativeItemMP"] = "12";
 runHook();
}
ASH
} > "$RUNTIME/scripts/zz_smmPlainAdventure.ash"
out="$(mafia "call zz_smmPlainAdventure.ash")"
if grep -q "^PASS known item hook" <<<"$out"; then pass "known item overrides a stale native zone"; else fail "item hook lost its fight context"; fi
if grep -q "^PASS native adventure hook" <<<"$out"; then pass "plain native adventures prepare outside smmdaily"
else fail "native adventure hook skipped preparation"; fi

# A setup or post-combat call to a legacy top-up bypasses encounter-specific HP.
if grep -nE '\b(healIfRequired|healAndRemoveDebuffs|healToMax)(WithMPRestore)?\(' "$REPO"/scripts/*.ash; then
 fail "a run script requests a legacy HP top-up"
else pass "run scripts use encounter-specific HP targets"; fi

# --- preference names ---------------------------------------------------------
# Every KoLmafia preference a script reads or writes must exist in this
# KoLmafia's defaults.txt. A misspelt name reads "" forever or writes a value
# nothing reads (mokeyPointMonster, _isOysterDay, holidayMultitaskingCharges
# and choiceAdventur312 did, 2026-12-10). Exempt: names starting smm or _smm,
# garbo's own, the per-choice choiceAdventureN settings, settings Sacha sets
# by hand (user_props) and older script-owned names (script_props).
user_props="dressupGlobalTweakString freecandy_treatOutfit"
script_props="gingerPhotoTaken gotSugarRaygun _fantasyRealmDone _floundryFishingSpots" # gbc.ash, fr.ash and smmUtils.ash keep these
newer_props="_chickenVaporUsed" # KoLmafia's, newer than the pinned jar (Crimbo 2026, PR #4039)
prop_sources=("$REPO"/scripts/*.ash "$REPO"/scripts/*.js "$KOLUTILS"/scripts/*.ash)
prop_names() { # prop_names <regex>: the quoted name in each match
	grep -hv '^[[:space:]]*//' "${prop_sources[@]}" | grep -oE "$1" | sed -E 's/^[^"]*"([^"]+)".*$/\1/' | sort -u
}
known_props="$( { unzip -p "$JAR" data/defaults.txt | awk -F'\t' 'NF>1{print $2}'; tr ' ' '\n' <<<"$user_props $script_props $newer_props"; } | sort -u)"
used_props="$( { prop_names '(^|[^.A-Za-z_])(set_property|setProperty|remove_property|removeProperty)\("[A-Za-z_][A-Za-z0-9_.]*"[[:space:]]*[,)]'
	prop_names '((^|[^.A-Za-z_])(get_property|getProperty|property_exists|propertyExists|smmDGet|smmDSet)\("[A-Za-z_][A-Za-z0-9_.]*"[[:space:]]*[,)]|"[A-Za-z_][A-Za-z0-9_.]*"\.(get_property|set_property)\()'
	# JavaScript's kolmafia.getProperty("…") and ASH name constants (string kFooKey = "…")
	prop_names '\.(getProperty|setProperty|removeProperty)\("[A-Za-z_][A-Za-z0-9_.]*"[[:space:]]*[,)]'
	prop_names 'string[[:space:]]+k[A-Za-z0-9_]*Key[[:space:]]*=[[:space:]]*"[A-Za-z_][A-Za-z0-9_.]*"'; } | sort -u)"
unknown_props="$(comm -23 <(printf '%s\n' "$used_props") <(printf '%s\n' "$known_props") \
	| grep -vE '^(_?smm|_?garbo|choiceAdventure[0-9]+$)' || true)"
# Names built at run time ("raveCombo" + n): the literal start must begin at
# least one known name ("_" alone is too short to check).
prefix_props="$(grep -hv '^[[:space:]]*//' "${prop_sources[@]}" \
	| grep -oE '(get_property|set_property|getProperty|setProperty|remove_property|removeProperty)\("[A-Za-z_][A-Za-z0-9_.]*"[[:space:]]*\+' \
	| sed -E 's/^[^"]*"([^"]+)".*$/\1/' | grep -vE '^(_|_?smm.*|_?garbo.*)$' | sort -u)"
for p in $prefix_props; do
	grep -q "^$(sed 's/[.]/\\./g' <<<"$p")" <<<"$known_props" || unknown_props+="${unknown_props:+ }$p*"
done
if [ -z "$unknown_props" ]; then pass "every preference the scripts read or write exists in KoLmafia r$REVISION or is listed ($(wc -l <<<"$used_props") names)"
else fail "preferences that are neither KoLmafia's nor listed: $(tr '\n' ' ' <<<"$unknown_props")"; fi

# --- 2. the ASH tests --------------------------------------------------------

for t in smmConfirmTest smmDcTransferTest smmRecoveryTest smmFundedPlanTest smmMayamTest smmMuseumValuesTest smmConditionalDropsTest smmForcedNcValuesTest smmDailyRealmsTest smmIotmPeridotTest smmIotmClubTest smmIotmBodyBudgetTest smmBackupCameraTest smmIotmShopGearTest smmIotmCupidTest smmIotmCatalogueTest smmIotmPhotoTest smmIotmMoreTest smmDailyBuffsTest smmPrismDayTest smmBastyTest smmIotmKiwiTest smmDailyCyberTest smmMpEconomyTest smmPirateRealmTest smmGbcTest smmConsultEconomyTest smmIotmLeavesTest smmDailyCoreTest smmDailyGateTest smmDailyFenceTest smmDailyIncomeTest smmDailyMetricsTest smmDailyBuyGuardTest smmDailyGarboLimitsTest smmDailyGarboTest smmDailyGarboAccessTest smmDailyGarboRoutesTest smmDailyGarboGardenTest smmDailyGarboSandwormTest smmDailyGarboRetrieveTest smmDailyGarboConsumeTest smmDailyGarboMenuTest smmDailyGarboCraftTest smmDailyGarboPhasesTest smmDailyGarboDietTest smmDailyOutcomesTest smmDailyDebuffTest smmDailyForcesTest smmDailyRouteLiquidityTest smmDailyMuseumOrderTest smmDailyBreakfastTest smmDailyMappingTest smmDailyHealingTest smmDressupTest smmDietTest smmDailyReviewTest smmNpcResaleTest smmCompletionTest smmTargetsTest smmUtilsMpTest smmNepTest smmFrTest smmSeaFamilyTest smmPricegunTest smmSwordLeftoverTest smmAuditCalibrationTest smmDailyHalloweenTest smmDailyCrimboTest; do
	out="$(mafia "$t")"
	verdict="^[[:space:]]*(>[[:space:]]*)?PASS $t:"
	if grep -Eq "$verdict" <<<"$out"; then pass "$(grep -E "$verdict" <<<"$out" | sed 's/^[[:space:]>]*//')"

	else
		fail "$t"
		grep "FAIL\|Expected\|undefined\|aborted\|not an integer" <<<"$out" | head -40
		# no verdict at all means KoLmafia itself did not get through the script: show where it stopped
		grep -q "FAIL" <<<"$out" || { echo "  last lines of KoLmafia's output:"; tail -15 <<<"$out" | sed 's/^/  /'; }
	fi
done

# The day-key tests again far from UTC (+1245/+1345, a quarter-hour zone):
# KoL's day must not follow the computer's date. The offset KoLmafia reports
# proves the zone took effect.
for t in smmDailyCoreTest smmPricegunTest; do
	out="$(SMM_TZ=Pacific/Chatham mafia 'ash print("SMM_TZ " + now_to_string("Z"))' "$t")"
	if grep -Eq '^[[:space:]]*(>[[:space:]]*)?SMM_TZ \+1[23]45' <<<"$out" && grep -Eq "^[[:space:]]*(>[[:space:]]*)?PASS $t:" <<<"$out"; then pass "$t passes in Pacific/Chatham too"
	else fail "$t in Pacific/Chatham"; grep "SMM_TZ\|FAIL" <<<"$out" | head -10; fi
done

# Every test file runs here unless it is listed with its reason. A new test
# that nobody adds to the list above fails this check instead of never running.
optional_tests="smmDailyStockConsistencyTest smmDailyGarboLoadTest" # need a login / an installed garbo bundle
unrun=""
for f in "$REPO"/tests/ash/*Test.ash "$REPO"/tests/ash/*Test.js; do
	name="$(basename "${f%.*}")"
	grep -qw "$name" <<<"$optional_tests" && continue
	# Run means listed in the loop above or launched by a mafia call below,
	# not merely named in a comment.
	grep -Eq "^for t in (.*[[:space:]])?$name[[:space:];]|mafia(_file)? [\"'](try; )?$name[ \"']" "$REPO/tests/smmdaily-tests.sh" || unrun+="$name "
done
if [ -z "$unrun" ]; then pass "every test file in tests/ash runs here or is listed as optional"
else fail "test files that never run: $unrun"; fi

# The expected abort proves intent must reach disk before a task can act.
out="$(mafia "smmDailyGarbo -10")"
if grep -q 'guarded garbo requires a logged-in active daily run' <<<"$out"; then pass "guarded garbo refuses a logged-out or inactive run before loading its worker"
else fail "guarded garbo did not refuse the inactive run"; tail -12 <<<"$out"; fi

out="$(mafia "smmDailyGarboAbortTest")"
if grep -q 'SMM_RETRIEVAL_FIXTURE_ABORT' <<<"$out" && grep -q 'SMM_RETRIEVAL_FIXTURE_FENCED true' <<<"$out" && grep -q 'SMM_RETRIEVAL_FIXTURE_RESTORED true' <<<"$out" && ! grep -qE 'UNSAFE_(RETRIEVAL|BUY)_EXECUTED' <<<"$out"; then pass "real ASH abort restores fixture retrieval settings before any transfer"
else fail "retrieval ASH abort did not restore settings safely"; tail -12 <<<"$out"; fi

out="$(mafia "smmDailyGarboAbortTest craft")"
if grep -q 'SMM_RETRIEVAL_FIXTURE_ABORT' <<<"$out" && grep -q 'SMM_CRAFT_FIXTURE_FENCED true' <<<"$out" && grep -q 'SMM_CRAFT_FIXTURE_RESTORED true' <<<"$out" && ! grep -qE 'UNSAFE_(CRAFT|BUY)_EXECUTED' <<<"$out"; then pass "real ASH abort restores all nine crafting settings before any action"
else fail "crafting ASH abort did not restore settings safely"; tail -12 <<<"$out"; fi

out="$(mafia_file 'try; smmDailyGarboAbortTest craft' 'else; ash print("SMM_DAILY_COMMAND_FAILED");' 'ash print("SMM_ABORT_FILE_CONTINUED");' 'try; ash print("SMM_SUCCESS_FIXTURE");' 'else; ash print("UNSAFE_FALSE_FAILURE_MARKER");')"
if grep -q 'SMM_RETRIEVAL_FIXTURE_ABORT' <<<"$out" && grep -q '^SMM_DAILY_COMMAND_FAILED' <<<"$out" && grep -q '^SMM_ABORT_FILE_CONTINUED' <<<"$out" && grep -q '^SMM_SUCCESS_FIXTURE' <<<"$out" && ! grep -q 'UNSAFE_FALSE_FAILURE_MARKER' <<<"$out"; then pass "command-file hard abort records failure and continues to final audit/exit without false failure on success"
else fail "production command-file abort protocol did not preserve final reporting"; tail -16 <<<"$out"; fi

out="$(mafia "smmDailyJournalFailureTest")"
if grep -q "could not write the journal" <<<"$out" && grep -q "SMM_DAILY_HALT_INVARIANT" <<<"$out" && ! grep -qE "UNSAFE_(TASK|HOOK)_EXECUTED" <<<"$out"; then pass "journal failure stops before the task action"
else fail "journal failure did not prevent the task action"; fi

out="$(mafia "smmDailyJournalGapTest")"
if grep -q "journal gap requires reconciliation" <<<"$out" && ! grep -qE "UNSAFE_(TASK|HOOK)_EXECUTED" <<<"$out"; then pass "unrecoverable journal gap stops before any task or recovery hook"
else fail "journal gap did not prevent the task action"; fi

# Simulated day changes must stop before another worker or checkpoint.
for scenario in start before body active journal checkpoint; do
 out="$(mafia "smmDailyRolloverTest $scenario")"
 workers=0
 [ "$scenario" != body ] || workers=1
 if grep -q 'game day changed; no further task action' <<<"$out" && grep -q "use 'smmdaily reset' to clear its stale run lock before manual adventuring" <<<"$out" && grep -q "ROLLOVER_STATE workers=$workers ended=0 wrongDay=0 done= museum=0" <<<"$out" && ! grep -q UNSAFE_NEXT_EXECUTED <<<"$out"; then
  pass "rollover $scenario stops without new-day completion or charges"
 else fail "rollover $scenario did not stop safely"; tail -12 <<<"$out"; fi
done

for scenario in abort epoch; do
 expected='FORCED_LAUNCH_FIXTURE_ABORT'
 [ "$scenario" != epoch ] || expected='game day changed; no further task action'
 out="$(mafia "smmDailyForcesFailureTest $scenario")"
 if grep -q "$expected" <<<"$out" && grep -q 'FORCED_LAUNCH_CLEANUP flag=false launches=1' <<<"$out" && ! grep -q 'UNSAFE_FORCE_TARGET_EXECUTED' <<<"$out"; then pass "forced launch $scenario clears its flag without dispatching a target"
 else fail "forced launch $scenario cleanup failed"; tail -12 <<<"$out"; fi
done

# Persistent fencing fails closed before another game move. The garbo case
# also verifies its settings are restored despite an abort during fencing.
for scenario in write garbo pending ambiguous corrupt conflict; do
 case "$scenario" in
  write|garbo) expected="could not write the fence record"; moves=0 ;;
  pending) expected="pending fence transfer"; moves=0 ;;
  ambiguous) expected="ambiguous pending fence transfer"; moves=1 ;;
  corrupt) expected="unreadable fence records"; moves=0 ;;
  conflict) expected="conflicting fence records"; moves=0 ;;
 esac
 out="$(mafia "smmDailyFenceFailureTest $scenario")"
 if grep -q "$expected" <<<"$out" && grep -q "FENCE_TEST_MOVES $moves" <<<"$out" && grep -q "FENCE_TEST_HALT INVARIANT" <<<"$out" && ! grep -qE 'UNSAFE_(TASK|GARBO)_EXECUTED' <<<"$out"; then
  if [ "$scenario" != garbo ] || grep -q 'FENCE_TEST_RESTORED true fixture-original' <<<"$out"; then pass "fence $scenario fails closed with correct cleanup"
  else fail "garbo settings not restored on fence abort"; fi
 else fail "fence $scenario did not stop safely"; tail -12 <<<"$out"; fi
done

# An operator halt on a task that aborts outright is recorded as HALT, so the
# runner's bounded resume leaves the account stopped (#269).
out="$(mafia "smmDailyHaltAbortTest")"
if grep -q 'halt-abort fixture' <<<"$out" && grep -q 'HALT_ABORT_KIND HALT' <<<"$out" && grep -q 'HALT_ABORT_SETTING \[\]' <<<"$out" && ! grep -q 'UNSAFE_TASK_EXECUTED' <<<"$out"; then pass "an operator halt on an aborting task records HALT and is consumed"
else fail "operator halt on an aborting task"; tail -12 <<<"$out"; fi

# --- 3. the plan prints logged out, start to finish --------------------------

out="$(mafia 'smmRedirectMoodTest normal')"
if grep -q 'PASS smmRedirectMoodTest:' <<<"$out"; then pass "$(grep 'PASS smmRedirectMoodTest:' <<<"$out")"
else fail "smmRedirectMoodTest"; tail -12 <<<"$out"; fi
out="$(mafia 'smmRedirectMoodTest abort')"
if grep -q 'REDIRECT_MOOD_EXPECTED_ABORT' <<<"$out" && grep -q 'REDIRECT_MOOD_ABORT_RESTORED true' <<<"$out"; then pass "an ASH abort restores the original redirect mood and removes the backup"
else fail "redirect mood abort cleanup"; tail -12 <<<"$out"; fi
redirect_cleanup="$(sed -n '/^string redirectAdventureHelper(/,/^}/p' "$REPO/scripts/smmAutomation.ash" | sed -n '/} finally {/,/postAdventure();/p')"
if grep -q 'restoreRedirectMood();' <<<"$redirect_cleanup"; then pass "redirectAdventureHelper restores the mood in finally before abort-prone postAdventure and goal checks"
else fail "redirectAdventureHelper does not restore the mood before postAdventure"; fi

out="$(mafia "smmdaily plan")"
if grep -q "Phase 0: preflight" <<<"$out" && grep -q "close.report" <<<"$out"; then pass "smmdaily plan lists the whole day"
else fail "smmdaily plan did not list the whole day"; tail -20 <<<"$out"; fi

# --- the Crimbo 2026 session-log extractor (tools/crimbo26_extract.py) ------

if command -v python3 >/dev/null; then
	out="$(python3 -I "$REPO/tools/crimbo26_extract.py" "$REPO/tests/fixtures/crimbo26-session-sample.txt" --summary --rooms "$REPO/data/smm-crimbo26-rooms.txt" 2>&1)"
	rows="$(python3 -I "$REPO/tools/crimbo26_extract.py" "$REPO/tests/fixtures/crimbo26-session-sample.txt" 2>&1)"
	if grep -qx $'Edifice\t3\t1\t0.200' <<<"$out" && grep -qx $'fights\t3\tveins\t1\tpickaxes\t1' <<<"$out" \
		&& grep -q $'^2\tvein\t272,-331\tThe Scary Torture Undercroft\tUndercroft\t\tHell diamond:3\t0$' <<<"$rows" \
		&& grep -q $'\tmound\t269,-332\t' <<<"$rows" && ! grep -q 'Barf Mountain\|lucky gold ring' <<<"$rows"; then
		pass "crimbo26_extract.py reads labyrinth fights, veins and pickaxes from a session log"
	else fail "crimbo26_extract.py: $out"; fi
else echo "skip: no python3 for crimbo26_extract.py"; fi

# --- 4. no prompts in the new code -------------------------------------------

NEW="$REPO/scripts/smmdaily.ash $REPO/scripts/smmDailyCore.ash $REPO/scripts/smmDailyGate.ash $REPO/scripts/smmDailyFence.ash $REPO/scripts/smmDailyIncome.ash $REPO/scripts/smmDailyMetrics.ash $REPO/scripts/smmDailyTasks.ash $REPO/scripts/smmDailyCyber.ash $REPO/scripts/smmDailyHalloween.ash $REPO/scripts/smmDailyCrimbo.ash $REPO/scripts/smmDailyCrimboLabyrinth.ash $REPO/scripts/smmDailyLegacy.ash $REPO/scripts/smmDailyRealms.ash $REPO/scripts/smmDailyNew.ash $REPO/scripts/smmCompletion.ash $REPO/scripts/smmHeartstone.ash"
# One exception, asked for by Sacha on 2026-12-09: completion.fax may ask
# whether to ask the clan about a fax change, with a one-minute timeout whose
# default is "no", so an unattended run is never held and never says yes.
if grep -n "user_confirm\|user_prompt\|user_notify" $NEW | grep -v "smmCompletion.ash:[0-9]*:.*user_confirm(prompt, 60000, false)"; then fail "the engine must never ask a question"
else pass "no user_prompt or user_notify, and only a user_confirm that times out to no, in the smmDaily files"; fi

# Every active user_confirm call across scripts/ must go through smmConfirm or
# smmCFaxAsk (#260), so headless runs are never held by a console prompt.
active_confirm="$(grep -n "user_confirm" "$REPO"/scripts/*.ash | grep -v ':[0-9]*:[[:space:]]*//' || true)"
unexpected_confirm="$(printf '%s\n' "$active_confirm" | grep -v '^$' | grep -vE '/smmConfirm\.ash:[0-9]+:.*return user_confirm\(prompt, 60000, defaultAnswer\);|/smmCompletion\.ash:[0-9]+:.*boolean yes = user_confirm\(prompt, 60000, false\);' || true)"
confirm_total="$(printf '%s\n' "$active_confirm" | grep -c 'user_confirm' || true)"
confirm_in_fn="$(sed -n '/^boolean smmConfirm(/,/^}/p' "$REPO/scripts/smmConfirm.ash" | grep -c 'return user_confirm(prompt, 60000, defaultAnswer);' || true)"
fax_in_fn="$(sed -n '/^void smmCFaxAsk(/,/^}/p' "$REPO/scripts/smmCompletion.ash" | grep -c 'boolean yes = user_confirm(prompt, 60000, false);' || true)"
if [ -n "$unexpected_confirm" ] || [ "$confirm_total" -ne 2 ] || [ "$confirm_in_fn" -ne 1 ] || [ "$fax_in_fn" -ne 1 ]; then
	fail "direct user_confirm call outside smmConfirm and smmCFaxAsk (total=$confirm_total, smmConfirm=$confirm_in_fn, smmCFaxAsk=$fax_in_fn)"
	[ -n "$unexpected_confirm" ] && printf '%s\n' "$unexpected_confirm"
else
	pass "all active user_confirm calls in scripts/ go through smmConfirm or smmCFaxAsk"
fi

# Free rests refill Cinch on the Cincho de Mayo (60 Cinch forces a noncombat),
# so the new code must never spend one, least of all for MP.
if grep -n '"camp rest\|"rest free\|"rest"\|CampgroundRequest\|campground.php' $NEW; then fail "the smmDaily files must not rest: free rests are kept for Cinch"
else pass "the smmDaily files never spend a free rest"; fi

# Bullseye moved from doItemsAndBuffs to smmConsultClosingMacro in
# customScriptWithDefaultKillHelperBottom (#271); ensure no other caller
# invokes doItemsAndBuffs directly and silently drops Bullseye.
do_items_callers="$(grep -n 'doItemsAndBuffs(' "$REPO"/scripts/*.ash | grep -v ':[0-9]*:[[:space:]]*//' | grep -vE '/smmConsult\.ash:[0-9]+:string doItemsAndBuffs\(')"
if [ "$(wc -l <<<"$do_items_callers")" -ne 1 ] || ! grep -qE '/smmConsult\.ash:[0-9]+:[[:space:]]*scriptString = doItemsAndBuffs\(foe, monsterHP, scriptString\);' <<<"$do_items_callers"; then
	fail "unexpected doItemsAndBuffs caller outside customScriptWithDefaultKillHelperBottom: $do_items_callers"
else
	pass "customScriptWithDefaultKillHelperBottom is the sole caller of doItemsAndBuffs"
fi

# --- 5. every function a task names exists -----------------------------------

missing=0
for fn in $(grep "smmDTAdd(" "$REPO/scripts/smmDailyTasks.ash" | grep -o '"smmD[A-Za-z]*"\|need=smmD[A-Za-z]*' | tr -d '"' | sed 's/^need=//' | sort -u); do
	grep -qE "^(void|string|boolean|int) $fn\(\)" $NEW || { fail "task function $fn is not defined"; missing=1; }
done
[ $missing -eq 0 ] && pass "every function named in the task list is defined"

# --- 6. every KoLmafia preference the new code reads exists ------------------

defaults="$(unzip -p "$JAR" data/defaults.txt | cut -f2; tr ' ' '\n' <<<"$newer_props")"
missing=0
audited="$(sed -n '/^string \[int\] smmDTPools/,/^};/p' "$REPO/scripts/smmDailyTasks.ash" | grep '^	"' | cut -d'|' -f2)"
needed="$(grep -o 'pref:[A-Za-z_]*' "$REPO/scripts/smmDailyTasks.ash" | cut -d: -f2)"
read_directly="$(grep -oh 'get_property("[A-Za-z_]*")' $NEW | cut -d'"' -f2)"
heartstone="$(grep -o 'return "heartstone[A-Za-z]*Unlocked"' "$REPO/scripts/smmHeartstone.ash" | cut -d'"' -f2)"
[ "$(wc -w <<<"$heartstone")" -eq 6 ] || { fail "smmHeartstone.ash should name six unlock preferences"; missing=1; }
for pref in $(printf '%s\n' $audited $needed $read_directly $heartstone | sort -u); do
	case "$pref" in _smm*|smm*|_garbo*|garbo*|freecandy_*|pref|_fantasyRealmDone) continue ;; esac # ours, garbo's or freecandy's, or the old code's own
	grep -qx "$pref" <<<"$defaults" || { fail "KoLmafia r$REVISION has no preference called $pref"; missing=1; }
done
[ $missing -eq 0 ] && pass "every KoLmafia preference the smmDaily files read exists in r$REVISION"

# --- 7. shared settings -------------------------------------------------------

prefs="$REPO/data/smm-prefs.txt"
missing=0
for line in "smm.TurnValue	4500" "smm.IR.maxPaidTurns	100" "smm.daily.garboNoDiet	true" "smm.dailyGrind.sea	true" "smm.dailyGrind.stopForBounty	false" \
	"smm.dailyGrind.useBanishers	true" "smm.dailyGrind.highItem	true" "smm.dailyGrind.dolphin	true" "smm.dailyGrind.gingerbreadItems	true" \
	"smm.dailyGrind.beerLens	false" "libramSkillsSoftcore	none"; do
	grep -qxF "$line" "$prefs" || { fail "data/smm-prefs.txt is missing: $line"; missing=1; }
done
[ $missing -eq 0 ] && pass "the Day 0 settings are in data/smm-prefs.txt"
if grep -q "^smm\.daily\.runner" "$prefs"; then fail "smm.daily.runner must not be a shared setting: only one machine runs the day"
else pass "smm.daily.runner is not shared"; fi

# --- 7b. HP abort lines -------------------------------------------------------

# smmDailyCcsHpAbortTable (scripts/smmDailyPolicy.ash) copies the "abort
# hppercentbelow" lines of ccs/unrestricted.ccs, which ASH cannot read. Every
# monster section above the class line (25) must be in the table at its value,
# and no global prefix line may be above 25.
ccs_lines="$(awk '/^\[/{sec=$0; sub(/^\[ */,"",sec); sub(/ *\]$/,"",sec)} /abort hppercentbelow/{match($0,/[0-9]+/); print sec "|" substr($0,RSTART,RLENGTH)}' "$REPO/ccs/unrestricted.ccs" | grep -v "^this is to make sure")"
abort_ok=1
while IFS='|' read -r sec pct; do
	[ -n "$sec" ] || continue
	if [ "$sec" = "global prefix" ]; then [ "$pct" -le 25 ] || { fail "ccs/unrestricted.ccs global prefix aborts under $pct%, above the 25% smmDailyCcsHpAbortPercent assumes"; abort_ok=0; }; continue; fi
	[ "$pct" -le 25 ] && continue
	grep -qiF "\"$sec\": $pct," "$REPO/scripts/smmDailyPolicy.ash" || { fail "smmDailyCcsHpAbortTable lacks \"$sec\": $pct from ccs/unrestricted.ccs"; abort_ok=0; }
done <<<"$ccs_lines"
# and the other way: every table entry is a section of the file with that line
while IFS='|' read -r sec pct; do
	[ -n "$sec" ] || continue
	grep -qixF "$sec|$pct" <<<"$ccs_lines" || { fail "smmDailyCcsHpAbortTable has \"$sec\": $pct, which ccs/unrestricted.ccs no longer has"; abort_ok=0; }
done <<<"$(sed -nE 's/^\t"([^"]+)": ([0-9]+),$/\1|\2/p' "$REPO/scripts/smmDailyPolicy.ash")"
[ $abort_ok -eq 1 ] && pass "smmDailyCcsHpAbortTable matches the HP abort lines in ccs/unrestricted.ccs"

# --- 8. diet.ash -------------------------------------------------------------

out="$(mafia "verify diet.ash")"
if grep -q "Script verification complete" <<<"$out"; then pass "diet.ash and everything it imports compiles"
else fail "diet.ash does not compile"; grep -n "smmDiet\|diet.ash" <<<"$out" | head -20; fi
dietBudget="$(sed -n 's/^int kSmmDietBudget = \([0-9]*\);.*/\1/p' "$REPO/scripts/smmDiet.ash")"
gateBudget="$(sed -n 's/^int kSmmDDietBudget = \([0-9]*\);.*/\1/p' "$REPO/scripts/smmDailyGate.ash")"
if [ -n "$dietBudget" ] && [ "$dietBudget" = "$gateBudget" ]; then pass "smmDiet.ash and smmDailyGate.ash have the same default diet budget ($dietBudget)"
else fail "the default diet budget differs: smmDiet.ash '$dietBudget', smmDailyGate.ash '$gateBudget'"; fi
out="$(mafia "call diet.ash rollover=40 overdrunk=0 sinkvalue=0 noRefresh")"
if grep -q "^Stop point:" <<<"$out" && ! grep -qi "aborted\|bad item\|undefined\|exception" <<<"$out"; then pass "diet.ash plans a day logged out"
else fail "diet.ash did not plan a day logged out"; tail -15 <<<"$out" | sed 's/^/  /'; fi

rm -f "$RUNTIME"/data/smm-daily-test*.txt
echo
if [ $failures -eq 0 ]; then echo "PASS smmdaily-tests"; else echo "FAILED smmdaily-tests: $failures"; exit 1; fi
