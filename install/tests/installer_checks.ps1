<#
.SYNOPSIS
  Runs install.ps1's checks (the ones made before anything changes) on Windows PowerShell 5.1,
  against fake kits: a complete one stops at the GPU check on a PC without an NVIDIA card (as CI
  runners are), and one with a missing or cut-short file stops at the kit check. Also exercises
  common.ps1's helpers and test-voice.ps1's check against the voicepack's old voice. Needs
  administrator rights (CI runners have them). Exits 1 on any failure.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File install\tests\installer_checks.ps1
#>
$ErrorActionPreference = 'Stop'
$install = Split-Path $PSScriptRoot -Parent
$failed = 0
function Check([string]$Name, [bool]$Ok, [string]$Detail = '') {
    if ($Ok) { Write-Host "ok    $Name" } else { Write-Host "FAIL  $Name $Detail" -ForegroundColor Red; $script:failed++ }
}

. (Join-Path $install 'common.ps1')
Disable-QuickEdit
Check 'Disable-QuickEdit runs' $true
$gpus = @(Get-NvidiaGpus)
Check 'Get-NvidiaGpus returns a list' ($gpus -is [array]) "($($gpus -join '; '))"
# nvidia-smi lines: a GPU (also when nvidia-smi warns and exits non-zero), never its error text.
$smiGood = 'NVIDIA GeForce RTX 3070 Ti Laptop GPU, 581.57, 8192', 'NVIDIA GeForce RTX 4090, 581.57, 24564 MiB, 1200 MiB'
$smiBad = "NVIDIA-SMI has failed because it couldn't communicate with the NVIDIA driver. Make sure that the latest NVIDIA driver is installed and running. This can also be happening if non-NVIDIA GPU is running as primary display, and NVIDIA GPU is in WDDM mode.",
    'WARNING: infoROM is corrupted at gpu 0000:01:00.0', 'No devices were found'
Check 'GPU lines from nvidia-smi are told apart from its errors' (@($smiGood | Where-Object { $_ -match $GpuLinePattern }).Count -eq 2 -and
    @($smiBad | Where-Object { $_ -match $GpuLinePattern }).Count -eq 0)
$fb = Find-FallbackToken -BackupToken ''
Check 'Find-FallbackToken runs' $true "($fb)"

# Python code given to python -c reaches Python intact. PowerShell 5.1 does not escape a double quote
# inside a native argument: Kafka Doctor's old PyTorch check came out as "... else -)" and failed
# with SyntaxError on a real PC. (No torch or voice packages here: an ImportError is expected.)
$saved = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
$old = (& python -c 'print("a b")' 2>&1 | ForEach-Object { "$_" }) -join ' '
Write-Host "note: a double-quoted string through python -c here gives: $old"
foreach ($name in 'PythonProbe', 'TorchProbe', 'PackagesProbe') {
    $code = (Get-Variable -Name $name).Value
    $out = (& python -c $code 2>&1 | ForEach-Object { "$_" }) -join ' '
    Check "$name reaches Python intact" (-not $code.Contains('"') -and $out -notmatch 'SyntaxError') $out
}
$ErrorActionPreference = $saved
$quoted = @(Get-ChildItem -Path $install -Filter *.ps1 -Recurse | Where-Object { $_.FullName -notlike '*\tests\*' } |
    Select-String -Pattern "-c\s+'[^']*`"" | ForEach-Object { "$($_.Filename):$($_.LineNumber)" })
Check 'no python -c code with a double quote in the scripts' ($quoted.Count -eq 0) ($quoted -join ', ')
# PowerShell names ignore case: Doctor's '$clsid = <registry value>' overwrote common.ps1's $Clsid, so
# it compared the value with itself and always said the voice was ours.
$settings = 'Clsid', 'TaskName', 'TrayTaskName', 'VoicesTokens', 'SettingsKey', 'BackupRoot', 'PythonProbe', 'TorchProbe', 'PackagesProbe', 'GpuLinePattern'
$clashes = @(Get-ChildItem -Path $install -Filter *.ps1 | Where-Object { $_.Name -ne 'common.ps1' } | ForEach-Object {
    $file = $_
    foreach ($name in $settings) {
        Select-String -LiteralPath $file.FullName -Pattern ('^\s*\$' + $name + '\s*=') | ForEach-Object { "$($file.Name):$($_.LineNumber)" }
    } })
Check "no script overwrites one of common.ps1's settings" ($clashes.Count -eq 0) ($clashes -join ', ')

# Stop-KafkaServer when the server ends on its own between being listed and being stopped (seen on
# a real PC: Invoke-CimMethod said "Not found" and stopped the installer). A fake server process, and a
# Terminate that always fails as it did there.
$fake = Start-Process -FilePath python -ArgumentList '-c', '"import time; time.sleep(4)"', 'kafka_server.py' -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 1
function Invoke-CimMethod { throw 'Invoke-CimMethod : Not found' }
Set-StrictMode -Version 2   # as install.ps1 runs
try { Stop-KafkaServer; $ok = $true; $why = '' } catch { $ok = $false; $why = "$_" }
Remove-Item function:Invoke-CimMethod
Check 'Stop-KafkaServer: a server already gone is not an error' $ok $why
Check 'Stop-KafkaServer: waits until the server has exited' ($fake.HasExited)
try { Stop-KafkaServer; $ok = $true; $why = '' } catch { $ok = $false; $why = "$_" }
Check 'Stop-KafkaServer: no server running (strict mode)' $ok $why
Set-StrictMode -Off

# The voice checks the installer ends with (and Doctor and the tray show), on a voice that is not there.
Set-StrictMode -Version 2
try {
    $checks = @(Get-VoiceChecks -TokenKey 'KafkaTTS_NotInstalled' -WineKey 'HKCU:\Software\KafkaTTS_NoSuchKey')
    $why = ''
} catch { $checks = @(); $why = "$_" }
try { Stop-KafkaTray; $trayOk = $true; $why = '' } catch { $trayOk = $false; $why = "$_" }
Check 'Stop-KafkaTray with no tray running (strict mode)' $trayOk $why
Set-StrictMode -Off
$problems = @($checks | Where-Object { $_.Level -eq 'problem' })
Check 'Get-VoiceChecks runs in strict mode and finds a missing voice' ($problems.Count -ge 2 -and @($problems | Where-Object { $_.Fix -match 'Install Kafka' }).Count -ge 1) "$why $(($checks | ForEach-Object { "$($_.Level) $($_.Name)" }) -join '; ')"
$shown = @(Show-VoiceChecks $checks)
Check 'Show-VoiceChecks returns the problems' ($shown.Count -eq $problems.Count)
$saved = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
$out = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $install 'test-voice.ps1') -Voice 'Kafka Not Installed' -NoPlay 2>&1 | ForEach-Object { "$_" }) -join ' '
$code = $LASTEXITCODE
$ErrorActionPreference = $saved
Check 'test-voice.ps1: a voice Windows does not list fails with the fix (exit 1)' ($code -eq 1 -and $out -match 'Install Kafka') "exit $code : $out"

# A fake full kit: install\, a few files, kit-version.txt and kit-manifest.txt.
function New-FakeKit {
    $kit = Join-Path ([IO.Path]::GetTempPath()) ("kafka_kit_" + [Guid]::NewGuid().ToString('N').Substring(0, 8))
    New-Item -ItemType Directory -Path $kit | Out-Null
    Copy-Item -Path $install -Destination (Join-Path $kit 'install') -Recurse
    Remove-Item -Recurse -Force (Join-Path $kit 'install\tests')
    New-Item -ItemType Directory -Path (Join-Path $kit 'models\m'), (Join-Path $kit 'wheels') | Out-Null
    [IO.File]::WriteAllBytes((Join-Path $kit 'models\m\model.safetensors'), (New-Object byte[] 4096))
    Set-Content -Path (Join-Path $kit 'wheels\requirements-lock.txt') -Value 'torch==2.9.1+cu128'
    Set-Content -Path (Join-Path $kit 'kit-version.txt') -Value 'ci-test'
    $lines = Get-ChildItem -LiteralPath $kit -Recurse -File | ForEach-Object {
        "$($_.Length) $($_.FullName.Substring($kit.Length + 1).Replace('\', '/'))" }
    [IO.File]::WriteAllLines((Join-Path $kit 'kit-manifest.txt'), [string[]]$lines)
    return $kit
}
# CI runners keep little room on C: and more on D: (the disk check wants 13 GB).
$target = if (Test-Path 'D:\') { 'D:\kafka_ci_target' } else { Join-Path ([IO.Path]::GetTempPath()) 'kafka_ci_target' }
function Invoke-Installer([string]$Kit) {
    $saved = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
    $out = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $Kit 'install\install.ps1') `
        -InstallDir $target -NoTask 2>&1 | ForEach-Object { "$_" }
    $ErrorActionPreference = $saved
    return ($out -join "`n")
}

$kit = New-FakeKit
Check 'Test-KitManifest: complete kit' (@(Test-KitManifest -Kit $kit).Count -eq 0)
$out = Invoke-Installer $kit
Write-Host ($out -split "`n" | Select-Object -Last 12 | Out-String)
Check 'installer prints the kit version' ($out -match 'version ci-test')
Check 'installer finds the kit complete' ($out -match 'kit complete')
Check 'installer checks the disk' ($out -match 'GB free on')
if ($out -match 'Kafka needs about') {
    Write-Host 'note: the runner has too little disk for the install, so the GPU check was not reached'
} elseif ($gpus.Count -eq 0) {
    Check 'installer stops before changing anything on a PC without an NVIDIA card' ($out -match 'No NVIDIA graphics card found')
}
Check 'nothing was installed' (-not (Test-Path (Join-Path $target 'kafka_sapi.dll')))

# A window left open after a stopped install (Install.cmd uses -NoExit) must not block the next run with
# "already running in another window": the first installer stays alive here, the second one runs.
$aOut = Join-Path ([IO.Path]::GetTempPath()) 'kafka_install_a.txt'; $aErr = "$aOut.err"
$first = Start-Process -FilePath powershell.exe -PassThru -WindowStyle Hidden -RedirectStandardOutput $aOut -RedirectStandardError $aErr -ArgumentList @(
    '-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command',
    "try { & '$(Join-Path $kit 'install\install.ps1')' -InstallDir '$target' -NoTask } catch { Write-Host `"stopped: `$_`" }; Start-Sleep -Seconds 40")
$until = (Get-Date).AddSeconds(90)
while ((Get-Date) -lt $until -and -not (((Get-Content $aOut, $aErr -Raw -ErrorAction SilentlyContinue) -join '') -match 'stopped:')) { Start-Sleep -Seconds 1 }
$firstStopped = ((Get-Content $aOut, $aErr -Raw -ErrorAction SilentlyContinue) -join '') -match 'stopped:'
$out = Invoke-Installer $kit
Check 'a stopped installer whose window is still open does not block the next run' ($firstStopped -and -not $first.HasExited -and $out -notmatch 'already running') ($out -split "`n" | Select-Object -Last 3 | Out-String)
try { $first.Kill() } catch { }

[IO.File]::WriteAllBytes((Join-Path $kit 'models\m\model.safetensors'), (New-Object byte[] 100))
Check 'Test-KitManifest: cut-short file' (@(Test-KitManifest -Kit $kit).Count -eq 1)
Remove-Item (Join-Path $kit 'wheels\requirements-lock.txt')
$bad = @(Test-KitManifest -Kit $kit)
Check 'Test-KitManifest: missing file' ($bad.Count -eq 2 -and ($bad -match 'requirements-lock.txt is missing'))
$out = Invoke-Installer $kit
Check 'installer stops on a kit that is not fully unzipped' ($out -match 'not fully unzipped') ($out -split "`n" | Select-Object -Last 3 | Out-String)

# Kit unzipped into the install folder.
$kit2 = New-FakeKit
$saved = $ErrorActionPreference; $ErrorActionPreference = 'Continue'
$out = (& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $kit2 'install\install.ps1') -InstallDir $kit2 -NoTask 2>&1 | ForEach-Object { "$_" }) -join "`n"
$ErrorActionPreference = $saved
Check 'installer refuses a kit unzipped into the install folder' ($out -match 'Unzip it somewhere else')

# Install.cmd on a half-extracted full kit (no python\): it says to extract again and does not elevate.
$out = (cmd.exe /d /c "echo.| `"$(Join-Path $kit2 'install\Install.cmd')`"" 2>&1) -join "`n"
Check 'Install.cmd catches a half-extracted kit' ($out -match 'not unzipped') ($out | Out-String)

Remove-Item -Recurse -Force $kit, $kit2 -ErrorAction SilentlyContinue
if ($failed) { Write-Host "$failed check(s) failed" -ForegroundColor Red; exit 1 }
Write-Host 'all installer checks passed'
exit 0
