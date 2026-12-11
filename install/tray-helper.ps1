<#
.SYNOPSIS
  What the app's tray icon and buttons ask of Windows, run hidden (helper-ui.ps1; kafka_tray.py before it):
    -Action Checks    the voice checks (common.ps1's Get-VoiceChecks, as the installer and Kafka Doctor
                      run them), as JSON on one line
    -Action Start     starts the server (Start-KafkaServerDirect in common.ps1), loading at once
    -Action Restart   stops the server and starts it again
#>
[CmdletBinding()]
param(
    [ValidateSet('Checks', 'Start', 'Restart')] [string]$Action = 'Checks',
    [string]$TokenKey
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')
if (-not $TokenKey) { $TokenKey = Get-RegValue $SettingsKey 'TokenKey' }
if (-not $TokenKey) { $TokenKey = 'SpokenPlayers_kafka' }

if ($Action -eq 'Checks') {
    $checks = @(Get-VoiceChecks -TokenKey $TokenKey)
    # -Compress: one line, for the tray to read. @(): a single check is still a list.
    ConvertTo-Json -InputObject @($checks | ForEach-Object { [ordered]@{ name = $_.Name; level = $_.Level; detail = $_.Detail; fix = $_.Fix } }) -Compress
    exit 0
}

if ($Action -eq 'Restart') { Stop-KafkaServer }
# On the base interpreter when it can (one process in Task Manager), else as the voice starts it (common.ps1)
[void](Start-KafkaServerDirect -TokenKey $TokenKey)
