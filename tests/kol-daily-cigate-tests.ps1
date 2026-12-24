$ErrorActionPreference = 'Stop'
# Issue #462: the night installs main's tip only when integration CI passed on it.
# Fixtures only: no request leaves this machine, KoLmafia is never started and no
# game action is possible.
. (Join-Path $PSScriptRoot '..\tools\KolDailyPreflight.ps1')
$script:ciGateChecks = 0
function Assert-CiGate([bool] $Ok, [string] $Reason) { $script:ciGateChecks++; if (-not $Ok) { throw $Reason } }

$sha = '7bfa4a0737334331d92c1e792d507a6bfd5247d9'
$older = '0123456789abcdef0123456789abcdef01234567'
# One check run as the API returns it (the fields the gate reads).
function New-CheckRun([long] $Id, [string] $Status, $Conclusion, [string] $Sha = $script:sha, [string] $Name = 'Repository CI', [string] $App = 'github-actions') {
 [ordered]@{ id = $Id; name = $Name; head_sha = $Sha; status = $Status; conclusion = $Conclusion
             html_url = "https://github.com/sachamm/KoL/actions/runs/1/job/$Id"; app = [ordered]@{ slug = $App } }
}
# Through JSON, as Invoke-RestMethod hands the runner the answer.
function New-Answer([object[]] $Runs) { ([ordered]@{ total_count = @($Runs).Count; check_runs = @($Runs) } | ConvertTo-Json -Depth 6) | ConvertFrom-Json }

# --- the URI asks about main's tip, for the CI gate job only ----------------------------
$uri = Get-KolDailyCiGateUri
Assert-CiGate ($uri.StartsWith('https://api.github.com/repos/sachamm/KoL/commits/main/check-runs?')) "The gate asks about the commit main resolves to ($uri)"
Assert-CiGate ($uri.Contains('check_name=Repository%20CI')) 'The gate reads the CI workflow''s gate job, which needs every CI job'
Assert-CiGate ((Get-Content (Join-Path $PSScriptRoot '..\.github\workflows\ci.yml') -Raw) -match '(?m)^\s+name: Repository CI\s*$') 'ci.yml still names its gate job Repository CI'

# --- verdicts ---------------------------------------------------------------------------
$ok = Get-KolDailyCiGateDecision (New-Answer @((New-CheckRun 10 'completed' 'success')))
Assert-CiGate ($ok.Install -and $ok.State -eq 'success' -and $ok.Sha -eq $sha -and $ok.Url -like '*/job/10') "A completed, successful run installs ($($ok.State): $($ok.Reason))"
Assert-CiGate ($ok.Reason -eq "CI passed on main's tip 7bfa4a073733") "The success reason names the short commit ($($ok.Reason))"

foreach ($case in @(
  @{ Conclusion = 'failure'; Want = 'failure' }, @{ Conclusion = 'cancelled'; Want = 'cancelled' }, @{ Conclusion = 'timed_out'; Want = 'timed_out' },
  @{ Conclusion = 'skipped'; Want = 'skipped' }, @{ Conclusion = 'neutral'; Want = 'neutral' }, @{ Conclusion = 'action_required'; Want = 'action_required' },
  @{ Conclusion = $null; Want = 'no conclusion' })) {
 $d = Get-KolDailyCiGateDecision (New-Answer @((New-CheckRun 10 'completed' $case.Conclusion)))
 Assert-CiGate (-not $d.Install -and $d.State -eq 'failed' -and $d.Sha -eq $sha -and $d.Reason.Contains($case.Want)) "A completed run that concluded $($case.Want) holds the update ($($d.State): $($d.Reason))"
}
$d = Get-KolDailyCiGateDecision (New-Answer @((New-CheckRun 12 'completed' 'failure')))
Assert-CiGate ($d.Url -like '*/job/12') 'A failed run keeps its job link for the operator (pre-review P3)'
$d = Get-KolDailyCiGateDecision (New-Answer @((New-CheckRun 13 'in_progress' $null)))
Assert-CiGate ($d.Url -like '*/job/13' -and $d.Sha -eq $sha) 'A running run keeps its job link and the commit it checked'
foreach ($running in 'queued', 'in_progress', 'waiting', 'requested', 'pending') {
 $d = Get-KolDailyCiGateDecision (New-Answer @((New-CheckRun 10 $running $null)))
 Assert-CiGate (-not $d.Install -and $d.State -eq 'running' -and $d.Reason.Contains($running)) "A $running run holds the update ($($d.State): $($d.Reason))"
}
# A status of completed with success is the only way through, whatever the case of the words.
$d = Get-KolDailyCiGateDecision (New-Answer @((New-CheckRun 10 'Completed' 'Success')))
Assert-CiGate (-not $d.Install) 'Only the exact API words completed and success install'

$d = Get-KolDailyCiGateDecision (New-Answer @())
Assert-CiGate (-not $d.Install -and $d.State -eq 'missing') "No check run yet (CI not queued) holds the update ($($d.State))"
$d = Get-KolDailyCiGateDecision (New-Answer @((New-CheckRun 10 'completed' 'success' -Name 'offline'), (New-CheckRun 11 'completed' 'success' -Name 'Repository CI (fork)')))
Assert-CiGate (-not $d.Install -and $d.State -eq 'missing') 'Other jobs'' success is not the gate job''s'
$d = Get-KolDailyCiGateDecision (New-Answer @((New-CheckRun 10 'completed' 'success' -App 'some-other-app')))
Assert-CiGate (-not $d.Install -and $d.State -eq 'missing') 'A check run of the same name from another app is not CI'

# A re-run: the newest check run (highest id) decides, in either order.
$d = Get-KolDailyCiGateDecision (New-Answer @((New-CheckRun 20 'in_progress' $null), (New-CheckRun 10 'completed' 'success')))
Assert-CiGate (-not $d.Install -and $d.State -eq 'running') 'A re-run still going holds the update even after an earlier success'
$d = Get-KolDailyCiGateDecision (New-Answer @((New-CheckRun 10 'completed' 'failure'), (New-CheckRun 159193837423 'completed' 'success')))
Assert-CiGate ($d.Install) 'A re-run that passed (a large id) installs after an earlier failure'
$d = Get-KolDailyCiGateDecision (New-Answer @((New-CheckRun 159193837423 'completed' 'failure'), (New-CheckRun 10 'completed' 'success')))
Assert-CiGate (-not $d.Install -and $d.State -eq 'failed') 'A newer failed re-run holds the update even after an earlier success'

# Unreadable answers never install.
foreach ($bad in @($null, ([pscustomobject]@{ message = 'Not Found' }), ('{"total_count":1}' | ConvertFrom-Json))) {
 $d = Get-KolDailyCiGateDecision $bad
 Assert-CiGate (-not $d.Install -and $d.State -eq 'unreadable') "An answer without check runs holds the update ($($d.State))"
}
foreach ($json in '{"total_count":1,"check_runs":null}', '{"total_count":1,"check_runs":"Repository CI"}', '{"total_count":1,"check_runs":{"name":"Repository CI"}}') {
 $d = Get-KolDailyCiGateDecision ($json | ConvertFrom-Json)
 Assert-CiGate (-not $d.Install -and $d.State -eq 'unreadable') "check_runs that is not a list holds the update as unreadable ($json, pre-review P3)"
}
$partial = New-Answer @((New-CheckRun 10 'completed' 'success')); $partial.total_count = 101
$d = Get-KolDailyCiGateDecision $partial
Assert-CiGate (-not $d.Install -and $d.State -eq 'unreadable' -and $d.Reason.Contains('1 of 101')) "A page holding only part of the check runs holds the update ($($d.Reason), pre-review P3)"
Assert-CiGate ($uri.Contains('per_page=100')) 'The gate asks for the largest page'
foreach ($badSha in '', 'main', '7bfa4a0', ($sha.ToUpperInvariant()), ($sha + '0')) {
 $d = Get-KolDailyCiGateDecision (New-Answer @((New-CheckRun 10 'completed' 'success' -Sha $badSha)))
 Assert-CiGate (-not $d.Install -and $d.State -eq 'unreadable') "A run without a full lower-case commit SHA ('$badSha') holds the update"
}
foreach ($badId in 'abc', '', '-5', '1.5', ('9' * 30)) {
 $run = New-CheckRun 10 'completed' 'success'; $run.id = $badId
 $d = $null; $threw = ''
 try { $d = Get-KolDailyCiGateDecision (New-Answer @($run, (New-CheckRun 11 'completed' 'success'))) } catch { $threw = "$_" }
 Assert-CiGate (-not $threw -and -not $d.Install -and $d.State -eq 'unreadable') "A check run id '$badId' that is not a number holds the update as unreadable, without throwing (pre-review P3) $threw"
}
$d = Get-KolDailyCiGateDecision $null "Unable to connect to the remote server`r`nat line 1"
Assert-CiGate (-not $d.Install -and $d.State -eq 'unreachable' -and $d.Reason.Contains('Unable to connect to the remote server') -and -not $d.Reason.Contains('at line')) "A request error holds the update and keeps its first line ($($d.Reason))"
$d = Get-KolDailyCiGateDecision (New-Answer @((New-CheckRun 10 'completed' 'success'))) 'The operation has timed out.'
Assert-CiGate (-not $d.Install -and $d.State -eq 'unreachable') 'A request error wins over any answer'
$d = Get-KolDailyCiGateDecision $null ('x' * 500)
Assert-CiGate ($d.Reason.Length -lt 300) 'A long request error is cut short in the log'

# --- the request seam ------------------------------------------------------------------
$script:asked = @()
$d = Invoke-KolDailyCiGate -Request { param($Uri) $script:asked += $Uri; New-Answer @((New-CheckRun 10 'completed' 'success')) }
Assert-CiGate ($d.Install -and $script:asked.Count -eq 1 -and $script:asked[0] -eq $uri) 'Invoke-KolDailyCiGate makes exactly one request, to the gate URI'
$d = Invoke-KolDailyCiGate -Request { param($Uri) throw 'No such host is known. (api.github.com:443)' }
Assert-CiGate (-not $d.Install -and $d.State -eq 'unreachable' -and $d.Reason.Contains('No such host')) "A request that throws holds the update, never throws ($($d.Reason))"
$d = Invoke-KolDailyCiGate -Request { param($Uri) $null }
Assert-CiGate (-not $d.Install -and $d.State -eq 'unreadable') 'An empty answer holds the update'
$preflightSource = Get-Content (Join-Path $PSScriptRoot '..\tools\KolDailyPreflight.ps1') -Raw
Assert-CiGate ($preflightSource -match 'Invoke-RestMethod -Uri \$Uri -TimeoutSec 30 -Headers @\{ ''User-Agent'' = ''kol-daily-runner''') 'The real request is bounded and sends only the runner''s generic User-Agent'
Assert-CiGate (-not ($preflightSource -match '(?i)Authorization|GITHUB_TOKEN|GH_TOKEN')) 'The CI gate request is unauthenticated'

# --- the installed checkout's commit ------------------------------------------------------
$fixture = Join-Path $PSScriptRoot ('.runtime\cigate\' + [guid]::NewGuid().ToString('N'))
try {
 $git = Join-Path $fixture 'loose\.git'
 New-Item -ItemType Directory -Force (Join-Path $git 'refs\heads') | Out-Null
 [IO.File]::WriteAllText((Join-Path $git 'HEAD'), "ref: refs/heads/main`n")
 [IO.File]::WriteAllText((Join-Path $git 'refs\heads\main'), "$sha`n")
 [IO.File]::WriteAllText((Join-Path $git 'packed-refs'), "# pack-refs with: peeled fully-peeled sorted`n$older refs/heads/main`n")
 Assert-CiGate ((Get-KolDailyCheckoutHead (Join-Path $fixture 'loose')) -eq $sha) 'A loose branch ref is read, and wins over packed-refs'

 $git = Join-Path $fixture 'packed\.git'
 New-Item -ItemType Directory -Force $git | Out-Null
 [IO.File]::WriteAllText((Join-Path $git 'HEAD'), "ref: refs/heads/main`r`n")
 [IO.File]::WriteAllText((Join-Path $git 'packed-refs'), "# pack-refs with: peeled fully-peeled sorted`n$older refs/heads/mainline`n$sha refs/heads/main`n^$older`n")
 Assert-CiGate ((Get-KolDailyCheckoutHead (Join-Path $fixture 'packed')) -eq $sha) 'A packed branch ref is read by its exact name'

 $git = Join-Path $fixture 'detached\.git'
 New-Item -ItemType Directory -Force $git | Out-Null
 [IO.File]::WriteAllText((Join-Path $git 'HEAD'), "$older`n")
 Assert-CiGate ((Get-KolDailyCheckoutHead (Join-Path $fixture 'detached')) -eq $older) 'A detached HEAD is its own commit'

 $git = Join-Path $fixture 'broken\.git'
 New-Item -ItemType Directory -Force (Join-Path $git 'refs\heads') | Out-Null
 [IO.File]::WriteAllText((Join-Path $git 'HEAD'), "ref: refs/heads/main`n")
 [IO.File]::WriteAllText((Join-Path $git 'refs\heads\main'), "not a sha`n")
 Assert-CiGate ((Get-KolDailyCheckoutHead (Join-Path $fixture 'broken')) -eq '') 'A damaged ref reads as no commit'
 Assert-CiGate ((Get-KolDailyCheckoutHead (Join-Path $fixture 'missing')) -eq '') 'A missing checkout reads as no commit'
 Assert-CiGate ((Get-KolDailyCheckoutHead '') -eq '') 'No path reads as no commit'
} finally {
 Remove-Item -LiteralPath $fixture -Recurse -Force -ErrorAction SilentlyContinue
}

# --- the runner asks before it updates, and holds toward the installed scripts ------------
$runnerText = Get-Content (Join-Path $PSScriptRoot '..\tools\Invoke-KolDaily.ps1') -Raw
$at = { param([string] $s) $runnerText.IndexOf($s) }
$gate = & $at 'try { $ciGate = Invoke-KolDailyCiGate }'
$held = & $at 'elseif (-not $ciGate.Install) {'
$update = & $at "`$g = Invoke-MafiaCli 'git' @('git update'"
Assert-CiGate ($gate -gt 0 -and $gate -gt (& $at '$status.preflight = ''passed''') -and $gate -lt $update) 'The CI gate is asked after the preflight and before git update'
Assert-CiGate ($held -gt $gate -and $held -lt $update) 'A gate that does not approve takes its branch before git update can run'
Assert-CiGate ($runnerText.Contains('catch { $ciGate = Get-KolDailyCiGateDecision $null ([string]$_) }')) 'An unexpected gate error holds the update instead of ending the night'
Assert-CiGate ($runnerText.Contains("holding git update. Continuing with the scripts already installed") -and $runnerText.Contains("`$status.gitUpdate = 'held'")) 'A held update is logged and recorded'
$heldBlock = $runnerText.Substring($held, $update - $held)
Assert-CiGate ($heldBlock.Contains("'WARN'") -and -not $heldBlock.Contains("'ERROR'")) 'A held update is a warning, as a failed git update is, and the night goes on'
Assert-CiGate ((& $at 'if (-not $SkipGitUpdate) {') -lt $gate -and $runnerText.Contains('if ($NoLogin) { $SkipJarUpdate = $true; $SkipGitUpdate = $true }')) 'No request is made when git update is skipped (-SkipGitUpdate, -NoLogin)'
Assert-CiGate ($runnerText.Contains('ciGate = $null') -and $runnerText.Contains('ciGate=$status.ciGate') -and $runnerText.Contains('$evidence | Add-Member -NotePropertyName ciGate -NotePropertyValue $status.ciGate')) 'The verdict is kept in the status, the before-login evidence and the final evidence'
Assert-CiGate ((& $at '$status.ciGate.installedAfter = Get-KolDailyCheckoutHead $kolCheckout') -gt $update -and $runnerText.Contains('not the CI-green')) 'A commit installed other than the approved one is reported after the update'
Assert-CiGate ($runnerText.Contains('checkedSha = $ciGate.Sha; approvedSha = $(if ($ciGate.Install) { $ciGate.Sha } else { '''' })')) 'A held run records the commit it checked, never as approved (pre-review P2)'
Assert-CiGate ((& $at '$compileResult = Invoke-MafiaCli') -gt $update) 'The compile check still runs on whatever is installed'

Write-Output "PASS kol-daily-cigate: $script:ciGateChecks checks; fixtures only, no request, no KoLmafia started"
