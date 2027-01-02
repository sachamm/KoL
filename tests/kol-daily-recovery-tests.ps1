$ErrorActionPreference = 'Stop'
# Crimbo 2026 plan 1.6 and 5.4d (issue #391): the second-pass gate, the relaunch
# gate, the problem-line classifier's new lines, alerting and the watchdog.
# Fixtures only; KoLmafia is never started, nothing is sent anywhere.
. (Join-Path $PSScriptRoot '..\tools\KolDailyDiagnostics.ps1')
. (Join-Path $PSScriptRoot '..\tools\KolDailyRecovery.ps1')
$script:recoveryChecks = 0
function Assert-Recovery([bool] $Ok, [string] $Reason) { $script:recoveryChecks++; if (-not $Ok) { throw $Reason } }
function Utc([string] $s) { [datetime]::Parse($s, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::AdjustToUniversal -bor [Globalization.DateTimeStyles]::AssumeUniversal) }

$craftRunner = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot '../tools/Invoke-KolDaily.ps1')
$craftEmergency = ($craftRunner -split '\$rolloverDressupCommands =',2)[1].Split([string[]]@('$cmds ='),[System.StringSplitOptions]::None)[0]
Assert-Recovery ($craftEmergency.Contains('get_property("_smm.daily.rolloverDressed") == "false"') -and $craftEmergency.Contains('get_property("_smm.daily.haltKind") != "IO"') -and $craftEmergency.Contains('current_round() == 0 && !handling_choice()')) 'Emergency dress checks IO, encounter and dressed status'
Assert-Recovery ($craftEmergency.Contains('set_property("_smm.daily.rolloverDressed", "true")') -and $craftEmergency -notmatch 'smmCraftSave|redressRequired|smm-freecraft-ledger') 'Emergency dress cannot settle a durable craft obligation'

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
                [string] $Mode = 'Run', [string] $Day = '', [bool] $Custom = $false, $Started = $null, $Now = $null, [bool] $Money = $false,
                [double] $Budget = 300, [bool] $Encounter = $false) {
 Get-KolDailyRelaunchDecision -LoggedIn $LoggedIn -TimedOut $TimedOut -BoundaryEnded $Ended -HaltKinds $Halts -MinutesToRollover $Minutes -BufferMinutes 10 `
   -AlreadyRelaunched $Again -Mode $Mode -DayResult $Day -CustomCommands $Custom -StartedUtc $Started -NowUtc $Now -FinancialHold $Money `
   -BudgetMinutesLeft $Budget -LoginEncounter $Encounter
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
# One time limit for the first attempt and the relaunch (#421): the scheduled task ends at 7 hours.
$spent = Decide -TimedOut $true -Ended $false -Budget 0
Assert-Recovery (-not $spent.Relaunch -and $spent.Why -eq "0 minutes of the run's time limit are left (needs more than 30)") "A first attempt that used the whole run limit is not relaunched ($($spent.Why))"
Assert-Recovery (-not (Decide -Ended $false -Budget 30).Relaunch -and (Decide -Ended $false -Budget 29.5).Why -match '^29 minutes of the run''s time limit') 'A relaunch needs more than 30 minutes of the run limit'
Assert-Recovery ((Decide -Ended $false -Budget 31).Relaunch -and -not (Decide -Ended $false -Budget -5).Relaunch -and -not (Decide -Ended $false -Budget ([double]::NaN)).Relaunch) 'Just over 30 minutes relaunches; a negative or unreadable budget does not'
Assert-Recovery ((Get-KolDailyRelaunchDecision -LoggedIn $true -TimedOut $false -BoundaryEnded $false -HaltKinds @() -MinutesToRollover 300 -BufferMinutes 10 -AlreadyRelaunched $false).Relaunch) 'A caller that passes no budget keeps the old gate'
Assert-Recovery ((Get-KolDailyRunMinutesLeft 360 100.5) -eq 259.5 -and (Get-KolDailyRunMinutesLeft 360 360) -eq 0 -and (Get-KolDailyRunMinutesLeft 360 400) -eq 0) 'The run limit left is counted from the runner''s start and never negative'
# A session that opened in a choice or fight at login (#388).
$inChoice = Decide -LoggedIn $false -TimedOut $true -Ended $false -Encounter $true
Assert-Recovery (-not $inChoice.Relaunch -and $inChoice.Reason -match 'login' -and $inChoice.Why -match 'choice or fight at login') 'A login that stopped in a choice or fight is not relaunched into the same place'
Assert-Recovery ((Decide -LoggedIn $false -TimedOut $true -Ended $false).Relaunch) 'Any other login that hung still relaunches once'

# --- what a login that never reached the runner's commands shows (#388) --------------------
# The 2026-12-20 run's output: KoLmafia logged in inside choice 1328 and ran none of the command file.
$choiceLogin = ('KoLmafia r29539', 'Local Directory is D:\Projects\runtime\kol\mafia', '', 'Sending login request...', 'Initializing session for Tquilla...',
 'Updating character status, inventory, closet, storage...', 'Refreshing session data...', 'Synchronizing moon data...', 'Retrieving character data...',
 'charsheet.php: redirected to a choice page.', 'choice 1: Use the workout equipment (gain mus stats)', 'choice 3: Grab the chainsaw (acquire intimidating chainsaw)',
 'Using data override: data/mallprices.txt', '8653 prices updated from https://kolmafia.us/scripts/updateprices.php?action=getmap') -join "`r`n"
$stall = Get-KolDailyLoginStall $choiceLogin
Assert-Recovery ($stall.SessionOpened -and $stall.Encounter -ceq 'choice' -and $stall.Line -ceq 'charsheet.php: redirected to a choice page.') 'A login inside a choice is recognised from KoLmafia''s own lines'
$fightStall = Get-KolDailyLoginStall ($choiceLogin -replace 'redirected to a choice page', 'redirected to a fight page')
Assert-Recovery ($fightStall.SessionOpened -and $fightStall.Encounter -ceq 'fight') 'So is a login inside a fight'
$loggedInText = $choiceLogin + "`r`nDAILY-RUNNER: logged in as Tquilla, day 20261220, rollover in 600 min`r`nDAILY-RUNNER: redirected to a choice page at login (choice 1328)"
$notStalled = Get-KolDailyLoginStall $loggedInText
Assert-Recovery (-not $notStalled.SessionOpened -and $notStalled.Encounter -eq '') 'A session that reached the runner''s logged-in line is not stalled, whatever it was redirected to'
$refused = Get-KolDailyLoginStall "KoLmafia r29539`nSending login request...`nLogin failed`nmain.php: redirected to a choice page."
Assert-Recovery (-not $refused.SessionOpened -and $refused.Encounter -eq '' -and -not (Get-KolDailyLoginStall '').SessionOpened) 'No session, no stall and no encounter'
$longLine = Get-KolDailyLoginStall ("Initializing session for Tquilla...`n" + ('x' * 300) + ' redirected to a choice page.')
Assert-Recovery ($longLine.Encounter -ceq 'choice' -and $longLine.Line.Length -eq 203 -and $longLine.Line.EndsWith('...')) 'A long redirect line is shortened'
$f = Get-KolDailyLoginFailureFinding 'Tquilla' $choiceLogin
Assert-Recovery ($f -match '^KoLmafia logged in as Tquilla but the session opened in a choice \("charsheet\.php: redirected to a choice page\."\)' -and $f -match 'Finish or leave the choice by hand' -and $f -notmatch 'password') "A login inside a choice is reported as that, not as a rejected password ($f)"
$f = Get-KolDailyLoginFailureFinding 'Tquilla' "Initializing session for Tquilla...`nDAILY-RUNNER: wrong or missing account"
Assert-Recovery ($f -match '^KoLmafia opened a session for Tquilla but did not reach the runner''s logged-in line' -and $f -match 'choice or fight') "A session that opened and stopped names what can stop it ($f)"
$f = Get-KolDailyLoginFailureFinding 'Tquilla' "Sending login request...`nLogin failed"
Assert-Recovery ($f -ceq 'Did not log in as Tquilla (saved password missing or rejected, the server was down, or the session opened in a choice or fight).') "A login that never opened a session still names the choice or fight (council note on #388: $f)"

# --- when a running KoLmafia is stopped (#421, #422, #388) -----------------------------------
Assert-Recovery ((Get-KolDailyCliStopReason 100 5 360 20) -eq '' -and (Get-KolDailyCliStopReason 360 19.9 360 20) -eq '') 'Inside both limits KoLmafia keeps running'
Assert-Recovery ((Get-KolDailyCliStopReason 360.1 0 360 20) -ceq 'still running after 360 minutes') 'Past the run limit it is stopped'
Assert-Recovery ((Get-KolDailyCliStopReason 100 20 360 20) -ceq 'silent for 20 minutes (a command probably aborted and KoLmafia is waiting)') 'Silent for the idle limit it is stopped'
# Spring forward: 30 seconds of real silence is 30 seconds, whatever the wall clock says.
Assert-Recovery ((Get-KolDailyCliStopReason 100 0.5 360 20) -eq '') 'A quiet half minute is never an hour of silence: the minutes come from a stopwatch'
$loginWhy = Get-KolDailyCliStopReason 6 5 360 20 5 $choiceLogin
Assert-Recovery ($loginWhy -ceq "silent for 5 minutes after the session opened, before the runner's logged-in line (the command file stopped at login)") "A session silent before the logged-in line is stopped at the login limit ($loginWhy)"
Assert-Recovery ((Get-KolDailyCliStopReason 6 4.9 360 20 5 $choiceLogin) -eq '') 'Not before the login limit'
Assert-Recovery ((Get-KolDailyCliStopReason 6 5 360 20 5 $loggedInText) -eq '' -and (Get-KolDailyCliStopReason 6 5 360 20 5 'Sending login request...') -eq '' -and (Get-KolDailyCliStopReason 6 5 360 20 5 '') -eq '') 'Only a session that opened and has not reached the logged-in line'
Assert-Recovery ((Get-KolDailyCliStopReason 6 5 360 20 0 $choiceLogin) -eq '' -and (Get-KolDailyCliStopReason 6 5 360 20) -eq '') 'Without a login limit (preflight, git, verify) only the idle and run limits apply'
Assert-Recovery ((Get-KolDailyCliStopReason 25 20 360 20 5 $choiceLogin) -match '^silent for 20 minutes') 'The idle limit still applies to a stalled login'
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
$mixedKinds = Get-KolDailyStatusHaltKinds @("a`nSMM_DAILY_HALT_TASK_ABORT`nb", "> SMM_DAILY_HALT_HALT`nSMM_DAILY_HALT_TASK_ABORT")
Assert-Recovery ($mixedKinds.Count -eq 2 -and $mixedKinds[0] -ceq 'TASK_ABORT' -and $mixedKinds[1] -ceq 'HALT') 'The status records every attempt''s halt kinds, in order, each once'
Assert-Recovery ((Get-KolDailyStatusHaltKinds @()).Count -eq 0 -and (Get-KolDailyStatusHaltKinds @('', 'nothing')).Count -eq 0) 'No halt printed, no halt kinds'
# A halted status does not stop the catch-up before login (Codex P2 on #480): a manual
# `smmdaily run` in the GUI writes no runner status, so only the session can say whether
# the halt still holds. The pre-login check is the complete-day check alone.
$haltedStatus = [pscustomobject]@{ username = 'Tquilla'; started = '2026-12-22T05:00:00.0000000Z'; gameDate = '20261222'; mode = 'Run'; loggedIn = $true; result = 'error'; dayResult = 'INCOMPLETE'; haltKinds = @('HALT'); finished = 'x' }
Assert-Recovery ((Get-KolDailyWatchdogVerdict @($haltedStatus) $cuNow 'Tquilla') -match 'no run since rollover reported a complete day') 'A day an operator halt stopped is not complete: the catch-up logs in and asks the session'
Assert-Recovery ($null -eq (Get-Command Get-KolDailyOperatorHaltHold -ErrorAction SilentlyContinue) -and $null -eq (Get-Command Get-KolDailyCatchUpSkipReason -ErrorAction SilentlyContinue)) 'No status-file hold exists that a manual resume could not release'
# What the runner writes survives the status file, in either PowerShell.
$haltDir = Join-Path $PSScriptRoot ('.runtime\recovery\halt-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $haltDir | Out-Null
try {
 foreach ($written in @(@('HALT'), @('TASK_ABORT', 'HALT'), @())) {
  $record = [ordered]@{ started = '2026-12-22T05:00:00.0000000Z'; mode = 'Run'; result = 'error'; loggedIn = $true; username = 'Tquilla'; gameDate = '20261222'; dayResult = 'INCOMPLETE'; haltKinds = (Get-KolDailyStatusHaltKinds @(($written | ForEach-Object { "SMM_DAILY_HALT_$_" }) -join "`n")) }
  Write-KolDailyJson (Join-Path $haltDir 'daily-20261221-210000-0123abcd.json') $record
  $readBack = Read-KolDailyStatuses $haltDir
  Assert-Recovery ($readBack.Count -eq 1 -and (@($readBack[0].haltKinds) -join ',') -ceq ($written -join ',')) "haltKinds [$($written -join ',')] survive the status file"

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

$runAst = [Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot '..\tools\Invoke-KolDaily.ps1'), [ref]$null, [ref]$null)

# --- the real Invoke-MafiaCli loop against a process that never exits (#422, #388) ---------
$cliFn = $runAst.Find({ param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Invoke-MafiaCli' }, $true)
Assert-Recovery ($null -ne $cliFn -and $cliFn.Extent.Text -notmatch 'Get-Date' -and ([regex]::Matches($cliFn.Extent.Text, [regex]::Escape('[Diagnostics.Stopwatch]::StartNew()'))).Count -eq 2) 'Invoke-MafiaCli measures its run and idle limits with stopwatches, never the wall clock'
$cliDir = Join-Path $PSScriptRoot ('.runtime\recovery\cli-' + [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Force (Join-Path $cliDir 'logs'), (Join-Path $cliDir 'scripts')
try {
 # A child scope: the fake launcher and Stop-Process exist only here.
 & {
  Invoke-Expression $cliFn.Extent.Text
  $MafiaRoot = $cliDir; $logDir = Join-Path $cliDir 'logs'; $stamp = 'fixture'
  function Get-NewestJar { [pscustomobject]@{ Name = 'KoLmafia-1.jar' } }
  function Get-JavaExe { 'fixture-java.exe' }
  function Write-Log([string] $msg, [string] $level = 'INFO') { $script:cliLogged += "[$level] $msg" }
  function Stop-Process { param($Id, [switch] $Force, $ErrorAction) $script:cliStopped += $Id }
  function Start-Process {
   param($FilePath, $WorkingDirectory, $WindowStyle, [switch] $PassThru, $ArgumentList, $RedirectStandardInput, $RedirectStandardOutput, $RedirectStandardError)
   [IO.File]::WriteAllText($RedirectStandardOutput, $script:cliOutput); [IO.File]::WriteAllText($RedirectStandardError, '')
   $fixtureProcess = [pscustomobject]@{ Handle = 0; Id = 4242; ExitCode = 0 }
   # Never exits by itself: every poll takes 60 ms. Once stopped it has exited.
   $fixtureProcess | Add-Member ScriptMethod WaitForExit { param($milliseconds) if ($script:cliStopped.Count) { return $true }; $script:cliPolls++; Start-Sleep -Milliseconds 60; return $false }
   return $fixtureProcess
  }
  $reset = { param([string] $output) $script:cliLogged = @(); $script:cliStopped = @(); $script:cliPolls = 0; $script:cliOutput = $output }
  # Silent past the idle limit (0.002 minutes is 120 ms).
  & $reset 'fixture output'; $IdleMinutes = 0.002
  $stopped = Invoke-MafiaCli 'idle' @('fixture command') 1
  Assert-Recovery ($stopped.TimedOut -and $null -eq $stopped.ExitCode -and $stopped.Why -match '^silent for 0\.002 minutes \(a command probably aborted' -and $stopped.Text -ceq 'fixture output') "A silent KoLmafia is stopped at the idle limit ($($stopped.Why))"
  Assert-Recovery ($script:cliPolls -ge 2 -and ($script:cliStopped -join ',') -eq '4242' -and @($script:cliLogged | Where-Object { $_ -match '^\[ERROR\] KoLmafia CLI \(idle\) silent for 0\.002 minutes' }).Count -eq 1) 'It polls until the limit, then stops the process and logs why'
  # A session that opened in a choice and ran nothing: stopped at the login limit, long before the idle limit.
  & $reset $choiceLogin; $IdleMinutes = 5
  $stopped = Invoke-MafiaCli 'run' @('fixture command') 1 'WARN' 0.002
  Assert-Recovery ($stopped.TimedOut -and $stopped.Why -match '^silent for 0\.002 minutes after the session opened, before the runner''s logged-in line' -and @($script:cliLogged | Where-Object { $_ -match '^\[WARN\] KoLmafia CLI \(run\) silent for 0\.002 minutes after the session opened' }).Count -eq 1) "A login that ran none of the command file is stopped at the login limit ($($stopped.Why))"
  # Logged in and quiet (a long task): the login limit no longer applies, only the idle limit.
  & $reset $loggedInText; $IdleMinutes = 0.01
  $stopped = Invoke-MafiaCli 'run' @('fixture command') 1 'WARN' 0.002
  Assert-Recovery ($stopped.TimedOut -and $stopped.Why -match '^silent for 0\.01 minutes \(a command probably aborted' -and $script:cliPolls -ge 6) "Once the logged-in line shows, quiet output is judged by the idle limit only ($($stopped.Why) after $($script:cliPolls) polls)"
  # Past the run limit.
  & $reset 'fixture output'; $IdleMinutes = 5
  $stopped = Invoke-MafiaCli 'limit' @('fixture command') 0
  Assert-Recovery ($stopped.TimedOut -and $stopped.Why -ceq 'still running after 0 minutes' -and $script:cliPolls -eq 1) "A KoLmafia past its run limit is stopped ($($stopped.Why))"
 }
} finally { Remove-Item -Recurse -Force $cliDir -ErrorAction SilentlyContinue }

# --- Save-Status never ends the run (#422) ---------------------------------------------------
$saveFn = $runAst.Find({ param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Save-Status' }, $true)
Assert-Recovery ($null -ne $saveFn) 'The runner defines Save-Status'
$saveDir = Join-Path $PSScriptRoot ('.runtime\recovery\save-' + [guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Force $saveDir
try {
 & {
  Invoke-Expression $saveFn.Extent.Text
  $logDir = $saveDir; $stamp = 'fixture'; $statusFile = Join-Path $saveDir 'latest.json'; $dated = Join-Path $saveDir 'daily-fixture.json'
  $script:saveLogged = @()
  function Write-Log([string] $msg, [string] $level = 'INFO') { $script:saveLogged += "[$level] $msg" }
  $readN = { param($path) (Get-Content -LiteralPath $path -Raw | ConvertFrom-Json).n }
  $script:status = [ordered]@{ result = 'running'; n = 1 }
  Save-Status
  Assert-Recovery ((& $readN $dated) -eq 1 -and (& $readN $statusFile) -eq 1 -and $script:saveLogged.Count -eq 0) 'Save-Status writes the dated status and latest.json'
  # Another process reads latest.json and holds it open without delete sharing.
  $script:status.n = 2
  $held = [IO.File]::Open($statusFile, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
  try { Save-Status } finally { $held.Dispose() }
  Assert-Recovery ((& $readN $dated) -eq 2 -and (& $readN $statusFile) -eq 1) 'A held latest.json does not stop the dated status from being written'
  Assert-Recovery ($script:saveLogged.Count -eq 1 -and $script:saveLogged[0] -match '^\[WARN\] Could not write the status file .+latest\.json : ') "The failed write is a warning, not an exception ($($script:saveLogged -join '; '))"
  Assert-Recovery (@(Get-ChildItem -LiteralPath $saveDir -Filter '*.tmp').Count -eq 0) 'No temporary file is left behind'
  $script:status.n = 3
  Save-Status
  Assert-Recovery ((& $readN $statusFile) -eq 3 -and $script:saveLogged.Count -eq 1) 'The next write succeeds once the file is free'
  # Even a log that cannot be written does not turn a status write into the end of the run.
  function Write-Log { throw 'the log is held too' }
  $script:status.n = 4
  $held = [IO.File]::Open($dated, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
  try { Save-Status } finally { $held.Dispose() }
  Assert-Recovery ((& $readN $dated) -eq 3 -and (& $readN $statusFile) -eq 4) 'Each file is written on its own, and nothing is thrown when the log fails too'
 }
} finally { Remove-Item -Recurse -Force $saveDir -ErrorAction SilentlyContinue }

# --- the runner's attempts, executed against a fake Invoke-MafiaCli (#402) ---------------
foreach ($fnName in 'Invoke-DailyAttempt', 'Invoke-DailyRun') {
 $fnAst = $runAst.Find({ param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq $fnName }, $true)
 Assert-Recovery ($null -ne $fnAst) "The runner defines $fnName"
 Invoke-Expression $fnAst.Extent.Text
}
$runId = 'feedfacefeedfacefeedfacefeedface'
$cmds = @('fixture'); $RunTimeoutMinutes = 360; $LoginIdleMinutes = 5; $Username = 'Tquilla'; $Mode = 'Run'; $AfterLoginCommands = @(); $RolloverBufferMinutes = 10
# The run limit left (#421): the fixture's clock. An attempt that hangs uses up $script:burn minutes of it.
$script:minutesLeft = 300; $script:burn = 0; $script:timeouts = @(); $script:loginIdles = @()
function Get-RunMinutesLeft { $script:minutesLeft }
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
function Invoke-MafiaCli([string] $name, [string[]] $commands, [int] $timeoutMinutes, [string] $timeoutLevel = 'ERROR', [double] $loginIdleMinutes = 0) {
 $script:launches += "$name/$timeoutLevel"
 $script:timeouts += $timeoutMinutes; $script:loginIdles += $loginIdleMinutes
 $outcome = $script:outcomes[$name]
 if ($outcome -eq 'throw') { throw 'Start-Process failed: java executable unavailable' }
 if ($outcome -eq 'loginchoice') {
  # 2026-12-20 (#388): the session opened in a choice and KoLmafia ran none of the command file.
  $why = "silent for $loginIdleMinutes minutes after the session opened, before the runner's logged-in line (the command file stopped at login)"
  Write-Log "KoLmafia CLI ($name) $why; stopping it." $timeoutLevel
  return [pscustomobject]@{ ExitCode = $null; TimedOut = $true; Why = $why; Out = ''; Err = (Join-Path $fxDir 'none.err'); Text = $choiceLogin }
 }
 if ($outcome -eq 'hang') {
  $script:minutesLeft = [math]::Max(0, $script:minutesLeft - $script:burn)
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

 # One run limit for both attempts (#421). The first attempt hangs 250 minutes into a 360-minute
 # limit: the relaunch gets the 110 minutes left, not a fresh 360.
 $script:status = New-FixtureStatus; $status = $script:status; $script:logged = @(); $script:launches = @(); $script:stops = 0; $script:stopThrows = $false
 $script:minutesLeft = 360; $script:burn = 250; $script:timeouts = @(); $script:loginIdles = @()
 $script:outcomes = @{ run = 'hang'; relaunch = 'complete' }
 $run = @(Invoke-DailyRun) | Select-Object -Last 1
 Assert-Recovery (($script:launches -join ',') -eq 'run/WARN,relaunch/WARN' -and ($script:timeouts -join ',') -eq '360,110') "The relaunch runs on what is left of the one run limit (timeouts $($script:timeouts -join ','))"
 Assert-Recovery (($script:loginIdles -join ',') -eq '5,5') 'Both attempts get the login limit'
 # The first attempt hangs 340 minutes in: 20 minutes are left, so there is no relaunch to outlast the task.
 $script:status = New-FixtureStatus; $status = $script:status; $script:logged = @(); $script:launches = @(); $script:stops = 0
 $script:minutesLeft = 360; $script:burn = 340; $script:timeouts = @()
 $script:outcomes = @{ run = 'hang'; relaunch = 'complete' }
 $run = @(Invoke-DailyRun) | Select-Object -Last 1
 Assert-Recovery (@($run.All).Count -eq 1 -and ($script:launches -join ',') -eq 'run/WARN' -and $script:stops -eq 0 -and -not $status.relaunch) 'With 20 minutes of the run limit left there is no relaunch'
 Assert-Recovery ($status.relaunchSkipped -eq "20 minutes of the run's time limit are left (needs more than 30)" -and @($script:logged | Where-Object { $_ -match "^\[WARN\] No relaunch after 'KoLmafia was stopped after going silent or running too long': 20 minutes of the run's time limit" }).Count -eq 1) "The skipped relaunch says why ($($status.relaunchSkipped))"
 # A fraction of a minute left still gives the attempt a whole one-minute limit, never zero or a negative one.
 $script:status = New-FixtureStatus; $status = $script:status; $script:logged = @(); $script:launches = @(); $script:stops = 0
 $script:minutesLeft = 0.2; $script:burn = 0; $script:timeouts = @()
 $script:outcomes = @{ run = 'complete' }
 $run = @(Invoke-DailyRun) | Select-Object -Last 1
 $script:minutesLeft = 300.7; $run = @(Invoke-DailyRun) | Select-Object -Last 1
 Assert-Recovery (($script:timeouts -join ',') -eq '1,300') "An attempt's limit is the whole minutes left, at least one ($($script:timeouts -join ','))"
 # A login inside a choice (#388): reported as that, and not relaunched into the same choice.
 $script:status = New-FixtureStatus; $status = $script:status; $script:logged = @(); $script:launches = @(); $script:stops = 0
 $script:minutesLeft = 300; $script:burn = 0; $script:timeouts = @()
 $script:outcomes = @{ run = 'loginchoice'; relaunch = 'complete' }
 $run = @(Invoke-DailyRun) | Select-Object -Last 1
 Assert-Recovery (@($run.All).Count -eq 1 -and ($script:launches -join ',') -eq 'run/WARN' -and $script:stops -eq 0 -and -not $status.relaunch -and -not $status.relaunchHungAtLogin) 'A login that stopped in a choice is one attempt: no relaunch into the same choice'
 Assert-Recovery ($status.relaunchSkipped -match 'choice or fight at login' -and -not $run.Final.LoggedIn) "The skipped relaunch names the choice ($($status.relaunchSkipped))"
 $choiceFindings = @($run.Final.Findings) -join "`n"
 Assert-Recovery ($choiceFindings -match 'KoLmafia logged in as Tquilla but the session opened in a choice \("charsheet\.php: redirected to a choice page\."\)' -and $choiceFindings -notmatch 'password') "The finding names the choice, not the password ($choiceFindings)"
 Assert-Recovery ($choiceFindings -match 'KoLmafia CLI \(run\) silent for 5 minutes after the session opened') 'And how long the runner waited'
 $script:minutesLeft = 300; $script:burn = 0

 # Two invocations (#414). First, the evening run that smm.daily.halt stops: one attempt,
 # no relaunch, and the halt kind goes into its dated status the way the runner writes it.
 $script:status = New-FixtureStatus; $status = $script:status; $script:logged = @(); $script:launches = @(); $script:stops = 0; $script:stopThrows = $false
 $script:outcomes = @{ run = 'halt' }
 $run = @(Invoke-DailyRun) | Select-Object -Last 1
 Assert-Recovery (@($run.All).Count -eq 1 -and ($script:launches -join ',') -eq 'run/WARN' -and -not $status.relaunch) 'A run an operator halt stopped is one attempt, never relaunched'
 $haltKinds = Get-KolDailyStatusHaltKinds @(@($run.All) | ForEach-Object { [string]$_.R.Text })
 Assert-Recovery ($haltKinds.Count -eq 1 -and $haltKinds[0] -ceq 'HALT' -and (Get-KolDailyDayResult $run.Final.R.Text) -ceq 'INCOMPLETE') 'The halted run records HALT and an incomplete day'
 # Then the real runner with -CatchUp, in its own process, on a root that holds only a
 # complete day's status: it exits 0 before any lease, status file or login. A halted day
 # goes on to login, where the session holds it (New-KolDailyCatchUpResetCommand).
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
  foreach ($case in @(@{ Name = 'complete'; Kinds = @(); Day = 'COMPLETE'; Expect = 'KoL daily catch-up: a run since the last rollover completed the day; nothing to do\.' })) {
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
Assert-Recovery ((& $at '$runnerClock = [Diagnostics.Stopwatch]::StartNew()') -gt 0 -and (& $at '$runnerClock = [Diagnostics.Stopwatch]::StartNew()') -lt (& $at 'Enter-KolDailyOwnership $MafiaRoot') -and $runner.Contains('function Get-RunMinutesLeft { Get-KolDailyRunMinutesLeft $RunTimeoutMinutes $script:runnerClock.Elapsed.TotalMinutes }')) 'The run limit is counted from the runner''s start on a monotonic clock (#421)'
Assert-Recovery ($runner.Contains("`$r = Invoke-MafiaCli `$name `$cmds ([int][math]::Max(1, [math]::Floor((Get-RunMinutesLeft)))) 'WARN' `$LoginIdleMinutes") -and -not $runner.Contains('Invoke-MafiaCli $name $cmds $RunTimeoutMinutes')) 'Every attempt runs on what is left of the one run limit, with the login limit (#421, #388)'
Assert-Recovery ($runner.Contains('-BudgetMinutesLeft (Get-RunMinutesLeft) -LoginEncounter ([bool](Get-KolDailyLoginStall $attempt.R.Text).Encounter)')) 'The relaunch gate reads the run limit left and a login that stopped in a choice or fight'
Assert-Recovery ($runner.Contains('if (-not $loggedIn) { $findings += (Get-KolDailyLoginFailureFinding $Username $r.Text) }') -and -not $runner.Contains('saved password missing or rejected, or the server was down')) 'A failed login is described by what KoLmafia printed (#388)'
Assert-Recovery ($runner.Contains('$why = Get-KolDailyCliStopReason $running.Elapsed.TotalMinutes $quiet.Elapsed.TotalMinutes $timeoutMinutes $IdleMinutes') -and $runner.Contains('if ($len -ne $lastLen) { $lastLen = $len; $quiet.Restart() }')) 'KoLmafia is stopped by the shared, tested rule'
Assert-Recovery ([regex]::IsMatch($runner, '(?m)^  \[int\] \$RunTimeoutMinutes = 360,\r?$') -and [regex]::IsMatch($runner, '(?m)^  \[int\] \$LoginIdleMinutes = 5,\r?$')) 'The defaults: a 360-minute run limit (below the task''s 7 hours) and a 5-minute login limit'
Assert-Recovery ((& $at "KolDailyRecovery.ps1") -gt 0) 'The runner loads the recovery module'
Assert-Recovery ((& $at 'New-KolDailySecondPassCommand $runId') -gt (& $at '$resumeCommands + ') -and (& $at 'New-KolDailySecondPassCommand $runId') -lt (& $at '$rolloverDressupCommands + @(')) 'The second pass runs after the resume attempts and before the rollover dressup'
Assert-Recovery ((& $at '$stashReturnCommands =') -gt 0 -and (& $at '$stashReturnCommands + $rolloverDressupCommands + @(') -gt (& $at 'New-KolDailySecondPassCommand $runId') -and $runner.Contains('cli_execute("garbo returnstash")') -and $runner.Contains('SMM_DAILY_COMMAND_FAILED: clan stash return failed (garbo returnstash); inspect garboStashItems')) 'The post-run clan stash safety tail runs after the second pass and before rollover dressup (#806)'
Assert-Recovery ((& $at 'SMM_DAILY_COMMAND_FAILED: the second pass aborted') -gt (& $at 'New-KolDailySecondPassCommand $runId')) 'A second pass that aborts is reported'
Assert-Recovery ($runner.Contains('Get-KolDailyRelaunchDecision -LoggedIn $attempt.LoggedIn -TimedOut $attempt.R.TimedOut -BoundaryEnded $attempt.Ended') -and $runner.Contains('-AlreadyRelaunched $false')) 'The relaunch decision reads the first attempt'
Assert-Recovery ((& $at 'try { Stop-Mafia } catch') -gt (& $at 'if ($decision.Relaunch) {') -and (& $at "Invoke-DailyAttempt 'relaunch'") -gt (& $at 'try { Stop-Mafia } catch')) 'A relaunch closes this root''s KoLmafia first, then starts a new process'
Assert-Recovery ($runner.Contains('$status.relaunchHungAtLogin = $true') -and ([regex]::Matches($runner, "Invoke-DailyAttempt '")).Count -eq 2) 'One relaunch at most; one that does not get past login is reported and not retried'
Assert-Recovery ($runner.Contains("if (`$status.result -eq 'error' -and -not `$NoLogin) {") -and (& $at 'Send-KolDailyAlert') -gt (& $at '$status.result = if ($status.errors.Count)') -and (& $at 'Send-KolDailyAlert') -lt (& $at "Write-Log `"Daily runner finished")) 'result=error alerts before the status is saved'
Assert-Recovery ((& $at 'if ($CatchUp -and -not $NoLogin -and -not (Get-KolDailyWatchdogVerdict (Read-KolDailyStatuses $logDir)') -gt 0 -and (& $at 'if ($CatchUp -and') -lt (& $at 'New-Item -ItemType Directory -Force $logDir') -and (& $at 'if ($CatchUp -and') -lt (& $at 'Enter-KolDailyOwnership $MafiaRoot')) 'The catch-up run exits before any lease, status file or login once the day is complete'
Assert-Recovery ($runner.Contains("elseif (`$CatchUp) { New-KolDailyCatchUpRunCommand } else { 'try; smmdaily run' }") -and $runner.Contains('$resetLastStop = if ($CatchUp) { New-KolDailyCatchUpResetCommand } else {') -and $runner.Contains("`$(if (`$Mode -eq 'Run') { `$resetLastStop }),")) 'Only a catch-up keeps a HALT left in the session; every other run clears the last stop and runs (#414)'
Assert-Recovery ((& $at '$status.haltKinds = Get-KolDailyStatusHaltKinds @($attempts | ForEach-Object { [string]$_.R.Text })') -gt (& $at '$attempts = @($run.All)') -and (& $at '$status.haltKinds = Get-KolDailyStatusHaltKinds') -lt (& $at '$status.mafiaExitCode = $r.ExitCode') -and $runner.Contains('haltKinds = @();') -and -not $runner.Contains('@(Get-KolDailyStatusHaltKinds')) 'Each status records its halt kinds, as one flat list, before anything else is read from the run (#414)'
Assert-Recovery ($runner.Contains('if (Test-KolDailyCatchUpHeld $r.Text) { $findings +=') -and $runner.Contains("if ((Test-KolDailyCatchUpHeld `$r.Text) -and `$status.haltKinds -cnotcontains 'HALT') { `$status.haltKinds += 'HALT' }")) 'A catch-up held in the session is a finding and is recorded as an operator halt (#414)'
$watchdog = Get-Content (Join-Path $PSScriptRoot '..\tools\Invoke-KolDailyWatchdog.ps1') -Raw
Assert-Recovery ($watchdog.Contains("catch { `$verdict = 'the runner''s status files could not be read' }") -and $watchdog.IndexOf('catch { $verdict') -lt $watchdog.IndexOf('Send-KolDailyAlert')) 'An unreadable log folder is itself an alert (second pre-review P2)'
Assert-Recovery ($runner.Contains('-FinancialHold (Test-KolDailyFinancialHold $attempt.R.Text)') -and $runner.Contains('foreach ($a in $attempts) {')) 'The relaunch reads the financial hold; every attempt''s warnings and login choice are kept'
Assert-Recovery ($watchdog.Contains('Read-KolDailyStatuses $logDir') -and $watchdog.Contains('Send-KolDailyAlert') -and -not $watchdog.Contains('Invoke-MafiaCli') -and -not $watchdog.Contains('java')) 'The watchdog only reads status files and alerts'
Assert-Recovery ($runner.Contains('set_property("_smm.daily.lastResult", "");') -and $runner.Contains('-CustomCommands ($AfterLoginCommands.Count -gt 0) -StartedUtc $attemptStartUtc') -and $runner.Contains('-DayResult (Get-KolDailyDayResult $attempt.R.Text)')) 'The login clears the last close result; the relaunch gate gets the day result, custom commands and the start time'
Assert-Recovery ($runner.Contains('(Read-KolDailyStatuses $logDir) ([datetime]::UtcNow) $Username)') -and $runner.Contains('username = $Username;') -and $runner.Contains('$status.gameDate = Get-KolDailyGameDate (Get-KolDailyAttemptBoundaries $r.Text $runId)')) 'Catch-up checks this account only, and each status records its account and gameDate'
Assert-Recovery ($runner.Contains('Get-KolDailyPriceAuditWarnings $a.R.Text') -and $runner.Contains('Test-KolDailySupersededResult $r.Text $i')) 'Price audit warnings and a superseded first-pass result are warnings'

Write-Output "PASS kol-daily-recovery: $script:recoveryChecks checks; fixtures only, no KoLmafia started"
