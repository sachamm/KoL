# Second pass, relaunch and alerting for the daily runner (Crimbo 2026 plan 1.6,
# issue #391). The gates are pure functions over the run's text and the clock,
# so the Pester-style fixtures in tests/kol-daily-recovery-tests.ps1 cover them
# without KoLmafia. Nothing here logs in or acts in the game.

# KoL's rollover is 20:30 Arizona time (UTC-7, no daylight saving): 03:30 UTC.
function Get-KolDailyLastRolloverUtc {
 param([datetime] $NowUtc)
 $now = $NowUtc.ToUniversalTime()
 $today = [datetime]::SpecifyKind($now.Date.AddHours(3.5), [DateTimeKind]::Utc)
 if ($now -ge $today) { return $today }
 return $today.AddDays(-1)
}
function Get-KolDailyMinutesToRollover {
 param([datetime] $NowUtc)
 $next = (Get-KolDailyLastRolloverUtc $NowUtc).AddDays(1)
 return [math]::Floor(($next - $NowUtc.ToUniversalTime()).TotalMinutes)
}

# The halt kinds a run printed (SMM_DAILY_HALT_<KIND>), in order.
function Get-KolDailyHaltKinds {
 param([AllowEmptyString()][string] $Text)
 $kinds = @()
 foreach ($m in [regex]::Matches([string]$Text, '(?m)^[\t >]*SMM_DAILY_HALT_([A-Z_]+)\s*$')) { $kinds += $m.Groups[1].Value }
 return ,$kinds
}

# The last day result (COMPLETE, INCOMPLETE) a run printed, or ''. COMPLETE is
# the exact line the evidence requires; INCOMPLETE may carry its reasons.
function Get-KolDailyDayResult {
 param([AllowEmptyString()][string] $Text)
 $all = [regex]::Matches([string]$Text, '(?m)^[\t >]*SMM_DAILY_RESULT (COMPLETE(?=[\t ]*\r?$)|INCOMPLETE(?=[\t :\r]|$))')
 if ($all.Count -eq 0) { return '' }
 return $all[$all.Count - 1].Groups[1].Value
}

# In-session second pass: once per run, only when the first pass ended
# INCOMPLETE (the close report records _smm.daily.lastResult; the login
# clears it, so an early failure with no close never qualifies) with no halt kind (smmdaily sets one for every stop it makes),
# no financial hold ("financial review required" or spending over the shared
# cap) and nothing open. It runs after the resume attempts, so a task abort
# that resumed is not run a third time.
function New-KolDailySecondPassCommand {
 param([ValidatePattern('^[a-f0-9]{32}$')][string] $RunId)
 'try; ash if (my_id().to_int() > 0 && get_property("_smm.daily.runnerAuditEpoch") == today_to_string() + ":" + my_ascensions() + ":" + my_id()' +
 ' && get_property("smm.daily.runner") == "true" && get_property("smm.daily.dryRun") != "true"' +
 ' && get_property("_smm.daily.complete") == "" && get_property("_smm.daily.haltKind") == "" && get_property("_smm.daily.resumeNeeded") == ""' +
 ' && get_property("_smm.daily.financialHold") == "" && get_property("_smm.daily.lastResult") == "INCOMPLETE"' +
 ' && get_property("_smm.daily.secondPass") != "' + $RunId + '" && current_round() == 0 && !handling_choice()) {' +
 ' set_property("_smm.daily.secondPass", "' + $RunId + '"); print("DAILY-RUNNER: second pass"); if (!cli_execute("smmdaily run")) abort("smmdaily second pass failed"); }'
}

# A first-pass INCOMPLETE result that a second pass then completed is history,
# not the day's outcome: true for such a line's index.
function Test-KolDailySupersededResult {
 param([AllowEmptyString()][string] $Text, [int] $LineIndex)
 $lines = [string]$Text -split '\r?\n'
 $marker = -1
 for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match '^[\t >]*DAILY-RUNNER: second pass\s*$') { $marker = $i; break } }
 if ($marker -lt 0 -or $LineIndex -ge $marker) { return $false }
 if ($lines[$LineIndex] -notmatch '^[\t >]*SMM_DAILY_RESULT INCOMPLETE\b') { return $false }
 return (Get-KolDailyDayResult (($lines[$marker..($lines.Count - 1)]) -join "`n")) -eq 'COMPLETE'
}

# Relaunch once in a new process after an idle-timeout kill, a failed login or
# an exit without the run's END boundary, when rollover is more than the
# rollover buffer + 60 minutes away. Never after a stop smmdaily made on
# purpose (INVARIANT, HALT, IO, CRITICAL_EXHAUSTED, TASK_STOP): the login
# commands clear the halt kind, so a relaunch would run past it. Returns the
# reason to relaunch, or '' with $Why naming why not. Never when the day is
# already complete, when custom login commands would be replayed, or when
# rollover passed while the first attempt ran. Never when the session opened in
# a choice or fight at login (#388: a relaunch stops at the same place), and
# never with 30 minutes or less of the run's time limit left (#421: the first
# attempt and the relaunch share -RunTimeoutMinutes, so a relaunch cannot
# outlast the scheduled task).
function Get-KolDailyRelaunchDecision {
 param([bool] $LoggedIn, [bool] $TimedOut, [bool] $BoundaryEnded, [string[]] $HaltKinds, [double] $MinutesToRollover,
       [int] $BufferMinutes, [bool] $AlreadyRelaunched, [string] $Mode = 'Run', [string] $DayResult = '',
       [bool] $CustomCommands = $false, $StartedUtc = $null, $NowUtc = $null, [bool] $FinancialHold = $false,
       [double] $BudgetMinutesLeft = [double]::PositiveInfinity, [bool] $LoginEncounter = $false)
 $minimumBudget = 30
 # A run that reached its END boundary is over, even if KoLmafia then hung on
 # its way out (that is reported as a failed exit, never relaunched); the END
 # boundary wins over a missing login line.
 $reason = if ($BoundaryEnded) { '' }
           elseif (-not $LoggedIn) { 'the login failed' }
           elseif ($TimedOut) { 'KoLmafia was stopped after going silent or running too long' }
           else { 'KoLmafia exited before the end of the run' }
 $why = ''
 $deliberate = @($HaltKinds | Where-Object { $_ -and $_ -ne 'TASK_ABORT' } | Select-Object -Unique)
 if (-not $reason) { $why = 'the run reached its end' }
 elseif ($DayResult -eq 'COMPLETE') { $why = 'the day is already complete' }
 elseif ($Mode -ne 'Run') { $why = 'not a Run' }
 elseif ($AlreadyRelaunched) { $why = 'already relaunched once' }
 elseif ($LoginEncounter) { $why = 'the session opened in a choice or fight at login; a relaunch would stop at the same place' }
 elseif ($CustomCommands) { $why = 'custom -AfterLoginCommands are not replayed' }
 elseif ($FinancialHold) { $why = 'a financial question is open (financial review or spending over the shared cap)' }
 elseif ($deliberate.Count) { $why = 'smmdaily stopped on purpose (' + ($deliberate -join ', ') + ')' }
 elseif ($null -ne $StartedUtc -and $null -ne $NowUtc -and (Get-KolDailyLastRolloverUtc ([datetime]$StartedUtc)) -ne (Get-KolDailyLastRolloverUtc ([datetime]$NowUtc))) { $why = 'rollover passed during the run; the next scheduled run takes the new day' }
 elseif ($MinutesToRollover -le ($BufferMinutes + 60)) { $why = "rollover is $MinutesToRollover minutes away (needs more than $($BufferMinutes + 60))" }
 elseif (-not ($BudgetMinutesLeft -gt $minimumBudget)) {
  # Also an unreadable (NaN) budget: no relaunch without a known limit left.
  $left = if ([double]::IsNaN($BudgetMinutesLeft) -or $BudgetMinutesLeft -lt 0) { 0 } else { [math]::Floor($BudgetMinutesLeft) }
  $why = "$left minutes of the run's time limit are left (needs more than $minimumBudget)"
 }
 [pscustomobject]@{ Relaunch = ($reason -and -not $why); Reason = $reason; Why = $why }
}

# The minutes of -RunTimeoutMinutes left, counted from the runner's start (#421).
# The first attempt and the relaunch share this one limit, which must stay below
# the scheduled task's execution time limit (docs/daily-script.md, step 1.9).
function Get-KolDailyRunMinutesLeft {
 param([double] $RunTimeoutMinutes, [double] $ElapsedMinutes)
 return [math]::Max([double]0, [double]($RunTimeoutMinutes - $ElapsedMinutes))
}

# What the output of a session that never printed the runner's logged-in line
# shows (#388). On 2026-12-20 KoLmafia logged in inside choice 1328, printed
# "charsheet.php: redirected to a choice page." and ran none of the command
# file: SessionOpened, with Encounter 'choice' and that line. A session that
# printed the logged-in line is not stalled, whatever else it printed.
function Get-KolDailyLoginStall {
 param([AllowEmptyString()][string] $Text)
 $all = [string]$Text
 $stall = [pscustomobject]@{ SessionOpened = $false; Encounter = ''; Line = '' }
 if ($all -match 'DAILY-RUNNER: logged in as') { return $stall }
 $stall.SessionOpened = [regex]::IsMatch($all, '(?m)^[\t >]*Initializing session for ')
 $redirect = [regex]::Match($all, '(?m)^.*\bredirected to a (choice|fight) page\b.*$')
 if ($stall.SessionOpened -and $redirect.Success) {
  $stall.Encounter = $redirect.Groups[1].Value
  $line = $redirect.Value.Trim()
  $stall.Line = if ($line.Length -gt 200) { $line.Substring(0, 200) + '...' } else { $line }
 }
 return $stall
}
# The finding for an attempt that never printed the logged-in line.
function Get-KolDailyLoginFailureFinding {
 param([string] $Username, [AllowEmptyString()][string] $Text)
 $stall = Get-KolDailyLoginStall $Text
 if ($stall.Encounter) { return "KoLmafia logged in as $Username but the session opened in a $($stall.Encounter) (""$($stall.Line)""), so it ran none of the runner's commands. Finish or leave the $($stall.Encounter) by hand, then run again." }
 if ($stall.SessionOpened) { return "KoLmafia opened a session for $Username but did not reach the runner's logged-in line (a login command aborted, or the session opened in a choice or fight)." }
 return "Did not log in as $Username (saved password missing or rejected, the server was down, or the session opened in a choice or fight)."
}

# Why a running KoLmafia CLI process is stopped now, or ''. The minutes come
# from monotonic stopwatches, never the wall clock (#422: a daylight-saving
# change read one quiet poll as an hour of silence). $LoginIdleMinutes > 0 with
# the output so far stops a session that opened but went silent before the
# logged-in line, without waiting for the full idle limit (#388).
function Get-KolDailyCliStopReason {
 param([double] $ElapsedMinutes, [double] $SilentMinutes, [double] $TimeoutMinutes, [double] $IdleMinutes,
       [double] $LoginIdleMinutes = 0, [AllowEmptyString()][string] $Text = '')
 if ($ElapsedMinutes -gt $TimeoutMinutes) { return "still running after $TimeoutMinutes minutes" }
 if ($SilentMinutes -ge $IdleMinutes) { return "silent for $IdleMinutes minutes (a command probably aborted and KoLmafia is waiting)" }
 if ($LoginIdleMinutes -gt 0 -and $SilentMinutes -ge $LoginIdleMinutes -and (Get-KolDailyLoginStall $Text).SessionOpened) {
  return "silent for $LoginIdleMinutes minutes after the session opened, before the runner's logged-in line (the command file stopped at login)"
 }
 return ''
}
# The close report printed a financial question: "financial review required"
# or spending over the shared cap. Neither the second pass nor a relaunch runs.
function Test-KolDailyFinancialHold {
 param([AllowEmptyString()][string] $Text)
 return [regex]::IsMatch([string]$Text, '(?m)^[\t >]*smmDaily: (financial review required: |spending warning \(the day can still finish\): recorded spending exceeds the shared cap)')
}

# "price audit incomplete" with no request over the price cap is a warning
# (smmdaily prints it on its own line); the runner lists it in warnings.
function Get-KolDailyPriceAuditWarnings {
 param([AllowEmptyString()][string] $Text)
 $out = @()
 foreach ($m in [regex]::Matches([string]$Text, '(?m)^[\t >]*smmDaily: price audit warning \(the day can still finish\): (.+?)\s*$')) { $out += $m.Groups[1].Value }
 return ,$out
}

# The local alert text (alert file and toast): the first errors, shortened, and
# the log. Errors can quote KoLmafia output, so this text never leaves the PC;
# the push gets New-KolDailyPushMessage instead.
function New-KolDailyAlertMessage {
 param([string] $Result, [string[]] $Errors, [string] $LogFile)
 $first = @($Errors | Where-Object { $_ } | Select-Object -First 3 | ForEach-Object { if ($_.Length -gt 200) { $_.Substring(0, 200) + '...' } else { $_ } })
 $body = "KoL daily: $Result."
 if ($first.Count) { $body += ' ' + ($first -join ' | ') }
 if ($LogFile) { $body += " Log: $LogFile" }
 return $body
}

# What leaves the PC: the result, how many error lines, and which file to read.
# No diagnostic text, so nothing KoLmafia printed is sent.
function New-KolDailyPushMessage {
 param([string] $Result, [int] $ErrorCount, [string] $LogFile)
 $body = "KoL daily: $Result ($ErrorCount error lines)."
 if ($LogFile) { $body += ' Log: ' + [IO.Path]::GetFileName($LogFile) }
 return $body
}

# Writes alert-latest.txt in the log folder (always), shows a Windows toast
# when a desktop session can (best effort), and posts to KOL_DAILY_ALERT_URL
# (an ntfy-style endpoint Sacha sets) only when that variable is set.
function Send-KolDailyAlert {
 param([string] $Title, [string] $Message, [string] $LogDir, [switch] $NoToast, [switch] $NoPush, [string] $PushMessage = '')
 $sent = @()
 # Each channel is tried on its own: a missing or unwritable folder does not stop the toast or the push.
 try {
  if (-not (Test-Path -LiteralPath $LogDir)) { New-Item -ItemType Directory -Force -Path $LogDir | Out-Null }
  Set-Content -LiteralPath (Join-Path $LogDir 'alert-latest.txt') -Value ('{0} {1}: {2}' -f (Get-Date).ToString('o'), $Title, $Message) -Encoding utf8
  $sent += 'file'
 } catch { }
 if (-not $NoToast) {
  try {
   $null = [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
   $xml = [Windows.UI.Notifications.ToastNotificationManager]::GetTemplateContent([Windows.UI.Notifications.ToastTemplateType]::ToastText02)
   $texts = $xml.GetElementsByTagName('text')
   $null = $texts.Item(0).AppendChild($xml.CreateTextNode($Title))
   $null = $texts.Item(1).AppendChild($xml.CreateTextNode($Message))
   $appId = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe'
   [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($appId).Show([Windows.UI.Notifications.ToastNotification]::new($xml))
   $sent += 'toast'
  } catch { }
 }
 $url = $env:KOL_DAILY_ALERT_URL
 if (-not $NoPush -and $url) {
  try {
   Invoke-RestMethod -Uri $url -Method Post -Body $(if ($PushMessage) { $PushMessage } else { $Title }) -Headers @{ Title = $Title; 'User-Agent' = 'kol-daily-runner' } -TimeoutSec 30 | Out-Null
   $sent += 'push'
  } catch { }
 }
 return ,$sent
}

# Non-error alert lines (#534, Sacha 2026-12-23). A run that did not end in
# error still alerts when it printed one of these Crimbo lines (plan v5 1.13,
# 1.14, 2.6). Only lines printed live in this run count, never the journal
# tail, which can repeat an earlier run's lines. Returns each distinct line
# once, in order, with the kind it belongs to.
function Get-KolDailyRunAlertLines {
 param([AllowEmptyCollection()][string[]] $Texts)
 $found = @(); $seen = @{}
 foreach ($text in @($Texts)) {
  foreach ($raw in ([string]$text -split '\r?\n')) {
   $line = ($raw -replace '^[\t >]*', '').Trim()
   $kind = ''
   if ($line -cmatch '^SMM_DAILY_ALERT crimbo\.tower: ' -or $line -cmatch '^smmDaily: guard tower standing: ') { $kind = 'guard tower' }
   elseif ($line -cmatch '^smmDaily: guard towers \[[a-z]+\]: (.+)$') {
    # The tower step's run line: every run prints one, so "none standing" and
    # "no live map today" are not news.
    if ($Matches[1] -cnotmatch '^(none standing|no live map today\b)') { $kind = 'guard tower' }
   }
   elseif ($line -cmatch '^smmDaily: zero-turn ceiling: ') { $kind = 'zero-turn ceiling' }
   elseif ($line -cmatch '^(smmDaily|smmCrimboMap): feed watch: ') { $kind = 'feed watch' }
   elseif ($line -cmatch '^SMM_DAILY_ALERT crimbo\.notice: ') { $kind = 'crimbo notice' }
   elseif ($line -cmatch '^SMM_DAILY_ALERT crimbo\.gemPickaxe: ') { $kind = 'gem pickaxe' }
   elseif ($line -cmatch '^SMM_DAILY_ALERT crimbo\.action: ') { $kind = 'crimbo journal' }
   if (-not $kind -or $seen.ContainsKey($line)) { continue }
   $seen[$line] = $true
   $found += [pscustomobject]@{ Kind = $kind; Line = $line }
  }
 }
 return ,$found
}

# The kinds present, in a fixed order: the only words of these lines the push
# carries.
function Get-KolDailyRunAlertKinds {
 param([AllowEmptyCollection()][object[]] $Lines)
 $present = @($Lines | ForEach-Object { $_.Kind })
 return ,@('guard tower', 'zero-turn ceiling', 'feed watch', 'crimbo notice', 'gem pickaxe', 'crimbo journal' | Where-Object { $present -contains $_ })
}

# The local text (alert file and toast): the first lines, shortened, and the log.
function New-KolDailyRunAlertMessage {
 param([string] $Result, [AllowEmptyCollection()][object[]] $Lines, [string] $LogFile)
 $all = @($Lines)
 $first = @($all | Select-Object -First 5 | ForEach-Object { $l = [string]$_.Line; if ($l.Length -gt 200) { $l.Substring(0, 200) + '...' } else { $l } })
 $body = "KoL daily: $Result, with $($all.Count) alert line(s)."
 if ($first.Count) { $body += ' ' + ($first -join ' | ') }
 if ($all.Count -gt $first.Count) { $body += " | and $($all.Count - $first.Count) more" }
 if ($LogFile) { $body += " Log: $LogFile" }
 return $body
}

# What leaves the PC: the result, the kinds and how many lines, and the log's
# name. The lines quote KoLmafia output (positions, monsters), so they stay here.
function New-KolDailyRunAlertPushMessage {
 param([string] $Result, [AllowEmptyCollection()][object[]] $Lines, [string] $LogFile)
 $all = @($Lines)
 $body = "KoL daily: $Result, with $($all.Count) alert line(s): $((Get-KolDailyRunAlertKinds $all) -join ', ')."
 if ($LogFile) { $body += ' Log: ' + [IO.Path]::GetFileName($LogFile) }
 return $body
}

# Upstream commits (#534, plan v5 1.14 "Runner, nit"): before the run, one
# unauthenticated GitHub request a repository lists the commits made to its
# default branch since the last run. The last commit seen is kept in the
# runner's state file. A timeout, a rate limit or an unreadable answer is
# skipped without a word and leaves that repository's state as it was; the
# check never blocks or fails the run.
function Get-KolDailyUpstreamRepos { return ,@('loathers/crimbo', 'libraryaddict/crimbo26') }
function Get-KolDailyUpstreamPageSize { 30 }
function Get-KolDailyUpstreamUri {
 param([ValidatePattern('^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$')][string] $Repo)
 "https://api.github.com/repos/$Repo/commits?per_page=$(Get-KolDailyUpstreamPageSize)"
}

# One commit's subject: the message's first line, without control characters,
# at most 100 characters.
function Get-KolDailyCommitSubject {
 param([AllowEmptyString()][string] $Message)
 $first = (([string]$Message -split '\r?\n') | Select-Object -First 1)
 $clean = ([string]$first -replace '[\x00-\x1f\x7f]', ' ').Trim()
 if ($clean.Length -gt 100) { $clean = $clean.Substring(0, 100) + '...' }
 return $clean
}

# One repository's news from one commits answer (newest first) and the last
# commit seen. $null when the answer holds no readable commit.
# Baseline: no commit was seen before, so the tip is recorded and nothing listed.
# More: the last commit seen is not in the page (more new commits than the page
# holds, or upstream history was rewritten), so the whole page is listed.
function Get-KolDailyUpstreamNews {
 param([string] $Repo, $Response, [AllowEmptyString()][string] $LastSha)
 $commits = @()
 foreach ($c in @($Response)) {
  if ($null -eq $c -or $c -is [string]) { continue }
  $sha = [string]$c.sha
  if ($sha -cnotmatch '^[0-9a-f]{40}$') { continue }
  $message = if ($c.commit) { [string]$c.commit.message } else { '' }
  $commits += [pscustomobject]@{ Sha = $sha; Subject = (Get-KolDailyCommitSubject $message) }
 }
 if (-not $commits.Count) { return $null }
 $news = [pscustomobject]@{ Repo = $Repo; Tip = $commits[0].Sha; Commits = @(); More = $false; Baseline = $false }
 if ($LastSha -cnotmatch '^[0-9a-f]{40}$') { $news.Baseline = $true; return $news }
 $at = -1
 for ($i = 0; $i -lt $commits.Count; $i++) { if ($commits[$i].Sha -ceq $LastSha) { $at = $i; break } }
 if ($at -eq 0) { return $news }
 if ($at -gt 0) { $news.Commits = @($commits[0..($at - 1)]) }
 else { $news.Commits = $commits; $news.More = $true }
 return $news
}

# The last commit seen for each repository, from the state file. A missing or
# unreadable file reads as nothing seen.
function Read-KolDailyUpstreamState {
 param([string] $Path)
 $seen = @{}
 try {
  if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { return $seen }
  $state = Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
  foreach ($p in @($state.repos.PSObject.Properties)) {
   $sha = [string]$p.Value.sha
   if ($sha -cmatch '^[0-9a-f]{40}$') { $seen[$p.Name] = $sha }
  }
 } catch { }
 return $seen
}

# Asks each repository once and writes the commits seen back. Returns each
# repository's outcome (new n, none, baseline, unreachable, unreadable) and the
# news worth an alert. Nothing here throws.
function Invoke-KolDailyUpstreamCheck {
 param([string] $StatePath, [string[]] $Repos = (Get-KolDailyUpstreamRepos),
  [scriptblock] $Request = {
   param([string] $Uri)
   Invoke-RestMethod -Uri $Uri -TimeoutSec 15 -Headers @{ 'User-Agent' = 'kol-daily-runner'; 'Accept' = 'application/vnd.github+json'; 'X-GitHub-Api-Version' = '2022-11-28' }
  },
  [scriptblock] $Save = { param([string] $Path, $Value) Write-KolDailyJson $Path $Value })
 $outcomes = [ordered]@{}; $news = @()
 $seen = Read-KolDailyUpstreamState $StatePath
 $changed = $false
 foreach ($repo in @($Repos)) {
  try {
   $response = $null
   try { $response = & $Request (Get-KolDailyUpstreamUri $repo) } catch { $outcomes[$repo] = 'unreachable'; continue }
   $n = Get-KolDailyUpstreamNews $repo $response $(if ($seen.ContainsKey($repo)) { $seen[$repo] } else { '' })
   if ($null -eq $n) { $outcomes[$repo] = 'unreadable'; continue }
   if (-not $seen.ContainsKey($repo) -or $seen[$repo] -cne $n.Tip) { $seen[$repo] = $n.Tip; $changed = $true }
   if ($n.Baseline) { $outcomes[$repo] = 'baseline' }
   elseif ($n.Commits.Count) { $outcomes[$repo] = "new $($n.Commits.Count)$(if ($n.More) { '+' })"; $news += $n }
   else { $outcomes[$repo] = 'none' }
  } catch { $outcomes[$repo] = 'unreadable' }
 }
 $saved = $null
 if ($changed) {
  $stateRepos = [ordered]@{}
  foreach ($k in @($seen.Keys | Sort-Object)) { $stateRepos[$k] = [ordered]@{ sha = $seen[$k] } }
  try { & $Save $StatePath ([ordered]@{ schemaVersion = 1; updatedUtc = [datetime]::UtcNow.ToString('o'); repos = $stateRepos }); $saved = $true }
  catch { $saved = $false }
 }
 [pscustomobject]@{ Outcomes = $outcomes; News = $news; Saved = $saved }
}

# The pre-run alert's text: the new commits of each repository, at most ten a
# repository. Commit subjects are public upstream text, not KoLmafia output or
# account data, so the push carries this text too (at most 1,000 characters).
function New-KolDailyUpstreamAlertMessage {
 param([AllowEmptyCollection()][object[]] $News, [int] $MaxLength = 0)
 $parts = @()
 foreach ($n in @($News)) {
  $all = @($n.Commits)
  $count = if ($n.More) { "$($all.Count)+ new; the last commit seen is not among the newest $($all.Count)" } else { "$($all.Count) new" }
  $listed = @($all | Select-Object -First 10 | ForEach-Object { $_.Sha.Substring(0, 7) + ' ' + $_.Subject })
  $more = if ($all.Count -gt $listed.Count) { "; and $($all.Count - $listed.Count) more" } else { '' }
  $parts += "$($n.Repo) ($count): $($listed -join '; ')$more"
 }
 $body = 'KoL daily: upstream commits since the last run. ' + ($parts -join ' | ')
 if ($MaxLength -gt 3 -and $body.Length -gt $MaxLength) { $body = $body.Substring(0, $MaxLength - 3) + '...' }
 return $body
}

# The runner's pre-run step: the check, then an alert only when a repository
# has new commits. Returns the record kept in the status (each repository's
# outcome, whether the state was saved, the alert's channels). Never throws.
function Invoke-KolDailyUpstreamAlert {
 param([string] $StatePath, [string] $LogDir,
  [scriptblock] $Check = { param([string] $Path) Invoke-KolDailyUpstreamCheck $Path },
  [scriptblock] $Send = { param([string] $Title, [string] $Message, [string] $Dir, [string] $Push) Send-KolDailyAlert $Title $Message $Dir -PushMessage $Push })
 $record = [ordered]@{ checkedUtc = [datetime]::UtcNow.ToString('o'); repos = [ordered]@{}; saved = $null; alert = $null; message = '' }
 try {
  $up = & $Check $StatePath
  $record.repos = $up.Outcomes; $record.saved = $up.Saved
  if (@($up.News).Count) {
   $record.message = New-KolDailyUpstreamAlertMessage $up.News
   $record.alert = & $Send 'KoL daily: upstream commits' $record.message $LogDir (New-KolDailyUpstreamAlertMessage $up.News 1000)
  }
 } catch { $record.alert = @("failed: $_") }
 return $record
}

# Watchdog (plan 1.6), run at rollover-4h by its own scheduled task (Sacha
# creates it; see docs/daily-script.md): has a run since the last rollover
# reported SMM_DAILY_RESULT COMPLETE? Statuses are the dated
# daily-<stamp>.json files (started, dayResult, result). Returns '' when the
# day is complete, otherwise what to alert.
# PowerShell 7 reads an ISO date in JSON as a DateTime; 5.1 as a string.
function ConvertTo-KolDailyUtc {
 param($Value)
 if ($Value -is [datetime]) { return $Value.ToUniversalTime() }
 $parsed = [datetime]::MinValue
 # A malformed date is skipped (null), never an error that stops the watchdog.
 if ([datetime]::TryParse([string]$Value, [Globalization.CultureInfo]::InvariantCulture, [Globalization.DateTimeStyles]::RoundtripKind, [ref]$parsed)) { return $parsed.ToUniversalTime() }
 return $null
}
# Game date (YYYYMMDD) from boundary epochs (#409 P2): attributes completion to the
# KoL game day played rather than runner start time. Matching full START/END epochs
# (date, ascension, player ID) or a valid logged-in START with no END (e.g. hung during
# audit/status after COMPLETE) returns START's date; any mismatched/invalid/END-only
# boundary pair returns 'mismatch' so it never satisfies today.
function Get-KolDailyGameDate {
 param($Boundaries)
 if (-not $Boundaries) { return $null }
 $s = if ($Boundaries.start -and $Boundaries.start.epoch -match '^(\d{8}):\d+:[1-9]\d*$') { $Matches[1] } else { $null }
 $e = if ($Boundaries.end -and $Boundaries.end.epoch -match '^(\d{8}):\d+:[1-9]\d*$') { $Matches[1] } else { $null }
 if ($s -and $e) { if ($Boundaries.start.epoch -ceq $Boundaries.end.epoch) { return $s } else { return 'mismatch' } }
 if ($s -and -not $Boundaries.end) { return $s }
 if ($Boundaries.start -or $Boundaries.end) { return 'mismatch' }
 return $null
}
# A status dated after now (clock skew) does not count.
# Only the account's own statuses count (two accounts can share a root);
# statuses written before the runner recorded its account are ignored.
# When gameDate is present, it takes precedence over started so a pre-rollover
# launch that logs in after 03:30 UTC still satisfies today's watchdog/catch-up.
function Get-KolDailyWatchdogVerdict {
 param([object[]] $Statuses, [datetime] $NowUtc, [string] $Username)
 $since = Get-KolDailyLastRolloverUtc $NowUtc
 $todayDate = $since.ToString('yyyyMMdd', [Globalization.CultureInfo]::InvariantCulture)
 $now = $NowUtc.ToUniversalTime()
 $today = @($Statuses | Where-Object { $_ -and $_.started -and $_.username -and ([string]$_.username).ToLowerInvariant() -eq $Username.Trim().ToLowerInvariant() } |
            Where-Object {
             $at = ConvertTo-KolDailyUtc $_.started
             if ($null -eq $at -or $at -gt $now) { return $false }
             if ($null -ne $_.gameDate -and '' -ne [string]$_.gameDate) { return $_.gameDate -is [string] -and $_.gameDate -ceq $todayDate }
             return $at -ge $since
            })
 if (-not $today.Count) { return "the daily runner has not run for $Username since rollover ($($since.ToString('u')))" }
 # Only the exact string counts: a status file is untyped JSON (#402 pre-review).
 if (@($today | Where-Object { $_.dayResult -is [string] -and $_.dayResult -ceq 'COMPLETE' }).Count) { return '' }
 $last = $today | Sort-Object { ConvertTo-KolDailyUtc $_.started } | Select-Object -Last 1
 # Only known values are echoed: a status file is not trusted text (#402).
 $lastResult = if (@('ok', 'warning', 'error', 'running') -ccontains [string]$last.result) { [string]$last.result } else { 'unknown' }
 $lastDay = if (@('COMPLETE', 'INCOMPLETE') -ccontains [string]$last.dayResult) { [string]$last.dayResult } else { 'none' }
 $state = if ($lastResult -eq 'running' -and -not $last.finished) { 'still running or killed' } else { "result $lastResult" }
 return "no run since rollover reported a complete day ($($today.Count) run(s); the last: $state, day result $lastDay)"
}

# Catch-up and an operator's halt (#414). `smm.daily.halt = <task>` stops the day
# on purpose and clears itself. The dated status records the halt kinds every
# attempt of the run printed, in order, each once (haltKinds), for the operator.
function Get-KolDailyStatusHaltKinds {
 param([string[]] $Texts)
 $kinds = @()
 foreach ($text in @($Texts)) {
  foreach ($kind in (Get-KolDailyHaltKinds ([string]$text))) { if ($kinds -cnotcontains $kind) { $kinds += $kind } }
 }
 return ,$kinds
}
# The catch-up's hold is decided in the session, not from status files: an
# operator halt leaves `_smm.daily.haltKind` = HALT until the next `smmdaily run`
# (which a manual resume in the GUI is, and which writes no runner status) or
# rollover. A catch-up that finds it neither clears it nor starts smmdaily; the
# resume attempts, the second pass and the rollover dress-up already skip on HALT.
function New-KolDailyCatchUpResetCommand {
 'ash if (get_property("_smm.daily.haltKind") == "HALT") print("DAILY-RUNNER: catch-up held by an operator halt (smm.daily.halt)");' +
 ' else { set_property("_smm.daily.resumeNeeded", ""); set_property("_smm.daily.haltKind", ""); set_property("_smm.daily.lastResult", ""); }'
}
function New-KolDailyCatchUpRunCommand {
 'try; ash if (get_property("_smm.daily.haltKind") != "HALT" && !cli_execute("smmdaily run")) abort("smmdaily run failed");'
}
function Test-KolDailyCatchUpHeld {
 param([AllowEmptyString()][string] $Text)
 return [regex]::IsMatch([string]$Text, '(?m)^[\t >]*DAILY-RUNNER: catch-up held by an operator halt \(smm\.daily\.halt\)\s*$')
}

# What the watchdog pushes off this PC: one fixed line, never the account name
# or anything read from a status file (#402). alert-latest.txt and the toast,
# which stay on this PC, carry the verdict.
function Get-KolDailyWatchdogPushMessage { 'KoL daily watchdog: the day is not confirmed complete since rollover; see alert-latest.txt on the PC.' }

# The runner's dated status files (daily-<stamp>.json; not latest.json, the
# -NoLogin harness's files or evidence files), read-only.
function Read-KolDailyStatuses {
 param([string] $LogDir)
 $statuses = @()
 if (-not (Test-Path -LiteralPath $LogDir)) { return ,$statuses }
 # An unreadable folder throws: the watchdog reports that as its own verdict.
 foreach ($file in (Get-ChildItem -LiteralPath $LogDir -File -ErrorAction Stop | Where-Object { $_.Name -match '^daily-\d{8}-\d{6}-[0-9a-f]{8}\.json$' })) {
  try { $statuses += (Get-Content -LiteralPath $file.FullName -Raw | ConvertFrom-Json) } catch { }
 }
 return ,$statuses
}
