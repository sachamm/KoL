<#
  Nightly KoLmafia run for Tquilla on this PC.

  1. Acquires exclusive root/account ownership, then closes this root's KoLmafia:
     a process whose root (explicit, its absolute jar's folder, or for a relative
     jar its working directory) is this root through junctions. It refuses to
     start beside one it cannot place and never closes other roots' processes.
  2. Installs the newest KoLmafia jar from github.com/kolmafia/kolmafia releases.
  3. Asks GitHub whether integration CI passed on main's tip (#462). Only then runs
     `git update` (sachamm/KoL, KoLUtils and the other git installs) logged out,
     then `git sync` for KoL and KoLUtils so a checkout moved by hand is fully installed,
     and moves aside scripts the repo no longer ships that would shadow new ones
     (diet.js after diet.ash replaced it).
  4. Defers automatic breakfast to day.open/mp.bootstrap and freezes login updates;
     starts KoLmafia in CLI mode, logs in with the saved password (`login Tquilla`),
     runs `smmdaily run`, then `smmdaily status` and the journal tail, and exits.
  5. Writes a log and a status file (runlogs\daily\latest.json) listing anything
     that looks like an error, for the scheduled check to report. Alerts (push/toast)
     on an error, and on any other result when the run printed a guard-tower,
     zero-turn ceiling or feed-watch line (#534).
  Once the leases are held and before KoLmafia is closed, a Run lists new commits
  to loathers/crimbo and libraryaddict/crimbo26 since the last run in a pre-run
  alert (#534): one unauthenticated GitHub request a repository, the last commit
  seen kept in runlogs\daily\upstream-state.json. It fails silently.

  No password is stored here: `login <name>` uses the password KoLmafia saved
  when "save password" was ticked in the GUI.

  -Mode Plan still logs in with automatic breakfast disabled, then prints the plan.
  Other configured login hooks can act; Plan is not a read-only account API.
  For read-only inspection use the existing session; do not start this runner.
  -SkipJarUpdate / -SkipGitUpdate skip those steps.
  A failed, running or missing CI result, or GitHub out of reach, holds the whole
  git update: the night runs the scripts already installed (status gitUpdate=held,
  with the reason in ciGate in the status and evidence files).

  KoLmafia is always launched from the canonical root (-MafiaRoot with every
  junction resolved): from C:\Users\sacha\Projects, a junction to D:\Projects,
  KoLmafia refused to create new data files on 2026-12-21. Before the git
  update and before any login, a logged-out preflight checks that KoLmafia's
  "Local Directory" is that root and that a new file in data\ can be created,
  read back and deleted (Crimbo 2026 plan 1.1, issue #391).

  -NoLogin is the logged-out harness: the preflight, the write probe and the
  compile check, then stop. It never logs in, never updates the jar or git,
  never closes a running KoLmafia (it refuses to start beside one on this root)
  and writes runlogs\daily\nologin-latest.json instead of latest.json.

  This file is versioned in the repository (tools/). Installing it into
  runtime\kol\daily is a deliberate, recorded step, as for a source merge
  (plan 0.2 and 1.11).
#>
[CmdletBinding()]
param(
  [ValidateSet('Run', 'Plan')] [string] $Mode = 'Run',
  [ValidatePattern('^[^;"\\\r\n]+$')] [string] $Username = 'Tquilla',
  [string] $MafiaRoot = 'D:\Projects\runtime\kol\mafia',
  [string] $BackupRoot = 'D:\Projects\runtime\kol\backups',
  [string] $AccountLockRoot = 'D:\Projects\runtime\kol\account-locks',
  # One limit for the whole run, counted from the runner's start: the first attempt and the
  # relaunch share it (#421). Keep it below the scheduled task's execution time limit, with
  # room for the closing work (docs/daily-script.md, step 1.9: 7 hours for the default 360).
  [int] $RunTimeoutMinutes = 360,
  [int] $IdleMinutes = 20,
  # A session that opened and then went silent before the runner's logged-in line is stopped
  # after this long, not after -IdleMinutes (#388: a login inside a choice or fight).
  [int] $LoginIdleMinutes = 5,
  [switch] $SkipJarUpdate,
  [switch] $SkipGitUpdate,
  [switch] $NoLogin,
  # Plan 1.9: the 09:00 catch-up run. It does nothing (no lease, no status, no login) once
  # a run since the last rollover reported a complete day. An operator halt
  # (smm.daily.halt) is held after login, from the session (#414).
  [switch] $CatchUp,
  # Plan 1.6: a relaunch needs rollover more than this + 60 minutes away (smm.daily.rolloverBufferMin).
  [int] $RolloverBufferMinutes = 10,
  # gCLI commands run right after login, before smmdaily (e.g. 'set smm.daily.garboAutoConfirm = true').
  [string[]] $AfterLoginCommands = @()
)

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
# Monotonic: -RunTimeoutMinutes is counted from here, whatever the wall clock does (#421, #422).
$runnerClock = [Diagnostics.Stopwatch]::StartNew()
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

. (Join-Path $PSScriptRoot 'KolDailyPreflight.ps1')
. (Join-Path $PSScriptRoot 'KolDailyRecovery.ps1')
if ([string]::IsNullOrWhiteSpace($AccountLockRoot)) { $AccountLockRoot = Join-Path (Split-Path $BackupRoot) 'account-locks' }
# A network root is refused before GetFullPath, which can look a short name up on a share.
if (Test-KolDailyNetworkPath $MafiaRoot) { throw "Refusing network path $MafiaRoot" }
$requestedRoot = [IO.Path]::GetFullPath($MafiaRoot)
$MafiaRoot = Resolve-KolDailyCanonicalPath $requestedRoot
$Username = $Username.Trim()
$runId = [guid]::NewGuid().ToString('N')
if ($NoLogin) { $SkipJarUpdate = $true; $SkipGitUpdate = $true }

$stamp   = Get-Date -Format 'yyyyMMdd-HHmmss'
$logDir  = Join-Path $MafiaRoot 'runlogs\daily'
if ($CatchUp -and -not $NoLogin -and -not (Get-KolDailyWatchdogVerdict (Read-KolDailyStatuses $logDir) ([datetime]::UtcNow) $Username)) {
  Write-Output 'KoL daily catch-up: a run since the last rollover completed the day; nothing to do.'
  exit 0
}
New-Item -ItemType Directory -Force $logDir | Out-Null
$stamp = $stamp + '-' + $runId.Substring(0,8) + $(if ($NoLogin) { '-nologin' } else { '' })
$logFile = Join-Path $logDir "daily-$stamp.log"
$evidenceFile = Join-Path $logDir "daily-$stamp.evidence.json"
$statusFile = Join-Path $logDir $(if ($NoLogin) { 'nologin-latest.json' } else { 'latest.json' })
$lockFile = Join-Path $logDir 'runner.lock'

$status = [ordered]@{
  started = (Get-Date).ToString('o'); finished = $null; mode = $(if ($NoLogin) { 'NoLogin' } else { $Mode }); result = 'running'
  log = $logFile; jarBefore = $null; jarAfter = $null; jarUpdate = $null; gitUpdate = $null; ciGate = $null
  closedProcesses = 0; movedStaleScripts = @(); mafiaExitCode = $null; timedOut = $false
  loggedIn = $false; errors = @(); warnings = @(); smmdailyLines = @()
  compileCheck = $null
  requestedRoot = $requestedRoot; canonicalRoot = $MafiaRoot; localDirectory = $null; preflight = $null; loginChoice = $null
  runId = $runId; evidenceFile = $evidenceFile; sourceDigest = $null; sourceStable = $null; candidateForLiveReview = $false
  customLoginCommands = ($AfterLoginCommands.Count -gt 0)
  username = $Username; gameDate = $null; dayResult = $null; haltKinds = @(); secondPass = $false; relaunch = $null; relaunchSkipped = $null; relaunchHungAtLogin = $false; alert = $null
  upstream = $null; runAlertLines = @()
}

function Write-Log([string] $msg, [string] $level = 'INFO') {
  $line = '{0} [{1}] {2}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $level, $msg
  Add-Content -Path $logFile -Value $line -Encoding utf8
  if ($level -eq 'ERROR') { $script:status.errors += $msg }
  elseif ($level -eq 'WARN') { $script:status.warnings += $msg }
}
# The dated file is the record the watchdog and the catch-up read; latest.json is for the
# scheduled check. Each is written on its own, and a write that still fails after
# Write-KolDailyJson's retries (another process holds the file open) is logged, never
# thrown: it must not end the night before login or skip the closing work (#422).
function Save-Status {
  foreach ($path in (Join-Path $logDir "daily-$stamp.json"), $statusFile) {
    try { Write-KolDailyJson $path $script:status }
    catch { try { Write-Log "Could not write the status file $path : $_" 'WARN' } catch { } }
  }
}
function Get-RunMinutesLeft { Get-KolDailyRunMinutesLeft $RunTimeoutMinutes $script:runnerClock.Elapsed.TotalMinutes }

function Get-JavaExe {
  # runtime\tools beside runtime\kol\mafia; java on PATH for a -NoLogin harness root elsewhere.
  $parent = Split-Path $MafiaRoot
  $grandparent = if ($parent) { Split-Path $parent } else { '' }
  $tools = if ($grandparent) { Join-Path $grandparent 'tools' } else { '' }
  if ($tools) {
    foreach ($j in (Join-Path $tools 'temurin25-jre\jdk-25.0.5.1+2-jre'), (Join-Path $tools 'temurin21-jre\jdk-21.0.13.1+2-jre')) {
      $exe = Join-Path $j 'bin\java.exe'
      if (Test-Path $exe) { return $exe }
    }
  }
  $onPath = Get-Command java -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($NoLogin -and $onPath) { return $onPath.Source }
  throw $(if ($tools) { "No portable Java found under $tools." } else { "No portable Java found beside $MafiaRoot." })
}
function Get-NewestJar {
  Get-ChildItem $MafiaRoot -Filter 'KoLmafia-*.jar' |
    Where-Object { $_.BaseName -match '^KoLmafia-(\d+)$' } |
    Sort-Object { [int]($_.BaseName -replace '^KoLmafia-', '') } | Select-Object -Last 1
}

# Runs KoLmafia in CLI mode with a command file (which skips the login prompt).
# stdin is an empty file, so once the file is done (or aborts) the CLI reads EOF and exits.
# $timeoutLevel: the daily run passes WARN and reports the stop as a finding of
# its attempt, so a relaunch that completes the day does not end in error.
function Invoke-MafiaCli([string] $name, [string[]] $commands, [int] $timeoutMinutes, [string] $timeoutLevel = 'ERROR', [double] $loginIdleMinutes = 0) {
  $cmdName = "zz_daily_$name.txt"
  $cmdPath = Join-Path $MafiaRoot "scripts\$cmdName"
  Set-Content -Path $cmdPath -Value (($commands + 'exit') -join "`r`n") -Encoding ascii
  $empty = Join-Path $logDir 'empty-stdin.txt'
  Set-Content -Path $empty -Value '' -NoNewline
  $out = Join-Path $logDir "daily-$stamp-$name.out.txt"
  $err = Join-Path $logDir "daily-$stamp-$name.err.txt"
  $jar = (Get-NewestJar).Name
  $jarPath = Join-Path $MafiaRoot $jar
  $rootTag = '-Dcodex.kol.root="' + ([IO.Path]::GetFullPath($MafiaRoot)) + '"'
  Write-Log "KoLmafia CLI ($name) with $jar : $($commands -join ' | ')"
  $p = Start-Process -FilePath (Get-JavaExe) -WorkingDirectory $MafiaRoot -WindowStyle Hidden -PassThru `
        -ArgumentList '-DuseCWDasROOT=true', $rootTag, '--enable-native-access=ALL-UNNAMED', '-jar', ('"' + $jarPath + '"'), '--CLI', $cmdName `
        -RedirectStandardInput $empty -RedirectStandardOutput $out -RedirectStandardError $err
  $null = $p.Handle
  # When a command in the file aborts, KoLmafia stops reading the file but does not exit,
  # so also stop it once its output has been silent for $IdleMinutes. Both limits are
  # measured with stopwatches, not the wall clock (#422). With $loginIdleMinutes, a session
  # that opened and went silent before the runner's logged-in line is stopped sooner (#388);
  # the output is read for that only until the line shows.
  $running = [Diagnostics.Stopwatch]::StartNew(); $quiet = [Diagnostics.Stopwatch]::StartNew()
  $lastLen = -1; $timedOut = $false; $why = ''; $watchLogin = $loginIdleMinutes -gt 0
  while (-not $p.WaitForExit(30000)) {
    $len = if (Test-Path $out) { (Get-Item $out).Length } else { 0 }
    if ($len -ne $lastLen) { $lastLen = $len; $quiet.Restart() }
    $soFar = ''
    if ($watchLogin -and $quiet.Elapsed.TotalMinutes -ge $loginIdleMinutes) {
      $soFar = if (Test-Path $out) { [string](Get-Content $out -Raw) } else { '' }
      if ($soFar -match 'DAILY-RUNNER: logged in as') { $watchLogin = $false }
    }
    $why = Get-KolDailyCliStopReason $running.Elapsed.TotalMinutes $quiet.Elapsed.TotalMinutes $timeoutMinutes $IdleMinutes $(if ($watchLogin) { $loginIdleMinutes } else { 0 }) $soFar
    if ($why) { $timedOut = $true; break }
  }
  if ($timedOut) {
    Write-Log "KoLmafia CLI ($name) $why; stopping it." $timeoutLevel
    Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
    $p.WaitForExit(30000) | Out-Null
  }
  Remove-Item $cmdPath -ErrorAction SilentlyContinue
  [pscustomobject]@{ ExitCode = $(if ($timedOut) { $null } else { $p.ExitCode }); TimedOut = $timedOut; Why = $(if ($timedOut) { $why } else { '' }); Out = $out; Err = $err
                     Text = $(if (Test-Path $out) { Get-Content $out -Raw } else { '' }) }
}

function Stop-Mafia {
  # Runs only while both leases are held. It closes this root's KoLmafia and
  # refuses to start beside one it cannot place. With -DuseCWDasROOT=true a
  # process's root is its working directory, even for an absolute jar; without
  # it, its root tag, absolute jar folder, or relative jar placed by its working
  # directory (Get-KolDailyProcessDisposition). All compared through junctions.
  # Other roots and other worktrees' test runs are left alone. Logs name the
  # pid and jar only, never a command line.
  $procs = @(Get-CimInstance Win32_Process -Filter "Name='java.exe' OR Name='javaw.exe'" |
           Where-Object { Test-KolDailyCandidateCommandLine $_.CommandLine } | ForEach-Object {
             $cwd = if (Test-KolDailyNeedsWorkingDirectory $_.CommandLine) { Get-KolDailyProcessWorkingDirectory $_.ProcessId } else { '' }
             [pscustomobject]@{ ProcessId = $_.ProcessId; Disposition = (Get-KolDailyProcessDisposition $_.CommandLine $MafiaRoot $cwd)
                                Label = (Get-KolDailyProcessLabel $_.Name $_.ProcessId $_.CommandLine) }
           })
  $unknown = @($procs | Where-Object Disposition -eq 'unknown')
  if ($unknown.Count) { throw "An unidentifiable Mafia process is running ($(@($unknown.Label) -join '; ')). Close or identify it before this runner starts; no process was stopped." }
  $mine = @($procs | Where-Object Disposition -eq 'owned')
  # The logged-out harness never closes a session: it refuses to start beside one.
  if ($NoLogin -and $mine.Count) {
    throw "KoLmafia is running on $MafiaRoot ($(@($mine.Label) -join '; ')). -NoLogin never closes it; close it yourself or run the harness on another root."
  }
  foreach ($cp in $mine) {
    Write-Log "Closing KoLmafia ($($cp.Label))."
    $p = Get-Process -Id $cp.ProcessId -ErrorAction SilentlyContinue
    if (-not $p) { continue }
    if ($p.MainWindowHandle -ne 0) { $p.CloseMainWindow() | Out-Null }
    if (-not $p.WaitForExit(90000)) {
      Write-Log "KoLmafia pid $($cp.ProcessId) did not close in 90 s; stopping it." 'WARN'
      Stop-Process -Id $cp.ProcessId -Force -ErrorAction SilentlyContinue
      Start-Sleep -Seconds 5
    }
    $script:status.closedProcesses++
  }
}

function Update-Jar {
  $current = Get-NewestJar
  $status.jarBefore = $current.Name
  $rel = Invoke-RestMethod 'https://api.github.com/repos/kolmafia/kolmafia/releases/latest' `
           -Headers @{ 'User-Agent' = 'kol-daily-runner'; 'Accept' = 'application/vnd.github+json' } -TimeoutSec 60
  $asset = $rel.assets | Where-Object { $_.name -match '^KoLmafia-(\d+)\.jar$' } | Select-Object -First 1
  if (-not $asset) { Write-Log "Latest release $($rel.tag_name) has no KoLmafia-N.jar asset." 'WARN'; $status.jarUpdate = 'no-asset'; return }
  $newRev = [int]($asset.name -replace '^KoLmafia-(\d+)\.jar$', '$1')
  $curRev = [int]($current.BaseName -replace '^KoLmafia-', '')
  if ($newRev -le $curRev) { Write-Log "KoLmafia r$curRev is current (latest release $($rel.tag_name))."; $status.jarUpdate = 'current'; $status.jarAfter = $current.Name; return }

  $dlDir = Join-Path (Split-Path $BackupRoot) 'downloads'
  New-Item -ItemType Directory -Force $dlDir | Out-Null
  $tmp = Join-Path $dlDir "$($asset.name).part"
  Write-Log "Downloading $($asset.name) ($($asset.size) bytes) from $($asset.browser_download_url)"
  Invoke-WebRequest -Uri $asset.browser_download_url -OutFile $tmp -UseBasicParsing -TimeoutSec 600 -Headers @{ 'User-Agent' = 'kol-daily-runner' }
  $len = (Get-Item $tmp).Length
  if ($len -ne $asset.size) { Remove-Item $tmp; throw "Downloaded jar is $len bytes, release says $($asset.size)." }
  if ($asset.digest -and $asset.digest -match '^sha256:(.+)$') {
    $want = $Matches[1]; $got = (Get-FileHash $tmp -Algorithm SHA256).Hash
    if ($got -ne $want) { Remove-Item $tmp; throw "Downloaded jar SHA-256 $got does not match the release's $want." }
    Write-Log "SHA-256 matches the release digest."
  }
  # Sanity check: the new jar must start and report its version, within two minutes. Its
  # output is captured to files, so a warning on stderr is not an error under Windows
  # PowerShell 5.1 and a jar that hangs cannot hold the runner and its leases (#422).
  $check = Invoke-KolDailyBoundedProcess (Get-JavaExe) @('-jar', ('"' + $tmp + '"'), '--CLI', '--Version') 120 $dlDir
  $checkText = (($check.Out, $check.Err) | Where-Object { $_ }) -join "`n"
  if ($check.TimedOut) { Remove-Item $tmp -ErrorAction SilentlyContinue; throw "New jar did not report its version within 120 seconds: $checkText" }
  if ($checkText -notmatch "r$newRev") { Remove-Item $tmp; throw "New jar did not report r$newRev : $checkText" }

  $dest = Join-Path $MafiaRoot $asset.name
  Move-Item $tmp $dest -Force
  $old = Join-Path $MafiaRoot 'old-jars'
  New-Item -ItemType Directory -Force $old | Out-Null
  Get-ChildItem $MafiaRoot -Filter 'KoLmafia-*.jar' | Where-Object { $_.Name -ne $asset.name } | Move-Item -Destination $old -Force
  # Keep the five newest old jars.
  Get-ChildItem $old -Filter 'KoLmafia-*.jar' | Sort-Object LastWriteTime -Descending | Select-Object -Skip 5 | Remove-Item -Force
  Write-Log "Installed $($asset.name) (was $($current.Name))."
  $status.jarUpdate = "updated r$curRev -> r$newRev"
  $status.jarAfter = $asset.name
}

# A script the repo stopped shipping, left in scripts\, can shadow its replacement
# (diet.js beside diet.ash makes a bare `diet` ambiguous). Move such files aside when
# the checkout ships the replacement and no longer ships the old file.
function Remove-StaleScripts {
  $checkout = Join-Path $MafiaRoot 'git\sachamm-KoL-main\scripts'
  $scripts = Join-Path $MafiaRoot 'scripts'
  foreach ($pair in @(@{ old = 'diet.js'; new = 'diet.ash' })) {
    $oldPath = Join-Path $scripts $pair.old
    if ((Test-Path $oldPath) -and (Test-Path (Join-Path $checkout $pair.new)) -and -not (Test-Path (Join-Path $checkout $pair.old))) {
      $dest = Join-Path $BackupRoot "retired-scripts"
      New-Item -ItemType Directory -Force $dest | Out-Null
      Move-Item $oldPath (Join-Path $dest "$($pair.old).$stamp") -Force
      Write-Log "Moved stale scripts\$($pair.old) to $dest (the repo now ships $($pair.new))."
      $status.movedStaleScripts += $pair.old
    }
  }
}

. (Join-Path $PSScriptRoot 'KolDailyDiagnostics.ps1')
. (Join-Path $PSScriptRoot 'KolDailyOwnership.ps1')
. (Join-Path $PSScriptRoot 'KolDailyEvidence.ps1')
. (Join-Path $PSScriptRoot 'KolDailyLogin.ps1')
function Find-Problems([string] $text, [string] $phase) {
 foreach ($line in ($text -split "\r?\n")) {
  if (Test-KolDailyProblemLine $line) { $script:status.errors += "[$phase] $($line.Trim())" }
 }
}

# Obtain both leases before changing latest status or stopping any process.
# Failed contenders write only their own log, never the owner's latest.json.
$ownership = $null
$sourceBefore = $null; $sourceAfter = $null; $r = $null
try { $ownership = Enter-KolDailyOwnership $MafiaRoot $Username $AccountLockRoot }
catch { Write-Log "Runner ownership denied: $_" 'ERROR'; exit 2 }
try {
  Save-Status
  Write-Log "Daily runner starting: mode $($status.mode), user $Username, root $MafiaRoot"
  # #534 (plan v5 1.14): the pre-run alert lists new commits to the upstream Crimbo
  # repositories since the last run. One unauthenticated request a repository; a
  # timeout or a rate limit is only logged here and never blocks or fails the run.
  if (-not $NoLogin -and $Mode -eq 'Run') {
    $status.upstream = Invoke-KolDailyUpstreamAlert (Join-Path $logDir 'upstream-state.json') $logDir
    try { Write-Log ('Upstream commits: ' + (@($status.upstream.repos.Keys | ForEach-Object { "$_ $($status.upstream.repos[$_])" }) -join ', ') + $(if ($status.upstream.message) { ". $($status.upstream.message)" } elseif ($status.upstream.alert) { "; $(@($status.upstream.alert) -join ', ')" } else { '.' })) } catch { }
  }
  Stop-Mafia

  if ($SkipJarUpdate) { Write-Log 'Skipping the jar update.'; $status.jarUpdate = 'skipped'; $status.jarBefore = (Get-NewestJar).Name }
  else { try { Update-Jar } catch { Write-Log "Jar update failed, keeping $((Get-NewestJar).Name): $_" 'WARN'; $status.jarUpdate = 'failed' } }
  $status.jarAfter = (Get-NewestJar).Name

  # Logged-out preflight (plan 1.1): KoLmafia must start on the canonical root and
  # be able to create, read back and delete a new file in data\, or no login.
  if (-not (Test-KolDailySamePath $requestedRoot $MafiaRoot)) { Write-Log "Root $requestedRoot resolves to $MafiaRoot; KoLmafia is launched from $MafiaRoot." 'WARN' }
  $probeName = New-KolDailyPreflightProbeName $runId
  $probePath = Join-Path $MafiaRoot ('data\' + $probeName)
  $pf = Invoke-MafiaCli 'preflight' (New-KolDailyPreflightCommands $probeName ([guid]::NewGuid().ToString('N'))) 10
  Add-Content $logFile "----- preflight output -----`r`n$($pf.Text)`r`n----------------------------" -Encoding utf8
  if (Test-Path $pf.Err) { $pfErr = Get-Content $pf.Err -Raw; if ($pfErr) { Add-Content $logFile "----- preflight stderr -----`r`n$pfErr" -Encoding utf8; Write-Log "Preflight stderr: $(($pfErr -split "`r?`n" | Where-Object { $_ } | Select-Object -First 1))" 'WARN' } }
  $probeFound = Test-Path -LiteralPath $probePath -PathType Leaf
  $probeDeleted = $false
  if ($probeFound) {
    try { Remove-Item -LiteralPath $probePath -Force; $probeDeleted = $true } catch { Write-Log "Could not delete the preflight probe $probePath : $_" 'WARN' }
  }
  $status.localDirectory = Get-KolDailyLocalDirectory $pf.Text
  $preflightProblem = Get-KolDailyPreflightProblem $pf $MafiaRoot $probeName $probeFound $probeDeleted
  if ($preflightProblem) { $status.preflight = 'failed'; throw $preflightProblem }
  $status.preflight = 'passed'
  Write-Log "Preflight passed: Local Directory $($status.localDirectory); data\$probeName created, read back and deleted."
  Save-Status

  $kolCheckout = Join-Path $MafiaRoot 'git\sachamm-KoL-main'
  $ciGate = $null
  if (-not $SkipGitUpdate) {
    # Issue #462: install main's tip only when integration CI passed on it. Anything
    # else (failed, still running, no result, GitHub out of reach) holds the whole
    # update and keeps the scripts already installed, as after a failed git update.
    $installedBefore = Get-KolDailyCheckoutHead $kolCheckout
    try { $ciGate = Invoke-KolDailyCiGate }
    catch { $ciGate = Get-KolDailyCiGateDecision $null ([string]$_) }
    $status.ciGate = [ordered]@{ checkedUtc = [datetime]::UtcNow.ToString('o'); state = $ciGate.State; install = $ciGate.Install
                                 checkedSha = $ciGate.Sha; approvedSha = $(if ($ciGate.Install) { $ciGate.Sha } else { '' }); reason = $ciGate.Reason; url = $ciGate.Url
                                 installedBefore = $installedBefore; installedAfter = $null }
  }
  if ($SkipGitUpdate) { Write-Log 'Skipping git update.'; $status.gitUpdate = 'skipped' }
  elseif (-not $ciGate.Install) {
    Write-Log "$($ciGate.Reason); holding git update. Continuing with the scripts already installed$(if ($installedBefore) { " (sachamm/KoL $($installedBefore.Substring(0, 12)))" })." 'WARN'
    $status.gitUpdate = 'held'
    $status.ciGate.installedAfter = $installedBefore
  }
  else {
    Write-Log "$($ciGate.Reason); running git update."
    # `git update` copies only the files changed between the checkout's old and new
    # commit. A `git pull` run straight in a checkout (2026-12-03) moved it past
    # commits that were never copied, so smmIotmCupid.ash and others went missing.
    # `git sync` copies every file of the project again (it deletes nothing).
    $g = Invoke-MafiaCli 'git' @('git update','git sync sachamm-KoL-main','git sync sachamm-KoLUtils-main') 20
    Add-Content $logFile "----- git update output -----`r`n$($g.Text)`r`n-----------------------------" -Encoding utf8
    # Only mafia's own status lines count; commit messages in the output often say "error" or "failed".
    $gitBad = ($g.Text -split "`r?`n") | Where-Object { $_ -match '^(Failed|Error|Unable|Could not|.*Exception)' -or $_ -match 'TransportException|not authorized|Connection (refused|reset)' }
    if ($g.TimedOut -or $gitBad) {
      foreach ($b in $gitBad) { Write-Log "git: $b" 'WARN' }
      Write-Log 'git update reported a problem; see the output above. Continuing with the scripts already installed.' 'WARN'
      $status.gitUpdate = 'problem'
    } else { $status.gitUpdate = 'ok' }
    # The check and the update are seconds apart; a merge between them installs a
    # commit the check did not see. KoLmafia's git update cannot pin a commit, so
    # that case is reported, never hidden.
    $status.ciGate.installedAfter = Get-KolDailyCheckoutHead $kolCheckout
    if ($status.ciGate.installedAfter -cne $ciGate.Sha) {
      $installedText = if ($status.ciGate.installedAfter) { $status.ciGate.installedAfter.Substring(0, 12) } else { 'an unreadable commit' }
      Write-Log "sachamm/KoL is at $installedText after git update, not the CI-green $($ciGate.Sha.Substring(0, 12)) the check approved (main moved during the update, or the update did not reach it)." 'WARN'
    }
  }
  if (-not $NoLogin) { Remove-StaleScripts }
  # Dynamic CLI workers are not part of smmdaily's static import graph.
  # Verify them with the actual selected jar before any account login.
  $compileResult = Invoke-MafiaCli 'verify' @('verify smmdaily.ash','verify fr.ash','verify diet.ash','verify smmPreAdventure.ash','verify smmConsult.ash') 20
  Add-Content $logFile "----- compilation output -----`r`n$($compileResult.Text)`r`n-----------------------------" -Encoding utf8
  $compileProblem = Get-KolDailyCompileProblem $compileResult 5
  if ($compileProblem) { $status.compileCheck = 'failed'; throw $compileProblem }
  $status.compileCheck = 'passed'
  Write-Log 'Five daily entry points compiled with the selected Mafia jar before login.'
  $sourceBefore = Get-KolDailySourceManifest $MafiaRoot (Join-Path $MafiaRoot (Get-NewestJar).Name) $PSScriptRoot
  $status.sourceDigest = $sourceBefore.digest
  # Persist the source identity before any login or custom command can act.
  Write-KolDailyJson $evidenceFile ([ordered]@{schemaVersion=1;runId=$runId;state='before-login';sourceBefore=$sourceBefore;ciGate=$status.ciGate;candidateForLiveReview=$false})
  Save-Status
  if ($NoLogin) {
    Write-Log 'NoLogin: preflight and compile check passed; stopping before any login.'
  } else {
    # Mafia is stopped and both leases are held. Restore an interrupted guard,
    # then borrow only login flags; explicit breakfast runs after day.open.
    Enter-KolDailyLoginGuard $MafiaRoot $Username

    # A catch-up that finds an operator halt still set in the session leaves it set and
    # does not start smmdaily (#414); every other run clears the last stop and runs.
    $smm = if ($Mode -ne 'Run') { 'smmdaily plan' } elseif ($CatchUp) { New-KolDailyCatchUpRunCommand } else { 'try; smmdaily run' }
    $resetLastStop = if ($CatchUp) { New-KolDailyCatchUpResetCommand } else { 'ash set_property("_smm.daily.resumeNeeded", ""); set_property("_smm.daily.haltKind", ""); set_property("_smm.daily.lastResult", "");' }
    $onCommandFailed = 'else; ash if (true) { set_property("_smm.daily.resumeNeeded", "true"); print("SMM_DAILY_COMMAND_FAILED"); }'
    $resumeAttempt = 'try; ash if (my_id().to_int() > 0 && get_property("_smm.daily.runnerAuditEpoch") == today_to_string() + ":" + my_ascensions() + ":" + my_id() && get_property("_smm.daily.complete") == "" && ((get_property("_smm.daily.resumeNeeded") == "true" && get_property("_smm.daily.haltKind") == "") || get_property("_smm.daily.haltKind") == "TASK_ABORT") && current_round() == 0 && !handling_choice()) { set_property("_smm.daily.resumeNeeded", ""); if (!cli_execute("smmdaily run")) abort("smmdaily resume failed"); }'
    $resumeCommands = if ($Mode -eq 'Run') {
      @(
        $onCommandFailed,
        $resumeAttempt,
        $onCommandFailed,
        $resumeAttempt,
        $onCommandFailed,
        $resumeAttempt,
        $onCommandFailed,
        $resumeAttempt,
        $onCommandFailed
      )
    } else { @() }
    $stashReturnCommands = if ($Mode -eq 'Run') {
      @(
        'try; ash if (my_id().to_int() > 0 && get_property("_smm.daily.runnerAuditEpoch") == today_to_string() + ":" + my_ascensions() + ":" + my_id() && get_property("smm.daily.runner") == "true" && get_property("smm.daily.dryRun") != "true" && current_round() == 0 && !handling_choice() && get_property("garboStashItems") != "") { string raw = replace_all(create_matcher("\\s+", get_property("garboStashItems")), ""); boolean hasLoans = raw != "" && !create_matcher("^\\{\"version\":[0-9]+,\"loans\":\\[\\]\\}$|^\\{\"loans\":\\[\\](,\"version\":[0-9]+)?\\}$", raw).find() && replace_all(create_matcher(",", raw), "") != ""; if (hasLoans) { print("DAILY-RUNNER: returning orphaned clan stash items via garbo returnstash"); boolean ok = cli_execute("garbo returnstash"); string after = replace_all(create_matcher("\\s+", get_property("garboStashItems")), ""); boolean stillOut = after != "" && !create_matcher("^\\{\"version\":[0-9]+,\"loans\":\\[\\]\\}$|^\\{\"loans\":\\[\\](,\"version\":[0-9]+)?\\}$", after).find() && replace_all(create_matcher(",", after), "") != ""; if (!ok || stillOut) abort("clan stash loans remain after garbo returnstash"); print("DAILY-RUNNER: returned orphaned clan stash items"); } }',
        'else; ash print("SMM_DAILY_COMMAND_FAILED: clan stash return failed (garbo returnstash); inspect garboStashItems");'
      )
    } else { @() }
    $rolloverDressupCommands = if ($Mode -eq 'Run') {
      @(
        'try; ash if (my_id().to_int() > 0 && get_property("_smm.daily.runnerAuditEpoch") == today_to_string() + ":" + my_ascensions() + ":" + my_id() && get_property("smm.daily.runner") == "true" && get_property("smm.daily.dryRun") != "true" && get_property("_smm.daily.haltKind") != "INVARIANT" && get_property("_smm.daily.haltKind") != "HALT" && get_property("_smm.daily.haltKind") != "IO" && (get_property("_smm.daily.rolloverDressed") == "false" || (get_property("_smm.daily.complete") == "" && get_property("_smm.daily.done.goodnight") == "")) && get_property("smm.daily.task.goodnight") != "off" && get_property("smm.daily.task.goodnight") != "dry" && get_property("smm.daily.fenced") == "" && my_inebriety() > inebriety_limit() && current_round() == 0 && !handling_choice()) { string mall = get_property("autoSatisfyWithMall"); string npcs = get_property("autoSatisfyWithNPCs"); string cm = get_property("autoSatisfyWithCoinmasters"); string lim = get_property("autoBuyPriceLimit"); string closet = get_property("autoSatisfyWithCloset"); try { set_property("autoSatisfyWithCloset", "false"); set_property("autoSatisfyWithMall", "false"); set_property("autoSatisfyWithNPCs", "false"); set_property("autoSatisfyWithCoinmasters", "false"); set_property("autoBuyPriceLimit", "-1"); if (!maximize("adventures, switch tot", false)) abort("emergency rollover dressup failed"); set_property("_smm.daily.rolloverDressed", "true"); } finally { set_property("autoSatisfyWithMall", mall); set_property("autoSatisfyWithNPCs", npcs); set_property("autoSatisfyWithCoinmasters", cm); set_property("autoBuyPriceLimit", lim); set_property("autoSatisfyWithCloset", closet); } }',
        'else; ash print("SMM_DAILY_ROLLOVER_DRESSUP_FAILED");'
      )
    } else { @() }
    $cmds = @(
      "login $Username",
      ('ash if (my_name().to_lower_case() != "' + $Username.ToLowerInvariant() + '") abort("DAILY-RUNNER: wrong or missing account");'),
      $(if ($Mode -eq 'Run') { 'set _smm.daily.breakfastDeferred = true' }),
      $(if ($Mode -eq 'Run') { $resetLastStop }),
      $(if ($Mode -eq 'Run') { 'ash set_property("_smm.daily.runnerAuditEpoch", today_to_string() + ":" + my_ascensions() + ":" + my_id());' }),
      (New-KolDailyBoundaryCommand $runId 'START'),
      'ash print("DAILY-RUNNER: logged in as " + my_name() + ", day " + today_to_string() + ", rollover in " + (rollover() - now_to_int() / 1000) / 60 + " min");'
      # Plan 1.5: a choice page at login is reported distinctly; smmdaily run walks away from the
      # known ones (1328, 1646-1659) itself and refuses to start in any other.
      'ash if (handling_choice()) print("DAILY-RUNNER: redirected to a choice page at login (choice " + last_choice() + ")");'
      # An open Combat Lover's Locket screen (choice 1463) left from manual play makes smmdaily refuse to start;
      # it costs nothing to walk away from, so leave it. Any other open fight or choice is left for Sacha.
      'ash if (handling_choice() && last_choice() == 1463) { visit_url("main.php"); print("DAILY-RUNNER: left the open locket screen; handling_choice=" + handling_choice()); }'
    ) + $AfterLoginCommands + @(
      $smm
    ) + $resumeCommands + $(if ($Mode -eq 'Run') {
      # Plan 1.6: one more pass in this session when the first ended INCOMPLETE with no
      # halt kind, no financial hold and nothing open (KolDailyRecovery.ps1).
      @((New-KolDailySecondPassCommand $runId), 'else; ash print("SMM_DAILY_COMMAND_FAILED: the second pass aborted");')
    } else { @() }) + $stashReturnCommands + $rolloverDressupCommands + @(
      $(if ($Mode -eq 'Run') { New-KolDailyAuditCommand }),
      'smmdaily status',
      'smmdaily journal 40',
      (New-KolDailyBoundaryCommand $runId 'END'),
      'ash print("DAILY-RUNNER: finished; adventures " + my_adventures() + ", meat " + my_meat() + ", inebriety " + my_inebriety() + "/" + inebriety_limit());'
    )
    # One KoLmafia process: its output, and what it found, without writing them
    # into the status yet (a relaunch decides whether they stay errors).
    function Invoke-DailyAttempt([string] $name) {
      # What is left of the one run limit (#421), and the shorter login limit (#388).
      $r = Invoke-MafiaCli $name $cmds ([int][math]::Max(1, [math]::Floor((Get-RunMinutesLeft)))) 'WARN' $LoginIdleMinutes
      Add-Content $logFile "----- KoLmafia output ($name) -----`r`n$($r.Text)`r`n---------------------------" -Encoding utf8
      $findings = @()
      if (Test-Path $r.Err) { $errText = Get-Content $r.Err -Raw; if ($errText) { Add-Content $logFile "----- stderr ($name) -----`r`n$errText" -Encoding utf8
        foreach ($line in ($errText -split "\r?\n")) { if (Test-KolDailyProblemLine $line) { $findings += "[stderr] $($line.Trim())" } } } }
      if ($r.TimedOut) { $findings += "KoLmafia CLI ($name) $($r.Why); it was stopped." }
      if ($r.TimedOut -or $r.ExitCode -ne 0) { $findings += 'KoLmafia did not exit successfully.' }
      $lines = [string]$r.Text -split "\r?\n"
      for ($i = 0; $i -lt $lines.Count; $i++) {
        if (-not (Test-KolDailyProblemLine $lines[$i])) { continue }
        # A first pass's INCOMPLETE that the second pass completed is a warning (plan 1.6).
        if (Test-KolDailySupersededResult $r.Text $i) { Write-Log "The first pass ended incomplete and the second pass completed the day: $($lines[$i].Trim())" 'WARN' }
        else { $findings += "[$name] $($lines[$i].Trim())" }
      }
      $loggedIn = $r.Text -match 'DAILY-RUNNER: logged in as'
      if (-not $loggedIn) { $findings += (Get-KolDailyLoginFailureFinding $Username $r.Text) }
      elseif ($r.Text -notmatch 'DAILY-RUNNER: finished') { $findings += 'The run stopped before its last step (smmdaily aborted or KoLmafia exited early).' }
      if (Test-KolDailyCatchUpHeld $r.Text) { $findings += 'The catch-up found an operator halt (smm.daily.halt) still set in the session and did not start smmdaily. Run without -CatchUp, or smmdaily run by hand, to continue the day.' }
      [pscustomobject]@{ R = $r; Findings = $findings; LoggedIn = $loggedIn
                         Ended = ($r.Text -match ('(?m)^[\t >]*SMM_DAILY_BOUNDARY ' + $runId + ' END ')) }
    }
    # The first attempt and at most one relaunch. Final is the attempt the day is
    # judged by; All keeps every attempt for its warnings and login choice. A
    # recovered first attempt's findings are warnings, an unrecovered one's errors.
    function Invoke-DailyRun {
      $first = $null
      $attemptStartUtc = [datetime]::UtcNow
      $attempt = Invoke-DailyAttempt 'run'
      # Plan 1.6: relaunch once in a new process after an idle-timeout kill, a failed
      # login or an exit without the END boundary, while rollover is far enough away.
      $decision = Get-KolDailyRelaunchDecision -LoggedIn $attempt.LoggedIn -TimedOut $attempt.R.TimedOut -BoundaryEnded $attempt.Ended `
        -HaltKinds (Get-KolDailyHaltKinds $attempt.R.Text) -MinutesToRollover (Get-KolDailyMinutesToRollover ([datetime]::UtcNow)) `
        -BufferMinutes $RolloverBufferMinutes -AlreadyRelaunched $false -Mode $Mode -DayResult (Get-KolDailyDayResult $attempt.R.Text) `
        -CustomCommands ($AfterLoginCommands.Count -gt 0) -StartedUtc $attemptStartUtc -NowUtc ([datetime]::UtcNow) `
        -FinancialHold (Test-KolDailyFinancialHold $attempt.R.Text) `
        -BudgetMinutesLeft (Get-RunMinutesLeft) -LoginEncounter ([bool](Get-KolDailyLoginStall $attempt.R.Text).Encounter)
      if ($decision.Relaunch) {
        Write-Log "Relaunching KoLmafia once in a new process: $($decision.Reason)." 'WARN'
        $status.relaunch = $decision.Reason
        $first = $attempt
        $relaunchOk = $true
        try { Stop-Mafia } catch { $relaunchOk = $false; Write-Log "No relaunch: $_" 'ERROR' }
        if ($relaunchOk) {
          $relaunched = $null
          try { $relaunched = Invoke-DailyAttempt 'relaunch' }
          catch { Write-Log "Relaunch failed to start: $_" 'ERROR' }
          if ($null -ne $relaunched) {
            $attempt = $relaunched
            # A relaunch that hangs or fails at login alerts and is not retried again.
            if (-not $attempt.LoggedIn) { $status.relaunchHungAtLogin = $true; Write-Log 'The relaunch did not get past login; it is not retried again.' 'ERROR' }
            $recovered = (Get-KolDailyDayResult $attempt.R.Text) -ceq 'COMPLETE'
            foreach ($f in $first.Findings) { Write-Log "First attempt: $f" $(if ($recovered) { 'WARN' } else { 'ERROR' }) }
          }
        }
      } elseif ($decision.Reason) {
        $status.relaunchSkipped = $decision.Why
        Write-Log "No relaunch after '$($decision.Reason)': $($decision.Why)." 'WARN'
      }
      # Every attempt's price audit warnings and login choice are kept (pre-review P3).
      $attempts = @()
      if ($null -ne $first -and -not [object]::ReferenceEquals($first, $attempt)) { $attempts += $first }
      $attempts += $attempt
      [pscustomobject]@{ Final = $attempt; All = $attempts }
    }
    $run = @(Invoke-DailyRun) | Select-Object -Last 1
    $attempt = $run.Final
    $attempts = @($run.All)
    $r = $attempt.R
    # Recorded first: every attempt's halt kinds, so the operator can see a deliberate stop (#414).
    $status.haltKinds = Get-KolDailyStatusHaltKinds @($attempts | ForEach-Object { [string]$_.R.Text })
    if ((Test-KolDailyCatchUpHeld $r.Text) -and $status.haltKinds -cnotcontains 'HALT') { $status.haltKinds += 'HALT' }
    foreach ($f in $attempt.Findings) { $status.errors += $f }
    $status.mafiaExitCode = $r.ExitCode
    $status.timedOut = $r.TimedOut
    $status.loggedIn = $attempt.LoggedIn
    $status.smmdailyLines = @(($r.Text -split "`r?`n") | Where-Object { $_ -match '^(smmDaily|DAILY-RUNNER)' } | Select-Object -Last 60)
    $status.dayResult = Get-KolDailyDayResult $r.Text
    $status.gameDate = Get-KolDailyGameDate (Get-KolDailyAttemptBoundaries $r.Text $runId)
    $status.secondPass = $r.Text -match '(?m)^[\t >]*DAILY-RUNNER: second pass\s*$'
    foreach ($a in $attempts) {
      foreach ($pw in (Get-KolDailyPriceAuditWarnings $a.R.Text)) { Write-Log "Price audit warning (the day can still finish): $pw" 'WARN' }
    }
    foreach ($io in (Get-KolDailyHaltIoDetails $r.Text $MafiaRoot)) { Write-Log $io 'ERROR' }
    foreach ($a in $attempts) {
     $loginChoice = [regex]::Match($a.R.Text, '(?m)^>?\s*DAILY-RUNNER: redirected to a choice page at login \(choice ([0-9]+)\)')
     if ($loginChoice.Success) { $status.loginChoice = [int]$loginChoice.Groups[1].Value; Write-Log "Login was redirected to a choice page (choice $($status.loginChoice)); smmdaily leaves only the known ones (1328, 1646-1659, and the runner the locket's 1463)." 'WARN' }
    }
  }
}
catch {
  Write-Log "Runner failed: $_ `n$($_.ScriptStackTrace)" 'ERROR'
}
finally {
 try {
  if (-not $NoLogin) {
   try { Stop-Mafia; $null = Restore-KolDailyLoginGuard $MafiaRoot }
   catch { Write-Log "Could not restore automatic-login settings: $_" 'ERROR' }
  }
  $status.finished = (Get-Date).ToString('o')
  if (-not $NoLogin -and $Mode -eq 'Run' -and $r.Text -cnotmatch '(?m)^>?\s*SMM_DAILY_RESULT COMPLETE\s*$') {
    Write-Log 'smmdaily did not confirm a complete day; inspect the journal for failed, blocked or unfinished tasks.' 'ERROR'
  }
  if ($sourceBefore -and -not $NoLogin) {
   try { $sourceAfter = Get-KolDailySourceManifest $MafiaRoot (Join-Path $MafiaRoot (Get-NewestJar).Name) $PSScriptRoot }
   catch { Write-Log "Could not capture final source manifest: $_" 'ERROR' }
   # A relaunched day keeps its earlier attempts in the evidence (#402 pre-review).
   $earlierTexts = @(); if (@($attempts).Count -gt 1) { $earlierTexts = @($attempts[0..(@($attempts).Count - 2)] | ForEach-Object { [string]$_.R.Text }) }
   $evidence = Get-KolDailyRunEvidence $r.Text $runId $sourceBefore $sourceAfter $Mode ($status.errors.Count -eq 0 -and $status.loggedIn -and -not $status.timedOut -and $r.ExitCode -eq 0) -EarlierAttemptTexts $earlierTexts
   # Issue #462: which commit the night installed, or held, and why.
   $evidence | Add-Member -NotePropertyName ciGate -NotePropertyValue $status.ciGate -Force
   $status.sourceStable = $evidence.sourceStable
   if (-not $evidence.sourceStable) { Write-Log 'Installed source changed during the run or could not be verified.' 'ERROR' }
   if ($Mode -eq 'Run') {
    # A first pass's INCOMPLETE that the second pass completed, and a relaunched
    # day, still keep the run from live review, but neither is an error (#402).
    $warnIssues = @((Get-KolDailySupersededEvidenceIssue), (Get-KolDailyRelaunchEvidenceIssue))
    foreach ($issue in $evidence.issues) { Write-Log "Run evidence: $issue" $(if ($warnIssues -contains $issue) { 'WARN' } else { 'ERROR' }) }
   }
   $status.candidateForLiveReview = $evidence.candidateForLiveReview
   try { Write-KolDailyJson $evidenceFile $evidence }
   catch { $status.candidateForLiveReview = $false; Write-Log "Could not persist final run evidence: $_" 'ERROR' }
  }
  $status.result = if ($status.errors.Count) { 'error' } elseif ($status.warnings.Count) { 'warning' } else { 'ok' }
  # Plan 1.6: push/toast on result=error (alert-latest.txt always; a toast where a desktop
  # session can show one; a push only when KOL_DAILY_ALERT_URL is set).
  # #534: a run that did not end in error still alerts when it printed a guard-tower,
  # zero-turn ceiling or feed-watch line (every attempt's output; the push names only
  # the kinds). Quiet when there is none.
  $runAlerts = @()
  if (-not $NoLogin) {
   try {
    $runAlerts = Get-KolDailyRunAlertLines @(@($attempts) | Where-Object { $null -ne $_ } | ForEach-Object { [string]$_.R.Text })
    $status.runAlertLines = @($runAlerts | ForEach-Object { $_.Line })
   } catch { Write-Log "Could not read the run's alert lines: $_" 'WARN' }
  }
  if ($status.result -eq 'error' -and -not $NoLogin) {
   try { $status.alert = Send-KolDailyAlert 'KoL daily: error' (New-KolDailyAlertMessage $status.result $status.errors $logFile) $logDir -PushMessage (New-KolDailyPushMessage $status.result $status.errors.Count $logFile) }
   catch { $status.alert = @("failed: $_") }
  }
  elseif ($runAlerts.Count -and -not $NoLogin) {
   try { $status.alert = Send-KolDailyAlert "KoL daily: $($status.result), $((Get-KolDailyRunAlertKinds $runAlerts) -join ', ')" (New-KolDailyRunAlertMessage $status.result $runAlerts $logFile) $logDir -PushMessage (New-KolDailyRunAlertPushMessage $status.result $runAlerts $logFile) }
   catch { $status.alert = @("failed: $_") }
  }
  Write-Log "Daily runner finished: $($status.result) ($($status.errors.Count) error lines, $($status.warnings.Count) warnings)."
  Save-Status
  # Keep 60 days of runner logs.
  Get-ChildItem $logDir -File | Where-Object { $_.Name -like 'daily-*' -and $_.LastWriteTime -lt (Get-Date).AddDays(-60) } | Remove-Item -Force
 } finally { Exit-KolDailyOwnership $ownership }
}
if ($status.result -eq 'error') { exit 1 } else { exit 0 }
