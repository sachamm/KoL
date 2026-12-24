# Logged-out preflight before any login (Crimbo 2026 plan 1.1, issue #391).
#
# On 2026-12-21 KoLmafia refused to create data/smm-daily-...-20261221-...txt
# as "not within KoLmafia's directories": the runner launched it from
# C:\Users\sacha\Projects\..., a junction to D:\Projects, and KoLmafia's
# containment check compares a new file's plain path with its canonical root.
# The runner therefore launches KoLmafia from the canonical root, and before
# login checks that KoLmafia's "Local Directory" is that root and that a new
# file in data/ can be created, read back and deleted.
#
# That night KoLmafia still printed "Local Directory is D:\Projects\..." (it
# resolves its own root) while refusing the file, so the root comparison alone
# would have passed: the write probe is the decisive check.

# UNC paths (\\server\share, \\?\..., \\.\...) and mapped network drives. Paths
# taken from other processes' command lines are checked before any lookup, so
# classifying a process never contacts a share (pre-review P2).
function Test-KolDailyNetworkPath([string] $Path) {
 if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
 $trimmed = $Path.TrimStart()
 if ($trimmed -match '^[\\/]{2}' -or $trimmed -match '^(?i)UNC\\') { return $true }
 if ($trimmed -match '^([A-Za-z]):') {
  try { return ([IO.DriveInfo]::new($Matches[1])).DriveType -eq [IO.DriveType]::Network } catch { return $true }
 }
 return $false
}

# Resolve a symlink/junction target relative to its link's parent ($Current) and
# volume root ($Root): a relative target at a drive root ('D:') combines against
# 'D:\', and a root-relative target ('\Projects\...') stays on $Root's drive.
function Resolve-KolDailyLinkTarget([string] $Root, [string] $Current, [string] $Target) {
 if ($Target -match '^[\\/](?![\\/])') { return $Root.TrimEnd('\', '/') + $Target }
 if (-not [IO.Path]::IsPathRooted($Target)) {
  $base = if ($Current -match '^[A-Za-z]:$') { $Current + '\' } else { $Current }
  return [IO.Path]::Combine($base, $Target)
 }
 return $Target
}

# The path with every junction and symbolic link resolved, segment by segment.
# A missing tail is kept as given; casing is the file system's for existing parts.
function Resolve-KolDailyCanonicalPath {
 param([Parameter(Mandatory)][string] $Path)
 if (Test-KolDailyNetworkPath $Path) { throw "Refusing network path $Path" }
 $full = [IO.Path]::GetFullPath($Path).TrimEnd('\', '/')
 for ($guard = 0; $guard -lt 32; $guard++) {
  if (Test-KolDailyNetworkPath $full) { throw "Refusing network path $full" }
  $root = [IO.Path]::GetPathRoot($full)
  # -split, not .Split(string[], options): PowerShell 7 binds that call to another
  # overload and does not split at all (CI on #401).
  $parts = @($full.Substring($root.Length) -split '[\\/]' | Where-Object { $_ })
  $current = $root.TrimEnd('\', '/')
  $relinked = $false
  for ($i = 0; $i -lt $parts.Count; $i++) {
   $next = $current + '\' + $parts[$i]
   $item = Get-Item -LiteralPath $next -Force -ErrorAction SilentlyContinue
   if (-not $item) {
    # Does not exist (yet): keep the rest as given.
    return (@($current) + $parts[$i..($parts.Count - 1)]) -join '\'
   }
   if ($item.LinkType -in 'Junction', 'SymbolicLink' -and @($item.Target).Count -gt 0) {
    $target = [string](@($item.Target)[0])
    if ($target.StartsWith('\??\')) { $target = $target.Substring(4) }
    if (Test-KolDailyNetworkPath $target) { throw "Refusing network link target $target" }
    $target = Resolve-KolDailyLinkTarget $root $current $target
    $rest = if ($i + 1 -lt $parts.Count) { $parts[($i + 1)..($parts.Count - 1)] -join '\' } else { '' }
    $full = [IO.Path]::GetFullPath($(if ($rest) { [IO.Path]::Combine($target, $rest) } else { $target })).TrimEnd('\', '/')
    $relinked = $true
    break
   }
   $current = $current + '\' + $item.Name
  }
  if (-not $relinked) { return $(if ($current -match '^[A-Za-z]:$') { $current + '\' } else { $current }) }
 }
 throw "Too many links while resolving $Path"
}

function Test-KolDailySamePath([string] $A, [string] $B) {
 if ([string]::IsNullOrWhiteSpace($A) -or [string]::IsNullOrWhiteSpace($B)) { return $false }
 [StringComparer]::OrdinalIgnoreCase.Equals($A.Trim().TrimEnd('\', '/'), $B.Trim().TrimEnd('\', '/'))
}

# KoLmafia prints "Local Directory is <root>" at every start.
function Get-KolDailyLocalDirectory([AllowEmptyString()][string] $Text) {
 $m = [regex]::Match([string]$Text, '(?m)^\s*Local Directory is (.+?)\s*$')
 if ($m.Success) { return $m.Groups[1].Value }
 return ''
}

function New-KolDailyPreflightProbeName([ValidatePattern('^[a-f0-9]{32}$')][string] $RunId) {
 'smm-preflight-' + $RunId + '.txt'
}

# gCLI lines for the logged-out probe: write a new file in data/ with
# map_to_file, read it back with file_to_map and say which.
function New-KolDailyPreflightCommands([ValidatePattern('^smm-preflight-[a-f0-9]{32}\.txt$')][string] $ProbeName, [ValidatePattern('^[a-f0-9]{32}$')][string] $Token) {
 @(
  ('ash string [int] probe; probe[0] = "' + $Token + '"; if (!map_to_file(probe, "' + $ProbeName + '")) print("SMM_DAILY_PREFLIGHT WRITE_FAILED ' + $ProbeName + '"); else { string [int] back; file_to_map("' + $ProbeName + '", back); if (back[0] == "' + $Token + '") print("SMM_DAILY_PREFLIGHT WRITE_OK ' + $ProbeName + '"); else print("SMM_DAILY_PREFLIGHT READBACK_FAILED ' + $ProbeName + '"); }')
 )
}

# '' when the root and the probe are good, else the named reason no login is authorized.
function Get-KolDailyPreflightProblem {
 param($Result, [string] $CanonicalRoot, [string] $ProbeName, [bool] $ProbeFileFound, [bool] $ProbeDeleted = $true)
 if ($null -eq $Result) { return 'SMM_DAILY_PREFLIGHT FAILED: no preflight output; no login is authorized.' }
 if ($Result.TimedOut -or $Result.ExitCode -ne 0) { return 'SMM_DAILY_PREFLIGHT FAILED: the logged-out preflight did not finish; no login is authorized.' }
 $text = [string]$Result.Text
 $local = Get-KolDailyLocalDirectory $text
 if (-not $local) { return "SMM_DAILY_PREFLIGHT FAILED: KoLmafia did not print its Local Directory; no login is authorized." }
 if (-not (Test-KolDailySamePath $local $CanonicalRoot)) {
  return "SMM_DAILY_PREFLIGHT ROOT_MISMATCH: KoLmafia's Local Directory is $local but the canonical root is $CanonicalRoot; launch KoLmafia from $CanonicalRoot. No login is authorized."
 }
 $refused = [regex]::Match($text, '(?m)^.*not within KoLmafia''s directories.*$')
 $why = if ($refused.Success) { " (KoLmafia: $($refused.Value.Trim()))" } else { '' }
 if ($text -match ('(?m)^\s*>?\s*SMM_DAILY_PREFLIGHT READBACK_FAILED ' + [regex]::Escape($ProbeName))) {
  return "SMM_DAILY_PREFLIGHT READBACK_FAILED: data\$ProbeName was written but read back differently; no login is authorized."
 }
 if ($text -notmatch ('(?m)^\s*>?\s*SMM_DAILY_PREFLIGHT WRITE_OK ' + [regex]::Escape($ProbeName) + '\s*$')) {
  return "SMM_DAILY_PREFLIGHT WRITE_FAILED: KoLmafia could not create data\$ProbeName under $CanonicalRoot$why; no login is authorized."
 }
 if (-not $ProbeFileFound) {
  return "SMM_DAILY_PREFLIGHT PROBE_MISSING: KoLmafia reported writing data\$ProbeName but it is not in $CanonicalRoot\data; no login is authorized."
 }
 if (-not $ProbeDeleted) {
  return "SMM_DAILY_PREFLIGHT CLEANUP_FAILED: data\$ProbeName was written and read back but could not be deleted from $CanonicalRoot\data; no login is authorized."
 }
 return ''
}

# Runs a program to its end or to a time limit, with stdin at end-of-file and
# stdout and stderr captured to files apart (#422). Nothing the program prints
# is an error here: under Windows PowerShell 5.1 `& exe 2>&1` with
# $ErrorActionPreference = 'Stop' turns a single stderr line into a terminating
# error, and has no time limit. A program still running at the limit is stopped.
function Invoke-KolDailyBoundedProcess {
 param([string] $FilePath, [string[]] $ArgumentList, [int] $TimeoutSeconds, [string] $WorkDirectory)
 $base = Join-Path $WorkDirectory ('bounded-' + [guid]::NewGuid().ToString('N'))
 $in = $base + '.in.txt'; $out = $base + '.out.txt'; $err = $base + '.err.txt'
 try {
  [IO.File]::WriteAllText($in, '')
  $p = Start-Process -FilePath $FilePath -ArgumentList $ArgumentList -WindowStyle Hidden -PassThru `
        -RedirectStandardInput $in -RedirectStandardOutput $out -RedirectStandardError $err
  $null = $p.Handle
  $timedOut = -not $p.WaitForExit($TimeoutSeconds * 1000)
  if ($timedOut) {
   Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue
   $null = $p.WaitForExit(30000)
  }
  $read = { param($path) if (Test-Path -LiteralPath $path) { [string](Get-Content -LiteralPath $path -Raw) } else { '' } }
  [pscustomobject]@{ TimedOut = $timedOut; ExitCode = $(if ($timedOut) { $null } else { $p.ExitCode }); Out = (& $read $out); Err = (& $read $err) }
 } finally {
  foreach ($file in $in, $out, $err) { Remove-Item -LiteralPath $file -Force -ErrorAction SilentlyContinue }
 }
}

# The halt line smmDJournalIoAbort prints, with the paths only the runner knows.
function Get-KolDailyHaltIoDetails([AllowEmptyString()][string] $Text, [string] $CanonicalRoot) {
 $details = @()
 $local = Get-KolDailyLocalDirectory $Text
 foreach ($m in [regex]::Matches([string]$Text, '(?m)^\s*>?\s*SMM_DAILY_HALT_IO file=(data/[^\s]+)')) {
  $file = $m.Groups[1].Value
  $details += ("SMM_DAILY_HALT_IO: KoLmafia could not write $file; canonical path " + [IO.Path]::Combine($CanonicalRoot, ($file -replace '/', '\')) + "; KoLmafia's Local Directory " + $(if ($local) { $local } else { 'not printed' }))
 }
 $details
}
