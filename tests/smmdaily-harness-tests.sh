#!/usr/bin/env bash
# Self-contained regression tests for the tests/smmdaily-tests.sh runner harness.
# Uses a fake `java` and `unzip` shim in a throwaway directory (no KoLmafia download
# or real JVM needed) to verify batching, isolation, error handling, cancellation,
# and concurrent invocations.

set -uo pipefail
# The mock harness must use only the stub dependencies built below, even inside CI,
# whose job environment points SMM_KOLUTILS at the real KoLUtils clone.
unset SMM_KOLUTILS SMM_REPLAY_UPDATE SMM_TEST_JOBS

REPO="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)" || { echo "Could not create temporary directory."; exit 2; }
[ -n "$TMP" ] && [ -d "$TMP" ] || { echo "Could not create temporary directory."; exit 2; }
trap 'rm -rf "$TMP"' EXIT

failures=0
fail() { echo "FAIL: $*"; failures=$((failures + 1)); }
pass() { echo "ok: $*"; }

# Build a lightweight mock checkout that runs the real tests/smmdaily-tests.sh
# with fake pinned ext repos and a checksum-matched stub JAR.
MOCK_REPO="$TMP/repo"
MOCK_RT="$TMP/runtime"
FAKE_BIN="$TMP/bin"
mkdir -p "$MOCK_REPO/tests" "$MOCK_REPO/.github/workflows" "$MOCK_RT/ext" "$FAKE_BIN"

# Every tracked file, as the harness may read any of them (scripts, data, settings,
# tests, tools). A local tests/.runtime is untracked and never copied; ci.yml is
# replaced below with the fake pins.
git -C "$REPO" ls-files -z | (cd "$REPO" && tar --null -T - -cf -) | (cd "$MOCK_REPO" && tar -xf -) \
	|| { echo "Could not copy the repository into the mock checkout."; exit 2; }

# Create a stub JAR and compute its real sha256 so the harness checksum check runs verbatim.
printf 'stub-kolmafia-jar\n' > "$MOCK_RT/KoLmafia-29555.jar"
if command -v sha256sum >/dev/null 2>&1; then JAR_SHA="$(sha256sum < "$MOCK_RT/KoLmafia-29555.jar" | cut -d' ' -f1)"
else JAR_SHA="$(shasum -a 256 < "$MOCK_RT/KoLmafia-29555.jar" | cut -d' ' -f1)"; fi

# Create minimal pinned local git repos for the 4 external dependencies.
init_stub_repo() {
	local name="$1" relfile="$2"
	local dir="$MOCK_RT/ext/$name"
	mkdir -p "$dir/$(dirname "$relfile")"
	printf '// stub %s\n' "$name" > "$dir/$relfile"
	git -C "$dir" init --quiet
	git -C "$dir" config core.autocrlf false
	git -C "$dir" config user.email test@example.com
	git -C "$dir" config user.name test
	git -C "$dir" add .
	git -C "$dir" commit --quiet -m "init"
	git -C "$dir" rev-parse HEAD
}
SHA_KU="$(init_stub_repo KoLUtils scripts/smmStubUtils.ash)"
SHA_VB="$(init_stub_repo Voting-Booth Release/scripts/VotingBooth.ash)"
SHA_BA="$(init_stub_repo Bastille scripts/bastille.ash)"
mkdir -p "$MOCK_RT/ext/Bastille/relay" "$MOCK_RT/ext/Bastille/data"
printf '// relay\n' > "$MOCK_RT/ext/Bastille/relay/bastille.ash"
printf 'stub\n' > "$MOCK_RT/ext/Bastille/data/bastille.txt"
git -C "$MOCK_RT/ext/Bastille" add .
git -C "$MOCK_RT/ext/Bastille" commit --quiet -m "assets"
SHA_BA="$(git -C "$MOCK_RT/ext/Bastille" rev-parse HEAD)"
SHA_CO="$(init_stub_repo Choice-Override relay/choice.ash)"

cat > "$MOCK_REPO/.github/workflows/ci.yml" <<EOF
          echo "$JAR_SHA  \$SMM_TEST_RUNTIME/KoLmafia-29555.jar" | sha256sum --check
          git -C "\$RUNNER_TEMP/kol-offline/ext/KoLUtils" checkout --quiet --detach $SHA_KU
          git -C "\$RUNNER_TEMP/kol-offline/ext/Voting-Booth" checkout --quiet --detach $SHA_VB
          git -C "\$RUNNER_TEMP/kol-offline/ext/Bastille" checkout --quiet --detach $SHA_BA
          git -C "\$RUNNER_TEMP/kol-offline/ext/Choice-Override" checkout --quiet --detach $SHA_CO
EOF

# Build a synthetic defaults.txt containing every preference referenced by scripts/
# so static preference checks pass without needing the real 30MB KoLmafia JAR.
DEFAULTS_FILE="$TMP/defaults.txt"
{
	grep -hv '^[[:space:]]*//' "$MOCK_REPO"/scripts/*.ash "$MOCK_REPO"/scripts/*.js "$MOCK_RT/ext/KoLUtils"/scripts/*.ash \
		| grep -oE '"[A-Za-z_][A-Za-z0-9_.]*"' | tr -d '"'
	grep -o 'pref:[A-Za-z_]*' "$MOCK_REPO/scripts/smmDailyTasks.ash" | cut -d: -f2
	sed -n '/^string \[int\] smmDTPools/,/^};/p' "$MOCK_REPO/scripts/smmDailyTasks.ash" | grep '^	"' | cut -d'|' -f2
	printf 'heartstone%sUnlocked\n' Alpha Beta Gamma Delta Epsilon Zeta
	grep -o 'return "heartstone[A-Za-z]*Unlocked"' "$MOCK_REPO/scripts/smmHeartstone.ash" | cut -d'"' -f2
} | sort -u | awk '{ printf "user\t%s\t\n", $0 }' > "$DEFAULTS_FILE"

cat > "$FAKE_BIN/unzip" <<EOF
#!/usr/bin/env bash
cat "$DEFAULTS_FILE"
EOF
chmod +x "$FAKE_BIN/unzip"

# Fake `java` that emulates KoLmafia --CLI stdin and --CLI <fixture> modes,
# driven by FAKE_JAVA_MODE for targeted fault injection.
cat > "$FAKE_BIN/java" <<'EOF'
#!/usr/bin/env bash
set -uo pipefail
tz=""
cli_file=""
prev=""
for arg in "$@"; do
	case "$arg" in
		-Duser.timezone=*) tz="${arg#-Duser.timezone=}" ;;
	esac
	if [ "$prev" = "--CLI" ]; then cli_file="$arg"; fi
	prev="$arg"
done

mode="${FAKE_JAVA_MODE:-ok}"
log_file="${FAKE_JAVA_LOG:-}"
wname="$(basename "$(pwd)")"
[ -n "$log_file" ] && printf '%s\n' "$wname" >> "$log_file"

if [ "$mode" = "compile_fail_cancel" ] && [ "$wname" != "w_verify" ]; then
	# Simulate a slow sibling worker that must be cancelled on verify failure.
	[ -n "${FAKE_JAVA_PIDS:-}" ] && printf '%s\n' "$$" >> "$FAKE_JAVA_PIDS"
	exec sleep 30
fi
if [ "$mode" = "compile_fail_cancel" ] && [ "$wname" = "w_verify" ] && [ -n "${FAKE_JAVA_PIDS:-}" ]; then
	# Wait until at least one slow wave-1 sibling has registered its PID.
	for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
		[ -s "$FAKE_JAVA_PIDS" ] && break
		sleep 0.25
	done
fi

emit_cmd() {
	local line="$1"
	line="${line#try; }"
	case "$line" in
		# The recompile alias case (#447): the real alias reloads smmdaily's scripts as the
		# command-line namespace; the fake records a namespace of one script that exists.
		'set commandLineNamespace = '*) namespace="${line#set commandLineNamespace = }" ;;
		'alias recompile => '*) ;;
		recompile) namespace="smmdaily.ash" ;;
		'ash print("SMM_NAMESPACE [" + get_property("commandLineNamespace") + "]")')
			printf 'SMM_NAMESPACE [%s]\n' "$namespace"
			;;
		'ash print("SMM_TZ " + now_to_string("Z"))')
			if [ "$tz" = "Pacific/Chatham" ]; then printf 'SMM_TZ +1345\n'; else printf 'SMM_TZ +0000\n'; fi
			;;
		'ash print("'*'")'*)
			local msg="${line#ash print(\"}"
			msg="${msg%\"*}"
			if [ "$mode" = "missing_end" ] && [[ "$msg" == *"_END_"*"_test_smmConfirmTest@"* ]]; then
				return 0
			fi
			if [ "$mode" = "path_traversal" ] && [[ "$msg" == *"_BEGIN_"*"_test_smmConfirmTest@"* ]]; then
				local prefix="${msg%_test_smmConfirmTest@@@}"
				printf '%s_../../escaped@@@\n' "$prefix"
				printf 'ESCAPED_PAYLOAD\n'
				printf '%s\n' "${prefix/_BEGIN_/_END_}_../../escaped@@@"
			fi
			printf '%s\n' "$msg"
			;;
		'verify '*)
			local target="${line#verify }"
			if { [ "$mode" = "compile_fail" ] || [ "$mode" = "compile_fail_cancel" ]; } && [ "$target" = "GodLobster.ash" ]; then
				printf 'Cannot store string in x of type int (GodLobster.ash, line 1)\n'
			else
				printf 'Script verification complete.\n'
			fi
			;;
		'call zz_smmPlainAdventure.ash')
			printf 'PASS known item hook\nPASS native adventure hook\n'
			;;
		'smmdaily plan')
			printf 'Phase 0: preflight\nclose.report\n'
			;;
		'call diet.ash '*)
			printf 'Stop point: 40\n'
			;;
		'smmDailyJournalFailureTest')
			printf 'smmDaily: could not write data/smm-daily-0.txt (attempt 1 of 3); trying again.\nsmmDaily: could not write data/smm-daily-0.txt (attempt 2 of 3); trying again.\nsmmDaily: could not write the journal\nSMM_DAILY_HALT_IO file=data/smm-daily-0.txt\n'
			;;
		'smmDailyJournalGapTest')
			printf 'smmDaily: journal gap requires reconciliation\n'
			;;
		'smmDailyRolloverTest '*)
			local sc="${line#smmDailyRolloverTest }"
			local w=0; [ "$sc" = "body" ] && w=1
			printf "game day changed; no further task action\nuse 'smmdaily reset' to clear its stale run lock before manual adventuring\nROLLOVER_STATE workers=%d ended=0 wrongDay=0 done= museum=0\n" "$w"
			;;
		'smmDailyForcesFailureTest '*)
			local sc="${line#smmDailyForcesFailureTest }"
			if [ "$sc" = "epoch" ]; then printf 'game day changed; no further task action\n'; else printf 'FORCED_LAUNCH_FIXTURE_ABORT\n'; fi
			printf 'FORCED_LAUNCH_CLEANUP flag=false launches=1\n'
			;;
		'smmBanishRefusalTest '*)
			local sc="${line#smmBanishRefusalTest }"
			local kept='doctor.xray,banish.refusal,2;'
			case "$sc" in
				plan|reserve) printf 'Banish plan refused: Refused banish targets: angry tourist (NOBANISH), shadow slab (Shadow Rift).\n' ;;
				mixed) printf 'Banish plan refused: Refused banish targets: shadow slab (Shadow Rift).\n' ;;
				timeline) printf 'Banish timeline refused: Refused banish targets: angry tourist (NOBANISH), shadow slab (Shadow Rift)\n' ;;
				timeline-ordinary) printf 'Banish timeline refused: Unreserved paid turns cannot cover the common farming horizon\n' ;;
				ordinary) printf 'BANISH_COMMAND_RETURNED\n'; kept="" ;;
			esac
			printf 'BANISH_HOLDS [%sdoctor.xray,another.task,1]\n' "$kept"
			;;
		'smmDailyFenceFailureTest '*)
			local sc="${line#smmDailyFenceFailureTest }"
			local moves=0 halt=" INVARIANT"
			if [ "$sc" = "d1a" ]; then
				printf 'PASS smmDailyFenceFailureTest d1a: 1 checks\n'
				return 0
			fi
			case "$sc" in
				write|garbo) printf 'could not write the fence record\n' ;;
				pending) printf 'pending fence transfer\n' ;;
				ambiguous) printf 'ambiguous pending fence transfer\n'; moves=1 ;;
				corrupt) printf 'unreadable fence records\n' ;;
				conflict) printf 'conflicting fence records\n' ;;
				recover-pending) printf 'smmDaily: pending fence transfer; inspect smmdaily fence-status, then smmdaily unfence\n' ;;
				recover-combat|recover-choice) printf 'smmDaily: cannot auto-unfence during an active fight or choice; resolve the encounter first\n' ;;
				recover-missing) printf 'smmDaily: auto-unfence left fenced items unreconciled (2328:7)\n'; moves=1 ;;
				effective-unknown) printf 'smmDaily: smm.daily.fenceItems names an unknown item: not a real kol item name\n'; halt="" ;;
			esac
			printf 'FENCE_TEST_MOVES %d\nFENCE_TEST_HALT%s\n' "$moves" "$halt"
			[ "$sc" = "garbo" ] && printf 'FENCE_TEST_RESTORED true fixture-original\n'
			;;
		'smmDailyHaltAbortTest')
			printf 'halt-abort fixture\nHALT_ABORT_KIND HALT\nHALT_ABORT_SETTING []\n'
			;;
		'smmCrimboReplayTest')
			# KoLmafia prints the golden lines back with "|" for tabs
			if [ "$mode" = "partial_replay" ]; then
				grep -v '^#' "$FAKE_REPLAY_GOLDEN" | grep -v '^pile	9,-53	' | tr '\t' '|' | sed 's/^/REPLAY|/'
			else
				grep -v '^#' "$FAKE_REPLAY_GOLDEN" | tr '\t' '|' | sed 's/^/REPLAY|/'
			fi
			printf 'SMM_REPLAY_DONE\n'
			;;
		'smmDailyChoirAbortTest garbo')
			printf 'CHOIR_ABORT_KIND garbo [INVARIANT]\nthe demon bells are not confirmed silent\n'
			;;
		'smmDailyChoirAbortTest block')
			printf 'CHOIR_BLOCK_ABORT shed=11045 bells=1001000 morning=[] unconfirmed=[]\ncombat aborted by the script\n'
			;;
		'smmDailyChoirAbortTest route')
			printf 'CHOIR_ABORT_KIND route []\nthe demon bells are not confirmed silent\n'
			;;
		'smmDailyChoiceCleanupAbortTest')
			printf 'CHOICE_CLEANUP_ACTIVE_DURING [20261221:0:0]\nchoice-cleanup fixture: leaving the choice aborted\nCHOICE_CLEANUP_RUNEND\nCHOICE_CLEANUP_ACTIVE []\nCHOICE_CLEANUP_EPOCH []\n'
			;;
		'smmDailyAbortResumeTest 1')
			printf 'ABORT_RESUME_FIXTURE_ABORT\nABORT_RESUME_1 order=[first lab abort] tries=1 failed=false halt=[]\n'
			;;
		'smmDailyAbortResumeTest 2')
			printf 'ABORT_RESUME_FIXTURE_ABORT\nABORT_RESUME_2 order=[first lab abort abort] tries=2 failed=false halt=[]\n'
			;;
		'smmDailyAbortResumeTest 3')
			printf 'ABORT_RESUME_3 order=[first lab abort abort after] tries=2 failed=true halt=[]\n'
			;;
		'smmDailyAbortResumeTest 11')
			printf 'ABORT_RESUME_FIXTURE_ABORT\nABORT_RESUME_11 order=[first lab] tries=1 failed=false halt=[]\n'
			;;
		'smmDailyAbortResumeTest 12')
			printf 'ABORT_RESUME_FIXTURE_ABORT\nABORT_RESUME_12 order=[first lab lab] tries=2 failed=false halt=[]\n'
			;;
		'smmDailyAbortResumeTest 13')
			printf 'ABORT_RESUME_13 order=[first lab lab grind after] tries=2 failed=true halt=[]\n'
			;;
		'smmdaily decisions')
			printf 'smmDaily decisions\nprices: Pricegun context cacheonly\nTask order (plan 1.4)\nDiet commands\nKill switches (plan 1.7): on only when smm.daily.<name> is exactly true\ncrimboGrid: on (default)\ncrimboTurnSplit: off (default)\nOther Crimbo settings\n'
			;;
		'smmDailyDecisionsReadOnlyTest')
			mkdir -p data && : > data/zz_decisions_ro_marker.txt
			printf 'PASS smmDailyDecisionsReadOnlyTest: 1 checks\n'
			;;
		'smmRedirectMoodTest normal')
			printf 'PASS smmRedirectMoodTest: 6 checks\n'
			;;
		'smmRedirectMoodTest abort')
			printf 'REDIRECT_MOOD_EXPECTED_ABORT\nREDIRECT_MOOD_ABORT_RESTORED true\n'
			;;
		exit|'') ;;
		*)
			if [ "$mode" = "abort_one_test" ] && [ "$line" = "smmConfirmTest" ]; then
				printf 'UNEXPECTED_ABORT_SENTINEL\n'
			else
				printf 'PASS %s: 1 checks\n' "$line"
			fi
			;;
	esac
}

if [ -n "$cli_file" ]; then
	printf 'halt-abort fixture\nSMM_DAILY_COMMAND_FAILED\nSMM_ABORT_FILE_CONTINUED\nSMM_SUCCESS_FIXTURE\n'
	exit 0
fi

first=1
namespace=""
while IFS= read -r line; do
	if [ "$first" -eq 1 ]; then first=0; continue; fi
	emit_cmd "$line"
done

if [ "$mode" = "nonzero_after_markers" ] && [ "$wname" = "w_tests_0" ]; then
	exit 17
fi
exit 0
EOF
chmod +x "$FAKE_BIN/java"

run_harness() {
	PATH="$FAKE_BIN:$PATH" SMM_TEST_RUNTIME="$MOCK_RT" FAKE_REPLAY_GOLDEN="$MOCK_REPO/tests/fixtures/crimbo-replay/golden.txt" bash "$MOCK_REPO/tests/smmdaily-tests.sh" 2>&1
}

# 1. Invalid SMM_TEST_JOBS values rejected with exit 2
for bad in 0 00 abc -1; do
	out="$(SMM_TEST_JOBS="$bad" run_harness)"
	rc=$?
	if [ "$rc" -eq 2 ] && grep -q 'SMM_TEST_JOBS must be a positive integer' <<<"$out"; then
		pass "SMM_TEST_JOBS=$bad rejected with exit 2"
	else fail "SMM_TEST_JOBS=$bad should exit 2 (got rc=$rc)"; fi
done

# 2. Invalid SMM_TEST_RUNTIME (existing regular file) exits 2
touch "$TMP/not_a_dir"
out="$(PATH="$FAKE_BIN:$PATH" SMM_TEST_RUNTIME="$TMP/not_a_dir" bash "$MOCK_REPO/tests/smmdaily-tests.sh" 2>&1)"
rc=$?
if [ "$rc" -eq 2 ]; then pass "regular file SMM_TEST_RUNTIME exits 2"
else fail "regular file SMM_TEST_RUNTIME should exit 2 (got rc=$rc)"; fi

# 3. Pre-existing unrelated files & dangling symlinks in shared RUNTIME/{scripts,relay,data} stay untouched
mkdir -p "$MOCK_RT/scripts" "$MOCK_RT/relay" "$MOCK_RT/data"
printf 'KEEP_DATA\n' > "$MOCK_RT/data/user_note.txt"
printf 'KEEP_RELAY\n' > "$MOCK_RT/relay/user_relay.ash"
printf 'SENTINEL_TARGET\n' > "$TMP/sentinel.txt"
ln -sf "$TMP/sentinel.txt" "$MOCK_RT/scripts/smmdaily.ash" 2>/dev/null || true
ln -sf /nonexistent/dangling/file "$MOCK_RT/relay/dangling.ash" 2>/dev/null || true
ln -sf /nonexistent/dangling/file "$MOCK_RT/data/dangling.txt" 2>/dev/null || true

out="$(SMM_TEST_JOBS=04 run_harness)"
rc=$?
if [ "$rc" -eq 0 ] \
	&& grep -q '^PASS smmdaily-tests$' <<<"$out" \
	&& [ "$(grep -c '^ok: ' <<<"$out")" -ge 127 ] \
	&& [ "$(cat "$MOCK_RT/data/user_note.txt")" = "KEEP_DATA" ] \
	&& [ "$(cat "$MOCK_RT/relay/user_relay.ash")" = "KEEP_RELAY" ] \
	&& [ "$(cat "$TMP/sentinel.txt")" = "SENTINEL_TARGET" ]; then
	pass "per-run staging preserves shared runtime files, handles dangling links, and accepts SMM_TEST_JOBS=04"
else
	fail "per-run staging / SMM_TEST_JOBS=04 check failed (rc=$rc)"
	grep -E '^FAIL' <<<"$out" | head -20
	tail -15 <<<"$out"
fi

# 4. Serial mode (SMM_TEST_JOBS=1) passes all checks
out="$(SMM_TEST_JOBS=1 run_harness)"
rc=$?
if [ "$rc" -eq 0 ] && grep -q '^PASS smmdaily-tests$' <<<"$out" && [ "$(grep -c '^ok: ' <<<"$out")" -ge 127 ]; then
	pass "SMM_TEST_JOBS=1 passes all checks"
else fail "SMM_TEST_JOBS=1 failed (rc=$rc)"; fi

# 5. Missing END marker fails its case while subsequent cases in the same shard still pass
out="$(FAKE_JAVA_MODE=missing_end SMM_TEST_JOBS=4 run_harness)"
rc=$?
if [ "$rc" -ne 0 ] && grep -q '^FAIL: smmConfirmTest$' <<<"$out" && grep -q '^ok: PASS smmMayamTest:' <<<"$out"; then
	pass "missing END marker fails the affected case without breaking subsequent shard cases"
else fail "missing END marker resynchronization failed (rc=$rc)"; fi

# 6. Marker ../../ path traversal targeting outside WORK_ROOT is ignored safely
rm -f "$MOCK_RT/escaped.txt" "$MOCK_RT/escaped.done"
out="$(FAKE_JAVA_MODE=path_traversal SMM_TEST_JOBS=4 run_harness)"
rc=$?
if [ "$rc" -eq 0 ] && [ ! -e "$MOCK_RT/escaped.txt" ] && [ ! -e "$MOCK_RT/escaped.done" ]; then
	pass "unscheduled ../../ marker path traversal outside WORK_ROOT is ignored safely"
else fail "marker path traversal check failed (rc=$rc)"; fi

# 7. Worker exiting nonzero after emitting valid markers still fails the suite
out="$(FAKE_JAVA_MODE=nonzero_after_markers SMM_TEST_JOBS=4 run_harness)"
rc=$?
if [ "$rc" -ne 0 ] && grep -q 'exited with status 17' <<<"$out"; then
	pass "nonzero JVM exit after valid markers fails the suite with status diagnostics"
else fail "nonzero JVM exit after valid markers was not caught (rc=$rc)"; fi

# 8. Unexpected abort in one test fails that test without breaking sibling tests
out="$(FAKE_JAVA_MODE=abort_one_test SMM_TEST_JOBS=4 run_harness)"
rc=$?
if [ "$rc" -ne 0 ] && grep -q '^FAIL: smmConfirmTest$' <<<"$out" && grep -q 'UNEXPECTED_ABORT_SENTINEL' <<<"$out" && grep -q '^ok: PASS smmMayamTest:' <<<"$out"; then
	pass "aborted test is isolated and sibling tests in the same shard still pass"
else fail "aborted test isolation failed (rc=$rc)"; fi

# 9. Compile failure under SMM_TEST_JOBS=1 fails fast without launching any other worker
inv_log="$TMP/inv_serial.log"
: > "$inv_log"
out="$(FAKE_JAVA_MODE=compile_fail FAKE_JAVA_LOG="$inv_log" SMM_TEST_JOBS=1 run_harness)"
rc=$?
workers_run="$(tr '\n' ' ' < "$inv_log")"
if [ "$rc" -eq 1 ] && [ "$workers_run" = "w_verify " ] && grep -q '^FAIL: GodLobster.ash does not compile$' <<<"$out"; then
	pass "compile failure under SMM_TEST_JOBS=1 fails fast before launching any test worker"
else fail "compile failure under SMM_TEST_JOBS=1 ran extra workers: [$workers_run] (rc=$rc)"; fi

# 10. Compile failure under SMM_TEST_JOBS=4 cancels slow wave-1 workers and never starts wave 2
inv_log2="$TMP/inv_par.log"
pids_log="$TMP/cancel_pids.log"
: > "$inv_log2"
: > "$pids_log"
t0=$(date +%s)
out="$(FAKE_JAVA_MODE=compile_fail_cancel FAKE_JAVA_LOG="$inv_log2" FAKE_JAVA_PIDS="$pids_log" SMM_TEST_JOBS=4 run_harness)"
rc=$?
t1=$(date +%s)
elapsed=$((t1 - t0))
leftovers="$(find "$MOCK_RT" -maxdepth 1 -name '.work-*' | wc -l)"
alive=0
recorded=0
while IFS= read -r cpid; do
	[ -n "$cpid" ] || continue
	recorded=$((recorded + 1))
	kill -0 "$cpid" 2>/dev/null && alive=$((alive + 1))
done < "$pids_log"
if [ "$rc" -eq 1 ] && [ "$elapsed" -lt 15 ] && [ "$leftovers" -eq 0 ] && [ "$recorded" -ge 1 ] && [ "$alive" -eq 0 ] && ! grep -q '^w_cmdfile$' "$inv_log2" && grep -q '^FAIL: GodLobster.ash does not compile$' <<<"$out"; then
	pass "compile failure under SMM_TEST_JOBS=4 cancels $recorded slow sibling worker(s) in ${elapsed}s with zero surviving PIDs"
else fail "compile failure cancellation failed (rc=$rc elapsed=${elapsed}s leftovers=$leftovers recorded=$recorded alive=$alive)"; fi

# 11. Concurrent invocations sharing one populated SMM_TEST_RUNTIME both pass cleanly
SMM_TEST_JOBS=4 run_harness > "$TMP/conc1.out" 2>&1 &
p1=$!
SMM_TEST_JOBS=4 run_harness > "$TMP/conc2.out" 2>&1 &
p2=$!
wait "$p1"; rc1=$?
wait "$p2"; rc2=$?
leftovers="$(find "$MOCK_RT" -maxdepth 1 -name '.work-*' | wc -l)"
if [ "$rc1" -eq 0 ] && [ "$rc2" -eq 0 ] && [ "$leftovers" -eq 0 ] \
	&& grep -q '^PASS smmdaily-tests$' "$TMP/conc1.out" \
	&& grep -q '^PASS smmdaily-tests$' "$TMP/conc2.out" \
	&& [ "$(grep -c '^ok: ' "$TMP/conc1.out")" -ge 127 ] \
	&& [ "$(grep -c '^ok: ' "$TMP/conc2.out")" -ge 127 ]; then
	pass "concurrent invocations sharing a populated SMM_TEST_RUNTIME both pass cleanly"
else fail "concurrent invocations failed (rc1=$rc1 rc2=$rc2 leftovers=$leftovers)"; fi

# 12. Partial replay output fails and refuses SMM_REPLAY_UPDATE=1 overwrite
golden_before="$(cat "$MOCK_REPO/tests/fixtures/crimbo-replay/golden.txt")"
out="$(FAKE_JAVA_MODE=partial_replay SMM_REPLAY_UPDATE=1 SMM_TEST_JOBS=4 run_harness)"
rc=$?
golden_after="$(cat "$MOCK_REPO/tests/fixtures/crimbo-replay/golden.txt")"
if [ "$rc" -ne 0 ] && grep -q 'pile-count(411!=412)' <<<"$out" && [ "$golden_before" = "$golden_after" ]; then
	pass "partial Crimbo replay output fails without overwriting golden.txt"
else fail "partial Crimbo replay guard failed (rc=$rc)"; fi

echo
if [ "$failures" -eq 0 ]; then echo "PASS smmdaily-harness-tests"; else echo "FAILED smmdaily-harness-tests: $failures"; exit 1; fi
