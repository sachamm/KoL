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
# Only a process whose -jar target is itself a KoLmafia jar counts:
# `java -jar updater.jar KoLmafia-29546.jar` is unrelated. A KoLmafia jar run
# some other way (-cp) is unknown, and an unknown process stops the run.
function Get-KolDailyJarArgument([string] $CommandLine) {
 if ($CommandLine -match '(?:^|\s)-jar\s+(?:"([^"]+)"|([^\s"]+))') { if ($Matches[1]) { return $Matches[1] } else { return $Matches[2] } }
 return ''
}
function Test-KolDailyKolmafiaJar([string] $Jar) {
 $jarParts = @($Jar -split '[\\/]' | Where-Object { $_ })
 $jarParts.Count -gt 0 -and $jarParts[-1] -match '(?i)^KoLmafia[^\s"]*\.jar$'
}
# Java keeps the last -D of a name; the name is case-sensitive, the value is not.
function Test-KolDailyCwdRootFlag([string] $CommandLine) {
 $flagFound = [regex]::Matches($CommandLine, '(?:^|\s)"?-DuseCWDasROOT=([^\s"]*)"?(?=\s|$)')
 $flagFound.Count -gt 0 -and $flagFound[$flagFound.Count - 1].Groups[1].Value -ieq 'true'
}
function Get-KolDailyRootTag([string] $CommandLine) {
 $dailyTagPatterns = @('(?:^|\s)"-Dcodex\.kol\.root=([^"]+)"', '(?:^|\s)-Dcodex\.kol\.root="([^"]+)"', '(?:^|\s)-Dcodex\.kol\.root=([^\s"]+)')
 foreach ($dailyPattern in $dailyTagPatterns) { if ($CommandLine -match $dailyPattern) { return $Matches[1] } }
 return ''
}
# Compared with every junction resolved: C:\Users\sacha\Projects is D:\Projects.
# Network paths are refused before any lookup (Resolve-KolDailyCanonicalPath throws).
function Test-KolDailySameRoot([string] $A, [string] $B) {
 $sameA = (Resolve-KolDailyCanonicalPath $A).TrimEnd([IO.Path]::DirectorySeparatorChar)
 $sameB = (Resolve-KolDailyCanonicalPath $B).TrimEnd([IO.Path]::DirectorySeparatorChar)
 [StringComparer]::OrdinalIgnoreCase.Equals($sameA, $sameB)
}
function Get-KolDailyProcessDisposition([string] $CommandLine, [string] $MafiaRoot, [string] $WorkingDirectory = '') {
 if ($CommandLine -notmatch '(?i)KoLmafia[^\s"/\\]*\.jar') { return 'unrelated' }
 $dailyJar = Get-KolDailyJarArgument $CommandLine
 if (-not $dailyJar) { return 'unknown' }
 if (-not (Test-KolDailyKolmafiaJar $dailyJar)) { return 'unrelated' }
 $dailyTag = Get-KolDailyRootTag $CommandLine
 $dailyCwd = if ($WorkingDirectory -and [IO.Path]::IsPathRooted($WorkingDirectory)) { $WorkingDirectory } else { '' }
 try {
  $dailyPath = ''
  if (Test-KolDailyCwdRootFlag $CommandLine) {
   if ($dailyCwd -and $dailyTag -and -not (Test-KolDailySameRoot $dailyCwd $dailyTag)) { return 'unknown' }
   $dailyPath = if ($dailyCwd) { $dailyCwd } else { $dailyTag }
  } elseif ($dailyTag) { $dailyPath = $dailyTag }
  elseif ([IO.Path]::IsPathRooted($dailyJar)) { $dailyPath = [IO.Path]::GetDirectoryName($dailyJar) }
  elseif ($dailyCwd) { $dailyPath = [IO.Path]::GetDirectoryName([IO.Path]::Combine($dailyCwd, $dailyJar)) }
  if (-not $dailyPath) { return 'unknown' }
  if (Test-KolDailySameRoot $dailyPath $MafiaRoot) { return 'owned' }
  return 'foreign'
 } catch { return 'unknown' }
}

# Whether the root of a process depends on its working directory.
function Test-KolDailyNeedsWorkingDirectory([string] $CommandLine) {
 if ($CommandLine -notmatch '(?i)KoLmafia[^\s"/\\]*\.jar') { return $false }
 $needsJar = Get-KolDailyJarArgument $CommandLine
 if (-not $needsJar -or -not (Test-KolDailyKolmafiaJar $needsJar)) { return $false }
 if (Test-KolDailyCwdRootFlag $CommandLine) { return $true }
 -not (Get-KolDailyRootTag $CommandLine) -and -not [IO.Path]::IsPathRooted($needsJar)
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
 $labelJar = [regex]::Match([string]$CommandLine, '(?i)KoLmafia[^\s"/\\]*\.jar').Value
 "pid $ProcessId $Name $(if ($labelJar) { $labelJar } else { 'no KoLmafia jar' })"
}
