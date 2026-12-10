<#
.SYNOPSIS
  What the tray icon (kafka_tray.py) asks of Windows, run hidden:
    -Action Checks    the voice checks (common.ps1's Get-VoiceChecks, as the installer and Kafka Doctor
                      run them), as JSON on one line
    -Action Start     starts the server the way the voice does (start-server.cmd), loading at once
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

$hklm = [Microsoft.Win32.RegistryKey]::OpenBaseKey([Microsoft.Win32.RegistryHive]::LocalMachine, [Microsoft.Win32.RegistryView]::Registry64)
$token = $hklm.OpenSubKey("SOFTWARE\Microsoft\Speech\Voices\Tokens\$TokenKey")
$startCommand = if ($token) { $token.GetValue('StartCommand') } else { $null }
if ($Action -eq 'Restart') { Stop-KafkaServer }
Clear-LoadTries   # loads at once, without waiting after earlier failed tries
if ($startCommand -match '^"([^"]+)"\s*(.*)$') {
    Start-Process -FilePath $Matches[1] -ArgumentList $Matches[2] -WindowStyle Hidden
} else {
    Start-ScheduledTask -TaskName $TaskName
}
