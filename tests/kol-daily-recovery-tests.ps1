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
Assert-Recovery ((& $at 'if ($CatchUp -and -not $NoLogin -and -not (Get-KolDailyWatchdogVerdict (Read-KolDailyStatuses $logDir)') -gt 0 -and (& $at 'if ($CatchUp -and') -lt (& $at 'New-Item -ItemType Directory -Force $logDir') -and (& $at 'if ($CatchUp -and') -lt (& $at 'Enter-KolDailyOwnership $MafiaRoot')) 'The catch-up run exits before any lease, status file or login once the day is complete'
$watchdog = Get-Content (Join-Path $PSScriptRoot '..\tools\Invoke-KolDailyWatchdog.ps1') -Raw
Assert-Recovery ($watchdog.Contains("catch { `$verdict = 'the runner''s status files could not be read' }") -and $watchdog.IndexOf('catch { $verdict') -lt $watchdog.IndexOf('Send-KolDailyAlert')) 'An unreadable log folder is itself an alert (second pre-review P2)'
Assert-Recovery ($runner.Contains('-FinancialHold (Test-KolDailyFinancialHold $attempt.R.Text)') -and $runner.Contains('foreach ($a in $attempts) {')) 'The relaunch reads the financial hold; every attempt''s warnings and login choice are kept'
Assert-Recovery ($watchdog.Contains('Read-KolDailyStatuses $logDir') -and $watchdog.Contains('Send-KolDailyAlert') -and -not $watchdog.Contains('Invoke-MafiaCli') -and -not $watchdog.Contains('java')) 'The watchdog only reads status files and alerts'
Assert-Recovery ($runner.Contains('set_property("_smm.daily.lastResult", "");') -and $runner.Contains('-CustomCommands ($AfterLoginCommands.Count -gt 0) -StartedUtc $attemptStartUtc') -and $runner.Contains('-DayResult (Get-KolDailyDayResult $attempt.R.Text)')) 'The login clears the last close result; the relaunch gate gets the day result, custom commands and the start time'
Assert-Recovery ($runner.Contains('(Read-KolDailyStatuses $logDir) ([datetime]::UtcNow) $Username)') -and $runner.Contains('username = $Username;')) 'Catch-up checks this account only, and each status records its account'
Assert-Recovery ($runner.Contains('Get-KolDailyPriceAuditWarnings $a.R.Text') -and $runner.Contains('Test-KolDailySupersededResult $r.Text $i')) 'Price audit warnings and a superseded first-pass result are warnings'

Write-Output "PASS kol-daily-recovery: $script:recoveryChecks checks; fixtures only, no KoLmafia started"
