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
# A process's root, in order:
# - With -DuseCWDasROOT=true KoLmafia's root is its working directory, whatever
#   jar it runs, so the working directory decides even for an absolute jar (a
#   test run from another worktree can share this root's jar). The runner's own
#   -Dcodex.kol.root tag stands in only when that directory cannot be read, and
#   a tag that disagrees with a readable working directory leaves it unknown.
# - Otherwise the tag, then an absolute jar's folder, then a relative jar placed
#   by the working directory (Sacha's GUI: `javaw -DuseCWDasROOT=true -jar
#   "KoLmafia-NNNNN.jar"`). Pass the working directory as -WorkingDirectory.
# The command line is split as Windows splits it, and only the JVM options
# before the launch target count: a -D after the jar is the program's argument.
# Only a -jar target named KoLmafia*.jar counts (`java -jar updater.jar
# KoLmafia-29546.jar` is unrelated; `KoLmafia-29546 (1).jar` counts). A launch
# this cannot read is unknown, and an unknown process stops the run: an
# @argument file anywhere before the target (it can hide -D options or the jar,
# so such a java process is looked at even when it names no KoLmafia jar), or a
# class or module launch that names KoLmafia.

# Windows argument splitting, as the C runtime and the java launcher do it:
# 2n backslashes before a quote give n and toggle quoting, 2n+1 give n and a
# literal quote, other backslashes are literal, "" inside quotes is a quote.
function ConvertFrom-KolDailyCommandLine([string] $CommandLine) {
 $splitArgs = [Collections.Generic.List[string]]::new()
 $splitCur = [Text.StringBuilder]::new(); $splitQuoted = $false; $splitHave = $false
 $i = 0; $n = $CommandLine.Length
 while ($i -lt $n) {
  $c = $CommandLine[$i]
  if ($c -eq [char]'\') {
   $slashes = 0
   while ($i -lt $n -and $CommandLine[$i] -eq [char]'\') { $slashes++; $i++ }
   if ($i -lt $n -and $CommandLine[$i] -eq [char]'"') {
    [void]$splitCur.Append([char]'\', [int][math]::Floor($slashes / 2))
    if ($slashes % 2 -eq 1) { [void]$splitCur.Append([char]'"'); $i++ }
   } else { [void]$splitCur.Append([char]'\', $slashes) }
   $splitHave = $true; continue
  }
  if ($c -eq [char]'"') {
   if ($splitQuoted -and $i + 1 -lt $n -and $CommandLine[$i + 1] -eq [char]'"') { [void]$splitCur.Append([char]'"'); $i += 2; continue }
   $splitQuoted = -not $splitQuoted; $splitHave = $true; $i++; continue
  }
  if (-not $splitQuoted -and ($c -eq [char]' ' -or $c -eq [char]"`t")) {
   if ($splitHave) { $splitArgs.Add($splitCur.ToString()); [void]$splitCur.Clear(); $splitHave = $false }
   $i++; continue
  }
  [void]$splitCur.Append($c); $splitHave = $true; $i++
 }
 if ($splitHave) { $splitArgs.Add($splitCur.ToString()) }
 ,$splitArgs.ToArray()
}

# A java process the runner must look at: one that names KoLmafia, or one with
# an @argument file token, which can hide it. Tokens are found as Windows
# splits them (`""@daily.args` is `@daily.args`).
# A command line Windows does not let the runner read (an elevated or another
# user's process) could be a KoLmafia on this root: it is looked at too, and is
# unknown (pre-review P2).
function Test-KolDailyCandidateCommandLine([string] $CommandLine) {
 if ([string]::IsNullOrWhiteSpace($CommandLine)) { return $true }
 if ([string]$CommandLine -match '(?i)KoLmafia') { return $true }
 if ([string]$CommandLine -notmatch '@') { return $false }
 try { $candidateParts = ConvertFrom-KolDailyCommandLine $CommandLine } catch { return $true }
 foreach ($candidatePart in $candidateParts) { if ($candidatePart.StartsWith('@')) { return $true } }
 return $false
}

# A java launch: Jar is the -jar target ('' when the launch is not a readable
# -jar launch), Properties the -D options before it (last one wins; names are
# case-sensitive, as in Java) and Opaque whether an @argument file before the
# target hides part of it.
function Get-KolDailyJavaLaunch([string] $CommandLine) {
 $launchParts = ConvertFrom-KolDailyCommandLine $CommandLine
 $launchProps = [Collections.Generic.Dictionary[string, string]]::new([StringComparer]::Ordinal)
 $launchValueOptions = @('-cp', '-classpath', '--class-path', '-p', '--module-path', '--upgrade-module-path', '--add-modules',
  '--add-reads', '--add-exports', '--add-opens', '--limit-modules', '--patch-module', '--enable-native-access', '--source')
 for ($k = 1; $k -lt $launchParts.Count; $k++) {
  $part = $launchParts[$k]
  # The java launcher expands @files anywhere before the target, an option's
  # operand included (`-cp @options.txt`).
  if ($part.StartsWith('@')) { return [pscustomobject]@{ Jar = ''; Properties = $launchProps; Opaque = $true } }
  if ($part -ceq '-jar') {
   if ($k + 1 -lt $launchParts.Count) {
    $launchJar = $launchParts[$k + 1]
    return [pscustomobject]@{ Jar = $launchJar; Properties = $launchProps; Opaque = $launchJar.StartsWith('@') }
   }
   break
  }
  # A class or module launch has no -jar target (`--module=` is the inline form);
  # a module operand can itself be an argument file (`-m @main.args`).
  if ($part -ceq '-m' -or $part -ceq '--module') {
   $launchOpaque = $k + 1 -lt $launchParts.Count -and $launchParts[$k + 1].StartsWith('@')
   return [pscustomobject]@{ Jar = ''; Properties = $launchProps; Opaque = $launchOpaque }
  }
  if ($part.StartsWith('--module=') -or -not $part.StartsWith('-')) { break }
  if ($launchValueOptions -ccontains $part) {
   if ($k + 1 -lt $launchParts.Count -and $launchParts[$k + 1].StartsWith('@')) { return [pscustomobject]@{ Jar = ''; Properties = $launchProps; Opaque = $true } }
   $k++; continue
  }
  if ($part.StartsWith('-D')) {
   $eq = $part.IndexOf('=')
   if ($eq -gt 2) { $launchProps[$part.Substring(2, $eq - 2)] = $part.Substring($eq + 1) } else { $launchProps[$part.Substring(2)] = '' }
  }
 }
 [pscustomobject]@{ Jar = ''; Properties = $launchProps; Opaque = $false }
}
function Test-KolDailyKolmafiaJar([string] $Jar) {
 $jarParts = @(($Jar -replace '^[A-Za-z]:', '') -split '[\\/]' | Where-Object { $_ })
 $jarParts.Count -gt 0 -and $jarParts[-1] -match '(?i)^KoLmafia[^"]*\.jar$'
}
function Get-KolDailyLaunchProperty($Launch, [string] $Name) {
 $propValue = $null
 if ($Launch.Properties.TryGetValue($Name, [ref]$propValue)) { return $propValue }
 return $null
}
# Compared with every junction resolved: C:\Users\sacha\Projects is D:\Projects.
# Network paths are refused before any lookup (Resolve-KolDailyCanonicalPath throws).
function Test-KolDailySameRoot([string] $A, [string] $B) {
 $sameA = (Resolve-KolDailyCanonicalPath $A).TrimEnd([IO.Path]::DirectorySeparatorChar)
 $sameB = (Resolve-KolDailyCanonicalPath $B).TrimEnd([IO.Path]::DirectorySeparatorChar)
 [StringComparer]::OrdinalIgnoreCase.Equals($sameA, $sameB)
}
# A drive path (C:\...) or a UNC path. [IO.Path]::IsPathRooted is also true for
# \Projects\... (the current drive) and D:folder (D:'s current directory), which
# another process resolves against its own state: such a path is unknown.
function Test-KolDailyFullyQualifiedPath([string] $Path) { $Path -match '^([A-Za-z]:[\\/]|[\\/]{2})' }
function Test-KolDailyPartlyQualifiedPath([string] $Path) {
 $trimmed = ([string]$Path).TrimStart()
 ($trimmed -match '^[A-Za-z]:(?![\\/])') -or ($trimmed -match '^[\\/](?![\\/])') -or ([IO.Path]::IsPathRooted($trimmed) -and -not (Test-KolDailyFullyQualifiedPath $trimmed))
}
function Get-KolDailyProcessDisposition([string] $CommandLine, [string] $MafiaRoot, [string] $WorkingDirectory = '') {
 if (-not (Test-KolDailyCandidateCommandLine $CommandLine)) { return 'unrelated' }
 if ([string]::IsNullOrWhiteSpace($CommandLine)) { return 'unknown' }
 try { $launch = Get-KolDailyJavaLaunch $CommandLine } catch { return 'unknown' }
 if ($launch.Opaque) { return 'unknown' }
 if (-not $launch.Jar) { return $(if ($CommandLine -match '(?i)KoLmafia') { 'unknown' } else { 'unrelated' }) }
 $dailyJar = $launch.Jar
 if (-not (Test-KolDailyKolmafiaJar $dailyJar)) { return 'unrelated' }
 # -Duser.dir sets the Java working directory, which useCWDasROOT and relative
 # paths follow, apart from the process directory Windows reports (pre-review P1).
 if ($null -ne (Get-KolDailyLaunchProperty $launch 'user.dir')) { return 'unknown' }
 $dailyTag = [string](Get-KolDailyLaunchProperty $launch 'codex.kol.root')
 $dailyCwd = if ($WorkingDirectory -and (Test-KolDailyFullyQualifiedPath $WorkingDirectory)) { $WorkingDirectory } else { '' }
 try {
  $dailyPath = ''
  # Whatever decides the root below: a jar on a share is unknown before any path
  # call can look it up, and so is a partly qualified one (split review P2).
  if ((Test-KolDailyNetworkPath $dailyJar) -or (Test-KolDailyPartlyQualifiedPath $dailyJar)) { return 'unknown' }
  if ($dailyTag -and -not (Test-KolDailyFullyQualifiedPath $dailyTag)) { return 'unknown' }
  if ((Get-KolDailyLaunchProperty $launch 'useCWDasROOT') -ieq 'true') {
   if ($dailyCwd -and $dailyTag -and -not (Test-KolDailySameRoot $dailyCwd $dailyTag)) { return 'unknown' }
   $dailyPath = if ($dailyCwd) { $dailyCwd } else { $dailyTag }
  } elseif ($dailyTag) { $dailyPath = $dailyTag }
  elseif (Test-KolDailyFullyQualifiedPath $dailyJar) { $dailyPath = [IO.Path]::GetDirectoryName($dailyJar) }
  elseif ($dailyCwd) { $dailyPath = [IO.Path]::GetDirectoryName([IO.Path]::Combine($dailyCwd, $dailyJar)) }
  if (-not $dailyPath) { return 'unknown' }
  if (Test-KolDailySameRoot $dailyPath $MafiaRoot) { return 'owned' }
  return 'foreign'
 } catch { return 'unknown' }
}

# Whether the root of a process depends on its working directory.
function Test-KolDailyNeedsWorkingDirectory([string] $CommandLine) {
 if (-not (Test-KolDailyCandidateCommandLine $CommandLine)) { return $false }
 try { $needsLaunch = Get-KolDailyJavaLaunch $CommandLine } catch { return $false }
 if ($needsLaunch.Opaque -or -not $needsLaunch.Jar -or -not (Test-KolDailyKolmafiaJar $needsLaunch.Jar)) { return $false }
 if ($null -ne (Get-KolDailyLaunchProperty $needsLaunch 'user.dir')) { return $false }
 if ((Get-KolDailyLaunchProperty $needsLaunch 'useCWDasROOT') -ieq 'true') { return $true }
 -not (Get-KolDailyLaunchProperty $needsLaunch 'codex.kol.root') -and -not [IO.Path]::IsPathRooted($needsLaunch.Jar)
}
# A process's current directory, read from its PEB (query and read rights only;
# nothing is written). '' when it cannot be read: a different bitness, access
# denied, or the process gone. The caller then treats the process as unknown.
function Get-KolDailyProcessWorkingDirectory([int] $ProcessId) {
 if (-not ('KolDailyProcessCwd' -as [type])) {
  Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
using System.Text;
public static class KolDailyProcessCwd {
  [StructLayout(LayoutKind.Sequential)]
  struct PBI { public IntPtr ExitStatus; public IntPtr PebBaseAddress; public IntPtr AffinityMask; public IntPtr BasePriority; public IntPtr UniqueProcessId; public IntPtr InheritedFromUniqueProcessId; }
  [DllImport("ntdll.dll")] static extern int NtQueryInformationProcess(IntPtr h, int cls, ref PBI info, int size, out int len);
  [DllImport("kernel32.dll", SetLastError = true)] static extern IntPtr OpenProcess(int access, bool inherit, int pid);
  [DllImport("kernel32.dll", SetLastError = true)] static extern bool ReadProcessMemory(IntPtr h, IntPtr addr, byte[] buf, IntPtr size, out IntPtr read);
  [DllImport("kernel32.dll", SetLastError = true)] static extern bool IsWow64Process(IntPtr h, out bool wow);
  [DllImport("kernel32.dll")] static extern bool CloseHandle(IntPtr h);
  static byte[] Read(IntPtr h, IntPtr addr, int n) {
    byte[] b = new byte[n]; IntPtr got;
    if (!ReadProcessMemory(h, addr, b, (IntPtr)n, out got) || (long)got != n) return null;
    return b;
  }
  public static string Get(int pid) {
    if (IntPtr.Size != 8) return "";
    IntPtr h = OpenProcess(0x0410, false, pid); // PROCESS_QUERY_INFORMATION | PROCESS_VM_READ
    if (h == IntPtr.Zero) return "";
    try {
      bool wow; if (!IsWow64Process(h, out wow) || wow) return "";
      PBI pbi = new PBI(); int len;
      if (NtQueryInformationProcess(h, 0, ref pbi, Marshal.SizeOf(typeof(PBI)), out len) != 0) return "";
      byte[] p = Read(h, pbi.PebBaseAddress + 0x20, 8); // PEB.ProcessParameters
      if (p == null) return "";
      IntPtr pp = (IntPtr)BitConverter.ToInt64(p, 0);
      byte[] us = Read(h, pp + 0x38, 16); // CurrentDirectory.DosPath (UNICODE_STRING)
      if (us == null) return "";
      int n = BitConverter.ToUInt16(us, 0);
      IntPtr buf = (IntPtr)BitConverter.ToInt64(us, 8);
      if (n <= 0 || n > 65534) return "";
      byte[] s = Read(h, buf, n);
      return s == null ? "" : Encoding.Unicode.GetString(s);
    } finally { CloseHandle(h); }
  }
}
'@
 }
 try { [KolDailyProcessCwd]::Get($ProcessId) } catch { '' }
}

# What a log may say about a process: never its full command line.
function Get-KolDailyProcessLabel([string] $Name, [int] $ProcessId, [string] $CommandLine) {
 $labelJar = ''
 try { $labelLaunch = Get-KolDailyJavaLaunch ([string]$CommandLine); if (Test-KolDailyKolmafiaJar $labelLaunch.Jar) { $labelJar = @(($labelLaunch.Jar -replace '^[A-Za-z]:', '') -split '[\\/]' | Where-Object { $_ })[-1] } } catch { }
 if (-not $labelJar) { $labelJar = [regex]::Match([string]$CommandLine, '(?i)KoLmafia[^\s"/\\]*\.jar').Value }
 "pid $ProcessId $Name $(if ($labelJar) { $labelJar } else { 'no KoLmafia jar' })"
}
