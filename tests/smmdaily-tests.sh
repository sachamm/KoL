#!/usr/bin/env bash
# Offline tests for smmDaily (scripts/smmdaily.ash and scripts/smmDaily*.ash).
#
#   tests/smmdaily-tests.sh
#
# Runs logged-out, headless KoLmafia workers in throwaway directories. Nothing
# logs in and nothing is sent to the game. The first run downloads KoLmafia and
# clones the scripts this repository imports; later runs reuse them.
#
#   SMM_TEST_RUNTIME   where the throwaway KoLmafia lives (default tests/.runtime)
#   SMM_KOLUTILS       an existing KoLUtils checkout to use instead of cloning
#   SMM_TEST_JOBS      max parallel KoLmafia workers (default: auto, capped at 8)
#
# Needs java 25+ (KoLmafia r29564 refuses to start on older), git, curl and unzip.

set -uo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
RUNTIME="${SMM_TEST_RUNTIME:-$REPO/tests/.runtime}"
mkdir -p "$RUNTIME" || { echo "Could not create runtime directory '$RUNTIME'."; exit 2; }
RUNTIME="$(cd "$RUNTIME" && pwd)" || { echo "Could not resolve runtime directory '$RUNTIME'."; exit 2; }
[ -n "$RUNTIME" ] || { echo "Could not resolve runtime directory."; exit 2; }
REVISION=29564
JAR="$RUNTIME/KoLmafia-$REVISION.jar"
failures=0

fail() { echo "FAIL: $*"; failures=$((failures + 1)); }
pass() { echo "ok: $*"; }

detect_jobs() {
	local n=""
	if command -v nproc >/dev/null 2>&1; then n="$(nproc 2>/dev/null || true)"
	elif command -v sysctl >/dev/null 2>&1; then n="$(sysctl -n hw.ncpu 2>/dev/null || true)"
	elif command -v getconf >/dev/null 2>&1; then n="$(getconf _NPROCESSORS_ONLN 2>/dev/null || true)"
	fi
	case "$n" in ''|*[!0-9]*) n=4 ;; esac
	[ "$n" -lt 1 ] && n=1
	[ "$n" -gt 8 ] && n=8
	printf '%s\n' "$n"
}

MAX_JOBS="${SMM_TEST_JOBS:-$(detect_jobs)}"
case "$MAX_JOBS" in
	''|*[!0-9]*) echo "SMM_TEST_JOBS must be a positive integer (got '$MAX_JOBS')."; exit 2 ;;
esac
MAX_JOBS=$((10#$MAX_JOBS))
if [ "$MAX_JOBS" -lt 1 ]; then
	echo "SMM_TEST_JOBS must be a positive integer (got '${SMM_TEST_JOBS:-$MAX_JOBS}')."
	exit 2
fi

# --- the runtime -------------------------------------------------------------

mkdir -p "$RUNTIME/ext"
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

# --- per-run isolated staging and batched parallel KoLmafia workers ----------
# Only the cached KoLmafia JAR and pinned ext/ checkouts live in $RUNTIME.
# Everything mutable (staged scripts/data/relay, per-worker directories, logs,
# and case outputs) lives inside a unique mktemp directory so concurrent runs
# sharing a populated $SMM_TEST_RUNTIME never race and pre-existing files in
# $RUNTIME are never deleted. Within a worker, commands are wrapped in `try;`
# and delimited with unique BEGIN/END markers so a compile error, abort, or
# exception stays contained to its own case and a crashed/nonzero JVM fails its
# cases.

WORK_ROOT="$(mktemp -d "$RUNTIME/.work-XXXXXX")" || { echo "Could not create work directory in '$RUNTIME'."; exit 2; }
STAGE_DIR="$WORK_ROOT/stage"
RUN_ID="$$_${WORK_ROOT##*.work-}"
ACTIVE_PIDS=()

remove_active_pid() {
	local target="$1" next=() p
	for p in "${ACTIVE_PIDS[@]+"${ACTIVE_PIDS[@]}"}"; do
		[ "$p" = "$target" ] || next+=("$p")
	done
	ACTIVE_PIDS=("${next[@]+"${next[@]}"}")
}

cancel_active_workers() {
	[ -n "${WORK_ROOT:-}" ] && [ -d "$WORK_ROOT" ] && : > "$WORK_ROOT/cancelled"
	local p jpid jf
	for p in "${ACTIVE_PIDS[@]+"${ACTIVE_PIDS[@]}"}"; do
		kill "$p" 2>/dev/null || true
	done
	for jf in "$WORK_ROOT"/logs/*.java.pid; do
		[ -f "$jf" ] || continue
		jpid="$(cat "$jf" 2>/dev/null || true)"
		[ -n "$jpid" ] && kill "$jpid" 2>/dev/null || true
	done
}

cleanup_workers() {
	local p
	for p in "${ACTIVE_PIDS[@]+"${ACTIVE_PIDS[@]}"}"; do
		wait "$p" 2>/dev/null || true
	done
	ACTIVE_PIDS=()
	[ -n "${WORK_ROOT:-}" ] && rm -rf "$WORK_ROOT"
}
cleanup_on_signal() {
	trap - EXIT
	cancel_active_workers
	cleanup_workers
	exit 130
}
trap cleanup_workers EXIT
trap cleanup_on_signal INT TERM

mkdir -p "$STAGE_DIR/scripts" "$STAGE_DIR/data" "$STAGE_DIR/relay" "$STAGE_DIR/sessions" \
	"$WORK_ROOT/batches" "$WORK_ROOT/cases" "$WORK_ROOT/logs" \
	|| { echo "Could not initialize work directory '$WORK_ROOT'."; exit 2; }
SCHEDULED_TESTS_FILE="$WORK_ROOT/scheduled-tests.txt"
: > "$SCHEDULED_TESTS_FILE"
# Every "<test> <mode>" command a batch runs, for the mode check below (#460).
SCHEDULED_MODES_FILE="$WORK_ROOT/scheduled-modes.txt"
: > "$SCHEDULED_MODES_FILE"

# Copies, not links: a JavaScript test that loads an ASH file through a link
# fails with "Module not found" on Linux. Staging afresh into $STAGE_DIR avoids
# stale/dangling links and leaves unrelated files in $RUNTIME untouched.
copy_files() {
	local dst="$1" f
	shift
	local files=()
	for f in "$@"; do
		[ -f "$f" ] && files+=("$f")
	done
	if [ "${#files[@]}" -gt 0 ]; then
		cp -f "${files[@]}" "$dst/" || { echo "Could not stage files into $dst."; exit 2; }
	fi
}
# Copy one source group per invocation so later sources can override earlier
# basenames cleanly (GNU cp rejects duplicate basenames within a single call).
copy_files "$STAGE_DIR/scripts" "$REPO"/scripts/*
copy_files "$STAGE_DIR/scripts" "$REPO"/tests/ash/*.ash "$REPO"/tests/ash/*.js
copy_files "$STAGE_DIR/scripts" "$KOLUTILS"/scripts/*.ash
copy_files "$STAGE_DIR/scripts" \
	"$RUNTIME/ext/Voting-Booth/Release/scripts/VotingBooth.ash" \
	"$RUNTIME/ext/Bastille/scripts/bastille.ash"

copy_files "$STAGE_DIR/relay" "$RUNTIME"/ext/Bastille/relay/*
copy_files "$STAGE_DIR/relay" "$RUNTIME"/ext/Choice-Override/relay/*
copy_files "$STAGE_DIR/data" "$RUNTIME"/ext/Bastille/data/*
# The Crimbo replay fixtures (tests/fixtures/crimbo-replay, #393) as data files.
copy_files "$STAGE_DIR/data" "$REPO"/tests/fixtures/crimbo-replay/smm-replay-*.txt
copy_files "$STAGE_DIR/sessions" "$REPO"/tests/fixtures/sessions/*.txt
for f in "$REPO"/data/*; do
	[ -e "$f" ] || continue
	rm -rf "$STAGE_DIR/data/$(basename "$f")"
	cp -R "$f" "$STAGE_DIR/data/" || { echo "Could not stage $f into $STAGE_DIR/data."; exit 2; }
done

# Native user preferences are unavailable logged out. Compile the production
# redirect mood helpers against the fixture's fake mood API instead.
{ printf 'import <smmRedirectMoodFake.ash>\n'
  sed -n '/^void saveRedirectMood()/,/^}/p' "$REPO/scripts/smmAutomation.ash"
  sed -n '/^void restoreRedirectMood()/,/^}/p' "$REPO/scripts/smmAutomation.ash"
} > "$STAGE_DIR/scripts/smmRedirectMoodUnderTest.ash" \
	|| { echo "Could not generate smmRedirectMoodUnderTest.ash."; exit 2; }

# The production redirect choice, with its preferences, effects and outfit
# changes answered by the fixture (smmRedirectCastTest, #562).
{ printf 'import <smmRedirectCastFake.ash>\n'
  for fn in 'boolean forcedNcPending' 'boolean forcedNcCastArmed' 'location realAdvLocation'; do
    sed -n "/^$fn(/,/^}/p" "$REPO/scripts/smmAutomation.ash"
  done | sed -e 's/get_property(/fixtureProperty(/g' -e 's/have_effect(/fixtureEffect(/g' -e 's/set_location(/fixtureSetLocation(/g'
} > "$STAGE_DIR/scripts/smmRedirectCastUnderTest.ash" \
	|| { echo "Could not generate smmRedirectCastUnderTest.ash."; exit 2; }

# The production call sites that spend a planner pool or cast in a raw macro
# (#556), renamed gt_* so they sit beside the real ones, with every game action
# answered by tests/ash/smmPlannerGateFake.ash (smmPlannerGateTest). User
# preferences do not exist logged out, so the KoLUtils functions that read the
# reservations are renamed the same way and read the fixture's.
gate_swap() { # gate_swap <name>=<replacement>...: rename calls in stdin
	local args=() pair
	for pair in "$@"; do args+=(-e "s/(^|[^A-Za-z0-9_])${pair%%=*}\\(/\\1${pair#*=}(/g"); done
	sed -E "${args[@]}"
}
gate_fn() { sed -n "/^$2(/,/^}/p" "$1"; } # gate_fn <file> "<type> <name>"
# What follows a fight reads real game state, so the call site ends there.
gate_end() { sed "/smmGateRunCombat(/a\\
$1"; }
GATE_RENAMED=()
for fn in smmRPReservations smmRPOwner smmRPAllowedUses smmRPMayConsume smmRPAllowedSkillUses smmRPUseSkill smmCast burnMPHeldForOthers \
	smmGateUses smmGateMay smmGateBuffTurns smmGateCommand smmGateMood smmGateMacro smmGateFightProblem smmGateRunCombat \
	smmSpendMood smmSpendNPCQuote smmSpendNPCBuy startFight runTurn smmTryBuffCast sneakNextTurn smmBackupCopiesFree grindBackupCamera \
	timespinner_prank burnTimeSpinnerWayBackInTime burnGenieWishes grindSeal burnNuns smmCampRestWithSkeleton burnFreeRests burnFreeMP burnInstaKills \
	prepForSlimeTube setupCrafting burnFreeUseItems smmDCLFreeKillHeld smmDCLMpWanted smmDCLFight smmDGTPrep; do
	GATE_RENAMED+=("$fn=gt_$fn")
done
{ printf 'import <smmPlannerGateFake.ash>\n'
  {
    planner="$KOLUTILS/scripts/smmResourcePlanner.ash"
    for fn in 'SmmRPReservation \[int\] smmRPReservations' 'string smmRPOwner' 'int smmRPAllowedUses' 'boolean smmRPMayConsume' \
      'int smmRPAllowedSkillUses' 'boolean smmRPUseSkill'; do gate_fn "$planner" "$fn"; done
    gate_fn "$KOLUTILS/scripts/smmUtils.ash" 'boolean smmCast' | sed '/^boolean smmCast(skill/,$d'
    gate_fn "$KOLUTILS/scripts/smmUtils.ash" 'int burnMPHeldForOthers'
    sed '/^import /d' "$REPO/scripts/smmPlannerGate.ash"
    gate_fn "$REPO/scripts/smmSpend.ash" 'boolean smmSpendMood'
    gate_fn "$REPO/scripts/smmSpend.ash" 'SmmSpendNPCJelly smmSpendNPCQuote'
    gate_fn "$REPO/scripts/smmSpend.ash" 'boolean smmSpendNPCBuy'
    gate_fn "$REPO/scripts/smmConsult.ash" 'string startFight' | sed 's/^\([[:space:]]*\)exit;/\1return "thrown";/'
    gate_fn "$REPO/scripts/smmAutomation.ash" 'string runTurn' | gate_end 'return "";'
    for fn in 'boolean smmTryBuffCast' 'void sneakNextTurn'; do gate_fn "$REPO/scripts/smmAutomation.ash" "$fn"; done
    printf 'void gt_meatWish(int turnsToBuffFor) {\n'
    grep -A1 '_monkeyPawWishesUsed".get_property().to_int() < 4' "$REPO/scripts/smmAutomation.ash"
    printf '}\nvoid gt_itemWish(int turnsToBuffFor) {\n'
    grep -A1 '_monkeyPawWishesUsed".get_property().to_int() < 5' "$REPO/scripts/smmAutomation.ash"
    printf '}\nvoid gt_houseMood() {\n'
    sed -n '/^	void post_combat_junk()/,/^	}/p' "$REPO/scripts/smmHallo.ash" | sed '1d;$d'
    printf '}\n'
    unrestricted="$REPO/scripts/smmUnrestricted.ash"
    for fn in 'int smmBackupCopiesFree' 'void timespinner_prank' 'void burnTimeSpinnerWayBackInTime' \
      'void burnGenieWishes' 'void grindSeal' 'void burnNuns' 'boolean smmCampRestWithSkeleton' 'void burnFreeRests' 'void burnFreeMP' 'void burnInstaKills' \
      'void prepForSlimeTube' 'void setupCrafting'; do
      gate_fn "$unrestricted" "$fn" | gate_end 'return;'
    done
    gate_fn "$unrestricted" 'int grindBackupCamera' | sed '/assert(backupCameraUsesAvailable/a\
return 1;'
    gate_fn "$unrestricted" 'void burnFreeUseItems' | sed '/_defectiveTokenUsed/,$d'
    printf '}\nvoid gt_farFuture() {\n'
    sed -n '/^	\/\/ time-spinner$/,/^	}$/p' "$unrestricted"
    printf '}\nvoid gt_lastLatte() {\n	boolean unused;\n'
    grep -A1 'smmGateMay("latte.refills"' "$unrestricted"
    printf '}\nvoid gt_waterbed() {\n'
    grep -A2 'if (have_item($item\[saltwaterbed\])) {' "$unrestricted" | sed '$s/ else$//'
    printf '}\nvoid gt_freeKillCure() {\n	while (true) {\n'
    gate_fn "$REPO/scripts/smmDailyCrimboLabyrinth.ash" 'void smmDCFreeKills' | sed -n '/^			if (have_effect($effect\[Beaten Up\]) > 0) {/,/^			}$/p'
    printf '		return;\n	}\n}\n'
    for fn in 'boolean smmDCLFreeKillHeld' 'int smmDCLMpWanted' 'boolean smmDCLFight'; do
      gate_fn "$REPO/scripts/smmDailyCrimboLabyrinth.ash" "$fn" | gate_end 'return true;'
    done
    gate_fn "$REPO/scripts/smmDailyCrimboTower.ash" 'string smmDGTPrep'
    printf 'string gt_towerCure() {\n'
    sed -n '/^		case "cure": {/,/^		}$/p' "$REPO/scripts/smmDailyCrimboTower.ash" | sed '1d;$d'
    printf '}\n'
  } | sed 's/kSmmGateRefusal/gt_kSmmGateRefusal/g; s/kSealFightCasts/5/g' | gate_swap "${GATE_RENAMED[@]}" \
    | gate_swap run_combat=gateCombat visit_url=gateVisit cli_execute=gateCli cli_execute_if_needed=gateCliIfNeeded \
      smmSpendRunOwnedOnly=gateCli moodExecute=gateMood museumSafeUse=gateUse throw_item=gateThrow get_property=gateProperty \
      have_effect=gateEffect have_skill=gateHaveSkill have_item=gateTrue item_amount=gateOne equipped_amount=gateOne \
      my_hp=gateFull my_maxhp=gateFull my_adventures=gateFull total_free_rests=gateRests spleen_limit=gateFull \
      inRonin=gateFalse inCombat=gateTrue handling_choice=gateFalse choice_follows_fight=gateFalse current_round=gateZero \
      fullAcquire=gateNothing maximize=gateTrue burnMP=gateNothing smmRestoreMP=gateNothing setDefaultMood=gateNothing \
      buffIfNeededWithUneffect=gateNothing clearAutomateDressup=gateNothing dressup=gateDress automate_dressup=gateDress \
      smmDRequestDebuffCleanup=gateNothing smmDPrepareMonster=gateNothing timeSpinnerFightReady=gateTrue run_choice=gateNothing \
      npc_price=gatePrice mall_price=gatePrice smmSpendAveragePrice=gateAverage smmNRPlan=gatePlan \
      equip=gateEquip smmItemArrived=gateArrived canSneak=gateTrue chooseSneakSkill=gateSneakChoice \
      smmConsultMuseumAllows=gateTrue setupAborts=gateLoop chooseInstaKillSkill=gateKill instaKillsAvailable=gateRests \
      smmChooseInstaKillSkill=gateKill smmInstaKillsAvailable=gateRests smmWornAmount=gateOne \
      smmFightItemSpendReady=gateTrue smmConsumptionReady=gateReady smmRPLiveResources=gateResources preAdventureChecks=gateNothing logEquipment=gateNothing max_mcd=gateNothing \
      setCurrentMood=gateNothing isAsdonWorkshed=gateFalse smmDCLDress=gateTrue smmDCLHpSafe=gateHp smmDCLStop=gateStop \
      smmDCLFkStop=gateStop smmRestoreOwnedMP=gateNothing smmSpendRestoreOwnedHP=gateTrue smmDCapacityLocked=gateFalse \
      smmDCLRoomGemValueNow=gateGem smmMuseumSpareCopies=gateOne smmMuseumOwnedValue=gateWorth smmSpendNPCSpleenValue=gateZero \
      shop_amount=gateNone smmSpendNPCHeld=gateNone smmSpendBudget=gateFull abort=gateAbort assert=gateAssert \
    | sed 's/my_mp()/gateMp/g; s/my_maxmp()/6000/g'
} > "$STAGE_DIR/scripts/smmPlannerGateUnderTest.ash" \
	|| { echo "Could not generate smmPlannerGateUnderTest.ash."; exit 2; }

# Run both fax tasks with a simulated clock, chat feed, dialogs and delivery.
{ printf 'import <smmFaxFlowFake.ash>\n'
  for fn in 'string smmCAskClan' 'boolean smmCFaxChange' 'boolean smmCFaxAsk' 'void smmDAskFax' 'void smmDCompletionFax'; do
    gate_fn "$REPO/scripts/smmCompletion.ash" "$fn"
  done | gate_swap smmCAskClan=testAskClan smmCFaxChange=testChange smmCFaxAsk=testAsk \
    smmDAskFax=testStart smmDCompletionFax=testFinish smmCChatReady=faxReady smmCChatNote=faxNote \
    is_headless=faxHeadless smmConfirm=faxPrompt wait=faxWait cli_execute=faxCommand chat_clan=faxChat \
    who_clan=faxMembers smmCInClanChat=faxPresent item_amount=faxAmount get_property=smmDGet \
    faxbot=faxFetch smmCFaxTargetNow=faxTargetNow smmCFaxTarget=faxTarget smmCLocket=faxLocket \
    smmCSeeTower=faxTower smmCFaxFight=faxFight
} > "$STAGE_DIR/scripts/smmFaxFlowUnderTest.ash" \
	|| { echo "Could not generate smmFaxFlowUnderTest.ash."; exit 2; }

# Exercise the configured hook's production main with a native destination and
# no daily run or wrapper context. Stub the game actions while logged out.
{
 cat <<'ASH'
string [string] hookPrefs;
string fixtureProperty(string name) { return hookPrefs[name]; }
boolean checked;
void smmDPrepareMonster(monster foe, int mp) { if (checked && foe == $monster[Moleman] && mp == 12) print("PASS known item hook"); }
void smmDRequireActiveDay() {}
string smmChoirAdventureProblem(location next) { return ""; }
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
} > "$STAGE_DIR/scripts/zz_smmPlainAdventure.ash" \
	|| { echo "Could not generate zz_smmPlainAdventure.ash."; exit 2; }

record_test() {
	printf '%s\n' "$1" >> "$SCHEDULED_TESTS_FILE"
}

batch_add() { # batch_add <worker> <case_id> <gCLI command>...
	local worker="$1" case_id="$2" cmd
	shift 2
	case "$case_id" in
		''|*[!A-Za-z0-9_.-]*|*..*) echo "Invalid case id '$case_id'."; exit 2 ;;
	esac
	printf '%s\n' "$case_id" >> "$WORK_ROOT/batches/$worker.cases"
	{
		printf 'ash print("@@@SMM_BEGIN_%s_%s@@@");\n' "$RUN_ID" "$case_id"
		for cmd in "$@"; do
			printf '%s\n' "$cmd"
		done
		printf 'ash print("@@@SMM_END_%s_%s@@@");\n' "$RUN_ID" "$case_id"
	} >> "$WORK_ROOT/batches/$worker.in"
	for cmd in "$@"; do
		case "$cmd" in
			'try; '*Test' '*) printf '%s\n' "${cmd#try; }" >> "$SCHEDULED_MODES_FILE" ;;
		esac
	done
}

prepare_worker_dir() {
	local wdir="$1"
	mkdir -p "$wdir" && \
		cp -R "$STAGE_DIR/scripts" "$wdir/scripts" && \
		cp -R "$STAGE_DIR/data" "$wdir/data" && \
		cp -R "$STAGE_DIR/relay" "$wdir/relay" && \
		cp -R "$STAGE_DIR/sessions" "$wdir/sessions"
}

supports_wait_n() {
	[ "${BASH_VERSINFO[0]:-0}" -gt 4 ] || { [ "${BASH_VERSINFO[0]:-0}" -eq 4 ] && [ "${BASH_VERSINFO[1]:-0}" -ge 3 ]; }
}

prune_active_pids() {
	local next=() p
	for p in "${ACTIVE_PIDS[@]+"${ACTIVE_PIDS[@]}"}"; do
		if kill -0 "$p" 2>/dev/null; then next+=("$p"); fi
	done
	ACTIVE_PIDS=("${next[@]+"${next[@]}"}")
}

acquire_slot() {
	while [ "${#ACTIVE_PIDS[@]}" -ge "$MAX_JOBS" ]; do
		if supports_wait_n; then
			wait -n 2>/dev/null || true
			prune_active_pids
			if [ "${#ACTIVE_PIDS[@]}" -ge "$MAX_JOBS" ]; then
				wait "${ACTIVE_PIDS[0]}" 2>/dev/null || true
				ACTIVE_PIDS=("${ACTIVE_PIDS[@]:1}")
			fi
		else
			wait "${ACTIVE_PIDS[0]}" 2>/dev/null || true
			ACTIVE_PIDS=("${ACTIVE_PIDS[@]:1}")
			prune_active_pids
		fi
	done
}

run_java_in_worker() { # run_java_in_worker <worker> <wdir> <stdin_file> <raw_out> [java_args...]
	local worker="$1" wdir="$2" stdin_file="$3" raw_out="$4"
	shift 4
	local jpid="" got_cancel=0 rc=0
	[ -f "$WORK_ROOT/cancelled" ] && return 143
	# Defer exit until jpid is registered so a signal arriving between spawn
	# and jpid=$! still terminates and reaps the child JVM cleanly.
	trap 'got_cancel=1; [ -n "$jpid" ] && kill "$jpid" 2>/dev/null || true' INT TERM
	( cd "$wdir" && exec java "$@" ) < "$stdin_file" > "$raw_out" 2>&1 &
	jpid=$!
	printf '%s\n' "$jpid" > "$WORK_ROOT/logs/$worker.java.pid"
	if [ "$got_cancel" -ne 0 ] || [ -f "$WORK_ROOT/cancelled" ]; then
		kill "$jpid" 2>/dev/null || true
		wait "$jpid" 2>/dev/null || true
		rm -f "$WORK_ROOT/logs/$worker.java.pid"
		trap - INT TERM
		return 143
	fi
	wait "$jpid"
	rc=$?
	if [ "$got_cancel" -ne 0 ] || [ -f "$WORK_ROOT/cancelled" ]; then
		kill "$jpid" 2>/dev/null || true
		wait "$jpid" 2>/dev/null || true
		rc=143
	fi
	rm -f "$WORK_ROOT/logs/$worker.java.pid"
	trap - INT TERM
	return "$rc"
}

launch_batch_worker() { # launch_batch_worker <worker> [tz]
	local worker="$1" tz="${2:-}" pid
	acquire_slot
	(
		trap 'exit 143' INT TERM
		[ -f "$WORK_ROOT/cancelled" ] && exit 143
		local wdir="$WORK_ROOT/w_$worker"
		local stdin_file="$WORK_ROOT/batches/$worker.stdin"
		local raw_out="$WORK_ROOT/logs/$worker.raw"
		if ! prepare_worker_dir "$wdir" > "$WORK_ROOT/logs/$worker.out" 2>&1; then
			printf '1\n' > "$WORK_ROOT/logs/$worker.rc"
			exit 1
		fi
		[ -f "$WORK_ROOT/cancelled" ] && exit 143
		if ! { printf '\n'; cat "$WORK_ROOT/batches/$worker.in"; printf 'exit\n'; } > "$stdin_file" 2>> "$WORK_ROOT/logs/$worker.out"; then
			printf '1\n' > "$WORK_ROOT/logs/$worker.rc"
			exit 1
		fi
		local java_args=()
		[ -n "$tz" ] && java_args+=("-Duser.timezone=$tz")
		java_args+=(-Djava.awt.headless=true -DuseCWDasROOT=true -jar "$JAR" --CLI)
		local rc=0
		run_java_in_worker "$worker" "$wdir" "$stdin_file" "$raw_out" "${java_args[@]}" || rc=$?
		if ! tr -d '\r' < "$raw_out" > "$WORK_ROOT/logs/$worker.out" 2>&1; then
			rc=1
		fi
		rm -f "$raw_out" "$stdin_file"
		printf '%s\n' "$rc" > "$WORK_ROOT/logs/$worker.rc"
		exit "$rc"
	) </dev/null >/dev/null 2>&1 &
	pid=$!
	printf '%s\n' "$pid" > "$WORK_ROOT/logs/$worker.pid"
	ACTIVE_PIDS+=("$pid")
}

launch_file_worker() { # Match the production --CLI command-file abort semantics.
	local worker="$1" case_id="$2" pid
	shift 2
	acquire_slot
	(
		trap 'exit 143' INT TERM
		[ -f "$WORK_ROOT/cancelled" ] && exit 143
		local wdir="$WORK_ROOT/w_$worker"
		local fixture="zz_smmdaily_refusal_test.txt"
		local stdin_file="$WORK_ROOT/batches/$worker.stdin"
		local raw_out="$WORK_ROOT/logs/$worker.raw"
		if ! prepare_worker_dir "$wdir" > "$WORK_ROOT/logs/$worker.out" 2>&1; then
			printf '1\n' > "$WORK_ROOT/logs/$worker.rc"
			exit 1
		fi
		[ -f "$WORK_ROOT/cancelled" ] && exit 143
		if ! printf '%s\n' "$@" exit > "$wdir/scripts/$fixture" 2>> "$WORK_ROOT/logs/$worker.out"; then
			printf '1\n' > "$WORK_ROOT/logs/$worker.rc"
			exit 1
		fi
		printf '\n' > "$stdin_file"
		local rc=0
		run_java_in_worker "$worker" "$wdir" "$stdin_file" "$raw_out" \
			-Djava.awt.headless=true -DuseCWDasROOT=true -jar "$JAR" --CLI "$fixture" || rc=$?
		rm -f "$wdir/scripts/$fixture" "$stdin_file"
		if ! tr -d '\r' < "$raw_out" > "$WORK_ROOT/cases/$case_id.txt" 2>&1; then
			rc=1
		fi
		rm -f "$raw_out"
		cp -f "$WORK_ROOT/cases/$case_id.txt" "$WORK_ROOT/logs/$worker.out" 2>/dev/null || true
		printf '%s\n' "$rc" > "$WORK_ROOT/logs/$worker.rc"
		[ "$rc" -eq 0 ] && : > "$WORK_ROOT/cases/$case_id.done"
		exit "$rc"
	) </dev/null >/dev/null 2>&1 &
	pid=$!
	printf '%s\n' "$pid" > "$WORK_ROOT/logs/$worker.pid"
	ACTIVE_PIDS+=("$pid")
}

split_worker_output() {
	local worker="$1"
	local cases_list="$WORK_ROOT/batches/$worker.cases"
	[ -f "$WORK_ROOT/logs/$worker.split" ] && return 0
	[ -s "$cases_list" ] || return 0
	[ -f "$WORK_ROOT/logs/$worker.out" ] || return 0
	local rc="1"
	[ -f "$WORK_ROOT/logs/$worker.rc" ] && rc="$(cat "$WORK_ROOT/logs/$worker.rc" 2>/dev/null || printf '1')"
	awk -v run_id="$RUN_ID" -v cases_dir="$WORK_ROOT/cases" -v worker_ok="$( [ "$rc" = "0" ] && printf '1' || printf '0' )" '
		BEGIN {
			bpre = "@@@SMM_BEGIN_" run_id "_"
			epre = "@@@SMM_END_" run_id "_"
			suf = "@@@"
			in_case = 0
			cur = ""
			out = ""
		}
		FNR == NR {
			if ($0 != "") allowed[$0] = 1
			next
		}
		{
			line = $0
			clean = line
			sub(/^[[:space:]]*(>[[:space:]]*)?/, "", clean)
			sub(/[[:space:]]*$/, "", clean)
			if (index(clean, bpre) == 1 && substr(clean, length(clean) - length(suf) + 1) == suf) {
				cand = substr(clean, length(bpre) + 1, length(clean) - length(bpre) - length(suf))
				if ((cand in allowed) && !(cand in seen)) {
					if (in_case) { close(out) }
					cur = cand
					seen[cur] = 1
					out = cases_dir "/" cur ".txt"
					printf "" > out
					in_case = 1
					next
				}
			}
			if (in_case && clean == epre cur suf) {
				close(out)
				if (worker_ok == "1") {
					done = cases_dir "/" cur ".done"
					printf "" > done
					close(done)
				}
				in_case = 0
				cur = ""
				out = ""
				next
			}
			if (in_case) {
				print line >> out
			}
		}
		END {
			if (in_case) { close(out) }
		}
	' "$cases_list" "$WORK_ROOT/logs/$worker.out"
	: > "$WORK_ROOT/logs/$worker.split"
}

finish_worker() {
	local worker="$1" pid
	if [ -f "$WORK_ROOT/logs/$worker.pid" ]; then
		pid="$(cat "$WORK_ROOT/logs/$worker.pid")"
		wait "$pid" 2>/dev/null || true
		remove_active_pid "$pid"
		rm -f "$WORK_ROOT/logs/$worker.pid"
	fi
	if [ -f "$WORK_ROOT/batches/$worker.in" ]; then
		split_worker_output "$worker"
	fi
}

case_done() { [ -f "$WORK_ROOT/cases/$1.done" ]; }
show_case_tail() { # show_case_tail <case_id> <worker> <lines>
	local cf="$WORK_ROOT/cases/$1.txt" wf="$WORK_ROOT/logs/$2.out" rcf="$WORK_ROOT/logs/$2.rc" n="$3" rc
	if [ -f "$rcf" ]; then
		rc="$(cat "$rcf" 2>/dev/null || true)"
		[ "$rc" = "0" ] || echo "  (worker $2 exited with status ${rc:-unknown})"
	fi
	if [ -s "$cf" ]; then tail -n "$n" "$cf"
	elif [ -f "$wf" ]; then tail -n "$n" "$wf"
	fi
}
file_has_line_substr() { # file_has_line_substr <file> <substring> (no fork)
	local f="$1" needle="$2" line
	[ -f "$f" ] || return 1
	while IFS= read -r line; do
		case "$line" in
			*"$needle"*) return 0 ;;
		esac
	done < "$f"
	return 1
}
extract_pass_verdict() { # extract_pass_verdict <file> <test_name> -> sets PASS_VERDICT (no fork)
	local f="$1" t="$2" line trimmed
	PASS_VERDICT=""
	[ -f "$f" ] || return 1
	while IFS= read -r line; do
		trimmed="$line"
		while :; do
			case "$trimmed" in
				' '*|$'\t'*) trimmed="${trimmed#?}" ;;
				*) break ;;
			esac
		done
		case "$trimmed" in
			'>'*)
				trimmed="${trimmed#>}"
				while :; do
					case "$trimmed" in
						' '*|$'\t'*) trimmed="${trimmed#?}" ;;
						*) break ;;
					esac
				done
				;;
		esac
		case "$trimmed" in
			"PASS $t:"*) PASS_VERDICT="$trimmed"; return 0 ;;
		esac
	done < "$f"
	return 1
}

# --- schedule all KoLmafia batches -------------------------------------------

VERIFY_ENTRIES=(
	smmdaily.ash smmDailyMetrics.ash GodLobster.ash apriling.ash pr.ash
	smmHallo.ash fr.ash gbc.ash smmRecovery.ash smmUnrestricted.ash dc.ash
	targets.ash iotmroute.ash diet.ash smmConsult.ash resources.ash smmLearnSkills.ash
	measure.ash gardenledger.ash workshed.ash smmAsdon.ash smmPreAdventure.ash
	smmSweepChoice.ash smmFaxChat.ash smmloop.ash
)
for entry in "${VERIFY_ENTRIES[@]}"; do
	batch_add verify "verify_$entry" "try; verify $entry"
done

ASH_TESTS=(
	smmMuseumPolicyTest smmSpendBoundaryTest
	smmConfirmTest smmDcTransferTest smmRecoveryTest smmFundedPlanTest smmMayamTest smmYetiTest
	smmMuseumValuesTest smmConditionalDropsTest smmForcedNcValuesTest smmDailyRealmsTest
	smmIotmPeridotTest smmIotmRouteGuardsTest smmIotmClubTest smmIotmBodyBudgetTest smmBaseballTest smmBackupCameraTest
	smmIotmShopGearTest smmIotmCupidTest smmIotmCatalogueTest smmIotmPhotoTest
	smmIotmMoreTest smmDailyBuffsTest smmPrismDayTest smmBastyTest smmIotmKiwiTest
	smmDailyCyberTest smmMpEconomyTest smmPirateRealmTest smmGbcTest smmHalloTest
	smmConsultEconomyTest smmIotmLeavesTest smmDailyCoreTest smmDailyGateTest
	smmDailyFenceTest smmDailyIncomeTest smmDailyMetricsTest smmDailyCrimboPnlTest smmDailyCrimboEventOverTest
	smmMeasureTest smmMeasureClubTest
	smmDailyCrimboGemAskTest
	smmDailyOutcomesTest smmDailyDebuffTest smmDailyForcesTest smmDailyNoBarfTest
	smmDailyRouteLiquidityTest smmDailyMuseumOrderTest smmSpendPortfolioTest smmSpendCaseCountTest smmDailyBreakfastTest
	smmDailyMappingTest smmDailyHealingTest smmDressupTest smmRedirectCastTest smmPlannerGateTest smmDietTest
	smmDailyReviewTest smmNpcResaleTest smmCompletionTest smmFaxFlowTest smmTargetsTest
	smmUtilsMpTest smmNepTest smmFrTest smmSeaFamilyTest smmPricegunTest
	smmSausageGrinderTest smmSwordLeftoverTest smmAuditCalibrationTest smmDailyHalloweenTest
	smmDailyCrimboTest smmDailyCrimboActionsTest smmDailyCrimboUpgradeTest smmDailyCrimboOverrideTest smmDailyCrimboSplitTest smmDailyCrimboPilesTest smmDailyCrimboTailTest smmDailyCrimboWatchTest smmDailyCrimboYieldTest smmDailyOrderTest
	smmDailyCrimboPickaxeTest smmPickaxeLedgerTest smmDailyCrimboTammyTest smmDailyCrimboTowerTest smmDailySafeFinishTest smmDailyStoreAfterLabTest
	smmDailyCrimboCloseTest smmDailyEventMuseumTest smmLearnSkillsTest smmDailyEudoraTest smmDailyMuffinTest smmDailyFreeCraftsTest smmOwnershipTest smmGardenPlannerTest smmGardenLedgerTest smmDailyWorkshedTest smmDailyChoirTest smmWorkshedGoodsTest smmAsdonLoadTest smmLoopTest smmTimeSpinnerTest
)

TEST_SHARDS="$MAX_JOBS"
[ "$TEST_SHARDS" -gt 4 ] && TEST_SHARDS=4
idx=0
for t in "${ASH_TESTS[@]}"; do
	shard=$((idx % TEST_SHARDS))
	batch_add "tests_$shard" "test_$t" "try; $t"
	record_test "$t"
	idx=$((idx + 1))
done

TZ_TESTS=(smmDailyCoreTest smmPricegunTest smmDailyEudoraTest)
for t in "${TZ_TESTS[@]}"; do
	batch_add tz "tz_$t" 'ash print("SMM_TZ " + now_to_string("Z"))' "try; $t"
done

batch_add aborts journal_fail 'try; smmDailyJournalFailureTest'; record_test smmDailyJournalFailureTest
batch_add aborts journal_gap 'try; smmDailyJournalGapTest'; record_test smmDailyJournalGapTest
ROLLOVER_SCENARIOS=(start before body active journal checkpoint)
for scenario in "${ROLLOVER_SCENARIOS[@]}"; do
	batch_add aborts "rollover_$scenario" "try; smmDailyRolloverTest $scenario"
done
record_test smmDailyRolloverTest
FORCES_SCENARIOS=(abort epoch)
for scenario in "${FORCES_SCENARIOS[@]}"; do
	batch_add aborts "forces_$scenario" "try; smmDailyForcesFailureTest $scenario"
done
record_test smmDailyForcesFailureTest
BANISH_SCENARIOS=(plan reserve mixed ordinary timeline timeline-ordinary)
for scenario in "${BANISH_SCENARIOS[@]}"; do
	batch_add aborts "banish_$scenario" "try; smmBanishRefusalTest $scenario"
done
record_test smmBanishRefusalTest
FENCE_SCENARIOS=(write garbo pending ambiguous corrupt conflict recover-pending recover-combat recover-choice recover-missing effective-unknown)
for scenario in "${FENCE_SCENARIOS[@]}"; do
	batch_add aborts "fence_$scenario" "try; smmDailyFenceFailureTest $scenario"
done
# The D1a fence checks do not abort: they print a PASS verdict like any other test.
batch_add aborts fence_d1a 'try; smmDailyFenceFailureTest d1a'
record_test smmDailyFenceFailureTest
batch_add aborts halt_abort 'try; smmDailyHaltAbortTest'; record_test smmDailyHaltAbortTest
for scenario in garbo route block; do batch_add aborts "choir_abort_$scenario" "try; smmDailyChoirAbortTest $scenario"; done
record_test smmDailyChoirAbortTest
batch_add aborts choice_cleanup 'try; smmDailyChoiceCleanupAbortTest'; record_test smmDailyChoiceCleanupAbortTest
batch_add aborts abort_resume 'try; smmDailyAbortResumeTest 1' 'try; smmDailyAbortResumeTest 2' 'try; smmDailyAbortResumeTest 3'; record_test smmDailyAbortResumeTest
batch_add aborts abort_resume_lab 'try; smmDailyAbortResumeTest 11' 'try; smmDailyAbortResumeTest 12' 'try; smmDailyAbortResumeTest 13'
batch_add aborts redirect_normal 'try; smmRedirectMoodTest normal'; record_test smmRedirectMoodTest
batch_add aborts redirect_abort 'try; smmRedirectMoodTest abort'

batch_add misc plain_adv 'try; call zz_smmPlainAdventure.ash'
batch_add misc plan 'try; smmdaily plan'
batch_add misc decisions 'try; smmdaily decisions'
# Alone in its own KoLmafia, so every file written after its marker is its own.
batch_add readonly decisions_ro 'try; smmDailyDecisionsReadOnlyTest'; record_test smmDailyDecisionsReadOnlyTest
# Alone in its own KoLmafia: it adds test items and fills the Eternity Codpiece's gem slots (#642).
batch_add codpiece codpiece_test 'try; smmCodpieceTest'; record_test smmCodpieceTest
batch_add misc diet_verify 'try; verify diet.ash'
batch_add misc diet_plan 'try; call diet.ash rollover=40 overdrunk=0 sinkvalue=0 noRefresh'
batch_add misc crimbo_replay 'try; smmCrimboReplayTest'; record_test smmCrimboReplayTest
# The recompile alias (settings/GLOBAL_aliases.txt, #447), defined and run as the gCLI would.
RECOMPILE_ALIAS="$(awk -F'\t' '$1=="recompile"{print $2}' "$REPO/settings/GLOBAL_aliases.txt" | tr -d '\r')"
batch_add misc alias_recompile 'set commandLineNamespace = SMM_SENTINEL' "alias recompile => $RECOMPILE_ALIAS" 'try; recompile' 'ash print("SMM_NAMESPACE [" + get_property("commandLineNamespace") + "]")'

# Launch verify first plus at most (MAX_JOBS - 1) sibling workers so compile
# verification fails fast: under SMM_TEST_JOBS=1 no other worker launches before
# verify passes, and under MAX_JOBS > 1 any compile error cancels active wave-1
# workers immediately without starting later waves.
POST_VERIFY_WORKERS=()
for ((s = 0; s < TEST_SHARDS; s++)); do
	POST_VERIFY_WORKERS+=("tests_$s")
done
POST_VERIFY_WORKERS+=(aborts misc tz cmdfile readonly codpiece)

launch_post_worker() {
	local w="$1"
	case "$w" in
		tz) launch_batch_worker tz Pacific/Chatham ;;
		cmdfile)
			launch_file_worker cmdfile cmdfile \
				'try; smmDailyHaltAbortTest' \
				'else; ash print("SMM_DAILY_COMMAND_FAILED");' \
				'ash print("SMM_ABORT_FILE_CONTINUED");' \
				'try; ash print("SMM_SUCCESS_FIXTURE");' \
				'else; ash print("UNSAFE_FALSE_FAILURE_MARKER");'
			;;
		*) launch_batch_worker "$w" ;;
	esac
}

launch_batch_worker verify
wave1_limit=$((MAX_JOBS - 1))
launched_post=0
for w in "${POST_VERIFY_WORKERS[@]}"; do
	[ "$launched_post" -ge "$wave1_limit" ] && break
	launch_post_worker "$w"
	launched_post=$((launched_post + 1))
done

# --- 1. everything compiles --------------------------------------------------

finish_worker verify
for entry in "${VERIFY_ENTRIES[@]}"; do
	cid="verify_$entry"
	cf="$WORK_ROOT/cases/$cid.txt"
	if case_done "$cid" && file_has_line_substr "$cf" "Script verification complete"; then
		pass "$entry and everything it imports compiles"
	else
		fail "$entry does not compile"
		show_case_tail "$cid" verify 15
		cancel_active_workers
		exit 1
	fi
done

idx=0
for w in "${POST_VERIFY_WORKERS[@]}"; do
	if [ "$idx" -ge "$launched_post" ]; then
		launch_post_worker "$w"
	fi
	idx=$((idx + 1))
done

finish_worker misc
plain_cf="$WORK_ROOT/cases/plain_adv.txt"
if case_done plain_adv && grep -q "^PASS known item hook" "$plain_cf"; then pass "known item overrides a stale native zone"
else fail "item hook lost its fight context"; show_case_tail plain_adv misc 12; fi
if case_done plain_adv && grep -q "^PASS native adventure hook" "$plain_cf"; then pass "plain native adventures prepare outside smmdaily"
else fail "native adventure hook skipped preparation"; show_case_tail plain_adv misc 12; fi

# "set" takes the rest of its line as the value, so an alias that chains
# "using" after it stores that text as the namespace instead of loading a script.
alias_ns="$(sed -n 's/^.*SMM_NAMESPACE \[\(.*\)\].*$/\1/p' "$WORK_ROOT/cases/alias_recompile.txt" 2>/dev/null | tail -1)"
alias_ok=1
{ case_done alias_recompile && [ -n "$RECOMPILE_ALIAS" ] && [ -n "$alias_ns" ]; } || alias_ok=0
IFS=',' read -ra alias_parts <<<"$alias_ns"
for part in "${alias_parts[@]+"${alias_parts[@]}"}"; do
	{ [ -n "$part" ] && [ -f "$REPO/scripts/$part" ]; } || alias_ok=0
done
if [ "$alias_ok" -eq 1 ]; then pass "the recompile alias reloads a namespace of scripts that exist ($alias_ns)"
else fail "the recompile alias left the namespace '$alias_ns'"; show_case_tail alias_recompile misc 12; fi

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
newer_props="" # KoLmafia's, newer than the pinned jar (none: r29564 has _chickenVaporUsed)
prop_sources=("$REPO"/scripts/*.ash "$REPO"/scripts/*.js "$KOLUTILS"/scripts/*.ash)
prop_names() { # prop_names <regex>: the quoted name in each match
	grep -hv '^[[:space:]]*//' "${prop_sources[@]}" | grep -oE "$1" | sed -E 's/^[^"]*"([^"]+)".*$/\1/' | sort -u
}
defaults_sorted="$( { unzip -p "$JAR" data/defaults.txt | awk -F'\t' 'NF>1{print $2}'; tr ' ' '\n' <<<"$newer_props"; } | sort -u)"
known_props="$( { printf '%s\n' "$defaults_sorted"; tr ' ' '\n' <<<"$user_props $script_props"; } | sort -u)"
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

for ((s = 0; s < TEST_SHARDS; s++)); do
	finish_worker "tests_$s"
done

idx=0
for t in "${ASH_TESTS[@]}"; do
	shard=$((idx % TEST_SHARDS))
	cid="test_$t"
	cf="$WORK_ROOT/cases/$cid.txt"
	if case_done "$cid" && extract_pass_verdict "$cf" "$t"; then
		pass "$PASS_VERDICT"
	else
		fail "$t"
		if [ -f "$cf" ]; then
			grep "FAIL\|Expected\|undefined\|aborted\|not an integer" "$cf" | head -40
			# no verdict at all means KoLmafia itself did not get through the script: show where it stopped
			grep -q "FAIL" "$cf" || { echo "  last lines of KoLmafia's output:"; show_case_tail "$cid" "tests_$shard" 15 | sed 's/^/  /'; }
		else
			echo "  last lines of KoLmafia's output:"
			show_case_tail "$cid" "tests_$shard" 15 | sed 's/^/  /'
		fi
	fi
	idx=$((idx + 1))
done

# The day-key tests again far from UTC (+1245/+1345, a quarter-hour zone):
# KoL's day must not follow the computer's date. The offset KoLmafia reports
# proves the zone took effect.
finish_worker tz
for t in "${TZ_TESTS[@]}"; do
	cid="tz_$t"
	cf="$WORK_ROOT/cases/$cid.txt"
	if case_done "$cid" && grep -Eq '^[[:space:]]*(>[[:space:]]*)?SMM_TZ \+1[23]45' "$cf" && extract_pass_verdict "$cf" "$t"; then
		pass "$t passes in Pacific/Chatham too"
	else
		fail "$t in Pacific/Chatham"
		[ -f "$cf" ] && grep "SMM_TZ\|FAIL" "$cf" | head -10
		case_done "$cid" || show_case_tail "$cid" tz 10
	fi
done

# Every test file runs here unless it is listed with its reason. A new test
# that nobody adds to the scheduled batches fails this check instead of never running.
optional_tests="smmDailyStockConsistencyTest" # needs a login
candidate_tests=()
for f in "$REPO"/tests/ash/*Test.ash "$REPO"/tests/ash/*Test.js; do
	[ -f "$f" ] || continue
	base="${f##*/}"
	name="${base%.*}"
	case " $optional_tests " in *" $name "*) continue ;; esac
	candidate_tests+=("$name")
done
unrun="$(comm -23 <(printf '%s\n' "${candidate_tests[@]+"${candidate_tests[@]}"}" | sort -u) <(sort -u "$SCHEDULED_TESTS_FILE") | tr '\n' ' ')"
if [ -z "$unrun" ]; then pass "every test file in tests/ash runs here or is listed as optional"
else fail "test files that never run: $unrun"; fi

# A test whose main takes a mode runs only the modes scheduled above, so a file
# that runs can still hold modes that never do (#460). Every mode a file
# compares its argument with must be scheduled, or listed here with its reason.
optional_modes="|smmDailyRolloverTest goodnight|" # the start scenario runs the same checks
unrun_modes=""
mode_files=0
for f in "$REPO"/tests/ash/*Test.ash "$REPO"/tests/ash/*Test.js; do
	[ -f "$f" ] || continue
	grep -qE '^(void main\((string|int) [A-Za-z_]+\)|exports\.main = function \([A-Za-z_]+\))' "$f" || continue
	mode_files=$((mode_files + 1))
	base="${f##*/}"
	name="${base%.*}"
	while IFS= read -r m; do
		[ -n "$m" ] || continue
		grep -qxF "$name $m" "$SCHEDULED_MODES_FILE" && continue
		case "$optional_modes" in *"|$name $m|"*) continue ;; esac
		unrun_modes="$unrun_modes $name:$m"
	done < <(grep -oE '\b(mode|arg|scenario)[[:space:]]*===?[[:space:]]*"[^"]+"' "$f" | sed -E 's/^[^"]*"([^"]+)"$/\1/' | sort -u)
done
if [ "$mode_files" -eq 0 ]; then fail "the mode check found no test that takes a mode; it no longer recognises their main"
elif [ -z "$unrun_modes" ]; then pass "every mode of the $mode_files tests that take one runs here or is listed as optional"
else fail "test modes that never run:$unrun_modes"; fi

# The expected abort proves intent must reach disk before a task can act.
finish_worker aborts
finish_worker cmdfile

cf="$WORK_ROOT/cases/cmdfile.txt"
if case_done cmdfile && grep -q 'halt-abort fixture' "$cf" && grep -q '^SMM_DAILY_COMMAND_FAILED' "$cf" && grep -q '^SMM_ABORT_FILE_CONTINUED' "$cf" && grep -q '^SMM_SUCCESS_FIXTURE' "$cf" && ! grep -q 'UNSAFE_FALSE_FAILURE_MARKER' "$cf"; then
	pass "command-file hard abort records failure and continues to final audit/exit without false failure on success"
else fail "production command-file abort protocol did not preserve final reporting"; show_case_tail cmdfile cmdfile 16; fi

cf="$WORK_ROOT/cases/journal_fail.txt"
if case_done journal_fail && grep -q "could not write the journal" "$cf" && grep -q "SMM_DAILY_HALT_IO file=data/smm-daily-" "$cf" \
	&& [ "$(grep -c 'attempt [12] of 3); trying again' "$cf")" -ge 2 ] && ! grep -qE "UNSAFE_(TASK|HOOK)_EXECUTED" "$cf"; then
	pass "journal failure retries three times, halts as SMM_DAILY_HALT_IO naming the file, and stops before the task action"
else fail "journal failure did not prevent the task action"; show_case_tail journal_fail aborts 12; fi

cf="$WORK_ROOT/cases/journal_gap.txt"
if case_done journal_gap && grep -q "journal gap requires reconciliation" "$cf" && ! grep -qE "UNSAFE_(TASK|HOOK)_EXECUTED" "$cf"; then
	pass "unrecoverable journal gap stops before any task or recovery hook"
else fail "journal gap did not prevent the task action"; show_case_tail journal_gap aborts 12; fi

# Simulated day changes must stop before another worker or checkpoint.
for scenario in "${ROLLOVER_SCENARIOS[@]}"; do
	cid="rollover_$scenario"
	cf="$WORK_ROOT/cases/$cid.txt"
	workers=0
	[ "$scenario" != body ] || workers=1
	if case_done "$cid" && grep -q 'game day changed; no further task action' "$cf" && grep -q "use 'smmdaily reset' to clear its stale run lock before manual adventuring" "$cf" && grep -q "ROLLOVER_STATE workers=$workers ended=0 wrongDay=0 done= museum=0" "$cf" && ! grep -q UNSAFE_NEXT_EXECUTED "$cf"; then
		pass "rollover $scenario stops without new-day completion or charges"
	else fail "rollover $scenario did not stop safely"; show_case_tail "$cid" aborts 12; fi
done

for scenario in "${FORCES_SCENARIOS[@]}"; do
	cid="forces_$scenario"
	cf="$WORK_ROOT/cases/$cid.txt"
	expected='FORCED_LAUNCH_FIXTURE_ABORT'
	[ "$scenario" != epoch ] || expected='game day changed; no further task action'
	if case_done "$cid" && grep -q "$expected" "$cf" && grep -q 'FORCED_LAUNCH_CLEANUP flag=false launches=1' "$cf" && ! grep -q 'UNSAFE_FORCE_TARGET_EXECUTED' "$cf"; then
		pass "forced launch $scenario clears its flag without dispatching a target"
	else fail "forced launch $scenario cleanup failed"; show_case_tail "$cid" aborts 12; fi
done

# The banish commands name every target no banish can hold on and stop before
# solving, so the owner's holds survive (#607). Logged out there is no castable
# banisher and no turn: an ordinary target then gives an empty plan, which
# releases its owner's hold, or stops at the timeline's turn check.
for scenario in "${BANISH_SCENARIOS[@]}"; do
	cid="banish_$scenario"
	cf="$WORK_ROOT/cases/$cid.txt"
	holds='BANISH_HOLDS [doctor.xray,banish.refusal,2;doctor.xray,another.task,1]'
	case "$scenario" in
		plan|reserve) expected='Banish plan refused: Refused banish targets: angry tourist (NOBANISH), shadow slab (Shadow Rift).' ;;
		mixed) expected='Banish plan refused: Refused banish targets: shadow slab (Shadow Rift).' ;;
		timeline) expected='Banish timeline refused: Refused banish targets: angry tourist (NOBANISH), shadow slab (Shadow Rift)' ;;
		ordinary) expected='BANISH_COMMAND_RETURNED'; holds='BANISH_HOLDS [doctor.xray,another.task,1]' ;;
		timeline-ordinary) expected='Banish timeline refused: Unreserved paid turns cannot cover the common farming horizon' ;;
	esac
	if case_done "$cid" && grep -qF "$expected" "$cf" && grep -qF "$holds" "$cf" \
		&& { [ "$scenario" = ordinary ] || ! grep -qE 'BANISH_COMMAND_RETURNED|Resource planner for|timeline forecast' "$cf"; }; then
		pass "banish command, $scenario: $expected"
	else fail "banish command mishandled the $scenario targets"; show_case_tail "$cid" aborts 12; fi
done

# Persistent fencing fails closed before another game move. The garbo case
# also verifies its settings are restored despite an abort during fencing.
for scenario in "${FENCE_SCENARIOS[@]}"; do
	cid="fence_$scenario"
	cf="$WORK_ROOT/cases/$cid.txt"
	halt="FENCE_TEST_HALT INVARIANT"
	case "$scenario" in
		write|garbo) expected="could not write the fence record"; moves=0 ;;
		pending) expected="pending fence transfer"; moves=0 ;;
		ambiguous) expected="ambiguous pending fence transfer"; moves=1 ;;
		corrupt) expected="unreadable fence records"; moves=0 ;;
		conflict) expected="conflicting fence records"; moves=0 ;;
		# The startup auto-unfence refuses a pending transfer, an open fight or
		# choice, and a closet short of the recorded copies (after one return move).
		recover-pending) expected="pending fence transfer; inspect smmdaily fence-status"; moves=0 ;;
		recover-combat|recover-choice) expected="cannot auto-unfence during an active fight or choice"; moves=0 ;;
		recover-missing) expected="auto-unfence left fenced items unreconciled"; moves=1 ;;
		# An unknown name in smm.daily.fenceItems aborts before any move. That
		# abort is a plain one, so no halt kind is asked of it.
		effective-unknown) expected="smm.daily.fenceItems names an unknown item: not a real kol item name"; moves=0; halt="FENCE_TEST_HALT" ;;
	esac
	if case_done "$cid" && grep -qF "$expected" "$cf" && grep -q "FENCE_TEST_MOVES $moves" "$cf" && grep -q "$halt" "$cf" && ! grep -qE 'UNSAFE_(TASK|GARBO)_EXECUTED' "$cf"; then
		if [ "$scenario" != garbo ] || grep -q 'FENCE_TEST_RESTORED true fixture-original' "$cf"; then
			pass "fence $scenario fails closed with correct cleanup"
		else fail "garbo settings not restored on fence abort"; fi
	else fail "fence $scenario did not stop safely"; show_case_tail "$cid" aborts 12; fi
done

# The D1a hardening checks: the effective item list, the saved garbo
# preferences, the startup auto-unfence and the exposure warning (#315, #460).
cf="$WORK_ROOT/cases/fence_d1a.txt"
if case_done fence_d1a && extract_pass_verdict "$cf" "smmDailyFenceFailureTest d1a"; then
	pass "$PASS_VERDICT"
else
	fail "smmDailyFenceFailureTest d1a"
	[ -f "$cf" ] && grep "FAIL\|Expected\|undefined\|aborted" "$cf" | head -40
	show_case_tail fence_d1a aborts 12
fi

# An operator halt on a task that aborts outright is recorded as HALT, so the
# runner's bounded resume leaves the account stopped (#269).
cf="$WORK_ROOT/cases/halt_abort.txt"
if case_done halt_abort && grep -q 'halt-abort fixture' "$cf" && grep -q 'HALT_ABORT_KIND HALT' "$cf" && grep -q 'HALT_ABORT_SETTING \[\]' "$cf" && ! grep -q 'UNSAFE_TASK_EXECUTED' "$cf"; then
	pass "an operator halt on an aborting task records HALT and is consumed"
else fail "operator halt on an aborting task"; show_case_tail halt_abort aborts 12; fi

# With Hell's Bell Choir in and its demon bells on, garbo and the route refuse
# to start (#647).
for scenario in garbo route; do
	cf="$WORK_ROOT/cases/choir_abort_$scenario.txt"
	if case_done "choir_abort_$scenario" && grep -q 'not confirmed silent' "$cf" && grep -q "CHOIR_ABORT_KIND $scenario" "$cf" && ! grep -q 'UNSAFE_CHOIR' "$cf" \
		&& { [ "$scenario" != garbo ] || grep -q 'CHOIR_ABORT_KIND garbo \[INVARIANT\]' "$cf"; }; then
		pass "$scenario does not start with the Choir's demon bells on"
	else fail "Choir stop: $scenario"; show_case_tail "choir_abort_$scenario" aborts 12; fi
done

# An abort inside the locket block still silences the bells and puts the train
# set (11045) back (#646).
if case_done choir_abort_block && grep -q 'combat aborted by the script' "$WORK_ROOT/cases/choir_abort_block.txt" \
	&& grep -qF 'CHOIR_BLOCK_ABORT shed=11045 bells=1001000 morning=[] unconfirmed=[]' "$WORK_ROOT/cases/choir_abort_block.txt" \
	&& ! grep -q 'UNSAFE_CHOIR' "$WORK_ROOT/cases/choir_abort_block.txt"; then
	pass "an abort inside the Choir's block silences the bells and returns the train set"
else fail "Choir block abort"; show_case_tail choir_abort_block aborts 12; fi

# A task that aborts inside a known choice, where leaving the choice aborts too,
# still runs the run-end hook and clears the active marker (plan 1.5, #391).
cf="$WORK_ROOT/cases/choice_cleanup.txt"
if case_done choice_cleanup && grep -q 'choice-cleanup fixture: leaving the choice aborted' "$cf" && grep -q 'CHOICE_CLEANUP_ACTIVE_DURING \[[^]]' "$cf" && grep -q 'CHOICE_CLEANUP_RUNEND' "$cf" && grep -q 'CHOICE_CLEANUP_ACTIVE \[\]' "$cf" && grep -q 'CHOICE_CLEANUP_EPOCH \[\]' "$cf"; then
	pass "an abort while leaving a choice during cleanup still runs the run-end hook and clears the active marker"
else fail "choice cleanup abort skipped run-end cleanup"; show_case_tail choice_cleanup aborts 16; fi

# A task worker's abort() ends the run (KoLmafia propagates it, ASH has no
# catch); on a Crimbo day the labyrinth has already run, and the runner's
# bounded resume marks the task FAIL after maxAttempts and goes on (plan 1.4, #391).
cf="$WORK_ROOT/cases/abort_resume.txt"
if case_done abort_resume && [ "$(grep -c 'ABORT_RESUME_FIXTURE_ABORT' "$cf")" -ge 2 ] \
	&& grep -q 'ABORT_RESUME_1 order=\[first lab abort\] tries=1 failed=false halt=\[\]' "$cf" \
	&& grep -q 'ABORT_RESUME_2 order=\[first lab abort abort\] tries=2 failed=false halt=\[\]' "$cf" \
	&& grep -q 'ABORT_RESUME_3 order=\[first lab abort abort after\] tries=2 failed=true halt=\[\]' "$cf"; then
	pass "an aborting worker runs after the labyrinth on a Crimbo day, is marked FAIL on the second resume, and the run continues"
else fail "abort, resume and FAIL sequence"; show_case_tail abort_resume aborts 30; fi

cf="$WORK_ROOT/cases/abort_resume_lab.txt"
if case_done abort_resume_lab && [ "$(grep -c 'ABORT_RESUME_FIXTURE_ABORT' "$cf")" -ge 2 ] \
	&& grep -q 'ABORT_RESUME_11 order=\[first lab\] tries=1 failed=false halt=\[\]' "$cf" \
	&& grep -q 'ABORT_RESUME_12 order=\[first lab lab\] tries=2 failed=false halt=\[\]' "$cf" \
	&& grep -q 'ABORT_RESUME_13 order=\[first lab lab grind after\] tries=2 failed=true halt=\[\]' "$cf"; then
	pass "an aborting labyrinth holds its deferred grind until it is marked FAIL, then the grind runs in its place"
else fail "labyrinth abort, resume and release sequence"; show_case_tail abort_resume_lab aborts 30; fi

# --- 3. the plan prints logged out, start to finish --------------------------

cf="$WORK_ROOT/cases/redirect_normal.txt"
if case_done redirect_normal && extract_pass_verdict "$cf" smmRedirectMoodTest; then
	pass "$PASS_VERDICT"
else fail "smmRedirectMoodTest"; show_case_tail redirect_normal aborts 12; fi
cf="$WORK_ROOT/cases/redirect_abort.txt"
if case_done redirect_abort && grep -q 'REDIRECT_MOOD_EXPECTED_ABORT' "$cf" && grep -q 'REDIRECT_MOOD_ABORT_RESTORED true' "$cf"; then
	pass "an ASH abort restores the original redirect mood and removes the backup"
else fail "redirect mood abort cleanup"; show_case_tail redirect_abort aborts 12; fi
redirect_cleanup="$(sed -n '/^string redirectAdventureHelper(/,/^}/p' "$REPO/scripts/smmAutomation.ash" | sed -n '/} finally {/,/postAdventure();/p')"
if grep -q 'restoreRedirectMood();' <<<"$redirect_cleanup"; then pass "redirectAdventureHelper restores the mood in finally before abort-prone postAdventure and goal checks"
else fail "redirectAdventureHelper does not restore the mood before postAdventure"; fi
dd_grind="$(sed -n '/^void grindDailyDungeon(/,/^}/p' "$REPO/scripts/smmUnrestricted.ash" | grep 'automate_dressup(')"
dd_rule="$(sed -n '/^string maximizerStringForDressup(/,/^}/p' "$REPO/scripts/smmAutomation.ash" | sed -n '/smmCandyCaneRewardAvailable(advLocation)/,/equip Candy cane sword cane/p')"
if [ -z "$dd_grind" ]; then fail "grindDailyDungeon's automate_dressup call was not found"
elif grep -qi 'candy cane sword cane' <<<"$dd_grind"; then fail "the Daily Dungeon grind requests the candy cane sword cane outside smmCandyCaneRewardAvailable"
elif ! grep -q 'The Daily Dungeon' <<<"$dd_rule"; then fail "the dressup sword cane rule no longer covers the Daily Dungeon"
else pass "the Daily Dungeon grind leaves the candy cane sword cane to the once-per-ascension dressup rule"; fi

cf="$WORK_ROOT/cases/plan.txt"
if case_done plan && grep -q "Phase 0: preflight" "$cf" && grep -q "close.report" "$cf"; then
	pass "smmdaily plan lists the whole day"
else fail "smmdaily plan did not list the whole day"; show_case_tail plan misc 20; fi

cf="$WORK_ROOT/cases/decisions.txt"
if case_done decisions && grep -q "smmDaily decisions" "$cf" && grep -q "Task order (plan 1.4)" "$cf" && grep -q "Diet commands" "$cf" \
	&& grep -q "Crimbo settings" "$cf" && grep -q "Kill switches (plan 1.7)" "$cf" && grep -q "crimboTurnSplit: off (default)" "$cf" && grep -q "crimboGrid: on (default)" "$cf" \
	&& grep -q "prices: Pricegun context cacheonly" "$cf" && ! grep -qiE "Unknown variable|Unknown function|Script parsing error|aborted" "$cf"; then
	pass "smmdaily decisions prints every section logged out without acting, with cache-only prices"
else fail "smmdaily decisions did not print every section"; show_case_tail decisions misc 25; fi

# 'smmdaily decisions' writes nothing (#401 P3): its preferences are compared
# in KoLmafia; here every file in its worker newer than the marker is listed.
# KoLmafia itself rewrites GLOBAL_prefs.txt, data/itemflags.txt and the session
# log at exit (a control run that only wrote the marker showed the same three).
finish_worker readonly
cf="$WORK_ROOT/cases/decisions_ro.txt"
ro_dir="$WORK_ROOT/w_readonly"
ro_written="(no marker)"
if [ -f "$ro_dir/data/zz_decisions_ro_marker.txt" ]; then
	ro_written="$(cd "$ro_dir" && find . -type f -newer data/zz_decisions_ro_marker.txt \
		! -path './sessions/*' ! -path './settings/GLOBAL_prefs.txt' ! -path './data/itemflags.txt' ! -name 'zz_decisions_ro_*' | sort | tr '\n' ' ')"
fi
if case_done decisions_ro && grep -q "^PASS smmDailyDecisionsReadOnlyTest" "$cf" && [ -z "$ro_written" ]; then
	pass "smmdaily decisions changes no preference and writes no file"
else fail "smmdaily decisions is not read-only (files written: ${ro_written:-none})"; show_case_tail decisions_ro readonly 25; fi

finish_worker codpiece
cf="$WORK_ROOT/cases/codpiece_test.txt"
if case_done codpiece_test && extract_pass_verdict "$cf" smmCodpieceTest; then pass "$PASS_VERDICT"
else fail "smmCodpieceTest"; show_case_tail codpiece_test codpiece 25; fi

# --- the Crimbo 2026 session-log extractor (tools/crimbo26_extract.py) ------

# A python3 that is on PATH but does not run (Windows' Store alias) is no python3.
if python3 -I -c '' >/dev/null 2>&1; then
	out="$(python3 -I "$REPO/tools/crimbo26_extract.py" "$REPO/tests/fixtures/crimbo26-session-sample.txt" --summary --rooms "$REPO/data/smm-crimbo26-rooms.txt" 2>&1)"
	rows="$(python3 -I "$REPO/tools/crimbo26_extract.py" "$REPO/tests/fixtures/crimbo26-session-sample.txt" 2>&1)"
	if grep -qx $'Edifice\t3\t1\t0.200' <<<"$out" && grep -qx $'fights\t3\tveins\t1\tpickaxes\t1' <<<"$out" \
		&& grep -q $'^2\tvein\t272,-331\tThe Scary Torture Undercroft\tUndercroft\t\tHell diamond:3\t0$' <<<"$rows" \
		&& grep -q $'\tmound\t269,-332\t' <<<"$rows" && ! grep -q 'Barf Mountain\|lucky gold ring\|777' <<<"$rows"; then
		pass "crimbo26_extract.py reads labyrinth fights, veins and pickaxes from a session log"
	else fail "crimbo26_extract.py: $out"; fi
else echo "skip: no working python3 here, so tools/crimbo26_extract.py was not tested (CI runs it)"; fi

# --- the Crimbo 2026 replay harness (#393, council plan 5.2) ------------------
# smmCrimboReplayTest prints every labyrinth decision for the 20 Dec fixtures as
# REPLAY lines; they must match the golden file. SMM_REPLAY_UPDATE=1 rewrites it
# (review the diff: a changed line is a changed decision).

REPLAY_DIR="$REPO/tests/fixtures/crimbo-replay"
cf="$WORK_ROOT/cases/crimbo_replay.txt"
replay_out="$WORK_ROOT/crimbo-replay.txt"
if case_done crimbo_replay && grep -q "SMM_REPLAY_DONE" "$cf"; then
	{ printf '# generated by tests/ash/smmCrimboReplayTest.ash; SMM_REPLAY_UPDATE=1 bash tests/smmdaily-tests.sh rewrites it\n'
	  sed -nE 's/^[> ]*REPLAY[|]//p' "$cf" | tr -d '\r' | tr '|' '\t'; } > "$replay_out"
	# Update mode rewrites the golden only when every section and expected count
	# came out: a logging change that drops lines must fail, not shrink the golden.
	replay_missing=""
	for sec in pe day map floor piles pile pilevalue veins vein curve tomorrow gv2 diet dietfinish page shadow shadowelem shadowtop shadowfull veinvalues ranked split splitfloor splitstate turns extras ticket; do
		grep -q "^$sec	" "$replay_out" || replay_missing="$replay_missing $sec"
	done
	exp_piles="$(awk -F'\t' '$1=="piles"{print $2; exit}' "$replay_out")"
	got_piles="$(grep -c '^pile	' "$replay_out" || true)"
	[ -n "$exp_piles" ] && [ "$got_piles" = "$exp_piles" ] || replay_missing="$replay_missing pile-count($got_piles!=${exp_piles:-?})"
	exp_veins="$(awk -F'\t' '$1=="veins"{print $2; exit}' "$replay_out")"
	got_veins="$(grep -c '^vein	' "$replay_out" || true)"
	[ -n "$exp_veins" ] && [ "$got_veins" = "$exp_veins" ] || replay_missing="$replay_missing vein-count($got_veins!=${exp_veins:-?})"
	exp_map="$(awk -F'\t' '$1=="map"{print $2; exit}' "$replay_out")"
	[ -n "$exp_map" ] && [ "$exp_map" -eq 574 ] && [ "$((got_piles + got_veins))" -eq "$exp_map" ] || replay_missing="$replay_missing map-coverage($((got_piles + got_veins))!=${exp_map:-?}/574)"
	for elem in physical hot cold stench spooky sleaze; do
		grep -q "^pe	$elem	" "$replay_out" || replay_missing="$replay_missing pe:$elem"
	done
	for cls in collected resistance_short unknown; do
		grep -q "^page	$cls	" "$replay_out" || replay_missing="$replay_missing page:$cls"
	done
	# The 23 Dec post-pile day (plan v5 5.2): its own "pp" sections and counts.
	for sec in pe day map floor piles pile pilevalue veins vein veinvalues ranked tail; do
		grep -q "^pp	$sec	" "$replay_out" || replay_missing="$replay_missing pp:$sec"
	done
	pp_piles="$(grep -c '^pp	pile	' "$replay_out" || true)"
	pp_veins="$(grep -c '^pp	vein	' "$replay_out" || true)"
	[ "$pp_piles" = "$(awk -F'\t' '$1=="pp" && $2=="piles"{print $3; exit}' "$replay_out")" ] || replay_missing="$replay_missing pp:pile-count"
	[ "$pp_veins" = "$(awk -F'\t' '$1=="pp" && $2=="veins"{print $3; exit}' "$replay_out")" ] || replay_missing="$replay_missing pp:vein-count"
	[ "$((pp_piles + pp_veins))" -eq 623 ] || replay_missing="$replay_missing pp:map-coverage($((pp_piles + pp_veins))!=623)"
	grep -q "^split	ppday	" "$replay_out" || replay_missing="$replay_missing pp:split"
	if [ "${SMM_REPLAY_UPDATE:-}" = 1 ]; then
		if [ -z "$replay_missing" ]; then cp "$replay_out" "$REPLAY_DIR/golden.txt" && echo "note: rewrote tests/fixtures/crimbo-replay/golden.txt"
		else echo "note: golden.txt not rewritten: the replay is missing$replay_missing"; fi
	fi
	[ -z "$replay_missing" ] || fail "the Crimbo replay output is missing sections:$replay_missing"
	if [ -f "$REPLAY_DIR/golden.txt" ] && diff -u <(tr -d '\r' < "$REPLAY_DIR/golden.txt") "$replay_out" > "$WORK_ROOT/crimbo-replay.diff"; then
		pass "the Crimbo replay reproduces the golden ranking, floor, curves, diet args and page classes ($(grep -c . "$replay_out") lines)"
	else
		fail "the Crimbo replay differs from tests/fixtures/crimbo-replay/golden.txt"
		head -40 "$WORK_ROOT/crimbo-replay.diff" 2>/dev/null
	fi
else fail "smmCrimboReplayTest did not finish"; show_case_tail crimbo_replay misc 15; fi

if command -v node >/dev/null; then
	if out="$(node --test "$REPO/tests/crimbo-replay-tests.cjs" 2>&1)"; then
		pass "crimbo-replay.cjs: the realised/modelled join, optimum and confirmed_dead replay ($(grep -oE '^(# |ℹ )pass [0-9]+' <<<"$out" | grep -oE '[0-9]+') tests)"
	else fail "crimbo-replay.cjs tests"; printf '%s\n' "$out" | grep -E 'not ok|Error|expected|actual' | head -20; fi
elif [ -n "${GITHUB_ACTIONS:-}" ]; then fail "CI has no node for crimbo-replay.cjs"
else echo "skip: no node here, so tools/crimbo-replay.cjs was not tested (CI runs it)"; fi

# --- 4. no prompts in the new code -------------------------------------------

NEW="$REPO/scripts/smmdaily.ash $REPO/scripts/smmCraftLedger.ash $REPO/scripts/smmDailyCore.ash $REPO/scripts/smmDailyGate.ash $REPO/scripts/smmDailyFence.ash $REPO/scripts/smmDailyIncome.ash $REPO/scripts/smmDailyMetrics.ash $REPO/scripts/smmDailyTasks.ash $REPO/scripts/smmDailyCyber.ash $REPO/scripts/smmDailyEudora.ash $REPO/scripts/smmDailyMuffin.ash $REPO/scripts/smmDailyFreeCrafts.ash $REPO/scripts/smmCraftRecipes.ash $REPO/scripts/smmDailyWorkshed.ash $REPO/scripts/smmChoir.ash $REPO/scripts/smmDailyChoir.ash $REPO/scripts/smmChoirDrops.ash $REPO/scripts/smmDailyHalloween.ash $REPO/scripts/smmDailyCrimbo.ash $REPO/scripts/smmDailyCrimboLabyrinth.ash $REPO/scripts/smmDailyCrimboPnl.ash $REPO/scripts/smmDailyCrimboPiles.ash $REPO/scripts/smmDailyCrimboPickaxe.ash $REPO/scripts/smmDailyCrimboTammy.ash $REPO/scripts/smmDailyCrimboTower.ash $REPO/scripts/smmPickaxeLedger.ash $REPO/scripts/smmDailyLegacy.ash $REPO/scripts/smmDailyRealms.ash $REPO/scripts/smmDailyNew.ash $REPO/scripts/smmCompletion.ash $REPO/scripts/smmSweepZones.ash $REPO/scripts/smmSweepChoice.ash $REPO/scripts/smmFaxWatch.ash $REPO/scripts/smmFaxChat.ash $REPO/scripts/smmHeartstone.ash $REPO/scripts/smmDailyCrimboClose.ash $REPO/scripts/smmDailyCrimboCloseRules.ash $REPO/scripts/smmDailyEventMuseum.ash"
NEW="$NEW $REPO/scripts/smmDailyCrimboActions.ash"
# Timed fax questions use the same headless-safe helper as other dialogs.
if grep -n "user_confirm\|user_prompt\|user_notify" $NEW; then fail "the engine must never prompt directly"
else pass "no direct prompts in the smmDaily files"; fi

# The Crimbo P&L counts garbo's share from the session log; garbo's own
# tally (garboResultsItems) counts its own way and is never read (#393, 5.3).
if grep -v '^[[:space:]]*//' "$REPO/scripts/smmDailyCrimboPnl.ash" | grep -q 'garboResults'; then fail "smmDailyCrimboPnl.ash reads garbo's own results"
else pass "the Crimbo P&L never reads garboResultsItems"; fi

# The boxed Hell's Bell Choir (12396) is Sacha's decision (#615): outside
# comments a script may only name it to classify it, never on a line that uses,
# moves, buys, sells or requests anything (#647).
if grep -nE "boxed Hell's Bell Choir|\b12396\b" "$REPO"/scripts/*.ash "$REPO"/scripts/*.js \
	| grep -vE ":[0-9]+:[[:space:]]*//" | grep -E "(use|chew|eat|drink|buy|retrieve_item|take_[a-z]+|put_[a-z]+|autosell|cli_execute|visit_url|smmWorkshedIo|smmWorkshedInstallOwned)[[:space:]]*\(|inv_use"; then fail "a script acts on the boxed Hell's Bell Choir"
else pass "no script opens or moves the boxed Hell's Bell Choir"; fi
# The daily casting adapter refuses every cast while no run is active, and the
# block requires that none is (#646), so it needs its own.
if grep -F 'smmDChoirBlock(' "$REPO/scripts/smmdaily.ash" | grep -qF 'smmRPCastAdapter="smmChoirBlockCast"'; then pass "the Choir block casts through its own adapter"
else fail "the Choir block must cast through smmChoirBlockCast"; fi

# Abuela's chrysalis takes every shard of Helletite held, and decision D6
# (digging) is deferred: no script line outside a comment names its action
# (crimbo26_chrysalis1), and the Tammy visit refuses any URL with "chrysalis"
# in it (plan v5 3.4, #525).
if grep -n -i "crimbo26_chrysalis" "$REPO"/scripts/*.ash "$REPO"/scripts/*.js | grep -v ":[0-9]*:[[:space:]]*//"; then fail "a script names the chrysalis action outside a comment"
else pass "no script requests Abuela's chrysalis"; fi

# Abuela Crimbo on Crimbo Island is fought by hand (#703): no script line
# outside a comment names crimbo26_abuela.
if grep -n -i "crimbo26_abuela" "$REPO"/scripts/*.ash "$REPO"/scripts/*.js | grep -v ":[0-9]*:[[:space:]]*//"; then fail "a script names the Abuela action outside a comment"
else pass "no script requests Abuela Crimbo"; fi

# KoLmafia never sends a chat page asked for with visit_url() and returns ""
# (#166), so a script that tries would always find chat empty.
if grep -n "newchatmessages\|submitnewchat" "$REPO"/scripts/*.ash "$REPO"/scripts/*.js | grep -v ":[0-9]*:[[:space:]]*//"; then fail "a script asks for a chat page, which KoLmafia never sends"
else pass "no script asks for a chat page with visit_url"; fi

# Crimbo rerun idempotence against the journal (#393, plan 5.4c).
if rerun_out="$(node --test "$REPO/tests/crimbo-rerun-tests.cjs" 2>&1)"; then
	pass "crimbo-rerun-check.cjs: a true rerun spends, lists and crafts nothing ($(printf '%s\n' "$rerun_out" | grep -oE '^(# |ℹ )pass [0-9]+' | grep -oE '[0-9]+$') tests)"
else fail "tests/crimbo-rerun-tests.cjs failed"; printf '%s\n' "$rerun_out" | tail -30; fi

# Every active user_confirm call across scripts/ goes through smmConfirm
# (#260), so headless runs are never held by a console prompt.
active_confirm="$(grep -n "user_confirm" "$REPO"/scripts/*.ash | grep -v ':[0-9]*:[[:space:]]*//' || true)"
confirm_total="$(printf '%s\n' "$active_confirm" | grep -c 'user_confirm' || true)"
confirm_in_fn="$(sed -n '/^boolean smmConfirm(/,/^}/p' "$REPO/scripts/smmConfirm.ash" | grep -c 'return user_confirm(prompt, 60000, defaultAnswer);' || true)"
if [ "$confirm_total" -ne 1 ] || [ "$confirm_in_fn" -ne 1 ]; then
	fail "expected a single direct user_confirm in smmConfirm"
	printf '%s\n' "$active_confirm"
else
	pass "all active user_confirm calls in scripts/ go through smmConfirm"
fi

# Casts and combat macros go through the planner's holds (#556): smmCast,
# executeScript or smmGateRunCombat. A bare use_skill or run_combat("...") would
# spend what another owner reserved. run_combat() with no text runs the CCS.
if grep -nE '(^|[^A-Za-z0-9_])(use_skill|run_combat)\([^)]' "$REPO"/scripts/*.ash | grep -vE ':[0-9]+:[[:space:]]*//|/smmPlannerGate\.ash:[0-9]+:	return run_combat\(guarded\);'; then
	fail "a script casts or submits a combat macro past the resource planner"
else pass "no script casts or submits a combat macro past the resource planner"; fi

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

# KoLmafia reads its built-in data files as empty when it runs in a folder
# reached through a junction, as the live install does. These workers run in a
# real folder, so no test here would see it (#689). smmSpend.ash has no other
# source for shop rows and reports an empty list.
builtin_reads="$(grep -nE '(file_to_(array|buffer|map)|fileTo(Array|Buffer|Map))\(["'"'"']data/' "$REPO"/scripts/*.ash "$REPO"/scripts/*.js | grep -vE '^[^:]*/smmSpend\.ash:[0-9]+:[[:space:]]*string \[int\] storeLines = file_to_array\("data/npcstores\.txt"\);' | grep -vE ':[0-9]+:[[:space:]]*//' || true)"
if [ -z "$builtin_reads" ]; then pass "no script reads KoLmafia's built-in data files directly"
else fail "KoLmafia's built-in data files read as empty through a junction: $builtin_reads"; fi

# --- 5. every function a task names exists -----------------------------------

defined_fns="$(grep -hEo '^(void|string|boolean|int) smmD[A-Za-z]*\(\)' $NEW | awk '{sub(/\(\)$/, "", $2); print $2}' | sort -u)"
task_fns="$(grep "smmDTAdd(" "$REPO/scripts/smmDailyTasks.ash" | grep -o '"smmD[A-Za-z]*"\|need=smmD[A-Za-z]*' | tr -d '"' | sed 's/^need=//' | sort -u)"
missing_fns="$(comm -23 <(printf '%s\n' "$task_fns") <(printf '%s\n' "$defined_fns"))"
if [ -z "$missing_fns" ]; then
	pass "every function named in the task list is defined"
else
	for fn in $missing_fns; do fail "task function $fn is not defined"; done
fi

# --- 6. every KoLmafia preference the new code reads exists ------------------

missing=0
# The harness self-test replaces the checksum and jar with a literal stub.
if cmp -s "$JAR" <(printf 'stub-kolmafia-jar\n'); then
	:
elif (cd "$REPO" && node tools/generate-craft-data.cjs "$JAR" --check); then
	pass "pinned finite and zero-turn recipes, air sentinels, yields and attribution"
else
	fail "pinned recipe tables, yields or attribution differ"
fi
audited="$(sed -n '/^string \[int\] smmDTPools/,/^};/p' "$REPO/scripts/smmDailyTasks.ash" | grep '^	"' | cut -d'|' -f2)"
needed="$(grep -o 'pref:[A-Za-z_]*' "$REPO/scripts/smmDailyTasks.ash" | cut -d: -f2)"
read_directly="$(grep -oh 'get_property("[A-Za-z_]*")' $NEW | cut -d'"' -f2)"
heartstone="$(grep -o 'return "heartstone[A-Za-z]*Unlocked"' "$REPO/scripts/smmHeartstone.ash" | cut -d'"' -f2)"
[ "$(wc -w <<<"$heartstone")" -eq 6 ] || { fail "smmHeartstone.ash should name six unlock preferences"; missing=1; }
smmdaily_prefs="$(printf '%s\n' $audited $needed $read_directly $heartstone | sort -u | grep -vE '^(_smm|smm|_garbo|garbo|freecandy_|pref$|_fantasyRealmDone$)' || true)"
missing_prefs="$(comm -23 <(printf '%s\n' "$smmdaily_prefs") <(printf '%s\n' "$defaults_sorted") | grep -v '^$' || true)"
for pref in $missing_prefs; do
	fail "KoLmafia r$REVISION has no preference called $pref"
	missing=1
done
[ $missing -eq 0 ] && pass "every KoLmafia preference the smmDaily files read exists in r$REVISION"

# --- 7. shared settings -------------------------------------------------------

prefs="$REPO/data/smm-prefs.txt"
missing=0
for line in "smm.TurnValue	4500" "smm.IR.maxPaidTurns	100" "smm.daily.garboNoDiet	true" "smm.dailyGrind.sea	true" "smm.dailyGrind.stopForBounty	false" \
	"smm.dailyGrind.useBanishers	true" "smm.dailyGrind.highItem	true" "smm.dailyGrind.dolphin	true" "smm.dailyGrind.gingerbreadItems	true" \
	"smm.dailyGrind.beerLens	false" "libramSkillsSoftcore	none" "smm.dailyGrind.marketShare	0.15" "smm.daily.yachtzee	false" \
	"smm.daily.fenceItems	inflammable leaf|drum machine|magical sausage casing"; do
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
ccs_lines="$(awk '/^\[/{sec=$0; sub(/^\[ */,"",sec); sub(/ *\]$/,"",sec)} /abort hppercentbelow/{match($0,/[0-9]+/); pct=substr($0,RSTART,RLENGTH); cap=""; if (match($0,/&&[[:blank:]]*hpbelow[[:blank:]]+[0-9]+/)) { s=substr($0,RSTART,RLENGTH); match(s,/[0-9]+/); cap=substr(s,RSTART,RLENGTH) } print sec "|" pct "|" cap}' "$REPO/ccs/unrestricted.ccs" | grep -v "^this is to make sure")"
policy_lines="$(sed -nE 's/^[[:blank:]]+"([^"]+)": ([0-9]+),$/\1|\2/p' "$REPO/scripts/smmDailyPolicy.ash")"
policy_cap="$(sed -nE 's/^int kSmmDailyCcsHpAbortCap = ([0-9]+);/\1/p' "$REPO/scripts/smmDailyPolicy.ash" | head -1)"
abort_errs="$(awk -F'|' -v maxcap="${policy_cap:-0}" '
	FNR == NR {
		if ($1 == "") next
		sec = $1; pct = $2 + 0; cap = $3; low = tolower(sec); key = low "|" pct
		ccs_all[key] = 1
		is_shadow_boss = (low == "shadow cauldron" || low == "shadow matrix" || low == "shadow orrery" || low == "shadow scythe" || low == "shadow spire" || low == "shadow tongue")
		if (!is_shadow_boss && (cap == "" || (cap + 0) <= 0 || (cap + 0) > (maxcap + 0))) {
			print "ccs/unrestricted.ccs [" sec "] hppercentbelow " pct " must be capped with && hpbelow <= " maxcap " (got: " (cap == "" ? "uncapped" : cap) ")"
		}
		if (sec == "global prefix") {
			if (pct > 25) print "ccs/unrestricted.ccs global prefix aborts under " pct "%, above the 25% smmDailyCcsHpAbortPercent assumes"
		} else if (pct > 25) {
			ccs_req[key] = sec "|" pct
		}
		next
	}
	{
		if ($1 == "") next
		sec = $1; pct = $2 + 0; key = tolower(sec) "|" pct
		pol[key] = 1
		if (!(key in ccs_all)) print "smmDailyCcsHpAbortTable has \"" sec "\": " pct ", which ccs/unrestricted.ccs no longer has"
	}
	END {
		for (k in ccs_req) {
			if (!(k in pol)) {
				split(ccs_req[k], a, "|")
				print "smmDailyCcsHpAbortTable lacks \"" a[1] "\": " a[2] " from ccs/unrestricted.ccs"
			}
		}
	}
' <(printf '%s\n' "$ccs_lines") <(printf '%s\n' "$policy_lines"))"
if [ -z "$abort_errs" ]; then
	pass "smmDailyCcsHpAbortTable matches the HP abort lines in ccs/unrestricted.ccs"
else
	while IFS= read -r err; do [ -n "$err" ] && fail "$err"; done <<<"$abort_errs"
fi

# --- 8. diet.ash -------------------------------------------------------------

diet_vcf="$WORK_ROOT/cases/diet_verify.txt"
if case_done diet_verify && file_has_line_substr "$diet_vcf" "Script verification complete"; then
	pass "diet.ash and everything it imports compiles"
else
	fail "diet.ash does not compile"
	[ -f "$diet_vcf" ] && grep -n "smmDiet\|diet.ash" "$diet_vcf" | head -20
	case_done diet_verify || show_case_tail diet_verify misc 15
fi
dietBudget="$(sed -n 's/^int kSmmDietBudget = \([0-9]*\);.*/\1/p' "$REPO/scripts/smmDiet.ash")"
gateBudget="$(sed -n 's/^int kSmmDDietBudget = \([0-9]*\);.*/\1/p' "$REPO/scripts/smmDailyGate.ash")"
if [ -n "$dietBudget" ] && [ "$dietBudget" = "$gateBudget" ]; then pass "smmDiet.ash and smmDailyGate.ash have the same default diet budget ($dietBudget)"
else fail "the default diet budget differs: smmDiet.ash '$dietBudget', smmDailyGate.ash '$gateBudget'"; fi
diet_pcf="$WORK_ROOT/cases/diet_plan.txt"
if case_done diet_plan && grep -q "^Stop point:" "$diet_pcf" && ! grep -qi "aborted\|bad item\|undefined\|exception" "$diet_pcf"; then
	pass "diet.ash plans a day logged out"
else
	fail "diet.ash did not plan a day logged out"
	show_case_tail diet_plan misc 15 | sed 's/^/  /'
fi

echo
if [ $failures -eq 0 ]; then echo "PASS smmdaily-tests"; else echo "FAILED smmdaily-tests: $failures"; exit 1; fi
