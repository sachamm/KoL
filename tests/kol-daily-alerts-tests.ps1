$ErrorActionPreference = 'Stop'
# Issue #534 (Sacha 2026-12-23): the runner alerts on a non-error result for the
# guard-tower, zero-turn ceiling and feed-watch lines, and a pre-run alert lists
# new upstream Crimbo commits. Fixtures only: no request leaves this machine, no
# toast or push is sent, KoLmafia is never started and no game action is possible.
. (Join-Path $PSScriptRoot '..\tools\KolDailyRecovery.ps1')
. (Join-Path $PSScriptRoot '..\tools\KolDailyEvidence.ps1')
$script:alertChecks = 0
function Assert-Alert([bool] $Ok, [string] $Reason) { $script:alertChecks++; if (-not $Ok) { throw $Reason } }

# --- 1. the run's alert lines ---------------------------------------------------------------
# As the CLI prints them (the ASH sources are checked below, so the patterns follow them).
$tower1 = 'SMM_DAILY_ALERT crimbo.tower: guard tower standing, not fought: One More Tower at 12,-3: the guard is unknown to this KoLmafia'
$tower2 = 'smmDaily: guard tower standing: One More Tower at 12,-3 (one fight a player; fight it by hand)'
$towerRun = 'smmDaily: guard towers [act]: One More Tower at 12,-3: won'
$ceiling = 'smmDaily: zero-turn ceiling: 50 zero-turn pile and vein visits in a row, 50 this run (crimboZeroTurnCap 50); the map feed may have changed, the turns left go to garbo.final'
$feedShare = 'smmDaily: feed watch: the map feed marks 4% of the 300 positions this character took on the map as spent, under 10%; the feed may have changed'
$feedKey = 'smmCrimboMap: feed watch: new key "zzz" in the answer'
$noticeAlert = 'SMM_DAILY_ALERT crimbo.notice: Crimbo Island has new action(s): crimbo26_abuela; check Crimbo Island by hand'
$gemPickaxeRefresh = 'SMM_DAILY_ALERT crimbo.gemPickaxe: inventory refresh incomplete after row 1798 craft; reconcile smm.crimbo.gemPickaxePending'
$gemPickaxeNoop = 'SMM_DAILY_ALERT crimbo.gemPickaxe: row 1798 returned no pickaxe (confirmed no-op); crafting stopped for today'
$gemPickaxeDelta = 'SMM_DAILY_ALERT crimbo.gemPickaxe: unexpected delta on row 1798 (pick +2, gem -1000, meat 0); reconcile smm.crimbo.gemPickaxePending'
$gemPickaxePending = 'SMM_DAILY_ALERT crimbo.gemPickaxe: pending gem-pickaxe craft open; reconcile smm.crimbo.gemPickaxePending before crafting'
$quiet = @(
 'smmDaily: guard towers [report]: none standing',
 'smmDaily: guard towers [act]: no live map today: nothing checked',
 'smmDaily: crimbo.labyrinth: 40 turns',
 # The journal tail repeats lines, maybe an earlier run's: never read.
 '20:15:01 NOTE crimbo.labyrinth | turns 100, adv 50, Meat 1, MP 1 | feed watch: the map feed marks 4% ...',
 '20:15:02 FAIL crimbo.labyrinth | turns 100, adv 50, Meat 1, MP 1 | labyrinth stopped for today: zero-turn ceiling: 50 ...',
 '20:15:03 NOTE crimbo.tower | turns 100, adv 50, Meat 1, MP 1 | ALERT: guard tower standing, not fought: X at 1,1: y',
 'SMM_DAILY_ALERT crimbo.pickaxe: the ladder bought nothing',
 'smmdaily: guard tower standing: lower case is not the script''s line',
 'note: smmDaily: feed watch: not at the start of the line'
)
$none = Get-KolDailyRunAlertLines @(($quiet -join "`r`n"))
Assert-Alert ($none.Count -eq 0) "No alert line in an ordinary run, the journal tail or other alerts ($(@($none | ForEach-Object { $_.Line }) -join ' / '))"
$none = Get-KolDailyRunAlertLines @()
Assert-Alert ($none.Count -eq 0) 'No output, no alert line'
$none = Get-KolDailyRunAlertLines @($null, '')
Assert-Alert ($none.Count -eq 0) 'An empty attempt, no alert line'
# The runner assigns the result as it is: @() around the call would wrap the list
# in another and count an empty result as one line (an alert on every quiet run).
$none = Get-KolDailyRunAlertLines @(@($null) | Where-Object { $null -ne $_ } | ForEach-Object { [string]$_.R.Text })
Assert-Alert ($none.Count -eq 0 -and -not $none.Count) 'No attempt (the run failed before login), no alert line'

$text = (@('> login Tquilla', $tower2, ('> ' + $tower1), "`t$towerRun", $ceiling, $feedShare, $feedKey) + $quiet) -join "`n"
$found = Get-KolDailyRunAlertLines @($text)
Assert-Alert ($found.Count -eq 6) "Each line is found once ($($found.Count))"
Assert-Alert ((@($found | ForEach-Object { $_.Kind }) -join ',') -eq 'guard tower,guard tower,guard tower,zero-turn ceiling,feed watch,feed watch') "Each line has its kind, in order ($(@($found | ForEach-Object { $_.Kind }) -join ','))"
Assert-Alert ($found[1].Line -ceq $tower1 -and $found[2].Line -ceq $towerRun) 'The echo prefix and indentation are taken off'
foreach ($standing in 'smmDaily: guard towers [report]: One More Tower at 12,-3: would fight (report mode; max HP and expected damage are checked in the fight outfit)',
                      'smmDaily: guard towers [act]: One More Tower at 12,-3: tried already today',
                      'smmDaily: guard towers [act]: One More Tower at 12,-3: not fought: no adventure left') {
 $one = Get-KolDailyRunAlertLines @($standing)
 Assert-Alert ($one.Count -eq 1 -and $one[0].Kind -eq 'guard tower' -and $one[0].Line -ceq $standing) "A tower run line that names a tower alerts ($standing)"
}
# Two attempts (a relaunch): every attempt counts, each line once.
$found = Get-KolDailyRunAlertLines @(($tower2 + "`r`n" + $feedKey), ($tower2 + "`r`n" + $ceiling))
Assert-Alert ($found.Count -eq 3 -and $found[2].Kind -eq 'zero-turn ceiling') 'Every attempt''s lines count, a repeated line once'

$journalAlert = 'SMM_DAILY_ALERT crimbo.action: uncertain action 20261227:1:1|2. Reconcile the action and turns files before resuming.'
$journalLines = Get-KolDailyRunAlertLines @($journalAlert, "> $journalAlert", "NOTE $journalAlert")
Assert-Alert ($journalLines.Count -eq 1 -and $journalLines[0].Kind -eq 'crimbo journal') 'One standalone journal alert survives deduplication'
$journalPush = New-KolDailyRunAlertPushMessage 'ok' $journalLines ''
Assert-Alert ($journalPush.Contains('crimbo journal') -and !$journalPush.Contains('20261227')) 'The notification carries the kind but no account or action ID'

# #703: crimbo.notice and crimbo.gemPickaxe non-error run alerts.
$newAlerts = Get-KolDailyRunAlertLines @("$noticeAlert`n$gemPickaxeNoop`nSMM_DAILY_ALERT crimbo.pickaxe: ignored")
Assert-Alert ($newAlerts.Count -eq 2 -and $newAlerts[0].Kind -eq 'crimbo notice' -and $newAlerts[1].Kind -eq 'gem pickaxe') "crimbo.notice and crimbo.gemPickaxe alert while crimbo.pickaxe stays ignored ($($newAlerts.Count))"
$newKinds = Get-KolDailyRunAlertKinds @($found + $newAlerts)
Assert-Alert (($newKinds -join ',') -eq 'guard tower,zero-turn ceiling,feed watch,crimbo notice,gem pickaxe') "All five kinds in fixed order ($($newKinds -join ','))"

$kinds = Get-KolDailyRunAlertKinds @($found)
Assert-Alert (($kinds -join ',') -eq 'guard tower,zero-turn ceiling,feed watch') "The kinds in a fixed order ($($kinds -join ','))"
$kinds = Get-KolDailyRunAlertKinds (Get-KolDailyRunAlertLines @($feedKey))
Assert-Alert ($kinds.Count -eq 1 -and $kinds[0] -eq 'feed watch') 'One kind alone'
$kinds = Get-KolDailyRunAlertKinds @()
Assert-Alert ($kinds.Count -eq 0) 'No line, no kind'

$log = 'D:\Projects\runtime\kol\mafia\runlogs\daily\daily-20261223-210000-0123abcd.log'
$local = New-KolDailyRunAlertMessage 'ok' @($found) $log
Assert-Alert ($local.StartsWith('KoL daily: ok, with 3 alert line(s). ') -and $local.Contains($tower2) -and $local.Contains($ceiling) -and $local.EndsWith(" Log: $log")) "The local text carries the lines and the log ($local)"
$many = Get-KolDailyRunAlertLines @((1..8 | ForEach-Object { "smmDaily: guard tower standing: T$_ at $_,0 " + ('x' * 300) }) -join "`n")
$local = New-KolDailyRunAlertMessage 'warning' @($many) $log
Assert-Alert ($local.Contains('| and 3 more') -and -not $local.Contains('T6 at') -and -not $local.Contains('x' * 201)) 'At most five lines, each cut short, and how many more'
$push = New-KolDailyRunAlertPushMessage 'warning' @($found) $log
Assert-Alert ($push -ceq 'KoL daily: warning, with 3 alert line(s): guard tower, zero-turn ceiling, feed watch. Log: daily-20261223-210000-0123abcd.log') "The push names the kinds and the log file only ($push)"
Assert-Alert (-not $push.Contains('12,-3') -and -not $push.Contains('D:\')) 'No KoLmafia text or path leaves the PC'

# The ASH lines the patterns read.
$repo = Join-Path $PSScriptRoot '..'
$towerSrc = Get-Content (Join-Path $repo 'scripts\smmDailyCrimboTower.ash') -Raw
$labSrc = Get-Content (Join-Path $repo 'scripts\smmDailyCrimboLabyrinth.ash') -Raw
$closeSrc = Get-Content (Join-Path $repo 'scripts\smmDailyCrimboClose.ash') -Raw
$pickaxeSrc = Get-Content (Join-Path $repo 'scripts\smmDailyCrimboPickaxe.ash') -Raw
$mapSrc = Get-Content (Join-Path $repo 'scripts\smmCrimboMap.js') -Raw
Assert-Alert ($closeSrc.Contains('SMM_DAILY_ALERT crimbo.notice: Crimbo Island has new action(s): ')) 'crimbo.notice prints SMM_DAILY_ALERT crimbo.notice: lines'
Assert-Alert ($pickaxeSrc.Contains('string line = "SMM_DAILY_ALERT crimbo.gemPickaxe: " + text;') -and $pickaxeSrc.Contains('inventory refresh incomplete after row ') -and $pickaxeSrc.Contains('returned no pickaxe (confirmed no-op); crafting stopped for today') -and $pickaxeSrc.Contains('unexpected delta on row ') -and $pickaxeSrc.Contains('pending gem-pickaxe craft open; reconcile smm.crimbo.gemPickaxePending before crafting')) 'crimbo.gemPickaxe prints SMM_DAILY_ALERT crimbo.gemPickaxe: lines with non-error templates'
Assert-Alert ($towerSrc.Contains('print("SMM_DAILY_ALERT " + task + ": " + text, "red");') -and $towerSrc.Contains('string task = "crimbo.tower";')) 'crimbo.tower prints SMM_DAILY_ALERT crimbo.tower: lines'
Assert-Alert ($towerSrc.Contains('b.append("guard towers [" + mode + "]: ");') -and $towerSrc.Contains('b.append("none standing");') -and $towerSrc.Contains('parts[0] = "no live map today: nothing checked";') -and $towerSrc.Contains('print("smmDaily: " + line, "blue");')) 'crimbo.tower prints its run line, none standing and no live map as the patterns expect'
Assert-Alert ($labSrc.Contains('print("smmDaily: guard tower standing: " + t + ')) 'The labyrinth prints the standing towers'
Assert-Alert ($labSrc.Contains('string why = "zero-turn ceiling: "') -and $labSrc.Contains('if (!smmDTestMode) print("smmDaily: " + why, "red");')) 'The zero-turn ceiling is printed, not only journaled'
Assert-Alert ($labSrc.Contains('string msg = "feed watch: the map feed marks "') -and $labSrc.Contains('print("smmDaily: " + msg, "red");')) 'The feed share watch is printed'
Assert-Alert ($mapSrc.Contains("k.print('smmCrimboMap: feed watch: ' + watch.join('; '), 'red');")) 'The map reader prints its feed watch'
# None of them is already an error line: they would raise the error alert instead.
. (Join-Path $PSScriptRoot '..\tools\KolDailyDiagnostics.ps1')
foreach ($line in $tower1, $tower2, $towerRun, $ceiling, $feedShare, $feedKey, $noticeAlert, $gemPickaxeRefresh, $gemPickaxeNoop, $gemPickaxeDelta, $gemPickaxePending) {
 Assert-Alert (-not (Test-KolDailyProblemLine $line)) "Not an error line: $line"
}

# --- 2. upstream commits ----------------------------------------------------------------------
$shaA = 'a' * 40; $shaB = 'b' * 40; $shaC = 'c' * 40; $shaD = 'd' * 40; $shaE = 'e' * 40
function New-Commit([string] $Sha, [string] $Message) { [ordered]@{ sha = $Sha; html_url = "https://github.com/x/y/commit/$Sha"; commit = [ordered]@{ message = $Message } } }
# Through JSON, as Invoke-RestMethod hands the runner the answer (newest first).
function New-Commits([object[]] $Commits) { (ConvertTo-Json -InputObject @($Commits) -Depth 6) | ConvertFrom-Json }
$page = New-Commits @((New-Commit $shaA "Fix the map`n`nlong body"), (New-Commit $shaB 'Add towers'), (New-Commit $shaC 'Older'))

Assert-Alert ((Get-KolDailyUpstreamRepos) -join ',' -eq 'loathers/crimbo,libraryaddict/crimbo26') 'The two upstream repositories'
Assert-Alert ((Get-KolDailyUpstreamUri 'loathers/crimbo') -ceq 'https://api.github.com/repos/loathers/crimbo/commits?per_page=30') 'One page of the default branch''s newest commits'
$threw = $false; try { $null = Get-KolDailyUpstreamUri 'x/y?z' } catch { $threw = $true }
Assert-Alert $threw 'Only a plain owner/name goes into the URI'

$n = Get-KolDailyUpstreamNews 'loathers/crimbo' $page $shaC
Assert-Alert ($n.Tip -ceq $shaA -and $n.Commits.Count -eq 2 -and -not $n.More -and -not $n.Baseline -and $n.Commits[0].Subject -ceq 'Fix the map' -and $n.Commits[1].Sha -ceq $shaB) 'The commits newer than the last one seen, newest first, by their first line'
$n = Get-KolDailyUpstreamNews 'loathers/crimbo' $page $shaA
Assert-Alert ($n.Tip -ceq $shaA -and $n.Commits.Count -eq 0 -and -not $n.More) 'Nothing new when the tip is the last commit seen'
$n = Get-KolDailyUpstreamNews 'loathers/crimbo' $page ''
Assert-Alert ($n.Baseline -and $n.Tip -ceq $shaA -and $n.Commits.Count -eq 0) 'The first check records the tip and lists nothing'
$n = Get-KolDailyUpstreamNews 'loathers/crimbo' $page $shaD
Assert-Alert ($n.More -and $n.Commits.Count -eq 3 -and $n.Tip -ceq $shaA) 'A last commit not in the page lists the whole page as more'
$n = Get-KolDailyUpstreamNews 'loathers/crimbo' (New-Commits @((New-Commit $shaB 'one'))) $shaA
Assert-Alert ($n.More -and $n.Commits.Count -eq 1) 'A one-commit answer is read as a list'
foreach ($bad in @($null, 'not json', ([pscustomobject]@{ message = 'API rate limit exceeded' }), (New-Commits @()), (New-Commits @((New-Commit 'ABC' 'x'), (New-Commit ($shaA.ToUpperInvariant()) 'y'))))) {
 Assert-Alert ($null -eq (Get-KolDailyUpstreamNews 'loathers/crimbo' $bad $shaA)) 'An answer without a readable commit is unreadable'
}
$s = Get-KolDailyCommitSubject ("a`tb" + [char]7 + "c " + ('y' * 200) + "`r`nbody")
Assert-Alert ($s.StartsWith('a b c ') -and $s.Length -eq 103 -and $s.EndsWith('...')) "A subject loses control characters and is cut at 100 ($($s.Length))"

$fixture = Join-Path $PSScriptRoot ('.runtime\alerts\' + [guid]::NewGuid().ToString('N'))
try {
 New-Item -ItemType Directory -Force $fixture | Out-Null
 $state = Join-Path $fixture 'upstream-state.json'
 $script:asked = @()
 $answers = @{ 'loathers/crimbo' = $page; 'libraryaddict/crimbo26' = (New-Commits @((New-Commit $shaE 'crimbo26 tip'))) }
 $fakeGitHub = { param([string] $Uri) $script:asked += $Uri; $repo = ($Uri -replace '^https://api\.github\.com/repos/([^/]+/[^/?]+)/commits\?.*$', '$1'); $answers[$repo] }

 # First run: no state, both repositories recorded, nothing to list.
 $up = Invoke-KolDailyUpstreamCheck $state -Request $fakeGitHub
 Assert-Alert ($script:asked.Count -eq 2 -and $script:asked[0] -ceq (Get-KolDailyUpstreamUri 'loathers/crimbo') -and $script:asked[1] -ceq (Get-KolDailyUpstreamUri 'libraryaddict/crimbo26')) 'One request a repository'
 Assert-Alert ($up.Outcomes['loathers/crimbo'] -eq 'baseline' -and $up.Outcomes['libraryaddict/crimbo26'] -eq 'baseline' -and $up.News.Count -eq 0 -and $up.Saved) 'The first run records both tips and lists nothing'
 $seen = Read-KolDailyUpstreamState $state
 Assert-Alert ($seen['loathers/crimbo'] -ceq $shaA -and $seen['libraryaddict/crimbo26'] -ceq $shaE) 'The state keeps each tip'

 # Nothing new: no write.
 $script:saves = 0
 $up = Invoke-KolDailyUpstreamCheck $state -Request $fakeGitHub -Save { param($Path, $Value) $script:saves++ }
 Assert-Alert ($up.Outcomes['loathers/crimbo'] -eq 'none' -and $up.News.Count -eq 0 -and $null -eq $up.Saved -and $script:saves -eq 0) 'No new commit, no news and no write'

 # Two new commits upstream; the other repository times out.
 $answers['loathers/crimbo'] = New-Commits @((New-Commit $shaD "New thing`nbody"), (New-Commit $shaC 'Another'), (New-Commit $shaA 'Fix the map'))
 $script:asked = @()
 $timeout = { param([string] $Uri) if ($Uri -like '*crimbo26*') { $script:asked += $Uri; throw 'The operation has timed out.' }; & $fakeGitHub $Uri }
 $up = Invoke-KolDailyUpstreamCheck $state -Request $timeout
 Assert-Alert ($script:asked.Count -eq 2 -and $up.Outcomes['loathers/crimbo'] -eq 'new 2' -and $up.Outcomes['libraryaddict/crimbo26'] -eq 'unreachable' -and $up.News.Count -eq 1 -and $up.Saved) "New commits are news; a timeout is skipped ($($up.Outcomes.Values -join ', '))"
 $seen = Read-KolDailyUpstreamState $state
 Assert-Alert ($seen['loathers/crimbo'] -ceq $shaD -and $seen['libraryaddict/crimbo26'] -ceq $shaE) 'The new tip is kept; a repository that did not answer keeps its last commit'
 $msg = New-KolDailyUpstreamAlertMessage $up.News
 Assert-Alert ($msg -ceq "KoL daily: upstream commits since the last run. loathers/crimbo (2 new): ddddddd New thing; ccccccc Another") "The alert lists the new commits ($msg)"

 # A rate limit (403) and an unreadable answer: nothing changes, nothing throws.
 $up = Invoke-KolDailyUpstreamCheck $state -Request { param($Uri) if ($Uri -like '*loathers*') { throw 'The remote server returned an error: (403) Forbidden.' } else { [pscustomobject]@{ message = 'API rate limit exceeded' } } }
 Assert-Alert ($up.Outcomes['loathers/crimbo'] -eq 'unreachable' -and $up.Outcomes['libraryaddict/crimbo26'] -eq 'unreadable' -and $up.News.Count -eq 0 -and $null -eq $up.Saved) 'A rate limit and an unreadable answer are skipped'
 Assert-Alert ((Read-KolDailyUpstreamState $state)['loathers/crimbo'] -ceq $shaD) 'and leave the state as it was'

 # A state file that cannot be written: the news still comes, the next run repeats it.
 $answers['loathers/crimbo'] = New-Commits @((New-Commit $shaB 'Newest'), (New-Commit $shaD 'New thing'))
 $up = Invoke-KolDailyUpstreamCheck $state -Request $fakeGitHub -Save { param($Path, $Value) throw 'disk full' }
 Assert-Alert ($up.Saved -eq $false -and $up.News.Count -eq 1 -and (Read-KolDailyUpstreamState $state)['loathers/crimbo'] -ceq $shaD) 'A failed state write is reported in the result, never thrown'

 # A damaged state file reads as nothing seen (a baseline, no alert).
 [IO.File]::WriteAllText($state, '{ not json')
 Assert-Alert ((Read-KolDailyUpstreamState $state).Count -eq 0) 'A damaged state file reads as nothing seen'
 [IO.File]::WriteAllText($state, '{"schemaVersion":1,"repos":{"loathers/crimbo":{"sha":"not-a-sha"}}}')
 $up = Invoke-KolDailyUpstreamCheck $state -Request $fakeGitHub
 Assert-Alert ($up.Outcomes['loathers/crimbo'] -eq 'baseline' -and $up.News.Count -eq 0) 'A state entry that is not a commit is a baseline'
 Assert-Alert ((Read-KolDailyUpstreamState (Join-Path $fixture 'missing.json')).Count -eq 0) 'A missing state file reads as nothing seen'

 # More new commits than one page, and the message limits.
 $thirty = @(1..30 | ForEach-Object { New-Commit (('{0:d2}' -f $_) * 20) "commit $_" })
 $answers['loathers/crimbo'] = New-Commits $thirty
 $up = Invoke-KolDailyUpstreamCheck $state -Request $fakeGitHub
 $up = Invoke-KolDailyUpstreamCheck $state -Request { param($Uri) if ($Uri -like '*loathers*') { New-Commits @((@(31..35 | ForEach-Object { New-Commit (('{0:d2}' -f $_) * 20) "commit $_" })) + $thirty[0..24]) } else { & $fakeGitHub $Uri } }
 Assert-Alert ($up.Outcomes['loathers/crimbo'] -eq 'new 5') 'New commits counted against the last tip'
 $up = Invoke-KolDailyUpstreamCheck $state -Request { param($Uri) if ($Uri -like '*loathers*') { New-Commits @(@(40..69 | ForEach-Object { New-Commit (('{0:d2}' -f $_) * 20) ("commit $_ " + ('z' * 90)) })) } else { & $fakeGitHub $Uri } }
 Assert-Alert ($up.Outcomes['loathers/crimbo'] -eq 'new 30+') "A last commit beyond the page is 30+ ($($up.Outcomes['loathers/crimbo']))"
 $msg = New-KolDailyUpstreamAlertMessage $up.News
 Assert-Alert ($msg.Contains('loathers/crimbo (30+ new; the last commit seen is not among the newest 30): 4040404 commit 40') -and $msg.Contains('; and 20 more') -and -not $msg.Contains('commit 50 ')) 'At most ten commits a repository, and how many more'
 $pushMsg = New-KolDailyUpstreamAlertMessage $up.News 1000
 Assert-Alert ($pushMsg.Length -eq 1000 -and $pushMsg.EndsWith('...') -and $msg.Length -gt 1000) "The push text is cut at 1,000 characters ($($pushMsg.Length))"

 # The pre-run step: an alert only with news; never throws.
 $script:sent = @()
 $send = { param($Title, $Message, $Dir, $Push) $script:sent += [pscustomobject]@{ Title = $Title; Message = $Message; Dir = $Dir; Push = $Push }; ,@('file') }
 $quietCheck = { param($Path) [pscustomobject]@{ Outcomes = [ordered]@{ 'loathers/crimbo' = 'none'; 'libraryaddict/crimbo26' = 'unreachable' }; News = @(); Saved = $null } }
 $rec = Invoke-KolDailyUpstreamAlert $state $fixture -Check $quietCheck -Send $send
 Assert-Alert ($script:sent.Count -eq 0 -and $null -eq $rec.alert -and $rec.repos['libraryaddict/crimbo26'] -eq 'unreachable' -and $rec.message -eq '') 'No new commit, no pre-run alert'
 $newsCheck = { param($Path) [pscustomobject]@{ Outcomes = [ordered]@{ 'loathers/crimbo' = 'new 1' }; News = @([pscustomobject]@{ Repo = 'loathers/crimbo'; Tip = $shaA; Commits = @([pscustomobject]@{ Sha = $shaA; Subject = 'Fix' }); More = $false; Baseline = $false }); Saved = $true } }
 $rec = Invoke-KolDailyUpstreamAlert $state $fixture -Check $newsCheck -Send $send
 Assert-Alert ($script:sent.Count -eq 1 -and $script:sent[0].Title -eq 'KoL daily: upstream commits' -and $script:sent[0].Dir -eq $fixture -and $script:sent[0].Message.EndsWith('loathers/crimbo (1 new): aaaaaaa Fix') -and $script:sent[0].Push -eq $script:sent[0].Message) 'New commits raise one pre-run alert'
 Assert-Alert (($rec.alert -join ',') -eq 'file' -and $rec.saved) 'The record keeps the channels and the state write'
 $rec = Invoke-KolDailyUpstreamAlert $state $fixture -Check { param($Path) throw 'unexpected' } -Send $send
 Assert-Alert ($script:sent.Count -eq 1 -and ($rec.alert -join '') -like 'failed: *unexpected*') 'An unexpected error is recorded, never thrown'
} finally {
 Remove-Item -LiteralPath $fixture -Recurse -Force -ErrorAction SilentlyContinue
}
$recoverySource = Get-Content (Join-Path $PSScriptRoot '..\tools\KolDailyRecovery.ps1') -Raw
Assert-Alert ($recoverySource -match "Invoke-RestMethod -Uri \`$Uri -TimeoutSec 15 -Headers @\{ 'User-Agent' = 'kol-daily-runner'") 'The real request is bounded and sends only the runner''s generic User-Agent'
Assert-Alert (-not ($recoverySource -match '(?i)Authorization|GITHUB_TOKEN|GH_TOKEN')) 'The upstream request is unauthenticated'

# --- the runner's wiring (structure only) ---------------------------------------------------
$runner = Get-Content (Join-Path $PSScriptRoot '..\tools\Invoke-KolDaily.ps1') -Raw
$at = { param([string] $s) $runner.IndexOf($s) }
$pre = & $at "`$status.upstream = Invoke-KolDailyUpstreamAlert (Join-Path `$logDir 'upstream-state.json') `$logDir"
Assert-Alert ($pre -gt (& $at 'Enter-KolDailyOwnership $MafiaRoot') -and $pre -lt (& $at "`n  Stop-Mafia") -and $pre -lt (& $at "login `$Username")) 'The pre-run alert comes once the leases are held, before KoLmafia is closed and before login'
Assert-Alert ($runner.Contains("if (-not `$NoLogin -and `$Mode -eq 'Run') {") -and $runner.Substring($pre - 80, 80).Contains("-not `$NoLogin -and `$Mode -eq 'Run'")) 'Only a Run asks upstream; -NoLogin and Plan make no request'
Assert-Alert ($runner.Contains('upstream = $null; runAlertLines = @()')) 'The status records the upstream check and the alert lines'
$errAlert = & $at "if (`$status.result -eq 'error' -and -not `$NoLogin) {"
$noteAlert = & $at 'elseif ($runAlerts.Count -and -not $NoLogin) {'
Assert-Alert ($errAlert -gt 0 -and $noteAlert -gt $errAlert -and $noteAlert -lt (& $at 'Write-Log "Daily runner finished')) 'The alert-line alert is the else of the error alert, before the status is saved'
$read = & $at '$runAlerts = Get-KolDailyRunAlertLines @(@($attempts) | Where-Object { $null -ne $_ } | ForEach-Object { [string]$_.R.Text })'
Assert-Alert ($read -gt (& $at '$status.result = if ($status.errors.Count)') -and $read -lt $errAlert) 'Every attempt''s output is read once the result is known'
Assert-Alert (-not $runner.Contains('@(Get-KolDailyRunAlertLines') -and -not $runner.Contains('@(Get-KolDailyRunAlertKinds')) 'The runner never wraps the list functions in @() (an empty list would count as one line)'
Assert-Alert ($runner.Contains("New-KolDailyAlertMessage `$status.result `$status.errors `$logFile) `$logDir -PushMessage (New-KolDailyPushMessage `$status.result `$status.errors.Count `$logFile)")) 'The error alert is unchanged'
Assert-Alert ($runner.Contains('-PushMessage (New-KolDailyRunAlertPushMessage $status.result $runAlerts $logFile)')) 'The alert-line push carries the kinds only'

Write-Output "PASS kol-daily-alerts: $script:alertChecks checks; fixtures only, no request, no KoLmafia started"
