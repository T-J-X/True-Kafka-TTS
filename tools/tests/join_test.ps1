<#
.SYNOPSIS
  Runs Join-Kafka-kit.cmd (written by tools/kit.py split) on Windows against small parts: it joins
  good parts and checks the hash, and refuses a part of the wrong size, a damaged part of the right
  size and a missing part. Used by CI (.github/workflows/kit-tools.yml).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools\tests\join_test.ps1 -Python python
#>
param([string]$Python = 'python')
$ErrorActionPreference = 'Stop'
$root = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$work = Join-Path ([IO.Path]::GetTempPath()) "kafka_join_$PID"
$failed = 0
function Check([string]$Name, [bool]$Ok, [string]$Detail = '') {
    if ($Ok) { Write-Host "ok    $Name" } else { Write-Host "FAIL  $Name`n$Detail" -ForegroundColor Red; $script:failed++ }
}

# A folder holding fresh parts of a 700 KB "kit", as a download would leave them.
function New-Release([string]$Name) {
    $dir = Join-Path $work $Name
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    Copy-Item -Path (Join-Path $work 'src\*') -Destination $dir   # -Path: -LiteralPath would not expand the *
    return $dir
}
function Invoke-Joiner([string]$Dir) {
    $env:KAFKA_JOIN_NONINTERACTIVE = '1'
    $log = Join-Path $work 'joiner.out'
    # As Explorer runs it: cmd /c with the quoted path. Started from another folder: the joiner
    # must work in its own.
    $p = Start-Process -FilePath "$env:SystemRoot\System32\cmd.exe" -ArgumentList "/d /s /c `"`"$(Join-Path $Dir 'Join-Kafka-kit.cmd')`"`"" `
        -WorkingDirectory $env:SystemRoot -NoNewWindow -Wait -PassThru -RedirectStandardOutput $log -RedirectStandardError "$log.err"
    $out = ((Get-Content $log, "$log.err" -ErrorAction SilentlyContinue) -join "`n")
    return @($p.ExitCode, $out)
}

New-Item -ItemType Directory -Force -Path (Join-Path $work 'src') | Out-Null
$zip = Join-Path $work 'KafkaTTS_vT.zip'
$bytes = New-Object byte[] 700000
(New-Object Random 7).NextBytes($bytes)
[IO.File]::WriteAllBytes($zip, $bytes)
$want = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
& $Python (Join-Path $root 'tools\kit.py') split $zip --out (Join-Path $work 'src') --part-bytes 300000 --version vT
if ($LASTEXITCODE -ne 0) { throw 'kit.py split failed' }
$parts = @(Get-ChildItem (Join-Path $work 'src') -Filter 'KafkaTTS_vT.zip.0*' | Sort-Object Name)
Check 'split makes 3 parts' ($parts.Count -eq 3) ($parts.Name -join ', ')

$dir = New-Release 'good'
$code, $out = Invoke-Joiner $dir
$joined = Join-Path $dir 'KafkaTTS_vT.zip'
$got = if (Test-Path $joined) { (Get-FileHash -LiteralPath $joined -Algorithm SHA256).Hash } else { 'none' }
Check 'good parts: joined, checked, exit 0' ($code -eq 0 -and $got -eq $want -and $out -match 'complete and checked' -and $out -match 'Extract All') "exit $code, hash $got`n$out"
$code, $out = Invoke-Joiner $dir
Check 'run again: the joined zip is checked, not joined again' ($code -eq 0 -and $out -match 'already here') "exit $code`n$out"
Remove-Item (Join-Path $dir 'KafkaTTS_vT.zip.00*')
$code, $out = Invoke-Joiner $dir
Check 'parts deleted after joining: the zip alone still checks out' ($code -eq 0) "exit $code`n$out"

$dir = New-Release 'short'
$part = Join-Path $dir 'KafkaTTS_vT.zip.002'
$data = [IO.File]::ReadAllBytes($part)
[IO.File]::WriteAllBytes($part, $data[0..($data.Length - 1001)])
$code, $out = Invoke-Joiner $dir
Check 'a part cut short: refused, and named' ($code -ne 0 -and $out -match 'INCOMPLETE: KafkaTTS_vT.zip.002' -and -not (Test-Path (Join-Path $dir 'KafkaTTS_vT.zip'))) "exit $code`n$out"

$dir = New-Release 'damaged'
$part = Join-Path $dir 'KafkaTTS_vT.zip.003'
$data = [IO.File]::ReadAllBytes($part)
$data[500] = $data[500] -bxor 0xFF
[IO.File]::WriteAllBytes($part, $data)
$code, $out = Invoke-Joiner $dir
Check 'a damaged part of the right size: the hash check refuses it' ($code -ne 0 -and $out -match 'damaged' -and $out -match $want.ToLower() -and -not (Test-Path (Join-Path $dir 'KafkaTTS_vT.zip'))) "exit $code`n$out"

$dir = New-Release 'missing'
Remove-Item (Join-Path $dir 'KafkaTTS_vT.zip.001')
$code, $out = Invoke-Joiner $dir
Check 'a missing part: refused, and named' ($code -ne 0 -and $out -match 'MISSING: KafkaTTS_vT.zip.001') "exit $code`n$out"

$dir = New-Release 'with spaces (and brackets)'
$code, $out = Invoke-Joiner $dir
Check 'a folder with spaces and brackets in its name' ($code -eq 0) "exit $code`n$out"

Remove-Item -Recurse -Force $work -ErrorAction SilentlyContinue
if ($failed) { Write-Host "$failed check(s) failed" -ForegroundColor Red; exit 1 }
Write-Host 'all joiner checks passed'
exit 0
