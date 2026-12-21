<#
  Daily-run watchdog (Crimbo 2026 plan 1.6, issue #391). Run it about four hours
  before rollover (KoL rolls over at 03:30 UTC, so 23:30 UTC) from its own
  scheduled task. It reads only the runner's dated status files in
  runlogs\daily and alerts (alert-latest.txt, a toast, and a push when
  KOL_DAILY_ALERT_URL is set) when no run since the last rollover reported
  SMM_DAILY_RESULT COMPLETE, including when the runner never started.
  It never starts KoLmafia, logs in or changes any setting.
  Exit 0: the day is complete. Exit 1: alerted.
#>
[CmdletBinding()]
param(
  [string] $MafiaRoot = 'D:\Projects\runtime\kol\mafia',
  [switch] $NoToast
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'KolDailyRecovery.ps1')
$logDir = Join-Path $MafiaRoot 'runlogs\daily'
$statuses = Read-KolDailyStatuses $logDir
$verdict = Get-KolDailyWatchdogVerdict $statuses ([datetime]::UtcNow)
if (-not $verdict) { Write-Output 'KoL daily watchdog: the day is complete.'; exit 0 }
Write-Output "KoL daily watchdog: $verdict"
if (Test-Path -LiteralPath $logDir) { $null = Send-KolDailyAlert 'KoL daily watchdog' "KoL daily: $verdict." $logDir -NoToast:$NoToast }
exit 1
