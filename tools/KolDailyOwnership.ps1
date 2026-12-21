# Exclusive local runner ownership; acquiring a lease never logs into KoL.
. (Join-Path $PSScriptRoot 'KolDailyPreflight.ps1')
function Get-KolDailyLockKey([string] $Value) {
 $dailyBytes = [Text.Encoding]::UTF8.GetBytes($Value.Trim().Normalize().ToLowerInvariant())
 $dailySha = [Security.Cryptography.SHA256]::Create()
 try { return ([BitConverter]::ToString($dailySha.ComputeHash($dailyBytes))).Replace('-', '').ToLowerInvariant() }
 finally { $dailySha.Dispose() }
}
function Open-KolDailyLease([string] $Path, [hashtable] $Owner) {
 $dailyStream = $null
 try {
  $dailyStream = [IO.File]::Open($Path, [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
  $dailyReader = [IO.StreamReader]::new($dailyStream, [Text.Encoding]::UTF8, $true, 1024, $true)
  try { $dailyPrior = $dailyReader.ReadToEnd().Trim() } finally { $dailyReader.Dispose() }
  # An older runner used a plain PID without holding a file handle.
  $dailyPriorPid = 0
  if ([int]::TryParse($dailyPrior, [ref]$dailyPriorPid) -and $dailyPriorPid -gt 0 -and (Get-Process -Id $dailyPriorPid -ErrorAction SilentlyContinue)) {
   throw 'An older runner still owns this root; no process was stopped.'
  }
  $dailyPayload = [Text.Encoding]::UTF8.GetBytes(($Owner | ConvertTo-Json -Compress))
  $dailyStream.SetLength(0); $dailyStream.Position = 0
  $dailyStream.Write($dailyPayload, 0, $dailyPayload.Length); $dailyStream.Flush($true)
  return $dailyStream
 } catch {
  if ($dailyStream) { $dailyStream.Dispose() }
  throw "Cannot acquire exclusive KoL ownership at $Path : $($_.Exception.Message)"
 }
}
function Enter-KolDailyOwnership([string] $MafiaRoot, [string] $Username, [string] $AccountLockRoot) {
 if ([string]::IsNullOrWhiteSpace($Username)) { throw 'An account name is required for ownership.' }
 $dailyRoot = [IO.Path]::GetFullPath($MafiaRoot).TrimEnd([IO.Path]::DirectorySeparatorChar)
 $dailyLogRoot = Join-Path $dailyRoot 'runlogs\daily'
 $null = New-Item -ItemType Directory -Force -Path $dailyLogRoot, $AccountLockRoot
 $dailyOwner = @{ pid=$PID; account=$Username; root=$dailyRoot; acquired=[DateTime]::UtcNow.ToString('o') }
 $dailyRootLease = $null; $dailyAccountLease = $null
 try {
  $dailyRootLease = Open-KolDailyLease (Join-Path $dailyLogRoot 'runner.lock') $dailyOwner
  $dailyAccountLease = Open-KolDailyLease (Join-Path $AccountLockRoot ((Get-KolDailyLockKey $Username) + '.lock')) $dailyOwner
  return [pscustomobject]@{ Root=$dailyRootLease; Account=$dailyAccountLease }
 } catch {
  if ($dailyAccountLease) { $dailyAccountLease.Dispose() }
  if ($dailyRootLease) { $dailyRootLease.Dispose() }
  throw
 }
}
function Exit-KolDailyOwnership($Lease) {
 if ($Lease) {
  if ($Lease.Account) { $Lease.Account.Dispose() }
  if ($Lease.Root) { $Lease.Root.Dispose() }
 }
}
function Get-KolDailyProcessDisposition([string] $CommandLine, [string] $MafiaRoot) {
 if ($CommandLine -notmatch '(?i)KoLmafia[^\s"/\\]*\.jar') { return 'unrelated' }
 $dailyTagPatterns = @('(?:^|\s)"-Dcodex\.kol\.root=([^"]+)"', '(?:^|\s)-Dcodex\.kol\.root="([^"]+)"', '(?:^|\s)-Dcodex\.kol\.root=([^\s"]+)')
 $dailyPath = $null
 foreach ($dailyPattern in $dailyTagPatterns) { if ($CommandLine -match $dailyPattern) { $dailyPath=$Matches[1]; break } }
 if (-not $dailyPath -and $CommandLine -match '(?:^|\s)-jar\s+(?:"([^"]+)"|([^\s"]+))') {
  $dailyJar = if ($Matches[1]) { $Matches[1] } else { $Matches[2] }
  if ([IO.Path]::IsPathRooted($dailyJar)) { $dailyPath = [IO.Path]::GetDirectoryName($dailyJar) }
 }
 if (-not $dailyPath) { return 'unknown' }
 try {
  # Compared with every junction resolved: C:\Users\sacha\Projects is D:\Projects.
  $dailyCandidate = (Resolve-KolDailyCanonicalPath $dailyPath).TrimEnd([IO.Path]::DirectorySeparatorChar)
  $dailyExpected = (Resolve-KolDailyCanonicalPath $MafiaRoot).TrimEnd([IO.Path]::DirectorySeparatorChar)
  if ([StringComparer]::OrdinalIgnoreCase.Equals($dailyCandidate, $dailyExpected)) { return 'owned' }
  return 'foreign'
 } catch { return 'unknown' }
}

# Sacha's GUI starts as `javaw -DuseCWDasROOT=true -jar "KoLmafia-NNNNN.jar"`: a
# relative jar names no root, so the classifier says 'unknown' (the runner refused
# to start beside it on 2026-11-28 and 11-29). It is this root's GUI when it is a
# window process (javaw, no --CLI, not headless) run by a Java under the runtime
# tools folder beside this root. Headless or CLI processes with no root, such as
# other worktrees' test runs, are never taken for it.
function Test-KolDailyRootGui([string] $CommandLine, [string] $MafiaRoot) {
 if ((Get-KolDailyProcessDisposition $CommandLine $MafiaRoot) -ne 'unknown') { return $false }
 if ($CommandLine -match '(?i)(?:^|\s)--CLI(?:\s|$)|java\.awt\.headless=true|-Dcodex\.kol\.root') { return $false }
 if ($CommandLine -notmatch '^\s*(?:"([^"]+)"|(\S+))') { return $false }
 $guiExe = if ($Matches[1]) { $Matches[1] } else { $Matches[2] }
 if (-not [IO.Path]::IsPathRooted($guiExe) -or [IO.Path]::GetFileName($guiExe) -ine 'javaw.exe') { return $false }
 try {
  $guiTools = [IO.Path]::Combine((Split-Path (Split-Path (Resolve-KolDailyCanonicalPath $MafiaRoot))), 'tools').TrimEnd('\') + '\'
  return (Resolve-KolDailyCanonicalPath $guiExe).StartsWith($guiTools, [StringComparison]::OrdinalIgnoreCase)
 } catch { return $false }
}

# What a log may say about a process: never its full command line.
function Get-KolDailyProcessLabel([string] $Name, [int] $ProcessId, [string] $CommandLine) {
 $labelJar = [regex]::Match([string]$CommandLine, '(?i)KoLmafia[^\s"/\\]*\.jar').Value
 "pid $ProcessId $Name $(if ($labelJar) { $labelJar } else { 'no KoLmafia jar' })"
}
