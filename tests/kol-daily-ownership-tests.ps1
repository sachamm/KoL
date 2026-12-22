$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot '..\tools\KolDailyOwnership.ps1')
$script:ownershipChecks = 0
function Assert-Owned([bool] $Ok, [string] $Reason) { $script:ownershipChecks++; if (-not $Ok) { throw $Reason } }
$fixtureBase = Join-Path $PSScriptRoot ('.runtime\ownership\' + [guid]::NewGuid().ToString('N'))
$rootA = Join-Path $fixtureBase 'a'
$rootB = Join-Path $fixtureBase 'b'
$lockRoot = Join-Path $fixtureBase 'accounts'
$leaseA=$null; $leaseB=$null
try {
 $leaseA=Enter-KolDailyOwnership $rootA 'FixtureAccount' $lockRoot
 $refused=$false
 try { $leaseB=Enter-KolDailyOwnership $rootA 'DifferentAccount' $lockRoot } catch { $refused=$true }
 Assert-Owned $refused 'Different accounts cannot share a root concurrently'
 $refused=$false
 try { $leaseB=Enter-KolDailyOwnership $rootB 'fixtureaccount' $lockRoot } catch { $refused=$true }
 Assert-Owned $refused 'Same account cannot run concurrently in different roots (case-insensitive)'
 $leaseB=Enter-KolDailyOwnership $rootB 'DifferentAccount' $lockRoot
 Assert-Owned ($null -ne $leaseB) 'Separate accounts and roots can run independently'
 Exit-KolDailyOwnership $leaseB; $leaseB=$null
 Exit-KolDailyOwnership $leaseA; $leaseA=$null
 $leaseA=Enter-KolDailyOwnership $rootA 'FixtureAccount' $lockRoot
 Assert-Owned ($null -ne $leaseA) 'Released ownership can be reacquired without an eight-hour stale delay'
 Exit-KolDailyOwnership $leaseA; $leaseA=$null
 $legacy=Join-Path $fixtureBase 'legacy.lock'
 Set-Content $legacy $PID
 $refused=$false
 try { $leaseA=Open-KolDailyLease $legacy @{pid=$PID} } catch { $refused=$true }
 Assert-Owned $refused 'A live older plain-PID owner is preserved'
} finally { Exit-KolDailyOwnership $leaseB; Exit-KolDailyOwnership $leaseA }
$ownedCommand='java -Dcodex.kol.root="' + $rootA + '" -jar "' + (Join-Path $rootA 'KoLmafia-29462.jar') + '"'
$foreignCommand='java -Dcodex.kol.root="' + $rootB + '" -jar "' + (Join-Path $rootB 'KoLmafia-29462.jar') + '"'
Assert-Owned ((Get-KolDailyProcessDisposition $ownedCommand $rootA) -eq 'owned') 'Explicit root marker identifies owned process'
Assert-Owned ((Get-KolDailyProcessDisposition $foreignCommand $rootA) -eq 'foreign') 'Foreign marked process remains foreign'
Assert-Owned ((Get-KolDailyProcessDisposition ('java -jar "' + (Join-Path $rootA 'KoLmafia-29462.jar') + '"') $rootA) -eq 'owned') 'Absolute owned jar identifies its root'
Assert-Owned ((Get-KolDailyProcessDisposition 'java -jar KoLmafia-29462.jar' $rootA) -eq 'unknown') 'Relative unmarked jar cannot authorize stopping a process'
Assert-Owned ((Get-KolDailyProcessDisposition 'java -jar another-app.jar' $rootA) -eq 'unrelated') 'Unrelated Java application is ignored'
$spaceRoot=Join-Path $fixtureBase 'root with spaces'
Assert-Owned ((Get-KolDailyProcessDisposition ('java "-Dcodex.kol.root=' + $spaceRoot + '" -jar KoLmafia.jar') $spaceRoot) -eq 'owned') 'Quoted root argument with spaces is recognized'

# Execute the actual stopping function against fake process APIs only.
$parseTokens=$null; $parseErrors=$null
$runnerAst=[Management.Automation.Language.Parser]::ParseFile((Join-Path $PSScriptRoot '..\tools\Invoke-KolDaily.ps1'),[ref]$parseTokens,[ref]$parseErrors)
if ($parseErrors.Count) { throw ($parseErrors | Out-String) }
$stopAst=$runnerAst.Find({param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Stop-Mafia'}, $true)
Invoke-Expression $stopAst.Extent.Text
$script:fakeProcesses=@([pscustomobject]@{ProcessId=9001;CommandLine=$foreignCommand},[pscustomobject]@{ProcessId=9002;CommandLine=$ownedCommand})
$script:lookedUp=@(); $script:stopped=@(); $script:status=@{closedProcesses=0};$MafiaRoot=$rootA
function Get-CimInstance { param($ClassName,$Filter) return $script:fakeProcesses }
function Get-Process {
 param($Id,$ErrorAction)
 $script:lookedUp += $Id
 $fixtureProcess=[pscustomobject]@{MainWindowHandle=0}
 $fixtureProcess | Add-Member ScriptMethod WaitForExit {param($milliseconds) return $true}
 return $fixtureProcess
}
function Stop-Process { param($Id,$Force,$ErrorAction) $script:stopped += $Id }
function Write-Log { param($msg,$level) }
$realProcessCwd = ${function:Get-KolDailyProcessWorkingDirectory}
function Get-KolDailyProcessWorkingDirectory { param([int] $ProcessId) '' }
Stop-Mafia
Assert-Owned ($script:lookedUp.Count -eq 1 -and $script:lookedUp[0] -eq 9002) 'Actual Stop-Mafia touches only the owned fixture'
Assert-Owned ($script:stopped.Count -eq 0) 'No force stop when the owned fixture exits cleanly'
$script:lookedUp=@()
$script:fakeProcesses += [pscustomobject]@{ProcessId=9003;CommandLine='java -jar KoLmafia-29462.jar'}
$refused=$false
try { Stop-Mafia } catch { $refused=$true }
Assert-Owned ($refused -and $script:lookedUp.Count -eq 0) 'An unknown Mafia process prevents any stop or login'

# A relative jar's root is its working directory (Sacha's GUI). The same launch
# line in another folder is another root's and is never closed (pre-review P1).
$guiCommand = '"C:\Projects\runtime\tools\temurin25-jre\bin\javaw.exe"  -DuseCWDasROOT=true -jar "KoLmafia-29513.jar" '
Assert-Owned (Test-KolDailyNeedsWorkingDirectory $guiCommand) 'A relative jar needs its working directory'
Assert-Owned (-not (Test-KolDailyNeedsWorkingDirectory $ownedCommand)) 'An explicit root needs no working directory'
Assert-Owned ((Get-KolDailyProcessDisposition $guiCommand $rootA $rootA) -eq 'owned') 'A relative jar started in this root is this root''s'
Assert-Owned ((Get-KolDailyProcessDisposition $guiCommand $rootA $rootB) -eq 'foreign') 'The same launch line started in another root is foreign'
Assert-Owned ((Get-KolDailyProcessDisposition $guiCommand $rootA '') -eq 'unknown') 'An unreadable working directory leaves the process unknown'
Assert-Owned ((Get-KolDailyProcessDisposition ('java -jar ' + (Split-Path $rootA -Leaf) + '\KoLmafia-1.jar') $rootA (Split-Path $rootA)) -eq 'owned') 'A relative jar path is resolved against the working directory'
$headlessTest = '"C:\Program Files\Eclipse Adoptium\jre-21\bin\java.exe" -Djava.awt.headless=true -DuseCWDasROOT=true -jar C:/elsewhere/test-runtime/KoLmafia-29462.jar --CLI'
Assert-Owned ((Get-KolDailyProcessDisposition $headlessTest $rootA $rootB) -eq 'foreign') 'Another worktree''s headless test run is foreign'
Assert-Owned ((Get-KolDailyProcessDisposition $headlessTest $rootA '') -eq 'unknown') 'A -DuseCWDasROOT run whose working directory cannot be read is unknown'
Assert-Owned (Test-KolDailyNeedsWorkingDirectory $headlessTest) 'With -DuseCWDasROOT even an absolute jar needs its working directory'
# -DuseCWDasROOT=true: the working directory is the root, not the jar's folder
# (#401 P1). Another worktree's session sharing this root's jar is foreign.
$sharedJar = 'java -DuseCWDasROOT=true -jar "' + (Join-Path $rootA 'KoLmafia-29546.jar') + '" --CLI'
Assert-Owned ((Get-KolDailyProcessDisposition $sharedJar $rootA $rootB) -eq 'foreign') 'A session started elsewhere with this root''s jar is never owned'
Assert-Owned ((Get-KolDailyProcessDisposition $sharedJar $rootA $rootA) -eq 'owned') 'The same jar started in this root is owned'
Assert-Owned ((Get-KolDailyProcessDisposition $sharedJar $rootA '') -eq 'unknown') 'An unreadable working directory never falls back to the jar folder'
$otherJar = 'java -DuseCWDasROOT=true -jar "' + (Join-Path $rootB 'KoLmafia-29546.jar') + '"'
Assert-Owned ((Get-KolDailyProcessDisposition $otherJar $rootA $rootA) -eq 'owned') 'Another root''s jar started in this root is this root''s'
Assert-Owned ((Get-KolDailyProcessDisposition ('java -DuseCWDasROOT=false -jar "' + (Join-Path $rootA 'KoLmafia-1.jar') + '"') $rootA $rootB) -eq 'owned') 'Without the flag an absolute jar''s folder is the root'
Assert-Owned ((Get-KolDailyProcessDisposition ('java -DuseCWDasROOT=true -DuseCWDasROOT=false -jar "' + (Join-Path $rootA 'KoLmafia-1.jar') + '"') $rootA $rootB) -eq 'owned') 'The last -D of a name wins, as in Java'
# The runner's own launch line: tag plus flag.
$runnerLine = 'java -DuseCWDasROOT=true -Dcodex.kol.root="' + $rootA + '" --enable-native-access=ALL-UNNAMED -jar "' + (Join-Path $rootA 'KoLmafia-29546.jar') + '" --CLI zz_daily_main.txt'
Assert-Owned (Test-KolDailyNeedsWorkingDirectory $runnerLine) 'The runner''s own line is checked against its working directory'
Assert-Owned ((Get-KolDailyProcessDisposition $runnerLine $rootA $rootA) -eq 'owned') 'A runner session in this root is owned'
Assert-Owned ((Get-KolDailyProcessDisposition $runnerLine $rootA '') -eq 'owned') 'A runner session whose working directory cannot be read falls back to its tag'
Assert-Owned ((Get-KolDailyProcessDisposition $runnerLine $rootA $rootB) -eq 'unknown') 'A tag that disagrees with the working directory is unknown'
# Only the -jar target counts (#401 P2).
Assert-Owned ((Get-KolDailyProcessDisposition 'java -jar updater.jar KoLmafia-29546.jar' $rootA $rootA) -eq 'unrelated') 'A KoLmafia jar passed as an argument to another jar is unrelated'
Assert-Owned ((Get-KolDailyProcessDisposition ('java -jar "' + (Join-Path $rootA 'updater.jar') + '" "' + (Join-Path $rootA 'KoLmafia-29546.jar') + '"') $rootA) -eq 'unrelated') 'An absolute updater jar in this root is unrelated'
Assert-Owned ((Get-KolDailyProcessDisposition ('java -jar "' + (Join-Path $rootA 'KoLmafia-tools\helper.jar') + '"') $rootA) -eq 'unrelated') 'A KoLmafia-named folder does not make a jar KoLmafia'
Assert-Owned (-not (Test-KolDailyNeedsWorkingDirectory 'java -DuseCWDasROOT=true -jar updater.jar KoLmafia-29546.jar')) 'An unrelated jar needs no working directory'
Assert-Owned ((Get-KolDailyProcessDisposition ('java -cp "' + (Join-Path $rootA 'KoLmafia-29546.jar') + '" net.sourceforge.kolmafia.KoLmafia') $rootA $rootA) -eq 'unknown') 'A KoLmafia jar run without -jar is unknown'
# The command line is split as Windows splits it (second pre-review P1).
$split = ConvertFrom-KolDailyCommandLine '"C:\Program Files\java.exe" -DuseCWDasROOT="true" a\\"b c" "d\"e" C:\path\ "x""y" "" end'
Assert-Owned ($split.Count -eq 8 -and $split[0] -eq 'C:\Program Files\java.exe' -and $split[1] -eq '-DuseCWDasROOT=true' -and $split[2] -eq 'a\b c' -and $split[3] -eq 'd"e' -and $split[4] -eq 'C:\path\' -and $split[5] -eq 'x"y' -and $split[6] -eq '' -and $split[7] -eq 'end') "Windows argument splitting: quotes, backslashes, empty arguments ($($split -join '|'))"
$quotedFlag = 'java -DuseCWDasROOT="true" -jar "' + (Join-Path $rootA 'KoLmafia-29546.jar') + '"'
Assert-Owned ((Get-KolDailyProcessDisposition $quotedFlag $rootA $rootB) -eq 'foreign') 'A quoted -DuseCWDasROOT="true" still places the session by its working directory'
Assert-Owned ((Get-KolDailyProcessDisposition $quotedFlag $rootA '') -eq 'unknown' -and (Test-KolDailyNeedsWorkingDirectory $quotedFlag)) 'and needs that directory'
$wholeQuoted = 'java "-DuseCWDasROOT=true" -jar "' + (Join-Path $rootA 'KoLmafia-29546.jar') + '"'
Assert-Owned ((Get-KolDailyProcessDisposition $wholeQuoted $rootA $rootB) -eq 'foreign') 'A fully quoted flag counts too'
$flagAfterJar = 'java -jar "' + (Join-Path $rootA 'KoLmafia-29546.jar') + '" -DuseCWDasROOT=true "-Dcodex.kol.root=' + $rootB + '"'
Assert-Owned ((Get-KolDailyProcessDisposition $flagAfterJar $rootA $rootB) -eq 'owned' -and -not (Test-KolDailyNeedsWorkingDirectory $flagAfterJar)) 'A -D after the jar is the program''s argument, not a JVM property'
Assert-Owned ((Get-KolDailyProcessDisposition 'java -DuseCWDasROOT=TRUE -jar KoLmafia.jar' $rootA $rootB) -eq 'foreign') 'The flag''s value ignores case, as Boolean.parseBoolean does'
Assert-Owned ((Get-KolDailyProcessDisposition ('java -DUSECWDASROOT=true -jar "' + (Join-Path $rootA 'KoLmafia-1.jar') + '"') $rootA $rootB) -eq 'owned') 'The property name is case-sensitive, as in Java'
Assert-Owned ((Get-KolDailyProcessDisposition ('java -cp lib -DuseCWDasROOT=true -jar "' + (Join-Path $rootA 'KoLmafia-1.jar') + '"') $rootA $rootB) -eq 'foreign') 'An option''s separate value is skipped, the options after it still read'
Assert-Owned ((Get-KolDailyProcessDisposition 'java @kolmafia.args -jar KoLmafia.jar' $rootA $rootA) -eq 'unknown') 'An argument file hides options: unknown'
# Argument files and inline module launches (third pre-review P2).
$cpArgFile = 'java -cp @options.txt -jar "' + (Join-Path $rootA 'KoLmafia.jar') + '"'
Assert-Owned ((Get-KolDailyProcessDisposition $cpArgFile $rootA $rootB) -eq 'unknown' -and -not (Test-KolDailyNeedsWorkingDirectory $cpArgFile)) 'An argument file as an option operand is unknown'
Assert-Owned ((Get-KolDailyProcessDisposition 'java @daily.args' $rootA $rootA) -eq 'unknown' -and (Test-KolDailyCandidateCommandLine 'java @daily.args')) 'A launch made only of an argument file is looked at and unknown'
Assert-Owned ((Get-KolDailyProcessDisposition ('java -jar "' + (Join-Path $rootA 'KoLmafia.jar') + '" @notes.txt') $rootA) -eq 'owned') 'An @ argument after the jar is the program''s'
Assert-Owned ((Get-KolDailyProcessDisposition 'java -jar tool.jar --mail @team' $rootA) -eq 'unrelated') 'An unrelated jar with an @ argument stays unrelated'
$inlineModule = 'java --module=com.example.updater/Main -jar "' + (Join-Path $rootA 'KoLmafia.jar') + '"'
Assert-Owned ((Get-KolDailyProcessDisposition $inlineModule $rootA $rootA) -eq 'unknown') 'An inline --module= launch is a module launch, never its arguments'' -jar'
Assert-Owned ((Get-KolDailyProcessDisposition 'java --module=com.example.updater/Main --dir C:\tools' $rootA $rootA) -eq 'unrelated') 'A module launch that names no KoLmafia is unrelated'
# A module operand that is an argument file, and an @ token behind an empty quoted prefix (fourth pre-review P2).
foreach ($opaque in 'java --module-path C:\apps -m @main.args', 'java --module @main.args', 'java ""@daily.args') {
 Assert-Owned ((Test-KolDailyCandidateCommandLine $opaque) -and (Get-KolDailyProcessDisposition $opaque $rootA $rootA) -eq 'unknown') "An argument file hidden in '$opaque' is unknown"
}
Assert-Owned (-not (Test-KolDailyCandidateCommandLine 'java -jar C:\tools\mailer.jar user@example.com')) 'An @ inside an argument is not an argument file'
Assert-Owned (-not (Test-KolDailyCandidateCommandLine 'java -jar mailer.jar "notify @team"')) 'An @ after a space inside a quoted argument is not an argument file'
# Split-review fixes: an unreadable command line, -Duser.dir, partly qualified paths.
foreach ($unreadable in @('', $null, '   ')) {
 Assert-Owned ((Test-KolDailyCandidateCommandLine $unreadable) -and (Get-KolDailyProcessDisposition $unreadable $rootA $rootA) -eq 'unknown') 'A java process whose command line cannot be read is looked at and unknown'
}
$userDir = 'javaw -Duser.dir=' + $rootB + ' -DuseCWDasROOT=true -jar "' + (Join-Path $rootA 'KoLmafia-29546.jar') + '"'
Assert-Owned ((Get-KolDailyProcessDisposition $userDir $rootA $rootA) -eq 'unknown' -and -not (Test-KolDailyNeedsWorkingDirectory $userDir)) 'An explicit -Duser.dir makes the Java working directory unknown, even when Windows reports this root'
Assert-Owned ((Get-KolDailyProcessDisposition ('java -Duser.dir=' + $rootA + ' -jar "' + (Join-Path $rootA 'KoLmafia-1.jar') + '"') $rootA) -eq 'unknown') 'so does -Duser.dir without useCWDasROOT'
$rootRelative = 'java -jar "' + $rootA.Substring(2) + '\KoLmafia-1.jar"'
$driveRelative = 'java -jar "' + $rootA.Substring(0, 2) + 'mafia\KoLmafia-1.jar"'
$driveBare = 'java -jar "' + $rootA.Substring(0, 2) + 'KoLmafia-1.jar"'
foreach ($partial in $rootRelative, $driveRelative, $driveBare) {
 Assert-Owned ((Get-KolDailyProcessDisposition $partial $rootA $rootA) -eq 'unknown') "A partly qualified jar path is unknown: $partial"
}
Assert-Owned ((Get-KolDailyProcessLabel 'java.exe' 9 $driveBare) -eq 'pid 9 java.exe KoLmafia-1.jar') 'A drive-relative bare jar is still labelled by its file name only'
Assert-Owned ((Get-KolDailyProcessDisposition ('java -Dcodex.kol.root=' + $rootA.Substring(2) + ' -jar KoLmafia-1.jar') $rootA $rootA) -eq 'unknown') 'A partly qualified root tag is unknown'
Assert-Owned ((Get-KolDailyProcessDisposition ('java -jar "' + (Join-Path $rootA 'KoLmafia-1.jar') + '"') $rootA) -eq 'owned') 'A fully qualified jar path still places the process'
# Whatever decides the root, a partly qualified or network jar is unknown (second split review P2, #405 P2).
foreach ($decider in ('-Dcodex.kol.root=' + $rootA), '-DuseCWDasROOT=true') {
 foreach ($jarPath in ($rootA.Substring(2) + '\KoLmafia-1.jar'), ($rootA.Substring(0, 2) + 'mafia\KoLmafia-1.jar'), ($rootA.Substring(0, 2) + 'KoLmafia-1.jar'), '\\server\share\MAFIA~1\KoLmafia-1.jar') {
  $line = 'java ' + $decider + ' -jar "' + $jarPath + '"'
  Assert-Owned ((Get-KolDailyProcessDisposition $line $rootA $rootA) -eq 'unknown') "A jar at $jarPath is unknown even with $decider"
 }
}
Assert-Owned ((Get-KolDailyProcessDisposition 'java -jar \\server\share\MAFIA~1\KoLmafia-1.jar' $rootA $rootA) -eq 'unknown') 'A jar on a share is unknown before any path call'
Assert-Owned ((Test-KolDailyFullyQualifiedPath 'C:\x') -and (Test-KolDailyFullyQualifiedPath 'd:/x') -and (Test-KolDailyFullyQualifiedPath '\\srv\s') -and -not (Test-KolDailyFullyQualifiedPath '\x') -and -not (Test-KolDailyFullyQualifiedPath 'D:x') -and -not (Test-KolDailyFullyQualifiedPath 'x')) 'Fully qualified means a drive path or a UNC path'
Assert-Owned ((Get-KolDailyProcessDisposition 'java -m example/Main @team' $rootA $rootA) -eq 'unrelated') 'An @ argument after a module entry point is the program''s'
# A jar name with spaces (a duplicate download) is still KoLmafia (second pre-review P2).
$spacedJar = 'javaw -DuseCWDasROOT=true -jar "KoLmafia-29546 (1).jar"'
Assert-Owned ((Get-KolDailyProcessDisposition $spacedJar $rootA $rootA) -eq 'owned' -and (Get-KolDailyProcessDisposition $spacedJar $rootA $rootB) -eq 'foreign') 'A duplicate-download jar name is placed like any KoLmafia jar'
Assert-Owned ((Get-KolDailyProcessDisposition ('java -jar "' + (Join-Path $rootA 'KoLmafia-29546 (1).jar') + '"') $rootA) -eq 'owned') 'An absolute jar name with spaces in this root is owned'
Assert-Owned ((Get-KolDailyProcessLabel 'javaw.exe' 7 $spacedJar) -eq 'pid 7 javaw.exe KoLmafia-29546 (1).jar') 'The label names a jar with spaces by its file name only'
# Network paths are refused before any lookup (pre-review P2, #405 P3).
Assert-Owned (Test-KolDailyNetworkPath '\\server\share\mafia') 'A UNC path is a network path'
Assert-Owned (Test-KolDailyNetworkPath ' \\server\share\mafia') 'Leading whitespace does not bypass the network path guard'
Assert-Owned (Test-KolDailyNetworkPath '\\?\UNC\server\share') 'A long UNC path is a network path'
Assert-Owned (Test-KolDailyNetworkPath 'UNC\server\share') 'A raw link target to a share is a network path'
Assert-Owned (-not (Test-KolDailyNetworkPath $rootA)) 'A local fixture path is not a network path'
Assert-Owned ((Get-KolDailyProcessDisposition 'java "-Dcodex.kol.root=\\server\share\mafia" -jar KoLmafia.jar' $rootA) -eq 'unknown') 'A root on a share is unknown, never looked up'
Assert-Owned ((Get-KolDailyProcessDisposition $guiCommand $rootA '\\server\share\mafia\') -eq 'unknown') 'A working directory on a share is unknown, never looked up'
$threw = $false; try { Resolve-KolDailyCanonicalPath '\\server\share\mafia' | Out-Null } catch { $threw = $true }
Assert-Owned $threw 'The resolver refuses a network path'
$threw = $false; try { Resolve-KolDailyCanonicalPath ' \\server\share\mafia' | Out-Null } catch { $threw = $true }
Assert-Owned $threw 'The resolver refuses a network path with leading whitespace'
$labelled = Get-KolDailyProcessLabel 'javaw.exe' 42 ($guiCommand + ' "-Dsecret.token=hunter2"')
Assert-Owned ($labelled -eq 'pid 42 javaw.exe KoLmafia-29513.jar' -and $labelled -notmatch 'hunter2') 'Process labels carry pid, name and jar only'

# The working directory of a real process, read from its PEB.
$cwdChild = Microsoft.PowerShell.Management\Start-Process -FilePath powershell.exe -ArgumentList '-NoProfile', '-Command', 'Start-Sleep 20' -WorkingDirectory $rootA -WindowStyle Hidden -PassThru
try {
 $cwdRead = ''
 for ($try = 0; $try -lt 20 -and -not $cwdRead; $try++) { Start-Sleep -Milliseconds 250; $cwdRead = & $realProcessCwd $cwdChild.Id }
 Assert-Owned ((Test-KolDailySamePath $cwdRead $rootA)) "A real process's working directory is read ($cwdRead)"
} finally { Microsoft.PowerShell.Management\Stop-Process -Id $cwdChild.Id -Force -ErrorAction SilentlyContinue }
Assert-Owned ((& $realProcessCwd 2147483640) -eq '') 'A missing process gives no working directory'

# Stop-Mafia against fake processes: this root's GUI is closed, the same GUI
# line in another root and other roots' test runs are not.
$script:fakeProcesses=@([pscustomobject]@{ProcessId=9101;Name='java.exe';CommandLine=$foreignCommand},
 [pscustomobject]@{ProcessId=9102;Name='javaw.exe';CommandLine=$guiCommand},
 [pscustomobject]@{ProcessId=9104;Name='javaw.exe';CommandLine=$guiCommand},
 [pscustomobject]@{ProcessId=9103;Name='java.exe';CommandLine=$headlessTest},
 [pscustomobject]@{ProcessId=9105;Name='javaw.exe';CommandLine=$spacedJar},
 [pscustomobject]@{ProcessId=9106;Name='java.exe';CommandLine=$quotedFlag},
 [pscustomobject]@{ProcessId=9107;Name='java.exe';CommandLine='java -jar C:\tools\other.jar'})
$script:fakeCwd=@{9102=$rootA; 9104=$rootB; 9103=$rootB; 9105=$rootA; 9106=$rootB}
function Get-KolDailyProcessWorkingDirectory { param([int] $ProcessId) if ($script:fakeCwd.ContainsKey($ProcessId)) { $script:fakeCwd[$ProcessId] } else { '' } }
$script:lookedUp=@(); $script:stopped=@(); $script:logged=@()
function Write-Log { param($msg,$level) $script:logged += $msg }
Stop-Mafia
Assert-Owned (($script:lookedUp | Sort-Object) -join ',' -eq '9102,9105') "Stop-Mafia closes this root's GUI and its duplicate-download jar only, not the same GUI in another root, other roots' runs or another worktree's session on this root's jar ($($script:lookedUp -join ','))"
Assert-Owned (-not ($script:logged -match 'useCWDasROOT|temurin')) 'Stop-Mafia never logs a command line'
$script:fakeCwd=@{9102=$rootA; 9103=$rootB; 9105=$rootA; 9106=$rootB}
$script:lookedUp=@(); $refused=$false
try { Stop-Mafia } catch { $refused=$true }
Assert-Owned ($refused -and $script:lookedUp.Count -eq 0) 'A GUI whose working directory cannot be read stops the run and closes nothing'
$script:fakeCwd=@{9102=$rootA; 9104=$rootB; 9103=$rootB; 9105=$rootA; 9106=$rootB}
$NoLogin = $true; $script:lookedUp=@(); $refused=$false
try { Stop-Mafia } catch { $refused=$true }
Assert-Owned ($refused -and $script:lookedUp.Count -eq 0) 'NoLogin refuses to start beside this root''s GUI and closes nothing'
$NoLogin = $false
# An argument-file launch, even one naming no KoLmafia, stops the run and closes nothing.
$script:fakeProcesses += [pscustomobject]@{ProcessId=9108;Name='java.exe';CommandLine='java @daily.args'}
$script:lookedUp=@(); $refused=$false; $script:refusal=''
try { Stop-Mafia } catch { $refused=$true; $script:refusal = "$_" }
Assert-Owned ($refused -and $script:lookedUp.Count -eq 0 -and $script:refusal -match 'pid 9108') "An argument-file launch stops the run before anything is closed ($($script:refusal))"
$script:fakeProcesses = @($script:fakeProcesses | Where-Object { $_.ProcessId -ne 9108 })
$script:fakeProcesses += [pscustomobject]@{ProcessId=9109;Name='java.exe';CommandLine=$cpArgFile}
$script:lookedUp=@(); $refused=$false
try { Stop-Mafia } catch { $refused=$true }
Assert-Owned ($refused -and $script:lookedUp.Count -eq 0) 'So does a -cp @file launch of this root''s jar'
$script:fakeProcesses = @($script:fakeProcesses | Where-Object { $_.ProcessId -ne 9109 })
foreach ($opaque in 'java --module-path C:\apps -m @main.args', 'java ""@daily.args') {
 $script:fakeProcesses += [pscustomobject]@{ProcessId=9110;Name='java.exe';CommandLine=$opaque}
 $script:lookedUp=@(); $refused=$false
 try { Stop-Mafia } catch { $refused=$true }
 Assert-Owned ($refused -and $script:lookedUp.Count -eq 0) "Stop-Mafia refuses to start beside '$opaque' and closes nothing"
 $script:fakeProcesses = @($script:fakeProcesses | Where-Object { $_.ProcessId -ne 9110 })
}
function Write-Log { param($msg,$level) }

# An absolute jar through a junction is this root's (C:\Users\sacha\Projects is D:\Projects).
$junction = Join-Path $fixtureBase 'via'
$null = New-Item -ItemType Junction -Path $junction -Target $fixtureBase
try {
 Assert-Owned ((Get-KolDailyProcessDisposition ('java -jar "' + (Join-Path $junction 'a\KoLmafia-29462.jar') + '"') $rootA) -eq 'owned') 'A jar path through a junction identifies its canonical root'
} finally { cmd /c rmdir "$junction" | Out-Null }

# Exercise actual CLI argument construction against a fake launcher as well.
$invokeAst=$runnerAst.Find({param($node) $node -is [Management.Automation.Language.FunctionDefinitionAst] -and $node.Name -eq 'Invoke-MafiaCli'}, $true)
Invoke-Expression $invokeAst.Extent.Text
$MafiaRoot=$spaceRoot; $logDir=Join-Path $fixtureBase 'launch-logs'; $stamp='fixture';$IdleMinutes=1
$null=New-Item -ItemType Directory -Force -Path $logDir,(Join-Path $MafiaRoot 'scripts')
function Get-NewestJar { return [pscustomobject]@{Name='KoLmafia-29462.jar'} }
function Get-JavaExe { return 'fixture-java.exe' }
function Start-Process {
 param($FilePath,$WorkingDirectory,$WindowStyle,[switch]$PassThru,$ArgumentList,$RedirectStandardInput,$RedirectStandardOutput,$RedirectStandardError)
 $script:launchArguments=$ArgumentList; $script:launchStyle=$WindowStyle
 Set-Content $RedirectStandardOutput 'fixture CLI output'; Set-Content $RedirectStandardError ''
 $fixtureProcess=[pscustomobject]@{Handle=0;ExitCode=0}
 $fixtureProcess | Add-Member ScriptMethod WaitForExit {param($milliseconds) return $true}
 return $fixtureProcess
}
$fixtureResult=Invoke-MafiaCli 'fixture' @('fixture command') 1
Assert-Owned ($script:launchArguments -contains ('-Dcodex.kol.root="' + [IO.Path]::GetFullPath($spaceRoot) + '"')) 'Launch tags the exact root, including spaces'
Assert-Owned ($script:launchArguments -contains ('"' + (Join-Path $spaceRoot 'KoLmafia-29462.jar') + '"')) 'Launch uses a quoted absolute jar path'
Assert-Owned ($script:launchStyle -eq 'Hidden') 'Background CLI launches without a visible console'
Assert-Owned ($fixtureResult.ExitCode -eq 0 -and $fixtureResult.Text -match 'fixture CLI output') 'CLI output and successful exit are preserved'

Write-Output "PASS kol-daily-ownership: $script:ownershipChecks checks; only a test child process is started, read and stopped"
