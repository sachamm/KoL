$ErrorActionPreference = 'Stop'
# Crimbo 2026 plan 1.6 and 5.4d (issue #391): the second-pass gate, the relaunch
# gate, the problem-line classifier's new lines, alerting and the watchdog.
# Fixtures only; KoLmafia is never started, nothing is sent anywhere.
. (Join-Path $PSScriptRoot '..\tools\KolDailyDiagnostics.ps1')
. (Join-Path $PSScriptRoot '..\tools\KolDailyRecovery.ps1')
$script:recoveryChecks = 0
function Assert-Recovery([bool] $Ok, [string] $Reason) { $script:recoveryChecks++; if (-not $Ok) { throw $Reason } }
function Utc([string] $s) { [datetime]::Parse($s, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AdjustToUniversal -bor [Globalization.DateTimeStyles]::AssumeUniversal) }

# --- rollover clock (03:30 UTC) -------------------------------------------------
Assert-Recovery ((Get-KolDailyLastRolloverUtc (Utc '2026-12-21T22:00:00Z')) -eq (Utc '2026-12-21T03:30:00Z')) 'Evening: the last rollover is this morning 03:30 UTC'
Assert-Recovery ((Get-KolDailyLastRolloverUtc (Utc '2026-12-22T02:00:00Z')) -eq (Utc '2026-12-21T03:30:00Z')) 'Before 03:30 UTC the last rollover is the previous day'
Assert-Recovery ((Get-KolDailyLastRolloverUtc (Utc '2026-12-22T03:30:00Z')) -eq (Utc '2026-12-22T03:30:00Z')) 'At rollover the new day has begun'
Assert-Recovery ((Get-KolDailyMinutesToRollover (Utc '2026-12-21T22:00:00Z')) -eq 330) '22:00 UTC is 330 minutes from rollover'
Assert-Recovery ((Get-KolDailyMinutesToRollover (Utc '2026-12-22T02:00:00Z')) -eq 90) '02:00 UTC is 90 minutes from rollover'

# --- what a run printed ------------------------------------------------------------
$halted = "smmDaily: a`n> SMM_DAILY_HALT_TASK_ABORT`nfoo`nSMM_DAILY_HALT_INVARIANT`nSMM_DAILY_HALT_IO now"
$kinds = Get-KolDailyHaltKinds $halted
Assert-Recovery ($kinds.Count -eq 2 -and $kinds[0] -eq 'TASK_ABORT' -and $kinds[1] -eq 'INVARIANT') 'Halt kinds are read from whole marker lines only'
Assert-Recovery ((Get-KolDailyHaltKinds '').Count -eq 0) 'No output, no halt kinds'
Assert-Recovery ((Get-KolDailyDayResult "SMM_DAILY_RESULT INCOMPLETE: x`n> SMM_DAILY_RESULT COMPLETE") -eq 'COMPLETE') 'The last day result counts'
Assert-Recovery ((Get-KolDailyDayResult "SMM_DAILY_RESULT COMPLETE`nSMM_DAILY_RESULT INCOMPLETE: y") -eq 'INCOMPLETE') 'A later incomplete result wins'
Assert-Recovery ((Get-KolDailyDayResult 'nothing') -eq '') 'No result line, no result'
Assert-Recovery ((Get-KolDailyDayResult "SMM_DAILY_RESULT COMPLETE-ish`nSMM_DAILY_RESULT COMPLETE: no") -eq '') 'Only the exact COMPLETE line is a complete day (pre-review P3)'
Assert-Recovery ((Get-KolDailyDayResult "SMM_DAILY_RESULT COMPLETE `r`nx") -eq 'COMPLETE' -and (Get-KolDailyDayResult "SMM_DAILY_RESULT INCOMPLETE") -eq 'INCOMPLETE') 'Trailing blanks, CRLF and a bare INCOMPLETE still parse'
Assert-Recovery ((Get-KolDailyDayResult "SMM_DAILY_RESULT INCOMPLETEX") -eq '') 'INCOMPLETE must end its word'

# --- second pass -----------------------------------------------------------------
$runId = 'a' * 32
$sp = New-KolDailySecondPassCommand $runId
foreach ($gate in 'get_property("_smm.daily.complete") == ""', 'get_property("_smm.daily.haltKind") == ""', 'get_property("_smm.daily.resumeNeeded") == ""',
                  'get_property("_smm.daily.financialHold") == ""', 'get_property("_smm.daily.lastResult") == "INCOMPLETE"', ('get_property("_smm.daily.secondPass") != "' + $runId + '"'),
                  'current_round() == 0 && !handling_choice()', 'get_property("smm.daily.runner") == "true"', 'get_property("smm.daily.dryRun") != "true"',
                  '_smm.daily.runnerAuditEpoch', 'my_id().to_int() > 0') {
 Assert-Recovery ($sp.Contains($gate)) "The second pass is gated on $gate"
}
Assert-Recovery ($sp.StartsWith('try; ash ') -and $sp.IndexOf('set_property("_smm.daily.secondPass"') -lt $sp.IndexOf('cli_execute("smmdaily run")')) 'The second pass marks itself before it runs, so it runs once'
Assert-Recovery ($sp.Contains('abort("smmdaily second pass failed")') -and $sp.Contains('print("DAILY-RUNNER: second pass")')) 'A failed second pass aborts into its else branch and the pass is visible in the output'
$bad = $false; try { New-KolDailySecondPassCommand 'x";abort();"' | Out-Null } catch { $bad = $true }
Assert-Recovery $bad 'The run ID is validated before it goes into a command'

$recovered = "line`nSMM_DAILY_RESULT INCOMPLETE: garbo failed`nDAILY-RUNNER: second pass`nSMM_DAILY_RESULT COMPLETE"
Assert-Recovery (Test-KolDailySupersededResult $recovered 1) 'A first-pass INCOMPLETE that the second pass completed is superseded'
Assert-Recovery (-not (Test-KolDailySupersededResult $recovered 0)) 'Only the result line is superseded'
$stillOpen = "SMM_DAILY_RESULT INCOMPLETE: a`nDAILY-RUNNER: second pass`nSMM_DAILY_RESULT INCOMPLETE: a"
Assert-Recovery (-not (Test-KolDailySupersededResult $stillOpen 0) -and -not (Test-KolDailySupersededResult $stillOpen 2)) 'A second pass that is still incomplete supersedes nothing'
Assert-Recovery (-not (Test-KolDailySupersededResult "SMM_DAILY_RESULT INCOMPLETE: a`nSMM_DAILY_RESULT COMPLETE" 0)) 'Without a second pass nothing is superseded'

# --- relaunch gate ------------------------------------------------------------------
function Decide([bool] $LoggedIn = $true, [bool] $TimedOut = $false, [bool] $Ended = $true, [string[]] $Halts = @(), [double] $Minutes = 300, [bool] $Again = $false,
                [string] $Mode = 'Run', [string] $Day = '', [bool] $Custom = $false, $Started = $null, $Now = $null, [bool] $Money = $false) {
 Get-KolDailyRelaunchDecision -LoggedIn $LoggedIn -TimedOut $TimedOut -BoundaryEnded $Ended -HaltKinds $Halts -MinutesToRollover $Minutes -BufferMinutes 10 `
   -AlreadyRelaunched $Again -Mode $Mode -DayResult $Day -CustomCommands $Custom -StartedUtc $Started -NowUtc $Now -FinancialHold $Money
}
Assert-Recovery (-not (Decide).Relaunch -and (Decide).Reason -eq '') 'A run that reached its end is not relaunched'
Assert-Recovery (-not (Decide -TimedOut $true -Ended $true -Day 'COMPLETE').Relaunch) 'A completed run that hangs on its way out is never relaunched (pre-review P2)'
Assert-Recovery (-not (Decide -TimedOut $true -Ended $true).Relaunch) 'Nor any run that printed its END boundary'
Assert-Recovery (-not (Decide -TimedOut $true -Ended $false -Day 'COMPLETE').Relaunch -and (Decide -TimedOut $true -Ended $false -Day 'COMPLETE').Why -match 'complete') 'A day already complete is not relaunched'
Assert-Recovery ((Decide -TimedOut $true -Ended $false).Relaunch) 'An idle-timeout kill relaunches'
Assert-Recovery ((Decide -LoggedIn $false -Ended $false).Relaunch -and (Decide -LoggedIn $false -Ended $false).Reason -match 'login') 'A failed login relaunches'
Assert-Recovery ((Decide -Ended $false).Relaunch -and (Decide -Ended $false).Reason -match 'exited') 'An exit without the END boundary relaunches'
Assert-Recovery (-not (Decide -Ended $false -Minutes 70).Relaunch -and (Decide -Ended $false -Minutes 70).Why -match 'rollover') 'Not within rolloverBufferMin + 60 minutes of rollover'
Assert-Recovery ((Decide -Ended $false -Minutes 71).Relaunch) 'Just outside the window relaunches'
$crossed = Decide -Ended $false -Minutes 1400 -Started (Utc '2026-12-22T03:25:00Z') -Now (Utc '2026-12-22T03:35:00Z')
Assert-Recovery (-not $crossed.Relaunch -and $crossed.Why -match 'rollover passed') 'A first attempt killed after rollover is not relaunched into the new day (pre-review P2)'
Assert-Recovery ((Decide -Ended $false -Started (Utc '2026-12-21T20:00:00Z') -Now (Utc '2026-12-21T22:00:00Z') -Minutes 330).Relaunch) 'Within one game day the relaunch is allowed'
Assert-Recovery (-not (Decide -Ended $false -Custom $true).Relaunch -and (Decide -Ended $false -Custom $true).Why -match 'AfterLoginCommands') 'Custom login commands are never replayed by a relaunch (pre-review P2)'
Assert-Recovery (-not (Decide -LoggedIn $false -Ended $true).Relaunch) 'The END boundary wins over a missing login line (second pre-review P2)'
Assert-Recovery (-not (Decide -Ended $false -Money $true).Relaunch -and (Decide -Ended $false -Money $true).Why -match 'financial') 'An open financial question blocks the relaunch as it blocks the second pass (second pre-review P2)'
Assert-Recovery (Test-KolDailyFinancialHold "x`n> smmDaily: financial review required: price audit incomplete: 1 unknown averages, 0 unchecked items, and 1 quoted requests over the price cap") 'A financial review line is a hold'
Assert-Recovery (Test-KolDailyFinancialHold 'smmDaily: spending warning (the day can still finish): recorded spending exceeds the shared cap by 5 Meat, including diet purchases') 'Spending over the shared cap is a hold'
Assert-Recovery (-not (Test-KolDailyFinancialHold 'smmDaily: price audit warning (the day can still finish): price audit incomplete: 0 unknown averages, 1 unchecked items; no quoted request is over the price cap')) 'A price audit warning alone is not a hold'
Assert-Recovery (-not (Decide -Ended $false -Again $true).Relaunch) 'Only one relaunch: a relaunch that hangs is not retried'
foreach ($k in 'INVARIANT','HALT','IO','CRITICAL_EXHAUSTED','TASK_STOP') {
 Assert-Recovery (-not (Decide -Ended $false -Halts @($k)).Relaunch) "No relaunch after a deliberate $k stop (the login clears the halt kind)"
}
Assert-Recovery ((Decide -Ended $false -Halts @('TASK_ABORT')).Relaunch) 'A task abort alone may relaunch (the resume chain handles those in-session too)'
Assert-Recovery (-not (Decide -Ended $false -Mode 'Plan').Relaunch) 'A plan run is never relaunched'
# --- classifier and warnings --------------------------------------------------------
foreach ($quiet in 'SMM_DAILY_PRICE_AUDIT INCOMPLETE_WARNING', 'DAILY-RUNNER: second pass', 'smmDaily: price audit warning (the day can still finish): price audit incomplete: 0 unknown averages, 2 unchecked items; no quoted request is over the price cap') {
 Assert-Recovery (-not (Test-KolDailyProblemLine $quiet)) "Not an error line: $quiet"
}
Assert-Recovery (Test-KolDailyProblemLine 'SMM_DAILY_COMMAND_FAILED: the second pass aborted') 'A second pass that aborts is an error line'
Assert-Recovery (Test-KolDailyProblemLine 'SMM_DAILY_PRICE_AUDIT UNVERIFIED') 'An unverified audit stays an error line'
$pw = Get-KolDailyPriceAuditWarnings "x`n> smmDaily: price audit warning (the day can still finish): price audit incomplete: 1 unknown averages, 0 unchecked items; no quoted request is over the price cap`ny"
Assert-Recovery ($pw.Count -eq 1 -and $pw[0].StartsWith('price audit incomplete: 1 unknown')) 'The price audit warning goes to latest.json warnings'

# --- alerts --------------------------------------------------------------------------
$push = New-KolDailyPushMessage 'error' 4 'C:\runlogs\daily\daily-20261221-210000-0123abcd.log'
Assert-Recovery ($push -eq 'KoL daily: error (4 error lines). Log: daily-20261221-210000-0123abcd.log') 'The pushed text carries no diagnostic line and no path (pre-review P2)'
$runnerSource = Get-Content (Join-Path $PSScriptRoot '..\tools\KolDailyRecovery.ps1') -Raw
Assert-Recovery ($runnerSource.Contains('-Body $(if ($PushMessage) { $PushMessage } else { $Title })') -and -not $runnerSource.Contains('-Body $Message')) 'Only the push message (or the title) is posted, never the local alert text'
$msg = New-KolDailyAlertMessage 'error' @('one', ('x' * 300), 'three', 'four') 'C:\log.txt'
Assert-Recovery ($msg.StartsWith('KoL daily: error.') -and $msg.Contains('one') -and $msg.Contains('three') -and -not $msg.Contains('four') -and $msg.Contains('...') -and $msg.EndsWith('Log: C:\log.txt')) 'The alert names the first three errors, shortened, and the log'
$fixture = Join-Path $PSScriptRoot ('.runtime\recovery\' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $fixture | Out-Null
$savedUrl = $env:KOL_DAILY_ALERT_URL
try {
 $env:KOL_DAILY_ALERT_URL = $null
 $sent = Send-KolDailyAlert 'KoL daily: error' 'fixture message' $fixture -NoToast
 Assert-Recovery ($sent.Count -eq 1 -and $sent[0] -eq 'file') 'Without a toast or a push URL only the alert file is written'
 Assert-Recovery ((Get-Content (Join-Path $fixture 'alert-latest.txt') -Raw).Contains('fixture message')) 'The alert file holds the message'
 $missing = Join-Path $fixture 'not-yet\daily'
 $sent = Send-KolDailyAlert 'KoL daily watchdog' 'no run' $missing -NoToast
 Assert-Recovery ($sent -contains 'file' -and (Test-Path (Join-Path $missing 'alert-latest.txt'))) 'A missing log folder is created for the alert (pre-review P2)'
 $env:KOL_DAILY_ALERT_URL = 'http://127.0.0.1:9/never'
 $sent = Send-KolDailyAlert 'KoL daily: error' 'fixture' $fixture -NoToast -NoPush
 Assert-Recovery ($sent -notcontains 'push') '-NoPush sends nothing even with a URL set'
} finally { $env:KOL_DAILY_ALERT_URL = $savedUrl; Remove-Item -Recurse -Force $fixture -ErrorAction SilentlyContinue }

# --- watchdog ---------------------------------------------------------------------------
$now = Utc '2026-12-21T23:30:00Z'
Assert-Recovery ((Get-KolDailyWatchdogVerdict @() $now 'Tquilla') -match 'has not run for Tquilla since rollover') 'A runner that never started alerts'
$yesterday = [pscustomobject]@{ username = 'Tquilla'; started = '2026-12-21T02:00:00.0000000Z'; result = 'ok'; dayResult = 'COMPLETE'; finished = 'x' }
Assert-Recovery ((Get-KolDailyWatchdogVerdict @($yesterday) $now 'Tquilla') -match 'has not run for Tquilla since rollover') "Yesterday's complete day does not count"
$failed = [pscustomobject]@{ username = 'Tquilla'; started = '2026-12-21T21:00:00.0000000+00:00'; result = 'error'; dayResult = 'INCOMPLETE'; finished = 'x' }
$v = Get-KolDailyWatchdogVerdict @($yesterday, $failed) $now 'Tquilla'
Assert-Recovery ($v -match 'no run since rollover reported a complete day' -and $v -match 'result error' -and $v -match 'INCOMPLETE') 'An incomplete day alerts with its last result'
$killed = [pscustomobject]@{ username = 'Tquilla'; started = (Utc '2026-12-21T22:00:00Z'); result = 'running'; dayResult = $null; finished = $null }
Assert-Recovery ((Get-KolDailyWatchdogVerdict @($killed) $now 'Tquilla') -match 'still running or killed') 'A runner that never finished alerts (dates read as DateTime too)'
$done = [pscustomobject]@{ username = 'Tquilla'; started = '2026-12-21T22:10:00.0000000Z'; result = 'warning'; dayResult = 'COMPLETE'; finished = 'x' }
Assert-Recovery ((Get-KolDailyWatchdogVerdict @($failed, $done) $now 'tquilla') -eq '') 'A complete day since rollover is quiet (the account name ignores case)'
$other = [pscustomobject]@{ username = 'SomeoneElse'; started = '2026-12-21T22:10:00.0000000Z'; result = 'ok'; dayResult = 'COMPLETE'; finished = 'x' }
Assert-Recovery ((Get-KolDailyWatchdogVerdict @($failed, $other) $now 'Tquilla') -match 'no run since rollover') "Another account's complete day does not count (pre-review P2)"
$legacy = [pscustomobject]@{ started = '2026-12-21T22:10:00.0000000Z'; result = 'ok'; dayResult = 'COMPLETE'; finished = 'x' }
Assert-Recovery ((Get-KolDailyWatchdogVerdict @($legacy) $now 'Tquilla') -match 'has not run') 'A status with no account recorded is ignored'
$future = [pscustomobject]@{ username = 'Tquilla'; started = '2026-12-22T01:00:00.0000000Z'; result = 'ok'; dayResult = 'COMPLETE'; finished = 'x' }
Assert-Recovery ((Get-KolDailyWatchdogVerdict @($future) $now 'Tquilla') -match 'has not run') 'A status dated after now does not count (second pre-review P3)'
$broken = [pscustomobject]@{ username = 'Tquilla'; started = 'not a date'; result = 'ok'; dayResult = 'COMPLETE'; finished = 'x' }
Assert-Recovery ((Get-KolDailyWatchdogVerdict @($broken, $done) $now 'Tquilla') -eq '') 'A malformed date is skipped, not fatal (pre-review P3)'
$boolDay = [pscustomobject]@{ username = 'Tquilla'; started = $done.started; result = 'ok'; dayResult = $true; finished = 'x' }
$lowerDay = [pscustomobject]@{ username = 'Tquilla'; started = $done.started; result = 'ok'; dayResult = 'complete'; finished = 'x' }
$jsonDay = '{"username":"Tquilla","started":"2026-12-21T22:10:00.0000000Z","result":"ok","dayResult":true,"finished":"x"}' | ConvertFrom-Json
Assert-Recovery ((Get-KolDailyWatchdogVerdict @($boolDay) $now 'Tquilla') -match 'no run since rollover' -and (Get-KolDailyWatchdogVerdict @($lowerDay) $now 'Tquilla') -match 'no run since rollover' -and (Get-KolDailyWatchdogVerdict @($jsonDay) $now 'Tquilla') -match 'no run since rollover') 'Only the exact string COMPLETE counts, not a JSON true or another case (pre-review P3)'
# Game-day attribution (#409 P2): pre-rollover start that logged in after 03:30 UTC satisfies today; yesterday's gameDate or ambiguous boundaries never do.
. (Join-Path $PSScriptRoot '..\tools\KolDailyEvidence.ps1')
$preRollNow = Utc '2026-12-22T23:30:00Z'
$gdId = '11112222333344445555666677778888'
$gdTextOk = ("SMM_DAILY_BOUNDARY $gdId START 20261222:5:123 10 5 1000 500", 'SMM_DAILY_RESULT COMPLETE', "SMM_DAILY_BOUNDARY $gdId END 20261222:5:123 20 0 2000 500") -join "`n"
$gdFromText = Get-KolDailyGameDate (Get-KolDailyAttemptBoundaries $gdTextOk $gdId)
$preStartToday = [pscustomobject]@{ username = 'Tquilla'; started = (Utc '2026-12-22T03:25:00Z').ToString('o'); gameDate = $gdFromText; result = 'ok'; dayResult = 'COMPLETE'; finished = 'x' }
$preStartYday  = [pscustomobject]@{ username = 'Tquilla'; started = (Utc '2026-12-22T03:25:00Z').ToString('o'); gameDate = '20261221'; result = 'ok'; dayResult = 'COMPLETE'; finished = 'x' }
$postStartYday = [pscustomobject]@{ username = 'Tquilla'; started = (Utc '2026-12-22T03:32:00Z').ToString('o'); gameDate = '20261221'; result = 'ok'; dayResult = 'COMPLETE'; finished = 'x' }
$endOnlyText = ('SMM_DAILY_RESULT COMPLETE', "SMM_DAILY_BOUNDARY $gdId END 20261222:5:123 20 0 2000 500") -join "`n"
$badStartText = ("SMM_DAILY_BOUNDARY $gdId START bad 10 5 1000 500", "SMM_DAILY_BOUNDARY $gdId END 20261222:5:123 20 0 2000 500") -join "`n"
$zeroStartText = ("SMM_DAILY_BOUNDARY $gdId START 20261222:5:0 10 5 1000 500", "SMM_DAILY_BOUNDARY $gdId END 20261222:5:123 20 0 2000 500") -join "`n"
$crossText = ("SMM_DAILY_BOUNDARY $gdId START 20261221:5:123 10 5 1000 500", "SMM_DAILY_BOUNDARY $gdId END 20261222:5:123 20 0 2000 500") -join "`n"
$playerChangeText = ("SMM_DAILY_BOUNDARY $gdId START 20261222:5:123 10 5 1000 500", "SMM_DAILY_BOUNDARY $gdId END 20261222:5:456 20 0 2000 500") -join "`n"
$ascChangeText = ("SMM_DAILY_BOUNDARY $gdId START 20261222:5:123 10 5 1000 500", "SMM_DAILY_BOUNDARY $gdId END 20261222:6:123 20 0 2000 500") -join "`n"
$zeroEndText = ("SMM_DAILY_BOUNDARY $gdId START 20261221:5:123 10 5 1000 500", "SMM_DAILY_BOUNDARY $gdId END 20261222:5:0 20 0 2000 500") -join "`n"
$ydayStartOnlyText = ("SMM_DAILY_BOUNDARY $gdId START 20261221:5:123 10 5 1000 500", 'SMM_DAILY_RESULT COMPLETE') -join "`n"
$todayStartOnlyText = ("SMM_DAILY_BOUNDARY $gdId START 20261222:5:123 10 5 1000 500", 'SMM_DAILY_RESULT COMPLETE') -join "`n"
Assert-Recovery ($gdFromText -ceq '20261222' -and (Get-KolDailyWatchdogVerdict @($preStartToday) $preRollNow 'Tquilla') -eq '') 'Parsed matching boundaries attribute pre-rollover launch to today'
Assert-Recovery ((Get-KolDailyWatchdogVerdict @($preStartYday) $preRollNow 'Tquilla') -match 'has not run') 'Pre-rollover start with yesterday''s gameDate does not satisfy today'
Assert-Recovery ((Get-KolDailyWatchdogVerdict @($postStartYday) $preRollNow 'Tquilla') -match 'has not run') 'Post-rollover start with yesterday''s gameDate does not satisfy today'
foreach ($badText in @($endOnlyText, $badStartText, $zeroStartText, $crossText, $playerChangeText, $ascChangeText, $zeroEndText)) {
 $gd = Get-KolDailyGameDate (Get-KolDailyAttemptBoundaries $badText $gdId)
 $st = [pscustomobject]@{ username = 'Tquilla'; started = (Utc '2026-12-22T03:32:00Z').ToString('o'); gameDate = $gd; result = 'ok'; dayResult = 'COMPLETE'; finished = 'x' }
 Assert-Recovery ($gd -ceq 'mismatch' -and (Get-KolDailyWatchdogVerdict @($st) $preRollNow 'Tquilla') -match 'has not run') "Ambiguous boundary text yields mismatch ($gd)"
}
$gdYdayOnly = Get-KolDailyGameDate (Get-KolDailyAttemptBoundaries $ydayStartOnlyText $gdId)
$stYdayOnly = [pscustomobject]@{ username = 'Tquilla'; started = (Utc '2026-12-22T03:32:00Z').ToString('o'); gameDate = $gdYdayOnly; result = 'ok'; dayResult = 'COMPLETE'; finished = 'x' }
Assert-Recovery ($gdYdayOnly -ceq '20261221' -and (Get-KolDailyWatchdogVerdict @($stYdayOnly) $preRollNow 'Tquilla') -match 'has not run') 'Yesterday START-only with post-rollover started does not satisfy today'
$gdTodayOnly = Get-KolDailyGameDate (Get-KolDailyAttemptBoundaries $todayStartOnlyText $gdId)
$stTodayOnly = [pscustomobject]@{ username = 'Tquilla'; started = (Utc '2026-12-22T03:32:00Z').ToString('o'); gameDate = $gdTodayOnly; result = 'error'; dayResult = 'COMPLETE'; finished = 'x' }
$evTodayOnly = Get-KolDailyRunEvidence $todayStartOnlyText $gdId ([pscustomobject]@{digest='a'}) ([pscustomobject]@{digest='a'}) 'Run' $true
Assert-Recovery ($gdTodayOnly -ceq '20261222' -and (Get-KolDailyWatchdogVerdict @($stTodayOnly) $preRollNow 'Tquilla') -eq '' -and -not $evTodayOnly.candidateForLiveReview) 'Current-day START + COMPLETE with missing END satisfies watchdog/catch-up but stays ineligible for live review'
$badEndObj = [pscustomobject]@{ start = [pscustomobject]@{ epoch = '20261221:5:123' }; end = [pscustomobject]@{ epoch = 'bad' } }
Assert-Recovery ((Get-KolDailyGameDate $badEndObj) -ceq 'mismatch') 'Malformed END epoch yields mismatch'
Assert-Recovery ($null -eq (Get-KolDailyGameDate (Get-KolDailyAttemptBoundaries 'no boundaries' $gdId))) 'Absent boundaries yield null (timestamp fallback)'
$statusDir = Join-Path $PSScriptRoot ('.runtime\recovery\' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $statusDir | Out-Null
try {
 Assert-Recovery ((Read-KolDailyStatuses (Join-Path $statusDir 'missing')).Count -eq 0) 'No log folder, no statuses'
 '{"username":"Tquilla","started":"2026-12-21T22:10:00.0000000Z","result":"ok","dayResult":"COMPLETE"}' | Set-Content (Join-Path $statusDir 'daily-20261221-221000-0123abcd.json')
 '{"started":"2026-12-21T22:20:00.0000000Z","result":"ok","dayResult":"COMPLETE"}' | Set-Content (Join-Path $statusDir 'latest.json')
 '{"started":"2026-12-21T22:30:00.0000000Z","result":"ok","dayResult":"COMPLETE"}' | Set-Content (Join-Path $statusDir 'daily-20261221-223000-0123abcd-nologin.json')
 '{"runId":"x"}' | Set-Content (Join-Path $statusDir 'daily-20261221-221000-0123abcd.evidence.json')
 'not json' | Set-Content (Join-Path $statusDir 'daily-20261221-224000-89abcdef.json')
 $read = Read-KolDailyStatuses $statusDir
 Assert-Recovery ($read.Count -eq 1 -and $read[0].dayResult -eq 'COMPLETE') 'Only dated run statuses are read (not latest.json, the harness or evidence files); unreadable ones are skipped'
 Assert-Recovery ((Get-KolDailyWatchdogVerdict $read $now 'Tquilla') -eq '') 'The watchdog reads a complete day from the files'
} finally { Remove-Item -Recurse -Force $statusDir -ErrorAction SilentlyContinue }

# --- catch-up and an operator halt (#414) --------------------------------------------------
# Sacha's times: the 21:00 run is 05:00 UTC, the 09:00 catch-up 17:00 UTC of the same game day.
$cuNow = Utc '2026-12-22T17:00:00Z'
function HaltStatus([string] $Started, $Halts = @('HALT'), [string] $User = 'Tquilla', $GameDate = '20261222', $Mode = 'Run', $LoggedIn = $true, $Day = 'INCOMPLETE') {
 [pscustomobject]@{ username = $User; started = $Started; gameDate = $GameDate; mode = $Mode; loggedIn = $LoggedIn; result = 'error'; dayResult = $Day; haltKinds = $Halts; finished = 'x' }
}
$mixedKinds = Get-KolDailyStatusHaltKinds @("a`nSMM_DAILY_HALT_TASK_ABORT`nb", "> SMM_DAILY_HALT_HALT`nSMM_DAILY_HALT_TASK_ABORT")
Assert-Recovery ($mixedKinds.Count -eq 2 -and $mixedKinds[0] -ceq 'TASK_ABORT' -and $mixedKinds[1] -ceq 'HALT') 'The status records every attempt''s halt kinds, in order, each once'
Assert-Recovery ((Get-KolDailyStatusHaltKinds @()).Count -eq 0 -and (Get-KolDailyStatusHaltKinds @('', 'nothing')).Count -eq 0) 'No halt printed, no halt kinds'
$evening = HaltStatus '2026-12-22T05:00:00.0000000Z'
$hold = Get-KolDailyCatchUpSkipReason @($evening) $cuNow 'Tquilla'
Assert-Recovery ($hold -match 'operator halt \(smm\.daily\.halt\) stopped the run started 2026-12-22 05:00:00Z') "The morning catch-up leaves a day an operator halt stopped ($hold)"
Assert-Recovery ((Get-KolDailyCatchUpSkipReason @((HaltStatus '2026-12-22T05:00:00.0000000Z' @())) $cuNow 'Tquilla') -eq '') 'An unfinished day with no operator halt is still caught up'
Assert-Recovery ((Get-KolDailyCatchUpSkipReason @() $cuNow 'Tquilla') -eq '') 'A day nothing ran on is still caught up'
foreach ($other in 'TASK_ABORT', 'TASK_STOP', 'INVARIANT', 'IO', 'CRITICAL_EXHAUSTED') {
 Assert-Recovery ((Get-KolDailyCatchUpSkipReason @((HaltStatus '2026-12-22T05:00:00.0000000Z' @($other))) $cuNow 'Tquilla') -eq '') "Only an operator halt holds the catch-up, not $other"
}
Assert-Recovery ((Get-KolDailyCatchUpSkipReason @((HaltStatus '2026-12-22T05:00:00.0000000Z' @('TASK_ABORT', 'HALT'))) $cuNow 'Tquilla') -match 'operator halt') 'An operator halt among other kinds holds'
$doneLater = HaltStatus '2026-12-22T07:00:00.0000000Z' @() -Day 'COMPLETE'
Assert-Recovery ((Get-KolDailyCatchUpSkipReason @($evening, $doneLater) $cuNow 'Tquilla') -eq 'a run since the last rollover completed the day') 'A complete day is reported as complete'
Assert-Recovery ((Get-KolDailyCatchUpSkipReason @((HaltStatus '2026-12-21T05:00:00.0000000Z' -GameDate '20261221')) $cuNow 'Tquilla') -eq '') "Yesterday's operator halt does not hold today"
Assert-Recovery ((Get-KolDailyCatchUpSkipReason @((HaltStatus '2026-12-22T03:25:00.0000000Z')) $cuNow 'Tquilla') -match 'operator halt') 'A run started before rollover that played today holds by its gameDate'
Assert-Recovery ((Get-KolDailyCatchUpSkipReason @((HaltStatus '2026-12-22T03:25:00.0000000Z' -GameDate '20261221')) $cuNow 'Tquilla') -eq '') 'A run that started and played before rollover does not'
foreach ($gd in 'mismatch', $null, '') {
 Assert-Recovery ((Get-KolDailyCatchUpSkipReason @((HaltStatus '2026-12-22T05:00:00.0000000Z' -GameDate $gd)) $cuNow 'Tquilla') -match 'operator halt') "A halt since rollover holds whatever its gameDate ('$gd'): attributed generously"
}
Assert-Recovery ((Get-KolDailyCatchUpSkipReason @((HaltStatus '2026-12-22T05:00:00.0000000Z' -User 'SomeoneElse')) $cuNow 'Tquilla') -eq '') "Another account's halt does not hold this one"
Assert-Recovery ((Get-KolDailyCatchUpSkipReason @((HaltStatus '2026-12-22T05:00:00.0000000Z' -User 'TQUILLA')) $cuNow ' tquilla ') -match 'operator halt') 'The account name ignores case'
Assert-Recovery ((Get-KolDailyCatchUpSkipReason @((HaltStatus '2026-12-22T18:00:00.0000000Z')) $cuNow 'Tquilla') -eq '') 'A status dated after now does not count'
# A later run that was started to run the day (not a catch-up: those exit first) releases the hold.
$manual = HaltStatus '2026-12-22T07:00:00.0000000Z' @()
Assert-Recovery ((Get-KolDailyCatchUpSkipReason @($evening, $manual) $cuNow 'Tquilla') -eq '') 'A later logged-in run without a halt takes the day on: the catch-up may finish it'
Assert-Recovery ((Get-KolDailyCatchUpSkipReason @($manual, (HaltStatus '2026-12-22T08:00:00.0000000Z')) $cuNow 'Tquilla') -match '08:00:00Z') 'A run before the halt does not release it'
Assert-Recovery ((Get-KolDailyCatchUpSkipReason @($evening, (HaltStatus '2026-12-22T07:00:00.0000000Z')) $cuNow 'Tquilla') -match '07:00:00Z') 'A later run that an operator halt stopped again holds'
Assert-Recovery ((Get-KolDailyCatchUpSkipReason @($evening, (HaltStatus '2026-12-22T07:00:00.0000000Z' @() -Mode 'Plan')) $cuNow 'Tquilla') -match 'operator halt') 'A later plan does not release it'
Assert-Recovery ((Get-KolDailyCatchUpSkipReason @($evening, (HaltStatus '2026-12-22T07:00:00.0000000Z' @() -LoggedIn $false)) $cuNow 'Tquilla') -match 'operator halt') 'A later run that never logged in does not release it'
Assert-Recovery ((Get-KolDailyCatchUpSkipReason @($evening, (HaltStatus '2026-12-22T07:00:00.0000000Z' @() -User 'SomeoneElse')) $cuNow 'Tquilla') -match 'operator halt') "Another account's later run does not release it"
# A status file is untyped JSON: only the exact string HALT holds, only a real true releases.
Assert-Recovery ((Get-KolDailyCatchUpSkipReason @((HaltStatus '2026-12-22T05:00:00.0000000Z' 'HALT')) $cuNow 'Tquilla') -match 'operator halt') 'A single halt kind written as a bare string still holds'
foreach ($notHalt in $true, 'halt', 'HALTED', 4, $null) {
 Assert-Recovery ((Get-KolDailyCatchUpSkipReason @((HaltStatus '2026-12-22T05:00:00.0000000Z' $notHalt)) $cuNow 'Tquilla') -eq '') "Only the exact string HALT is an operator halt, not '$notHalt'"
}
foreach ($notTrue in 'true', 1, $null) {
 Assert-Recovery ((Get-KolDailyCatchUpSkipReason @($evening, (HaltStatus '2026-12-22T07:00:00.0000000Z' @() -LoggedIn $notTrue)) $cuNow 'Tquilla') -match 'operator halt') "Only a real true loggedIn releases the hold, not '$notTrue'"
}
$legacyHalt = '{"username":"Tquilla","started":"2026-12-22T05:00:00.0000000Z","result":"error","dayResult":"INCOMPLETE"}' | ConvertFrom-Json
Assert-Recovery ((Get-KolDailyCatchUpSkipReason @($legacyHalt) $cuNow 'Tquilla') -eq '') 'A status written before haltKinds existed is caught up as before'
# What the runner writes is what the catch-up reads, in either PowerShell.
$haltDir = Join-Path $PSScriptRoot ('.runtime\recovery\halt-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $haltDir | Out-Null
try {
 foreach ($written in @(@('HALT'), @('TASK_ABORT', 'HALT'), @())) {
  $record = [ordered]@{ started = '2026-12-22T05:00:00.0000000Z'; mode = 'Run'; result = 'error'; loggedIn = $true; username = 'Tquilla'; gameDate = '20261222'; dayResult = 'INCOMPLETE'; haltKinds = (Get-KolDailyStatusHaltKinds @(($written | ForEach-Object { "SMM_DAILY_HALT_$_" }) -join "`n")) }
  Write-KolDailyJson (Join-Path $haltDir 'daily-20261221-210000-0123abcd.json') $record
  $readBack = Read-KolDailyStatuses $haltDir
  Assert-Recovery ($readBack.Count -eq 1 -and (@($readBack[0].haltKinds) -join ',') -ceq ($written -join ',')) "haltKinds [$($written -join ',')] survive the status file"
  Assert-Recovery (((Get-KolDailyCatchUpSkipReason $readBack $cuNow 'Tquilla') -match 'operator halt') -eq ($written -ccontains 'HALT')) "The catch-up reads [$($written -join ',')] back from the file"
 }
} finally { Remove-Item -Recurse -Force $haltDir -ErrorAction SilentlyContinue }
# In the session: a catch-up neither clears a HALT nor starts smmdaily while it is set.
$cuReset = New-KolDailyCatchUpResetCommand
$cuRun = New-KolDailyCatchUpRunCommand
Assert-Recovery ($cuReset.StartsWith('ash if (get_property("_smm.daily.haltKind") == "HALT") print("DAILY-RUNNER: catch-up held by an operator halt (smm.daily.halt)"); else { ') -and $cuReset.EndsWith(' }')) 'A catch-up reports a HALT left in the session and clears nothing'
foreach ($cleared in '_smm.daily.resumeNeeded', '_smm.daily.haltKind', '_smm.daily.lastResult') {
 Assert-Recovery ($cuReset.IndexOf('set_property("' + $cleared + '", "");') -gt $cuReset.IndexOf('else {')) "Without a HALT the catch-up clears $cleared as every run does"
}
Assert-Recovery ($cuRun -ceq 'try; ash if (get_property("_smm.daily.haltKind") != "HALT" && !cli_execute("smmdaily run")) abort("smmdaily run failed");') 'A catch-up starts smmdaily only without a HALT; a failed run still aborts into the else branch'
Assert-Recovery (Test-KolDailyCatchUpHeld "x`n> DAILY-RUNNER: catch-up held by an operator halt (smm.daily.halt)`r`ny") 'The held line is recognised in the output'
Assert-Recovery (-not (Test-KolDailyCatchUpHeld ('> ' + $cuReset)) -and -not (Test-KolDailyCatchUpHeld 'DAILY-RUNNER: logged in as Tquilla') -and -not (Test-KolDailyCatchUpHeld '')) 'An echoed command or any other line is not the held line'

# --- the watchdog's verdict and push (#402) ------------------------------------------------
$evil = [pscustomobject]@{ username = 'Tquilla'; started = (Utc '2026-12-21T10:00:00Z').ToString('o'); result = "error`nhttps://evil.example/?Tquilla"; dayResult = 'INCOMPLETE<script>' }
$v = Get-KolDailyWatchdogVerdict @($evil) (Utc '2026-12-21T22:00:00Z') 'Tquilla'
Assert-Recovery ($v -match 'result unknown, day result none' -and $v -notmatch 'evil|script') "The verdict echoes only known values ($v)"
$push = Get-KolDailyWatchdogPushMessage
Assert-Recovery ($push -notmatch 'Tquilla' -and $push -match '^KoL daily watchdog: ') 'The watchdog push is one fixed line without the account name'
# The real watchdog script, in its own process, against a local listener that
# stands in for KOL_DAILY_ALERT_URL: the body it posts is the fixed line.
$wdRoot = Join-Path $PSScriptRoot ('.runtime\recovery\wd-' + [guid]::NewGuid().ToString('N'))
$wdLogs = Join-Path $wdRoot 'runlogs\daily'
$null = New-Item -ItemType Directory -Force $wdLogs
$listener = [Net.Sockets.TcpListener]::new([Net.IPAddress]::Loopback, 0)
$savedUrl = $env:KOL_DAILY_ALERT_URL
$wdChild = $null
try {
 $nowIso = [datetime]::UtcNow.AddMinutes(-1).ToString('o')
 $evilStatus = [ordered]@{ username = 'Tquilla'; started = $nowIso; result = "error`nhttps://evil.example/?Tquilla"; dayResult = 'INCOMPLETE<script>' }
 [IO.File]::WriteAllText((Join-Path $wdLogs 'daily-20261221-100000-0123abcd.json'), ($evilStatus | ConvertTo-Json))
 $listener.Start()
 $env:KOL_DAILY_ALERT_URL = 'http://127.0.0.1:' + $listener.LocalEndpoint.Port + '/'
 $shellExe = (Get-Process -Id $PID).Path
 $wdChild = Microsoft.PowerShell.Management\Start-Process -FilePath $shellExe -PassThru -WindowStyle Hidden -ArgumentList @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File',
  ('"' + (Join-Path $PSScriptRoot '..\tools\Invoke-KolDailyWatchdog.ps1') + '"'), '-MafiaRoot', ('"' + $wdRoot + '"'), '-Username', 'Tquilla', '-NoToast')
 $deadline = [datetime]::UtcNow.AddSeconds(90)
 while (-not $listener.Pending() -and [datetime]::UtcNow -lt $deadline -and -not $wdChild.HasExited) { Start-Sleep -Milliseconds 100 }
 Assert-Recovery ($listener.Pending()) 'The watchdog posts to the alert URL'
 $client = $listener.AcceptTcpClient()
 try {
  $stream = $client.GetStream(); $stream.ReadTimeout = 10000
  $buffer = New-Object byte[] 65536; $got = New-Object IO.MemoryStream; $headerEnd = -1; $length = 0
  while ($true) {
   $n = $stream.Read($buffer, 0, $buffer.Length); if ($n -le 0) { break }
   $got.Write($buffer, 0, $n)
   $sofar = [Text.Encoding]::UTF8.GetString($got.ToArray())
   if ($headerEnd -lt 0) {
    $headerEnd = $sofar.IndexOf("`r`n`r`n")
    if ($headerEnd -ge 0) {
     if ($sofar -match '(?im)^Content-Length:\s*(\d+)') { $length = [int]$Matches[1] }
     if ($sofar -match '(?im)^Expect:\s*100-continue') { $cont = [Text.Encoding]::ASCII.GetBytes("HTTP/1.1 100 Continue`r`n`r`n"); $stream.Write($cont, 0, $cont.Length) }
    }
   }
   if ($headerEnd -ge 0 -and $got.Length -ge [Text.Encoding]::UTF8.GetByteCount($sofar.Substring(0, $headerEnd + 4)) + $length) { break }
  }
  $request = [Text.Encoding]::UTF8.GetString($got.ToArray())
  $ok = [Text.Encoding]::ASCII.GetBytes("HTTP/1.1 200 OK`r`nContent-Length: 0`r`nConnection: close`r`n`r`n"); $stream.Write($ok, 0, $ok.Length)
 } finally { $client.Close() }
 $body = $request.Substring($request.IndexOf("`r`n`r`n") + 4)
 Assert-Recovery ($body -eq (Get-KolDailyWatchdogPushMessage)) "The pushed body is the fixed line ($body)"
 Assert-Recovery ($request -notmatch 'Tquilla|evil|script') 'Nothing from the account or the status file leaves the PC'
 Assert-Recovery ($wdChild.WaitForExit(60000) -and $wdChild.ExitCode -eq 1) 'The watchdog exits 1 after alerting'
 $alertFile = Get-Content (Join-Path $wdLogs 'alert-latest.txt') -Raw
 Assert-Recovery ($alertFile -match 'result unknown' -and $alertFile -notmatch 'evil') 'The local alert file carries the sanitized verdict'
} finally {
 $listener.Stop()
 $env:KOL_DAILY_ALERT_URL = $savedUrl
 if ($wdChild -and -not $wdChild.HasExited) { Microsoft.PowerShell.Management\Stop-Process -Id $wdChild.Id -Force -ErrorAction SilentlyContinue }
 Remove-Item -Recurse -Force $wdRoot -ErrorAction SilentlyContinue
}

# --- the runner's attempts, executed against a fake Invoke-MafiaCli (#402) ---------------
$runAst = [Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot '..\tools\Invoke-KolDaily.ps1'), [ref]$null, [ref]$null)
foreach ($fnName in 'Invoke-DailyAttempt', 'Invoke-DailyRun') {
 $fnAst = $runAst.Find({ param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $fnName }, $true)
 Assert-Recovery ($null -ne $fnAst) "The runner defines $fnName"
 Invoke-Expression $fnAst.Extent.Text
}
$runId = 'feedfacefeedfacefeedfacefeedface'
$cmds = @('fixture'); $RunTimeoutMinutes = 1; $Username = 'Tquilla'; $Mode = 'Run'; $AfterLoginCommands = @(); $RolloverBufferMinutes = 10
$fxDir = Join-Path $PSScriptRoot ('.runtime\recovery\run-' + [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Force $fxDir
$logFile = Join-Path $fxDir 'runner.log'
function Get-KolDailyMinutesToRollover { param($NowUtc) 300 }
function Write-Log([string] $msg, [string] $level = 'INFO') {
 $script:logged += "[$level] $msg"
 if ($level -eq 'ERROR') { $script:status.errors += $msg } elseif ($level -eq 'WARN') { $script:status.warnings += $msg }
}
$script:stopThrows = $false
function Stop-Mafia { $script:stops++; if ($script:stopThrows) { throw 'an unidentifiable Mafia process is running' } }
$loginLine = 'DAILY-RUNNER: logged in as Tquilla, day 2026-12-21, rollover in 300 min'
$startLine = "SMM_DAILY_BOUNDARY $runId START 20261221:5:123 100 10 5000 2000"
$endLine = "SMM_DAILY_BOUNDARY $runId END 20261221:5:123 105 5 5500 1900"
function Invoke-MafiaCli([string] $name, [string[]] $commands, [int] $timeoutMinutes, [string] $timeoutLevel = 'ERROR') {
 $script:launches += "$name/$timeoutLevel"
 $outcome = $script:outcomes[$name]
 if ($outcome -eq 'throw') { throw 'Start-Process failed: java executable unavailable' }
 if ($outcome -eq 'hang') {
  # As the real one: the stop is logged at the caller's level.
  Write-Log "KoLmafia CLI ($name) silent for 20 minutes; stopping it." $timeoutLevel
  return [pscustomobject]@{ ExitCode = $null; TimedOut = $true; Why = 'silent for 20 minutes'; Out = ''; Err = (Join-Path $fxDir 'none.err'); Text = ($loginLine, $startLine, 'smmDaily: garbo ...') -join "`n" }
 }
 if ($outcome -eq 'halt') {
  # smm.daily.halt = garbo: smmdaily stops after the task, the command file runs to its end.
  return [pscustomobject]@{ ExitCode = 0; TimedOut = $false; Why = ''; Out = ''; Err = (Join-Path $fxDir 'none.err'); Text = ($loginLine, $startLine, 'SMM_DAILY_HALT_HALT', 'smmDaily: stopped after garbo (smm.daily.halt).', 'SMM_DAILY_RESULT INCOMPLETE: unfinished end-of-day task goodnight', $endLine, 'DAILY-RUNNER: finished; adventures 150') -join "`n" }
 }
 if ($outcome -eq 'complete') {
  return [pscustomobject]@{ ExitCode = 0; TimedOut = $false; Why = ''; Out = ''; Err = (Join-Path $fxDir 'none.err'); Text = ($loginLine, $startLine, 'SMM_DAILY_RESULT COMPLETE', $endLine, 'DAILY-RUNNER: finished; adventures 0') -join "`n" }
 }
 return [pscustomobject]@{ ExitCode = 0; TimedOut = $false; Why = ''; Out = ''; Err = (Join-Path $fxDir 'none.err'); Text = ($loginLine, $startLine, 'SMM_DAILY_RESULT INCOMPLETE: 1 task unfinished', $endLine, 'DAILY-RUNNER: finished; adventures 0') -join "`n" }
}
function New-FixtureStatus { @{ errors = @(); warnings = @(); relaunch = $null; relaunchSkipped = $null; relaunchHungAtLogin = $false; closedProcesses = 0 } }
try {
 # A first attempt that hangs, then a relaunch that completes the day.
 $script:status = New-FixtureStatus; $status = $script:status; $script:logged = @(); $script:launches = @(); $script:stops = 0
 $script:outcomes = @{ run = 'hang'; relaunch = 'complete' }
 $run = @(Invoke-DailyRun) | Select-Object -Last 1
 Assert-Recovery (@($run.All).Count -eq 2 -and $run.All[0].R.TimedOut -and -not $run.All[1].R.TimedOut -and [object]::ReferenceEquals($run.Final, $run.All[1])) 'Both attempts are kept and the relaunch is final (the op_Addition error)'
 Assert-Recovery (($script:launches -join ',') -eq 'run/WARN,relaunch/WARN' -and $script:stops -eq 1) 'One relaunch, after closing this root''s KoLmafia, with the timeout buffered'
 Assert-Recovery ($status.relaunch -match 'stopped after going silent' -and $status.errors.Count -eq 0) "A recovered relaunch leaves no error ($($status.errors -join '; '))"
 Assert-Recovery (@($script:logged | Where-Object { $_ -ceq '[WARN] First attempt: KoLmafia CLI (run) silent for 20 minutes; it was stopped.' }).Count -eq 1) 'The first attempt''s timeout is reported as a warning'
 Assert-Recovery (@($run.Final.Findings).Count -eq 0) 'The completed relaunch has no findings of its own'
 # The same hang with a relaunch that does not complete: the first attempt's findings are errors.
 $script:status = New-FixtureStatus; $status = $script:status; $script:logged = @(); $script:launches = @(); $script:stops = 0
 $script:outcomes = @{ run = 'hang'; relaunch = 'incomplete' }
 $run = @(Invoke-DailyRun) | Select-Object -Last 1
 Assert-Recovery (@($run.All).Count -eq 2 -and ($status.errors -join "`n") -match 'First attempt|silent for 20 minutes') 'An unrecovered relaunch keeps the first attempt''s findings as errors'
 # No relaunch: one attempt, kept once.
 $script:status = New-FixtureStatus; $status = $script:status; $script:logged = @(); $script:launches = @(); $script:stops = 0; $script:stopThrows = $false
 $script:outcomes = @{ run = 'complete' }
 $run = @(Invoke-DailyRun) | Select-Object -Last 1
 Assert-Recovery (@($run.All).Count -eq 1 -and $script:stops -eq 0 -and -not $status.relaunch) 'A completed day is one attempt, no relaunch'
 # Relaunch fails to start (throws): first attempt and its boundaries/findings are retained (#409 P2).
 $script:status = New-FixtureStatus; $status = $script:status; $script:logged = @(); $script:launches = @(); $script:stops = 0; $script:stopThrows = $false
 $script:outcomes = @{ run = 'hang'; relaunch = 'throw' }
 $run = @(Invoke-DailyRun) | Select-Object -Last 1
 foreach ($f in $run.Final.Findings) { $status.errors += $f }
 Assert-Recovery (@($run.All).Count -eq 1 -and $run.Final.R.TimedOut -and $run.Final.R.Text.Contains($startLine)) 'A relaunch launch exception retains the first attempt and its boundaries'
 Assert-Recovery (($status.errors -join "`n") -match 'Relaunch failed to start: Start-Process failed') 'The launch exception is recorded as an error'
 Assert-Recovery ($status.errors.Count -eq (1 + @($run.Final.Findings).Count)) "First attempt findings are recorded once alongside the launch exception (got $($status.errors.Count))"
 # Failed Stop-Mafia before relaunch: first attempt is retained and its findings are not duplicated (#409 P3).
 $script:status = New-FixtureStatus; $status = $script:status; $script:logged = @(); $script:launches = @(); $script:stops = 0; $script:stopThrows = $true
 $script:outcomes = @{ run = 'hang'; relaunch = 'complete' }
 $run = @(Invoke-DailyRun) | Select-Object -Last 1
 foreach ($f in $run.Final.Findings) { $status.errors += $f }
 $script:stopThrows = $false
 Assert-Recovery (@($run.All).Count -eq 1 -and ($script:launches -join ',') -eq 'run/WARN') 'A failed Stop-Mafia prevents launching a second KoLmafia'
 Assert-Recovery ($status.errors.Count -eq (1 + @($run.Final.Findings).Count)) "Failed Stop-Mafia does not duplicate the first attempt's findings (got $($status.errors.Count), expected $(1 + @($run.Final.Findings).Count))"

 # Two invocations (#414). First, the evening run that smm.daily.halt stops: one attempt,
 # no relaunch, and the halt kind goes into its dated status the way the runner writes it.
 $script:status = New-FixtureStatus; $status = $script:status; $script:logged = @(); $script:launches = @(); $script:stops = 0; $script:stopThrows = $false
 $script:outcomes = @{ run = 'halt' }
 $run = @(Invoke-DailyRun) | Select-Object -Last 1
 Assert-Recovery (@($run.All).Count -eq 1 -and ($script:launches -join ',') -eq 'run/WARN' -and -not $status.relaunch) 'A run an operator halt stopped is one attempt, never relaunched'
 $haltKinds = Get-KolDailyStatusHaltKinds @(@($run.All) | ForEach-Object { [string]$_.R.Text })
 Assert-Recovery ($haltKinds.Count -eq 1 -and $haltKinds[0] -ceq 'HALT' -and (Get-KolDailyDayResult $run.Final.R.Text) -ceq 'INCOMPLETE') 'The halted run records HALT and an incomplete day'
 # Then the real runner with -CatchUp, in its own process, on a root that holds only that
 # status. It must exit 0 before any lease, status file or login. (Were the gate broken, it
 # would stop at this empty root: no jar, no Java, no saved login.)
 $cuRoot = Join-Path $PSScriptRoot ('.runtime\recovery\catchup-' + [guid]::NewGuid().ToString('N'))
 $cuLogs = Join-Path $cuRoot 'mafia\runlogs\daily'
 $null = New-Item -ItemType Directory -Force $cuLogs
 $cuChild = $null
 try {
  $cuUtc = [datetime]::UtcNow
  # Never before the last rollover, or a run in its first minute would count for yesterday (pre-review P3).
  $cuStarted = (Get-KolDailyLastRolloverUtc $cuUtc).AddSeconds(1); if ($cuUtc.AddMinutes(-1) -gt $cuStarted) { $cuStarted = $cuUtc.AddMinutes(-1) }
  $cuStatus = [ordered]@{ started = $cuStarted.ToString('o'); finished = $cuUtc.ToString('o'); mode = 'Run'; result = 'error'; loggedIn = $true; username = 'Tquilla'
   gameDate = (Get-KolDailyLastRolloverUtc $cuUtc).ToString('yyyyMMdd', [Globalization.CultureInfo]::InvariantCulture); dayResult = (Get-KolDailyDayResult $run.Final.R.Text); haltKinds = $haltKinds }
  $cuStatusFile = Join-Path $cuLogs 'daily-20261221-210000-0123abcd.json'
  $shellExe = (Get-Process -Id $PID).Path
  $cuArgs = @('-NoProfile', '-NonInteractive', '-ExecutionPolicy', 'Bypass', '-File', ('"' + (Join-Path $PSScriptRoot '..\tools\Invoke-KolDaily.ps1') + '"'), '-CatchUp', '-SkipJarUpdate', '-SkipGitUpdate',
   '-MafiaRoot', ('"' + (Join-Path $cuRoot 'mafia') + '"'), '-BackupRoot', ('"' + (Join-Path $cuRoot 'backups') + '"'), '-AccountLockRoot', ('"' + (Join-Path $cuRoot 'account-locks') + '"'), '-Username', 'Tquilla')
  foreach ($case in @(@{ Name = 'halt'; Kinds = $haltKinds; Day = 'INCOMPLETE'; Expect = 'KoL daily catch-up: an operator halt \(smm\.daily\.halt\) stopped the run started .+ and no later run took the day on; nothing to do\.' },
                      @{ Name = 'complete'; Kinds = @(); Day = 'COMPLETE'; Expect = 'KoL daily catch-up: a run since the last rollover completed the day; nothing to do\.' })) {
   $cuStatus.haltKinds = $case.Kinds; $cuStatus.dayResult = $case.Day
   Write-KolDailyJson $cuStatusFile $cuStatus
   $cuOut = Join-Path $cuRoot ($case.Name + '.out.txt')
   $cuChild = Microsoft.PowerShell.Management\Start-Process -FilePath $shellExe -PassThru -WindowStyle Hidden -ArgumentList $cuArgs -RedirectStandardOutput $cuOut -RedirectStandardError (Join-Path $cuRoot ($case.Name + '.err.txt'))
   $null = $cuChild.Handle
   Assert-Recovery ($cuChild.WaitForExit(120000) -and $cuChild.ExitCode -eq 0) "The catch-up after a $($case.Name) day exits 0 ($(if ($cuChild.HasExited) { $cuChild.ExitCode } else { 'still running' }))"
   $said = [string](Get-Content -LiteralPath $cuOut -Raw)
   Assert-Recovery ($said -match $case.Expect) "The catch-up after a $($case.Name) day says why it does nothing ($said)"
   $left = @(Get-ChildItem -LiteralPath $cuRoot -Recurse -File | Where-Object { $_.FullName -notlike '*.out.txt' -and $_.FullName -notlike '*.err.txt' } | ForEach-Object { $_.Name })
   Assert-Recovery ($left.Count -eq 1 -and $left[0] -eq 'daily-20261221-210000-0123abcd.json' -and -not (Test-Path (Join-Path $cuRoot 'account-locks'))) "The catch-up after a $($case.Name) day takes no lease and writes no status or log ($($left -join ', '))"
  }
 } finally {
  if ($cuChild -and -not $cuChild.HasExited) { Microsoft.PowerShell.Management\Stop-Process -Id $cuChild.Id -Force -ErrorAction SilentlyContinue }
  Remove-Item -Recurse -Force $cuRoot -ErrorAction SilentlyContinue
 }
} finally { Remove-Item -Recurse -Force $fxDir -ErrorAction SilentlyContinue }

# --- the runner's wiring (structure only) -------------------------------------------------
$runnerPath = Join-Path $PSScriptRoot '..\tools\Invoke-KolDaily.ps1'
$tokens = $null; $errors = $null
$null = [Management.Automation.Language.Parser]::ParseFile($runnerPath, [ref]$tokens, [ref]$errors)
Assert-Recovery ($errors.Count -eq 0) 'The runner parses'
$runner = Get-Content $runnerPath -Raw
$at = { param([string] $s) $runner.IndexOf($s) }
Assert-Recovery ((& $at "KolDailyRecovery.ps1") -gt 0) 'The runner loads the recovery module'
Assert-Recovery ((& $at 'New-KolDailySecondPassCommand $runId') -gt (& $at '$resumeCommands + ') -and (& $at 'New-KolDailySecondPassCommand $runId') -lt (& $at '$rolloverDressupCommands + @(')) 'The second pass runs after the resume attempts and before the rollover dressup'
Assert-Recovery ((& $at 'SMM_DAILY_COMMAND_FAILED: the second pass aborted') -gt (& $at 'New-KolDailySecondPassCommand $runId')) 'A second pass that aborts is reported'
Assert-Recovery ($runner.Contains('Get-KolDailyRelaunchDecision -LoggedIn $attempt.LoggedIn -TimedOut $attempt.R.TimedOut -BoundaryEnded $attempt.Ended') -and $runner.Contains('-AlreadyRelaunched $false')) 'The relaunch decision reads the first attempt'
Assert-Recovery ((& $at 'try { Stop-Mafia } catch') -gt (& $at 'if ($decision.Relaunch) {') -and (& $at "Invoke-DailyAttempt 'relaunch'") -gt (& $at 'try { Stop-Mafia } catch')) 'A relaunch closes this root''s KoLmafia first, then starts a new process'
Assert-Recovery ($runner.Contains('$status.relaunchHungAtLogin = $true') -and ([regex]::Matches($runner, "Invoke-DailyAttempt '")).Count -eq 2) 'One relaunch at most; one that does not get past login is reported and not retried'
Assert-Recovery ($runner.Contains("if (`$status.result -eq 'error' -and -not `$NoLogin) {") -and (& $at 'Send-KolDailyAlert') -gt (& $at '$status.result = if ($status.errors.Count)') -and (& $at 'Send-KolDailyAlert') -lt (& $at "Write-Log `"Daily runner finished")) 'result=error alerts before the status is saved'
Assert-Recovery ((& $at 'if ($CatchUp -and -not $NoLogin) {') -gt 0 -and (& $at '$catchUpSkip = Get-KolDailyCatchUpSkipReason (Read-KolDailyStatuses $logDir)') -gt (& $at 'if ($CatchUp -and') -and (& $at 'if ($catchUpSkip) {') -lt (& $at 'New-Item -ItemType Directory -Force $logDir') -and (& $at 'if ($catchUpSkip) {') -lt (& $at 'Enter-KolDailyOwnership $MafiaRoot')) 'The catch-up run exits before any lease, status file or login once the day is complete or an operator halt holds it'
Assert-Recovery ($runner.Contains("elseif (`$CatchUp) { New-KolDailyCatchUpRunCommand } else { 'try; smmdaily run' }") -and $runner.Contains('$resetLastStop = if ($CatchUp) { New-KolDailyCatchUpResetCommand } else {') -and $runner.Contains("`$(if (`$Mode -eq 'Run') { `$resetLastStop }),")) 'Only a catch-up keeps a HALT left in the session; every other run clears the last stop and runs (#414)'
Assert-Recovery ((& $at '$status.haltKinds = Get-KolDailyStatusHaltKinds @($attempts | ForEach-Object { [string]$_.R.Text })') -gt (& $at '$attempts = @($run.All)') -and (& $at '$status.haltKinds = Get-KolDailyStatusHaltKinds') -lt (& $at '$status.mafiaExitCode = $r.ExitCode') -and $runner.Contains('haltKinds = @();') -and -not $runner.Contains('@(Get-KolDailyStatusHaltKinds')) 'Each status records its halt kinds, as one flat list, before anything else is read from the run (#414)'
Assert-Recovery ($runner.Contains('if (Test-KolDailyCatchUpHeld $r.Text) { $findings +=') -and $runner.Contains("if ((Test-KolDailyCatchUpHeld `$r.Text) -and `$status.haltKinds -cnotcontains 'HALT') { `$status.haltKinds += 'HALT' }")) 'A catch-up held in the session is a finding and is recorded as an operator halt (#414)'
$watchdog = Get-Content (Join-Path $PSScriptRoot '..\tools\Invoke-KolDailyWatchdog.ps1') -Raw
Assert-Recovery ($watchdog.Contains("catch { `$verdict = 'the runner''s status files could not be read' }") -and $watchdog.IndexOf('catch { $verdict') -lt $watchdog.IndexOf('Send-KolDailyAlert')) 'An unreadable log folder is itself an alert (second pre-review P2)'
Assert-Recovery ($runner.Contains('-FinancialHold (Test-KolDailyFinancialHold $attempt.R.Text)') -and $runner.Contains('foreach ($a in $attempts) {')) 'The relaunch reads the financial hold; every attempt''s warnings and login choice are kept'
Assert-Recovery ($watchdog.Contains('Read-KolDailyStatuses $logDir') -and $watchdog.Contains('Send-KolDailyAlert') -and -not $watchdog.Contains('Invoke-MafiaCli') -and -not $watchdog.Contains('java')) 'The watchdog only reads status files and alerts'
Assert-Recovery ($runner.Contains('set_property("_smm.daily.lastResult", "");') -and $runner.Contains('-CustomCommands ($AfterLoginCommands.Count -gt 0) -StartedUtc $attemptStartUtc') -and $runner.Contains('-DayResult (Get-KolDailyDayResult $attempt.R.Text)')) 'The login clears the last close result; the relaunch gate gets the day result, custom commands and the start time'
Assert-Recovery ($runner.Contains('Get-KolDailyCatchUpSkipReason (Read-KolDailyStatuses $logDir) ([datetime]::UtcNow) $Username') -and $runner.Contains('username = $Username;') -and $runner.Contains('$status.gameDate = Get-KolDailyGameDate (Get-KolDailyAttemptBoundaries $r.Text $runId)')) 'Catch-up checks this account only, and each status records its account and gameDate'
Assert-Recovery ($runner.Contains('Get-KolDailyPriceAuditWarnings $a.R.Text') -and $runner.Contains('Test-KolDailySupersededResult $r.Text $i')) 'Price audit warnings and a superseded first-pass result are warnings'

Write-Output "PASS kol-daily-recovery: $script:recoveryChecks checks; fixtures only, no KoLmafia started"
