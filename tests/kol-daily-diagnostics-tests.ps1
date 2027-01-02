$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\tools\KolDailyDiagnostics.ps1')
$diagnosticCases = @(
 @{Line="redirectAdventure: base location: Belowdecks, turns to adventure: 1, script: pickpocket;skill Chest X-Ray;abort;"; Error=$false},
 @{Line='grindDailyDungeon: failed adventuring in the Daily Dungeon'; Error=$true},
 @{Line='grindDrip: failed adventuring at The Dripping Hall'; Error=$true},
 @{Line='> executing script: abort missed 8;abort hppercentbelow 20;use blue rocket;'; Error=$false},
 @{Line='executing script: abort pastround 25;skill sing along;'; Error=$false},
 @{Line='> doMainLoop: stopping automation at the first execution. in combat? false, aborted? false'; Error=$false},
 @{Line='Preference lastMacroError changed from x to Macro Aborted'; Error=$false},
 @{Line='> You''re on your own, partner. (Macro Aborted ("abort hppercentbelow 20"))'; Error=$true},
 @{Line='> doMainLoop: stopping automation at the first execution. in combat? true, aborted? true'; Error=$true},
 @{Line='Could not match item(s) for use: use blue rocket'; Error=$true},
 @{Line='smmDaily: goodnight.adv.fax started 2 times without finishing; marked failed for today.'; Error=$true},
 @{Line='SMM_DAILY_RESULT INCOMPLETE: failed task goodnight.adv.fax'; Error=$true},
 @{Line='SMM_DAILY_RESULT COMPLETE'; Error=$false},
 @{Line='smmDaily: combat preparation needs 60000 HP after dressing'; Error=$true},
 @{Line=''; Error=$false}
 @{Line='DAILY-RUNNER: wrong or missing account'; Error=$true},
 @{Line='smmDaily: journal gap requires reconciliation from a backup before more tasks may run'; Error=$true}
 @{Line='smmDaily: pending fence transfer; inspect smmdaily fence-status'; Error=$true},
 @{Line='smmDaily: conflicting fence records require reconciliation; no closet move was authorized'; Error=$true}
 @{Line='SMM_DAILY_HALT_IO file=data/smm-daily-tquilla.txt (KoLmafia''s data directory under the Local Directory it printed at startup)'; Error=$true},
 @{Line='smmDaily: could not write data/smm-daily-tquilla.txt (attempt 1 of 3); trying again.'; Error=$false},
 @{Line='SMM_DAILY_PREFLIGHT WRITE_FAILED smm-preflight-abc.txt'; Error=$true},
 @{Line='SMM_DAILY_PREFLIGHT WRITE_OK smm-preflight-abc.txt'; Error=$false},
 @{Line='SMM_DAILY_PRICE_AUDIT UNVERIFIED'; Error=$true},
 @{Line='SMM_DAILY_PRICE_AUDIT POTENTIAL_OVERPAYMENT'; Error=$true},
 @{Line='SMM_DAILY_PRICE_AUDIT VERIFIED_REQUEST_CAPS'; Error=$false},
 @{Line='SMM_DAILY_PRICE_AUDIT OVER_CAP_WARNING'; Error=$false},
 @{Line='smmDaily: spending warning (the day can still finish): recorded spending exceeds the shared cap by 7264 Meat, including diet purchases'; Error=$false},
 @{Line='smmDaily: price audit warning (the day can still finish): potential above-average purchase requests: 1'; Error=$false},
 @{Line='errorOnAmbiguousFold => false'; Error=$false},
 @{Line='> errorOnAmbiguousFold => true'; Error=$false},
 @{Line='00:01:02 END garbo | turns 100, adv 20, Meat 5000, MP 100 | command failed: fixture; done-test still false'; Error=$false},
 @{Line='00:01:02 STOP garbo | turns 100, adv 20, Meat 5000, MP 100 | command failed: fixture; this task remains unfinished'; Error=$false},
 @{Line='00:01:02 NOTE close.book | turns 100, adv 20, Meat 5000, MP 100 | financial review required'; Error=$false},
 @{Line='smmDaily: stopped after garbo: paid farming remains held; this task remains unfinished'; Error=$true},
 @{Line='smmDaily: command failed: fixture'; Error=$true},
 @{Line='00:01:02 END garbo | command failed: fixture'; Error=$true},
 @{Line='00:01:02 Exception: fixture'; Error=$true},
 @{Line='00:01:02 UNKNOWN garbo | turns 100, adv 20, Meat 5000, MP 100 | command failed: fixture'; Error=$true},
 @{Line='errorOnAmbiguousFold => unexpected failure'; Error=$true},
 @{Line='SMM_DAILY_AUDIT SKIPPED epoch/player changed'; Error=$true},
 @{Line='SMM_DAILY_COMMAND_FAILED'; Error=$true},
 @{Line='SMM_DAILY_ROLLOVER_DRESSUP_FAILED'; Error=$true},
 @{Line='SMM_DAILY_HALT_CRITICAL_EXHAUSTED'; Error=$true},
 @{Line='SMM_DAILY_HALT_HALT'; Error=$true},
 @{Line='SMM_DAILY_HALT_INVARIANT'; Error=$true},
 @{Line='SMM_DAILY_HALT_TASK_ABORT'; Error=$true},
 @{Line='SMM_DAILY_HALT_TASK_STOP'; Error=$true},
 @{Line='> try; ash if (my_id().to_int() > 0 && get_property("_smm.daily.runnerAuditEpoch") == today_to_string() + ":" + my_ascensions() + ":" + my_id() && get_property("_smm.daily.complete") == "" && ((get_property("_smm.daily.resumeNeeded") == "true" && get_property("_smm.daily.haltKind") == "") || get_property("_smm.daily.haltKind") == "TASK_ABORT") && current_round() == 0 && !handling_choice()) { set_property("_smm.daily.resumeNeeded", ""); if (!cli_execute("smmdaily run")) abort("smmdaily resume failed"); }'; Error=$false},
 @{Line='> try; ash if (my_id().to_int() > 0 && get_property("_smm.daily.runnerAuditEpoch") == today_to_string() + ":" + my_ascensions() + ":" + my_id() && get_property("smm.daily.runner") == "true" && get_property("smm.daily.dryRun") != "true" && get_property("_smm.daily.haltKind") != "INVARIANT" && my_inebriety() > inebriety_limit() && current_round() == 0 && !handling_choice()) { if (!maximize("adventures, switch tot", false)) abort("emergency rollover dressup failed"); }'; Error=$false},
 @{Line='> try; ash if (my_id().to_int() > 0 && get_property("_smm.daily.runnerAuditEpoch") == today_to_string() + ":" + my_ascensions() + ":" + my_id() && get_property("smm.daily.runner") == "true" && get_property("smm.daily.dryRun") != "true" && current_round() == 0 && !handling_choice() && get_property("garboStashItems") != "") { boolean ok = cli_execute("garbo returnstash"); if (!ok) abort("clan stash loans remain after garbo returnstash"); }'; Error=$false},
 @{Line='DAILY-RUNNER: returning orphaned clan stash items via garbo returnstash'; Error=$false},
 @{Line='DAILY-RUNNER: returned orphaned clan stash items'; Error=$false},
 @{Line='SMM_DAILY_COMMAND_FAILED: clan stash return failed (garbo returnstash); inspect garboStashItems'; Error=$true},
 @{Line='> ash set_property("_smm.daily.resumeNeeded", ""); set_property("_smm.daily.haltKind", "");'; Error=$false},
 # The catch-up's own commands, echoed (#414, Codex P2 on #480): their abort(...) text is not a failure; a failed run is reported by SMM_DAILY_COMMAND_FAILED.
 @{Line='> try; ash if (get_property("_smm.daily.haltKind") != "HALT" && !cli_execute("smmdaily run")) abort("smmdaily run failed");'; Error=$false},
 @{Line='> ash if (get_property("_smm.daily.haltKind") == "HALT") print("DAILY-RUNNER: catch-up held by an operator halt (smm.daily.halt)"); else { set_property("_smm.daily.resumeNeeded", ""); }'; Error=$false},
 @{Line='> ash if (my_id().to_int() > 0 && get_property("_smm.daily.runnerAuditEpoch") == today_to_string() + ":" + my_ascensions() + ":" + my_id()) cli_execute("smmdaily audit"); else print("SMM_DAILY_AUDIT SKIPPED epoch/player changed");'; Error=$false}
)
foreach ($diagnosticCase in $diagnosticCases) {
 if ((Test-KolDailyProblemLine $diagnosticCase.Line) -ne $diagnosticCase.Error) { throw "Unexpected classification: $($diagnosticCase.Line)" }
}
$complete4 = "Script verification complete.`n> Script verification complete.`nScript verification complete.`r`nScript verification complete."
$complete5 = "$complete4`nScript verification complete."
$compileCases = @(
 @{Result=[pscustomobject]@{Text=$complete5;TimedOut=$false;ExitCode=0};Error=$false},
 @{Result=[pscustomobject]@{Text='Unknown variable import';TimedOut=$false;ExitCode=0};Error=$true},
 @{Result=[pscustomobject]@{Text='Script verification complete.';TimedOut=$false;ExitCode=0};Error=$true},
 @{Result=[pscustomobject]@{Text=$complete4;TimedOut=$false;ExitCode=0};Error=$true},
 @{Result=[pscustomobject]@{Text=($complete5+"`nScript verification complete.");TimedOut=$false;ExitCode=0};Error=$true},
 @{Result=[pscustomobject]@{Text=$complete5;TimedOut=$true;ExitCode=0};Error=$true},
 @{Result=[pscustomobject]@{Text=$complete5;TimedOut=$false;ExitCode=1};Error=$true},
 @{Result=[pscustomobject]@{Text=(@('ash print("Script verification complete.");') * 5 -join "`n");TimedOut=$false;ExitCode=0};Error=$true},
 @{Result=$null;Error=$true}
)
foreach ($compileCase in $compileCases) {
 $problem = Get-KolDailyCompileProblem $compileCase.Result 5
 if ([bool]$problem -ne $compileCase.Error) { throw 'Compilation gate accepted incomplete or failed evidence.' }
}
$runnerTokens = $null; $runnerErrors = $null
$null = [System.Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot '..\tools\Invoke-KolDaily.ps1'), [ref]$runnerTokens, [ref]$runnerErrors)
if ($runnerErrors.Count) { throw ($runnerErrors | Out-String) }
$runnerText = Get-Content (Join-Path $PSScriptRoot '..\tools\Invoke-KolDaily.ps1') -Raw
if ($runnerText.IndexOf('Enter-KolDailyOwnership $MafiaRoot') -lt 0 -or $runnerText.IndexOf('Enter-KolDailyOwnership $MafiaRoot') -gt $runnerText.IndexOf('Stop-Mafia', $runnerText.IndexOf('Daily runner starting:'))) { throw 'Ownership must precede process handling' }
if (-not $runnerText.Contains('finally { Exit-KolDailyOwnership $ownership }')) { throw 'Ownership must release even if status writing fails' }
if ($runnerText.IndexOf('$compileResult = Invoke-MafiaCli') -gt $runnerText.IndexOf('Enter-KolDailyLoginGuard $MafiaRoot')) { throw 'Compilation must pass before login settings and account actions' }
if (-not $runnerText.Contains("'verify smmConsult.ash'") -or -not $runnerText.Contains('Get-KolDailyCompileProblem $compileResult 5')) { throw 'Pre-login verification must compile all five entry points including smmConsult.ash' }
Write-Output "PASS kol-daily-diagnostics: $($diagnosticCases.Count + $compileCases.Count) cases; runner parses; compilation and exclusive ownership guards preserved"
