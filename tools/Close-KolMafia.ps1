<#
  Close-KolMafia.ps1 - closes any KoLmafia left open before the 9 PM daily runner.
  Scheduled as "\KoL\KoL close Mafia before daily" at 8:35 PM.

  1. Skips everything if the daily runner is active (runner.lock held open, or it names a live pid).
  2. Finds java.exe/javaw.exe whose command line references KoLmafia*.jar or whose
     main window title starts with "KoLmafia". Other Java processes are left alone.
  3. Each match: CloseMainWindow, wait up to -GraceSeconds, then Stop-Process -Force.
  4. Logs to <MafiaRoot>\runlogs\daily\close-mafia-YYYYMMDD.log.
  -DryRun reports what would be closed and touches nothing (it still logs, marked DRY-RUN).
#>
[CmdletBinding()]
param(
  [string] $MafiaRoot = 'D:\Projects\runtime\kol\mafia',
  [int] $GraceSeconds = 60,
  [switch] $DryRun
)
$ErrorActionPreference = 'Stop'

$logDir = Join-Path $MafiaRoot 'runlogs\daily'
New-Item -ItemType Directory -Force $logDir | Out-Null
$logFile = Join-Path $logDir ('close-mafia-{0}.log' -f (Get-Date -Format 'yyyyMMdd'))
$tag = if ($DryRun) { 'DRY-RUN ' } else { '' }
function Write-Log([string] $msg, [string] $level = 'INFO') {
  $line = '{0} [{1}] {2}{3}' -f (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'), $level, $tag, $msg
  Add-Content -Path $logFile -Value $line -Encoding utf8
  Write-Output $line
}

try {
  # --- 1. Is the daily runner active? -------------------------------------------------
  $lockFile = Join-Path $logDir 'runner.lock'
  if (Test-Path $lockFile) {
    $lockText = $null
    try {
      # The runner holds runner.lock open with FileShare.None for its whole run.
      $fs = [IO.File]::Open($lockFile, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
      try { $lockText = ([IO.StreamReader]::new($fs)).ReadToEnd().Trim() } finally { $fs.Dispose() }
    } catch [IO.IOException] {
      Write-Log "runner.lock is held open by the daily runner; skipping, nothing closed."
      return
    }
    $lockPid = 0
    if ($lockText) {
      try { $lockPid = [int](($lockText | ConvertFrom-Json).pid) } catch { [void][int]::TryParse($lockText, [ref]$lockPid) }
    }
    if ($lockPid -gt 0 -and (Get-Process -Id $lockPid -ErrorAction SilentlyContinue)) {
      Write-Log "runner.lock names live pid $lockPid; daily runner may be active; skipping, nothing closed."
      return
    }
  }

  # --- 2. Find KoLmafia java processes ------------------------------------------------
  $found = foreach ($cp in Get-CimInstance Win32_Process -Filter "Name='java.exe' OR Name='javaw.exe'") {
    $p = Get-Process -Id $cp.ProcessId -ErrorAction SilentlyContinue
    if (-not $p) { continue }
    $title = $p.MainWindowTitle
    $byJar = $cp.CommandLine -match '(?i)KoLmafia[^\s"/\\]*\.jar'
    $byTitle = $title -like 'KoLmafia*'
    if ($byJar -or $byTitle) {
      [pscustomobject]@{ Pid = $cp.ProcessId; Name = $cp.Name; Title = $title; Proc = $p
                         CommandLine = $cp.CommandLine; HasWindow = ($p.MainWindowHandle -ne [IntPtr]::Zero) }
    }
  }
  $found = @($found)
  if (-not $found.Count) { Write-Log 'nothing open.'; return }

  # --- 3. Close each ------------------------------------------------------------------
  foreach ($m in $found) {
    $desc = "pid $($m.Pid) $($m.Name) title='$($m.Title)' cmd=$($m.CommandLine)"
    if ($DryRun) {
      $how = if ($m.HasWindow) { "CloseMainWindow, then force after ${GraceSeconds}s if still running" } else { 'no main window: would force-stop' }
      Write-Log "would close $desc ($how)"
      continue
    }
    $graceful = $false
    if ($m.HasWindow) {
      Write-Log "asking to close $desc"
      [void]$m.Proc.CloseMainWindow()
      $graceful = $m.Proc.WaitForExit($GraceSeconds * 1000)
    } else {
      Write-Log "no main window for $desc; skipping graceful close"
    }
    if ($graceful) {
      Write-Log "pid $($m.Pid) closed gracefully."
    } else {
      $m.Proc.Refresh()
      if ($m.Proc.HasExited) { Write-Log "pid $($m.Pid) exited." }
      else {
        Stop-Process -Id $m.Pid -Force
        Write-Log "pid $($m.Pid) still running; forced (Stop-Process -Force)." 'WARN'
      }
    }
  }
} catch {
  Write-Log "failed: $($_.Exception.Message)" 'ERROR'
  exit 1
}
