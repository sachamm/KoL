$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\tools\KolDailyEvidence.ps1')
. (Join-Path $PSScriptRoot '..\tools\KolDailyDiagnostics.ps1')
$checks = 0
function Assert-Evidence([bool] $Ok, [string] $Reason) { $script:checks++; if (-not $Ok) { throw $Reason } }
$fixture = Join-Path $PSScriptRoot ('.runtime\evidence\' + [guid]::NewGuid().ToString('N'))
$root = Join-Path $fixture 'mafia'; $runner = Join-Path $fixture 'runner'
$null = New-Item -ItemType Directory -Force -Path $runner,(Join-Path $root 'scripts'),(Join-Path $root 'relay'),(Join-Path $root 'data'),(Join-Path $root 'settings')
Set-Content (Join-Path $root 'scripts/smmdaily.ash') 'fixture script'
Set-Content (Join-Path $root 'scripts/dependency.js') 'fixture dependency'
Set-Content (Join-Path $root 'relay/relay.ash') 'fixture relay'
Set-Content (Join-Path $root 'settings/passwords.txt') 'fixture only: never read'
$jar = Join-Path $root 'KoLmafia-00000.jar'; Set-Content $jar 'fixture jar, never executed'
foreach ($name in 'smm-prefs.txt','smm-target-sources.txt','smmFreeCraftingMethods.txt','smmCraftRecipes.txt','smmCraftYields.txt','smmCraftZero.txt','unrestricted_use_map.txt','unrestricted_pull_map.txt','unrestricted_buy_map.txt') { Set-Content (Join-Path $root ('data/' + $name)) 'fixture policy' }
foreach ($name in 'Invoke-KolDaily.ps1','KolDailyDiagnostics.ps1','KolDailyOwnership.ps1','KolDailyEvidence.ps1','KolDailyLogin.ps1','KolDailyPreflight.ps1','KolDailyRecovery.ps1') { Set-Content (Join-Path $runner $name) 'fixture runner' }
$before = Get-KolDailySourceManifest $root $jar $runner
$again = Get-KolDailySourceManifest $root $jar $runner
Assert-Evidence ($before.digest -eq $again.digest) 'Capture time must not alter the content fingerprint'
Assert-Evidence ($before.files.Count -eq 20) 'Manifest includes all selected source, policy, runner and jar files'
Set-Content (Join-Path $root 'settings/passwords.txt') 'changed ignored fixture'
Assert-Evidence ((Get-KolDailySourceManifest $root $jar $runner).digest -eq $before.digest) 'Account settings stay outside the source manifest'
foreach ($path in (Join-Path $root 'scripts/dependency.js'),(Join-Path $root 'data/smm-prefs.txt'),(Join-Path $runner 'Invoke-KolDaily.ps1'),(Join-Path $runner 'KolDailyLogin.ps1'),$jar) {
 $old = Get-Content -LiteralPath $path -Raw
 Add-Content -LiteralPath $path 'changed'
 Assert-Evidence ((Get-KolDailySourceManifest $root $jar $runner).digest -ne $before.digest) "Changed source must change fingerprint: $path"
 [IO.File]::WriteAllText($path,$old)
}
$id = '0123456789abcdef0123456789abcdef'
$start = "SMM_DAILY_BOUNDARY $id START 20261126:5:123 100 10 5000 2000"
$end = "SMM_DAILY_BOUNDARY $id END 20261126:5:123 105 5 5500 1900"
$complete = 'SMM_DAILY_RESULT COMPLETE'
$text = @('ash print("SMM_DAILY_RESULT COMPLETE");',$start,'> SMM_DAILY_RESULT COMPLETE',$end) -join "`n"
$good = Get-KolDailyRunEvidence $text $id $before $before 'Run' $true
Assert-Evidence $good.candidateForLiveReview 'One ordered same-epoch completion with stable source is a review candidate'
Assert-Evidence ($good.start.turns -eq 100 -and $good.end.turns -eq 105) 'Actual boundary counters are parsed, echoed commands are excluded'
Assert-Evidence ($good.coverage -match 'Manual intervention.*separate review') 'Candidate evidence must not claim to prove no manual intervention'
# Replayed history can coexist with a corrected current completion. Current
# stops and missing completion must remain disqualifying after classification.
$history = '00:01:02 END garbo | turns 100, adv 20, Meat 5000, MP 100 | command failed: fixture'
$recoveredText = @($start,'errorOnAmbiguousFold => false',$history,$complete,$end) -join "`n"
$diagnosticProblems = @($recoveredText -split "`n" | Where-Object { Test-KolDailyProblemLine $_ })
Assert-Evidence ($diagnosticProblems.Count -eq 0) 'Historic failure and setting echo do not become current diagnostics'
Assert-Evidence (Get-KolDailyRunEvidence $recoveredText $id $before $before 'Run' ($diagnosticProblems.Count -eq 0)).candidateForLiveReview 'Corrected completion can pass with historical journal failures'
$heldText = $recoveredText + "`nsmmDaily: stopped after garbo: paid work remains held"
$heldProblems = @($heldText -split "`n" | Where-Object { Test-KolDailyProblemLine $_ })
Assert-Evidence (-not (Get-KolDailyRunEvidence $heldText $id $before $before 'Run' ($heldProblems.Count -eq 0)).candidateForLiveReview) 'Current held task still invalidates a completion claim'
Assert-Evidence (-not (Get-KolDailyRunEvidence ($recoveredText.Replace($complete,'')) $id $before $before 'Run' $true).candidateForLiveReview) 'Ignoring history never substitutes for actual current completion'
$invalid = @(
 @{why='missing end';text=($start+"`n"+$complete)},
 @{why='duplicate start';text=($start+"`n"+$text)},
 @{why='end before start';text=($end+"`n"+$complete+"`n"+$start)},
 @{why='rollover';text=($text.Replace('END 20261126','END 20261127'))},
 @{why='different player';text=($text.Replace('END 20261126:5:123','END 20261126:5:124'))},
 @{why='ascension changed';text=($text.Replace('END 20261126:5:123','END 20261126:6:123'))},
 @{why='backward turns';text=($text.Replace(':123 105',':123 99'))},
 @{why='contradictory incomplete';text=($text+"`nSMM_DAILY_RESULT INCOMPLETE: fixture")},
 @{why='bare incomplete';text=($text+"`nSMM_DAILY_RESULT INCOMPLETE")},
 @{why='logged out';text=($text.Replace(':5:123',':5:0'))},
 @{why='only echoed result';text=($start+"`nash print(`"SMM_DAILY_RESULT COMPLETE`" );`n"+$end)},
 @{why='complete outside boundaries';text=($complete+"`n"+$start+"`n"+$end)},
 @{why='duplicate result';text=($start+"`n"+$complete+"`n"+$complete+"`n"+$end)},
 @{why='lowercase complete';text=($start+"`nSMM_DAILY_RESULT complete`n"+$end)},
 @{why='wrong run ID';text=($text.Replace($id,('f'*32)))}
)
foreach ($case in $invalid) { Assert-Evidence (-not (Get-KolDailyRunEvidence $case.text $id $before $before 'Run' $true).candidateForLiveReview) $case.why }
# A first pass's INCOMPLETE that the second pass completed keeps the run from
# live review, under its own issue, which the runner logs as a warning (#402).
$incompleteLine = 'SMM_DAILY_RESULT INCOMPLETE: 2 tasks unfinished'
$superseded = Get-KolDailyRunEvidence (@($start, $incompleteLine, 'DAILY-RUNNER: second pass', $complete, $end) -join "`n") $id $before $before 'Run' $true
Assert-Evidence (-not $superseded.candidateForLiveReview -and @($superseded.issues).Count -eq 1 -and $superseded.issues[0] -eq (Get-KolDailySupersededEvidenceIssue)) "A superseded first-pass INCOMPLETE is its own issue ($($superseded.issues -join '; '))"
$notSuperseded = Get-KolDailyRunEvidence (@($start, 'DAILY-RUNNER: second pass', $incompleteLine, $complete, $end) -join "`n") $id $before $before 'Run' $true
Assert-Evidence ($notSuperseded.issues -contains 'An incomplete result was reported') 'An INCOMPLETE after the second pass is the plain issue'
$noSecond = Get-KolDailyRunEvidence (@($start, $incompleteLine, $complete, $end) -join "`n") $id $before $before 'Run' $true
Assert-Evidence ($noSecond.issues -contains 'An incomplete result was reported') 'Without a second pass an INCOMPLETE is the plain issue'
$runnerSource = Get-Content (Join-Path $PSScriptRoot '..\tools\Invoke-KolDaily.ps1') -Raw
Assert-Evidence ($runnerSource.Contains("`$warnIssues = @((Get-KolDailySupersededEvidenceIssue), (Get-KolDailyRelaunchEvidenceIssue))") -and
  $runnerSource.Contains("Write-Log `"Run evidence: `$issue`" `$(if (`$warnIssues -contains `$issue) { 'WARN' } else { 'ERROR' })")) 'The runner logs only the superseded and relaunch issues as warnings'
# A relaunched day: the first attempt spent turns before it hung, and the
# relaunch completed. The run keeps that attempt and is not a candidate (#402 pre-review).
$hungFirst = @($start, '00:01:02 BEGIN garbo | turns 100', "SMM_DAILY_BOUNDARY $id START 20261126:5:123 999 1 1 1") -join "`n"
$relaunched = Get-KolDailyRunEvidence $text $id $before $before 'Run' $true -EarlierAttemptTexts @($hungFirst)
Assert-Evidence (-not $relaunched.candidateForLiveReview -and @($relaunched.issues).Count -eq 1 -and $relaunched.issues[0] -eq (Get-KolDailyRelaunchEvidenceIssue)) "A relaunched day is not a review candidate, under its own issue ($($relaunched.issues -join '; '))"
Assert-Evidence (@($relaunched.earlierAttempts).Count -eq 1 -and $relaunched.earlierAttempts[0].start.turns -eq 100 -and $null -eq $relaunched.earlierAttempts[0].end) 'The earlier attempt is kept: its first START, and no END'
Assert-Evidence ($relaunched.start.turns -eq 100 -and $relaunched.end.turns -eq 105) 'The final attempt is still judged by its own boundaries'
$noBoundaryFirst = Get-KolDailyRunEvidence $text $id $before $before 'Run' $true -EarlierAttemptTexts @('Did not log in')
Assert-Evidence (-not $noBoundaryFirst.candidateForLiveReview -and $null -eq $noBoundaryFirst.earlierAttempts[0].start) 'An earlier attempt with no boundary still disqualifies the run'
Assert-Evidence ((Get-KolDailyRunEvidence $text $id $before $before 'Run' $true -EarlierAttemptTexts @()).candidateForLiveReview -and @($good.earlierAttempts).Count -eq 0) 'A day with one attempt is unaffected'
Assert-Evidence (-not (Get-KolDailyRunEvidence $text $id $before $before 'Plan' $true).candidateForLiveReview) 'A plan never counts as a live executed run'
Assert-Evidence (-not (Get-KolDailyRunEvidence $text $id $before $before 'Run' $false).candidateForLiveReview) 'Timeout, failed login, exit or diagnostics prevent review candidacy'
$changed = [pscustomobject]@{digest='different'}
Assert-Evidence (-not (Get-KolDailyRunEvidence $text $id $before $changed 'Run' $true).candidateForLiveReview) 'Source changes invalidate evidence'
Assert-Evidence (-not (Get-KolDailyRunEvidence $text $id $before $null 'Run' $true).candidateForLiveReview) 'Missing final fingerprint invalidates evidence'
$command = New-KolDailyBoundaryCommand $id 'START'
Assert-Evidence ($command -match 'total_turns_played\(\)' -and $command -match 'my_id\(\)' -and $command -match 'START') 'Boundary command reads built-in game counters only'
$jsonPath = Join-Path $fixture 'result.json'
Write-KolDailyJson $jsonPath @{value='first'}
Write-KolDailyJson $jsonPath @{value='second'}
Assert-Evidence ((Get-Content $jsonPath -Raw | ConvertFrom-Json).value -eq 'second') 'Atomic JSON writing replaces an existing report'
Assert-Evidence (@(Get-ChildItem $fixture -Filter '*.tmp').Count -eq 0) 'Atomic writing leaves no temporary files after success'
# Another process that reads the report holds it open without delete sharing (#422).
foreach ($share in [IO.FileShare]::Read, [IO.FileShare]::ReadWrite) {
 # Held for a moment (a status poller, Get-Content): the write waits and succeeds.
 $reader = [IO.File]::Open($jsonPath, [IO.FileMode]::Open, [IO.FileAccess]::Read, $share)
 $release = [powershell]::Create().AddScript({ param($stream) Start-Sleep -Milliseconds 400; $stream.Dispose() }).AddArgument($reader)
 $pending = $release.BeginInvoke()
 try { Write-KolDailyJson $jsonPath @{value = "after $share"} }
 finally { $null = $release.EndInvoke($pending); $release.Dispose(); $reader.Dispose() }
 Assert-Evidence ((Get-Content $jsonPath -Raw | ConvertFrom-Json).value -eq "after $share") "A report held open for a moment (share $share) is written once it is free"
 # Held throughout: the write gives up after its tries, throws, and leaves the old report and no temporary file.
 $reader = [IO.File]::Open($jsonPath, [IO.FileMode]::Open, [IO.FileAccess]::Read, $share)
 $threw = $false; $tries = [Diagnostics.Stopwatch]::StartNew()
 try { Write-KolDailyJson $jsonPath @{value = 'never'} -Attempts 3 -RetryMilliseconds 50 } catch { $threw = $true } finally { $reader.Dispose() }
 Assert-Evidence ($threw -and $tries.ElapsedMilliseconds -ge 90) "A report held throughout (share $share) fails after its retries"
 Assert-Evidence ((Get-Content $jsonPath -Raw | ConvertFrom-Json).value -eq "after $share" -and @(Get-ChildItem $fixture -Filter '*.tmp').Count -eq 0) 'The old report stays whole and no temporary file is left'
}
$unwritable = $false; $tries = [Diagnostics.Stopwatch]::StartNew()
try { Write-KolDailyJson (Join-Path $fixture 'no-such-folder\result.json') @{value = 'x'} -RetryMilliseconds 2000 } catch { $unwritable = $true }
Assert-Evidence ($unwritable -and $tries.ElapsedMilliseconds -lt 1500) 'A report that cannot be written at all fails at once: only the replace is retried'

# Execute the actual runner command construction, without a process or login.
$tokens=$null; $errors=$null
$ast=[Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot '..\tools\Invoke-KolDaily.ps1'),[ref]$tokens,[ref]$errors)
Assert-Evidence ($errors.Count -eq 0) 'Updated runner parses'
$source = $ast.Extent.Text
$emergencyLine = @($source -split "\r?\n" | Where-Object { $_.Contains('emergency rollover dressup failed') })
Assert-Evidence ($emergencyLine.Count -eq 1 -and $emergencyLine[0].Contains('get_property("_smm.daily.haltKind") != "INVARIANT"') -and $emergencyLine[0].Contains('get_property("smm.daily.fenced") == ""') -and $emergencyLine[0] -notmatch 'redressRequired|smmCraftSave') 'The actual emergency command honors fences and cannot clear craft history'
Assert-Evidence ($source.IndexOf('$sourceBefore = Get-KolDailySourceManifest') -lt $source.IndexOf('$r = Invoke-MafiaCli')) 'Installed source identity is captured before login'
Assert-Evidence ($source -match 'my_name\(\).to_lower_case\(\) !=') 'Runner refuses the wrong account before the daily command'
Assert-Evidence ($source -match '\$r.ExitCode -ne 0') 'Nonzero Mafia exit is an explicit error'
$auditCommand = New-KolDailyAuditCommand
Assert-Evidence ($auditCommand -match 'my_id\(\).to_int\(\) > 0' -and $auditCommand -match '_smm.daily.runnerAuditEpoch' -and $auditCommand -match 'today_to_string\(\)' -and $auditCommand -match 'my_ascensions\(\)') 'Stopped-run audit requires the same logged-in epoch'
Assert-Evidence ($auditCommand -match 'cli_execute\("smmdaily audit"\)' -and $auditCommand -match 'SMM_DAILY_AUDIT SKIPPED') 'Audit or explicit coverage gap is always reported'
$smmLine = [regex]::Match($source, '(?m)^\s+\$smm\r?$')
Assert-Evidence ($smmLine.Success -and $source.IndexOf('New-KolDailyAuditCommand') -gt $smmLine.Index -and $source.IndexOf('New-KolDailyAuditCommand') -lt $source.IndexOf("New-KolDailyBoundaryCommand `$runId 'END'")) 'Audit runs after the daily command but inside the evidence boundary'
Assert-Evidence ($source.Contains("'try; smmdaily run'") -and $source.IndexOf('SMM_DAILY_COMMAND_FAILED') -lt $source.IndexOf('New-KolDailyAuditCommand')) 'Hard child abort is explicitly recorded before the audit/exit continuation'
Assert-Evidence ($source.Contains('if (!cli_execute("smmdaily run")) abort("smmdaily resume failed");')) 'A resumed run that fails softly still aborts, so the else branch marks the failure and keeps the resume chain going'
Assert-Evidence (([regex]::Matches($source, '\$onCommandFailed')).Count -eq 6 -and ([regex]::Matches($source, '\$resumeAttempt,')).Count -eq 4) 'Run mode emits 5 unrolled top-level CLI try/else blocks (1 initial + 4 bounded resumes)'
Assert-Evidence ($source.Contains('get_property("_smm.daily.complete") == ""') -and $source.Contains('((get_property("_smm.daily.resumeNeeded") == "true" && get_property("_smm.daily.haltKind") == "") || get_property("_smm.daily.haltKind") == "TASK_ABORT")') -and $source.Contains('current_round() == 0 && !handling_choice()')) 'Bounded CLI resume requires an explicit abort signal or TASK_ABORT, checks completion/epoch/encounter state, and refuses HALT/CRITICAL_EXHAUSTED/INVARIANT'
Assert-Evidence ($source.IndexOf('$rolloverDressupCommands') -gt $source.IndexOf('$resumeCommands') -and $source.IndexOf('$rolloverDressupCommands') -lt $source.IndexOf('New-KolDailyAuditCommand')) 'Emergency rollover dressup runs after bounded resumes and before audit'
Assert-Evidence ($source.Contains('get_property("smm.daily.runner") == "true"') -and $source.Contains('get_property("smm.daily.dryRun") != "true"') -and $source.Contains('get_property("_smm.daily.haltKind") != "INVARIANT"') -and $source.Contains('get_property("_smm.daily.haltKind") != "HALT"') -and $source.Contains('(get_property("_smm.daily.rolloverDressed") == "false" || (get_property("_smm.daily.complete") == "" && get_property("_smm.daily.done.goodnight") == "")) && get_property("smm.daily.task.goodnight") != "off" && get_property("smm.daily.task.goodnight") != "dry" && get_property("smm.daily.fenced") == ""') -and $source.Contains('set_property("autoSatisfyWithCloset", "false")') -and $source.Contains('set_property("autoSatisfyWithCloset", closet)') -and $source.Contains('set_property("_smm.daily.haltKind", "");') -and $source.Contains('my_inebriety() > inebriety_limit()') -and $source.Contains('maximize("adventures, switch tot", false)') -and $source.Contains('autoBuyPriceLimit') -and $source.Contains('finally {') -and $source.Contains('SMM_DAILY_ROLLOVER_DRESSUP_FAILED')) 'Emergency rollover dressup runs only when rollover prep did not happen or its last dress-up failed (#417) and nothing is fenced, never takes from the closet, and honors runner/dryRun/INVARIANT/HALT/goodnight-off-or-dry/overdrunk guards, nobuy-fences with finally restore, and reports failures'
Assert-Evidence ($source.Contains("'verify smmConsult.ash'") -and $source.Contains('Get-KolDailyCompileProblem $compileResult 5')) 'Runner verifies five entry points including smmConsult.ash before login'
$abortedAfterMarker = $text + "`nSMM_DAILY_COMMAND_FAILED"
$abortProblems = @($abortedAfterMarker -split "`n" | Where-Object { Test-KolDailyProblemLine $_ })
Assert-Evidence (-not (Get-KolDailyRunEvidence $abortedAfterMarker $id $before $before 'Run' ($abortProblems.Count -eq 0)).candidateForLiveReview) 'Even an abort after a complete marker cannot become a review candidate'
$dressupFailedAfterMarker = $text + "`nSMM_DAILY_ROLLOVER_DRESSUP_FAILED"
$dressupProblems = @($dressupFailedAfterMarker -split "`n" | Where-Object { Test-KolDailyProblemLine $_ })
Assert-Evidence (-not (Get-KolDailyRunEvidence $dressupFailedAfterMarker $id $before $before 'Run' ($dressupProblems.Count -eq 0)).candidateForLiveReview) 'Emergency rollover dressup failure prevents live review candidacy'
Write-Output "PASS kol-daily-evidence: $checks checks; fixtures only, no game actions"
