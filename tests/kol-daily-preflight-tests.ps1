$ErrorActionPreference = 'Stop'
# Crimbo 2026 plan 1.1 and 1.11 (issue #391): canonical root, logged-out write
# probe, HALT_IO details and the -NoLogin harness's structure. Fixtures only;
# KoLmafia is never started and no game action is possible.
. (Join-Path $PSScriptRoot '..\tools\KolDailyPreflight.ps1')
. (Join-Path $PSScriptRoot '..\tools\KolDailyDiagnostics.ps1')
$script:preflightChecks = 0
function Assert-Preflight([bool] $Ok, [string] $Reason) { $script:preflightChecks++; if (-not $Ok) { throw $Reason } }

# --- canonical path through a junction ------------------------------------------
$fixture = Join-Path $PSScriptRoot ('.runtime\preflight\' + [guid]::NewGuid().ToString('N'))
$real = Join-Path $fixture 'real\kol\mafia'
New-Item -ItemType Directory -Force (Join-Path $real 'data') | Out-Null
$link = Join-Path $fixture 'link'
try {
 New-Item -ItemType Junction -Path $link -Target (Join-Path $fixture 'real') | Out-Null
 $viaLink = Join-Path $link 'kol\mafia'
 Assert-Preflight (Test-Path (Join-Path $viaLink 'data')) 'Fixture junction must reach the real directory'
 $canonical = Resolve-KolDailyCanonicalPath $viaLink
 Assert-Preflight (Test-KolDailySamePath $canonical $real) "A path through a junction resolves to its target ($canonical vs $real)"
 Assert-Preflight (Test-KolDailySamePath (Resolve-KolDailyCanonicalPath $real) $real) 'A plain path is its own canonical path'
 Assert-Preflight (Test-KolDailySamePath (Resolve-KolDailyCanonicalPath (Join-Path $viaLink 'not\yet')) (Join-Path $real 'not\yet')) 'A missing tail is kept after the resolved junction'
 Assert-Preflight (Test-KolDailySamePath (Resolve-KolDailyCanonicalPath ($viaLink + '\')) $real) 'A trailing separator does not change the canonical path'
 Assert-Preflight (-not (Test-KolDailySamePath $viaLink $real)) 'The junction path and its target are different strings, which is what KoLmafia compared'
} finally {
 if (Test-Path $link) { cmd /c rmdir "$link" | Out-Null }
 Remove-Item -LiteralPath $fixture -Recurse -Force -ErrorAction SilentlyContinue
}
Assert-Preflight (Test-KolDailySamePath 'D:\Projects\runtime\kol\mafia\' 'd:\projects\runtime\kol\mafia') 'Path comparison ignores case and a trailing separator'
Assert-Preflight (-not (Test-KolDailySamePath '' 'D:\x')) 'An empty path never matches'
Assert-Preflight ((Resolve-KolDailyLinkTarget 'D:\' 'D:' 'Projects\runtime\kol\mafia') -eq 'D:\Projects\runtime\kol\mafia') 'A relative link target at a drive root resolves against D:\, not D: (#405 P3)'
Assert-Preflight ((Resolve-KolDailyLinkTarget 'D:\' 'D:\a' '\Projects\runtime\kol\mafia') -eq 'D:\Projects\runtime\kol\mafia') 'A root-relative link target stays on the link''s drive (#405 P3)'
Assert-Preflight ((Resolve-KolDailyLinkTarget 'D:\' 'D:\a' '..\b\mafia') -eq 'D:\a\..\b\mafia') 'A nested relative link target combines against its parent directory'
Assert-Preflight (Test-KolDailyNetworkPath ' \\server\share\mafia') 'Leading whitespace does not bypass Test-KolDailyNetworkPath (#405 P3)'

# --- Local Directory and probe commands -----------------------------------------
$root = 'D:\Projects\runtime\kol\mafia'
$banner = "KoLmafia r29546`r`nLocal Directory is $root`r`nCurrently Running on Windows 11"
Assert-Preflight ((Get-KolDailyLocalDirectory $banner) -eq $root) 'The Local Directory line is parsed'
Assert-Preflight ((Get-KolDailyLocalDirectory 'no banner') -eq '') 'No Local Directory line gives an empty string'
$runId = [guid]::NewGuid().ToString('N')
$probe = New-KolDailyPreflightProbeName $runId
Assert-Preflight ($probe -eq "smm-preflight-$runId.txt") 'Probe names carry the run id'
$cmds = @(New-KolDailyPreflightCommands $probe ('0' * 32))
Assert-Preflight ($cmds.Count -eq 1 -and $cmds[0].StartsWith('ash ') -and $cmds[0].Contains('map_to_file') -and $cmds[0].Contains('file_to_map')) 'The probe writes and reads back with ASH file functions'
Assert-Preflight ($cmds[0] -notmatch 'login|cli_execute|visit_url|adventure') 'The probe command does nothing but file I/O'
$threw = $false; try { New-KolDailyPreflightCommands '..\escape.txt' ('0' * 32) | Out-Null } catch { $threw = $true }
Assert-Preflight $threw 'Probe names outside the expected pattern are refused'

# --- preflight classification -----------------------------------------------------
function New-Result([string] $Text, [bool] $TimedOut = $false, $ExitCode = 0) { [pscustomobject]@{ Text = $Text; TimedOut = $TimedOut; ExitCode = $ExitCode } }
$echo = "> ash string [int] probe; probe[0] = `"x`"; if (!map_to_file(probe, `"$probe`")) print(`"SMM_DAILY_PREFLIGHT WRITE_FAILED $probe`"); else { print(`"SMM_DAILY_PREFLIGHT WRITE_OK $probe`"); }"
$ok = "$banner`r`n$echo`r`nSMM_DAILY_PREFLIGHT WRITE_OK $probe`r`n"
$cases = @(
 @{why='ok'; r=(New-Result $ok); found=$true; expect=''},
 @{why='no result'; r=$null; found=$false; expect='SMM_DAILY_PREFLIGHT FAILED'},
 @{why='timed out'; r=(New-Result $ok $true $null); found=$true; expect='SMM_DAILY_PREFLIGHT FAILED'},
 @{why='exit code'; r=(New-Result $ok $false 1); found=$true; expect='SMM_DAILY_PREFLIGHT FAILED'},
 @{why='no banner'; r=(New-Result "SMM_DAILY_PREFLIGHT WRITE_OK $probe"); found=$true; expect='SMM_DAILY_PREFLIGHT FAILED'},
 @{why='other root'; r=(New-Result ($ok -replace [regex]::Escape($root), 'C:\Users\sacha\Projects\runtime\kol\mafia')); found=$true; expect='SMM_DAILY_PREFLIGHT ROOT_MISMATCH'},
 @{why='refused'; r=(New-Result "$banner`r`n$echo`r`n$probe is not within KoLmafia's directories.`r`nSMM_DAILY_PREFLIGHT WRITE_FAILED $probe"); found=$false; expect="SMM_DAILY_PREFLIGHT WRITE_FAILED"},
 @{why='echo only'; r=(New-Result "$banner`r`n$echo"); found=$false; expect='SMM_DAILY_PREFLIGHT WRITE_FAILED'},
 @{why='other probe'; r=(New-Result "$banner`r`nSMM_DAILY_PREFLIGHT WRITE_OK smm-preflight-$('1' * 32).txt"); found=$true; expect='SMM_DAILY_PREFLIGHT WRITE_FAILED'},
 @{why='readback'; r=(New-Result "$banner`r`nSMM_DAILY_PREFLIGHT READBACK_FAILED $probe"); found=$true; expect='SMM_DAILY_PREFLIGHT READBACK_FAILED'},
 @{why='missing file'; r=(New-Result $ok); found=$false; expect='SMM_DAILY_PREFLIGHT PROBE_MISSING'},
 @{why='not deleted'; r=(New-Result $ok); found=$true; deleted=$false; expect='SMM_DAILY_PREFLIGHT CLEANUP_FAILED'}
)
foreach ($c in $cases) {
 $problem = Get-KolDailyPreflightProblem $c.r $root $probe $c.found ($c.deleted -ne $false)
 if ($c.expect) { Assert-Preflight ($problem.StartsWith($c.expect) -and $problem.ToLowerInvariant().Contains('no login is authorized')) "Preflight case '$($c.why)' gives $($c.expect), got: $problem" }
 else { Assert-Preflight ($problem -eq '') "Preflight case '$($c.why)' passes, got: $problem" }
}
$refusedProblem = Get-KolDailyPreflightProblem $cases[6].r $root $probe $false
Assert-Preflight ($refusedProblem.Contains("not within KoLmafia's directories")) 'A refused write quotes KoLmafia''s reason'
Assert-Preflight (Test-KolDailyProblemLine "SMM_DAILY_PREFLIGHT WRITE_FAILED $probe") 'The classifier reports a failed probe'
Assert-Preflight (-not (Test-KolDailyProblemLine "SMM_DAILY_PREFLIGHT WRITE_OK $probe")) 'The classifier ignores a passed probe'

# --- HALT_IO -------------------------------------------------------------------------
$halt = "$banner`r`nsmmDaily: could not write data/smm-daily-2771003-20261221.txt (attempt 1 of 3); trying again.`r`nSMM_DAILY_HALT_IO file=data/smm-daily-2771003-20261221.txt (KoLmafia's data directory under the Local Directory it printed at startup)"
$details = @(Get-KolDailyHaltIoDetails $halt $root)
Assert-Preflight ($details.Count -eq 1) 'One HALT_IO line gives one detail'
Assert-Preflight ($details[0].Contains('D:\Projects\runtime\kol\mafia\data\smm-daily-2771003-20261221.txt') -and $details[0].Contains("Local Directory $root")) "HALT_IO details name the canonical file and the Local Directory: $($details[0])"
Assert-Preflight (@(Get-KolDailyHaltIoDetails 'nothing' $root).Count -eq 0) 'No HALT_IO line gives no details'
Assert-Preflight (Test-KolDailyProblemLine 'SMM_DAILY_HALT_IO file=data/smm-daily-x.txt') 'The classifier reports HALT_IO'
Assert-Preflight (-not (Test-KolDailyProblemLine 'smmDaily: could not write data/smm-daily-x.txt (attempt 1 of 3); trying again.')) 'A retried journal write is not an error by itself'

# --- runner structure ----------------------------------------------------------------
$runnerPath = Join-Path $PSScriptRoot '..\tools\Invoke-KolDaily.ps1'
$runnerText = Get-Content $runnerPath -Raw
$tokens = $null; $errors = $null
$null = [System.Management.Automation.Language.Parser]::ParseFile((Resolve-Path $runnerPath), [ref]$tokens, [ref]$errors)
Assert-Preflight ($errors.Count -eq 0) 'The runner parses'
$at = { param([string] $s) $runnerText.IndexOf($s) }
Assert-Preflight ((& $at '$MafiaRoot = Resolve-KolDailyCanonicalPath $requestedRoot') -gt 0 -and (& $at '$MafiaRoot = Resolve-KolDailyCanonicalPath') -lt (& $at '$logDir  = Join-Path $MafiaRoot')) 'The root is made canonical before any path is derived from it'
$preflightAt = & $at "Invoke-MafiaCli 'preflight'"
Assert-Preflight ($preflightAt -gt 0) 'The runner runs the logged-out preflight'
Assert-Preflight ($preflightAt -lt (& $at "Invoke-MafiaCli 'git'")) 'The preflight runs before the git update'
Assert-Preflight ($preflightAt -lt (& $at '$compileResult = Invoke-MafiaCli')) 'The preflight runs before the compile check'
Assert-Preflight ($preflightAt -lt (& $at 'Enter-KolDailyLoginGuard $MafiaRoot')) 'The preflight runs before login settings change'
Assert-Preflight ($preflightAt -lt (& $at '"login $Username"')) 'The preflight runs before the login command'
Assert-Preflight ($runnerText.Contains('if ($preflightProblem) { $status.preflight = ''failed''; throw $preflightProblem }')) 'A failed preflight throws before login'
$noLoginElse = & $at "if (`$NoLogin) {`r`n    Write-Log 'NoLogin: preflight and compile check passed; stopping before any login.'`r`n  } else {"
if ($noLoginElse -lt 0) { $noLoginElse = & $at "if (`$NoLogin) {`n    Write-Log 'NoLogin: preflight and compile check passed; stopping before any login.'`n  } else {" }
Assert-Preflight ($noLoginElse -gt 0) 'NoLogin stops in its own branch'
Assert-Preflight ($noLoginElse -gt (& $at '$compileProblem = Get-KolDailyCompileProblem') -and $noLoginElse -lt (& $at 'Enter-KolDailyLoginGuard $MafiaRoot') -and $noLoginElse -lt (& $at '"login $Username"')) 'NoLogin stops after the compile check and before every login step'
Assert-Preflight ($runnerText.Contains('if ($NoLogin) { $SkipJarUpdate = $true; $SkipGitUpdate = $true }')) 'NoLogin never updates the jar or git'
Assert-Preflight ($runnerText.Contains('if ($NoLogin -and $mine.Count) {') -and $runnerText.IndexOf('if ($NoLogin -and $mine.Count) {') -lt $runnerText.IndexOf('foreach ($cp in $mine) {')) 'NoLogin refuses to start beside a running KoLmafia instead of closing it'
Assert-Preflight (-not $runnerText.Contains('Close-KolMafia')) 'No process is closed before the leases: the installed Close-KolMafia step is not run (pre-review P1/P2)'
Assert-Preflight ($runnerText.Contains("  if (-not `$NoLogin) {`r`n   try { Stop-Mafia; `$null = Restore-KolDailyLoginGuard") -or $runnerText.Contains("  if (-not `$NoLogin) {`n   try { Stop-Mafia; `$null = Restore-KolDailyLoginGuard")) 'NoLogin never closes Mafia or touches login settings in the final step'
Assert-Preflight ($runnerText.Contains('nologin-latest.json')) 'NoLogin never overwrites latest.json'
Assert-Preflight ($runnerText.Contains('get_property("_smm.daily.haltKind") != "IO"')) 'No rollover dressup after an IO halt'
Assert-Preflight ($runnerText.Contains('Get-KolDailyHaltIoDetails $r.Text $MafiaRoot')) 'The runner reports HALT_IO with canonical paths'
$stopMafia = [regex]::Match($runnerText, '(?s)function Stop-Mafia \{.*?\n\}').Value
Assert-Preflight ($stopMafia -and -not $stopMafia.Contains('CommandLine)"') -and -not $stopMafia.Contains('$($cp.CommandLine)') -and $stopMafia.Contains('Get-KolDailyProcessLabel')) 'Stop-Mafia logs a pid and jar label, never a command line'
Assert-Preflight ($stopMafia.Contains('Get-KolDailyProcessWorkingDirectory $_.ProcessId') -and $stopMafia.Contains('Get-KolDailyProcessDisposition $_.CommandLine $MafiaRoot $cwd')) 'Stop-Mafia places a relative jar by its working directory'

# --- a program run to its end or to a time limit: the new jar's version check (#422) -----
$boundDir = Join-Path $PSScriptRoot ('.runtime\preflight\bounded-' + [guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force $boundDir | Out-Null
try {
 $shellExe = (Get-Process -Id $PID).Path
 $shellArgs = { param([string] $command) @('-NoProfile', '-NonInteractive', '-Command', ('"' + $command + '"')) }
 # As a jar that reports its version while its JRE warns on stderr.
 $ran = Invoke-KolDailyBoundedProcess $shellExe (& $shellArgs "[Console]::Error.WriteLine('WARNING: a terminally deprecated method was called'); [Console]::Out.WriteLine('KoLmafia r29600'); exit 0") 120 $boundDir
 Assert-Preflight (-not $ran.TimedOut -and $ran.ExitCode -eq 0 -and $ran.Out -match '(?m)^KoLmafia r29600\s*$' -and $ran.Err -match 'WARNING: a terminally deprecated method was called') "A warning on stderr is captured, not an error; the version is read from stdout (out '$($ran.Out)', err '$($ran.Err)')"
 $failed = Invoke-KolDailyBoundedProcess $shellExe (& $shellArgs "if ([Console]::In.ReadLine() -eq `$null) { [Console]::Out.WriteLine('stdin at end-of-file') }; exit 3") 120 $boundDir
 Assert-Preflight (-not $failed.TimedOut -and $failed.ExitCode -eq 3 -and $failed.Out -match 'stdin at end-of-file') "The exit code is reported and stdin is at end-of-file (exit $($failed.ExitCode), out '$($failed.Out)')"
 # As a jar that hangs at --Version: stopped at the limit instead of holding the runner.
 # Found again afterwards by a marker in its command line, whether or not it had started printing.
 $marker = 'kol-bounded-' + [guid]::NewGuid().ToString('N')
 $waited = [Diagnostics.Stopwatch]::StartNew()
 $hung = Invoke-KolDailyBoundedProcess $shellExe (& $shellArgs "Start-Sleep -Seconds 600; '$marker'") 10 $boundDir
 Assert-Preflight ($hung.TimedOut -and $null -eq $hung.ExitCode -and $waited.Elapsed.TotalSeconds -ge 9 -and $waited.Elapsed.TotalSeconds -lt 120) "A program still running at the limit times out ($([int]$waited.Elapsed.TotalSeconds) s)"
 $left = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe' OR Name='pwsh.exe'" | Where-Object { [string]$_.CommandLine -like "*$marker*" })
 Assert-Preflight ($left.Count -eq 0) "And is stopped ($($left.Count) left running)"
 Assert-Preflight (@(Get-ChildItem -LiteralPath $boundDir).Count -eq 0) 'Its capture files are removed every time'
} finally { Remove-Item -Recurse -Force $boundDir -ErrorAction SilentlyContinue }
Assert-Preflight ($runnerText.Contains("`$check = Invoke-KolDailyBoundedProcess (Get-JavaExe) @('-jar', ('`"' + `$tmp + '`"'), '--CLI', '--Version') 120 `$dlDir") -and -not $runnerText.Contains('--Version 2>&1')) 'The new jar''s version check runs with a time limit and captured output, not `& java ... 2>&1`'
Assert-Preflight ($runnerText.Contains('if ($check.TimedOut) { Remove-Item $tmp -ErrorAction SilentlyContinue; throw') -and $runnerText.Contains('if ($checkText -notmatch "r$newRev") { Remove-Item $tmp; throw')) 'A jar that hangs or does not report its revision is discarded and the old jar kept'

# --- Get-JavaExe on a depth-1 root (#405 P2) ------------------------------------------
$runnerAst = [System.Management.Automation.Language.Parser]::ParseFile((Resolve-Path $runnerPath), [ref]$tokens, [ref]$errors)
$javaAst = $runnerAst.Find({ param($node) $node -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Get-JavaExe' }, $true)
Assert-Preflight ($null -ne $javaAst) 'The runner defines Get-JavaExe'
Invoke-Expression $javaAst.Extent.Text
function Get-Command { param($Name, $CommandType, $ErrorAction) [pscustomobject]@{ Source = 'C:\fake\java.exe' } }
$MafiaRoot = 'D:\scratch-mafia'; $NoLogin = $true
Assert-Preflight ((Get-JavaExe) -eq 'C:\fake\java.exe') 'A depth-1 -MafiaRoot under a drive root falls through to PATH in -NoLogin'
$MafiaRoot = 'D:\'; $NoLogin = $true
Assert-Preflight ((Get-JavaExe) -eq 'C:\fake\java.exe') 'A drive-root -MafiaRoot also falls through to PATH in -NoLogin'
$MafiaRoot = 'D:\scratch-mafia'; $NoLogin = $false
$javaErr = ''; try { Get-JavaExe | Out-Null } catch { $javaErr = $_.Exception.Message }
Assert-Preflight ($javaErr -match 'No portable Java found beside D:\\scratch-mafia') "Without -NoLogin a depth-1 root fails with a clear Java error, not Split-Path/Join-Path ($javaErr)"

Write-Output "PASS kol-daily-preflight: $script:preflightChecks checks; fixtures only, no KoLmafia started"
