<#
.SYNOPSIS
  Checks the kit version rule in PowerShell: common.ps1 (Voice Studio, the installer) and get-kafka.ps1
  (the one-line installer, which keeps its own copy). Only the version functions are loaded, taken out
  of the two scripts by the PowerShell parser, so nothing else in them runs. Works on Windows PowerShell
  5.1 and on PowerShell 7 (any OS). Exits 1 on any failure.

  With -CasesFile and -OutFile it also answers a table of cases as JSON, so that a test can hold the
  answers against the tray's Python copy (install/tests/test_version_rule.py).

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File install\tests\version_checks.ps1
#>
param([string]$CasesFile = '', [string]$OutFile = '')
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2   # install.ps1 runs common.ps1 in strict mode
$install = Split-Path $PSScriptRoot -Parent
$repo = Split-Path $install -Parent
$failed = 0
function Check([string]$Name, [bool]$Ok, [string]$Detail = '') {
    if ($Ok) { Write-Host "ok    $Name" } else { Write-Host "FAIL  $Name $Detail" -ForegroundColor Red; $script:failed++ }
}

# The named functions' text, as the parser sees it in the file (get-kafka.ps1 wraps itself in & { }: the
# first definition of each name counts).
function Get-FunctionText([string]$Path, [string[]]$Names) {
    $tokens = $null; $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($Path, [ref]$tokens, [ref]$errors)
    if ($errors -and @($errors).Count -gt 0) { throw "$Path does not parse: $(@($errors)[0].Message)" }
    $found = @{}
    foreach ($fn in $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $true)) {
        if ($Names -contains $fn.Name -and -not $found.ContainsKey($fn.Name)) { $found[$fn.Name] = $fn.Extent.Text }
    }
    foreach ($n in $Names) { if (-not $found.ContainsKey($n)) { throw "$Path has no function $n" } }
    return @($Names | ForEach-Object { $found[$_] })
}

# common.ps1's functions under their own names.
foreach ($text in (Get-FunctionText (Join-Path $install 'common.ps1') 'Get-KitVersion', 'Format-KitVersion', 'Get-InstalledKitTag', 'Select-KitUpdate')) {
    . ([scriptblock]::Create($text))
}
# get-kafka.ps1's copies, renamed GK_<name> so both can be compared side by side.
$gkNames = 'Get-KitVersion', 'Get-KitName', 'Get-InstalledKitTag'
foreach ($text in (Get-FunctionText (Join-Path $repo 'get-kafka.ps1') $gkNames)) {
    foreach ($n in $gkNames) { $text = $text -replace ('(?<![\w-])' + [regex]::Escape($n) + '(?![\w-])'), "GK_$n" }
    . ([scriptblock]::Create($text))
}

function Get-VersionText($v) { return "$($v.Major).$($v.Minor).$($v.Build)" }

# Installed version: kit-version.txt in the install folder, else the download note in LOCALAPPDATA.
function Get-InstalledBoth([string]$InstallDir, [string]$LocalAppData) {
    $saved = $env:LOCALAPPDATA
    try {
        $env:LOCALAPPDATA = $LocalAppData
        $common = Get-InstalledKitTag @($InstallDir)
    } finally { $env:LOCALAPPDATA = $saved }
    $gk = GK_Get-InstalledKitTag $InstallDir (Join-Path (Join-Path $LocalAppData 'KafkaKit') 'installed.txt')
    return @{ common = $common; getkafka = $gk }
}

# ---- built-in checks ---------------------------------------------------------------------------
$table = @(
    @('kit-v0.12.2', '0.12.2', 'Alpha 0.12.2'),
    @('kit-v11', '0.11.0', 'Alpha 0.11.0'),
    @('kit-v9', '0.9.0', 'Alpha 0.9.0'),
    @('v0.12.0 (abc1234)', '0.12.0', 'Alpha 0.12.0'),
    @('kit-v1.0.0', '1.0.0', '1.0.0'),
    @('dev', '0.0.0', '')
)
foreach ($row in $table) {
    $tag, $num, $name = $row
    Check "common.ps1 reads '$tag' as $num" ((Get-VersionText (Get-KitVersion $tag)) -eq $num)
    Check "common.ps1 shows '$tag' as '$name'" ((Format-KitVersion $tag) -eq $name) "(got '$(Format-KitVersion $tag)')"
    Check "get-kafka.ps1 reads '$tag' as $num" ((Get-VersionText (GK_Get-KitVersion $tag)) -eq $num)
    $gkName = if ($name) { $name } else { $tag }
    Check "get-kafka.ps1 names '$tag' '$gkName'" ((GK_Get-KitName $tag) -eq $gkName)
}
$sorted = @('kit-v0.12.2', 'kit-v9', 'kit-v11', 'kit-v10', 'kit-v0.12.0') | Sort-Object { Get-KitVersion $_ }
Check 'legacy kit-v9 .. kit-v11 sort below kit-v0.12.0 and kit-v0.12.2' (($sorted -join ' ') -eq 'kit-v9 kit-v10 kit-v11 kit-v0.12.0 kit-v0.12.2') ($sorted -join ' ')

$work = Join-Path ([IO.Path]::GetTempPath()) "kafka_version_$PID"
try {
    $app = Join-Path $work 'app'; $appData = Join-Path $work 'appdata'
    New-Item -ItemType Directory -Force -Path $app, (Join-Path $appData 'KafkaKit') | Out-Null
    Set-Content -LiteralPath (Join-Path (Join-Path $appData 'KafkaKit') 'installed.txt') -Value 'kit-v9'
    $only = Get-InstalledBoth $app $appData
    Check 'with no kit-version.txt, the download note is read' ($only.common -eq 'kit-v9' -and $only.getkafka -eq 'kit-v9') "($($only.common) / $($only.getkafka))"
    Set-Content -LiteralPath (Join-Path $app 'kit-version.txt') -Value 'kit-v0.12.2'
    $both = Get-InstalledBoth $app $appData
    Check 'kit-version.txt wins over a stale installed.txt' ($both.common -eq 'kit-v0.12.2' -and $both.getkafka -eq 'kit-v0.12.2') "($($both.common) / $($both.getkafka))"
    Check 'and reads Alpha 0.12.2' ((Format-KitVersion $both.common) -eq 'Alpha 0.12.2')
} finally {
    Remove-Item -LiteralPath $work -Recurse -Force -ErrorAction SilentlyContinue
}

$releases = '[{"tag_name":"kit-v11","draft":false,"prerelease":false,"published_at":"2026-05-01T00:00:00Z","assets":[{"name":"kit.json"}]},' +
            '{"tag_name":"kit-v0.12.2","draft":false,"prerelease":true,"published_at":"2026-04-01T00:00:00Z","assets":[{"name":"kit.json"}]},' +
            '{"tag_name":"kit-v0.12.3","draft":false,"prerelease":false,"published_at":"2026-06-01T00:00:00Z","assets":[]}]'
$pick = Select-KitUpdate $releases 'kit-v9'
Check 'Select-KitUpdate offers kit-v0.12.2 over kit-v9 (newest version, not newest upload; kit.json needed)' ($null -ne $pick -and $pick.tag_name -eq 'kit-v0.12.2')
Check 'Select-KitUpdate offers nothing when kit-v0.12.2 is installed' ($null -eq (Select-KitUpdate $releases 'kit-v0.12.2'))
$stable = Select-KitUpdate $releases 'kit-v9' 'stable'
Check 'Select-KitUpdate on stable skips the pre-release' ($null -ne $stable -and $stable.tag_name -eq 'kit-v11')

# ---- cases from a test, answered as JSON -------------------------------------------------------
if ($CasesFile) {
    $cases = Get-Content -LiteralPath $CasesFile -Raw | ConvertFrom-Json
    $out = [ordered]@{ tags = @(); installed = @(); updates = @() }
    foreach ($tag in @($cases.tags)) {
        $out.tags += [ordered]@{
            tag = "$tag"
            common_version = Get-VersionText (Get-KitVersion "$tag")
            common_format = Format-KitVersion "$tag"
            getkafka_version = Get-VersionText (GK_Get-KitVersion "$tag")
            getkafka_name = GK_Get-KitName "$tag"
        }
    }
    foreach ($c in @($cases.installed)) {
        $out.installed += Get-InstalledBoth "$($c.install_dir)" "$($c.local_appdata)"
    }
    foreach ($c in @($cases.updates)) {
        $json = ConvertTo-Json -InputObject @($c.releases) -Depth 6 -Compress
        $best = Select-KitUpdate $json "$($c.installed)" "$($c.channel)"
        $out.updates += , $(if ($null -ne $best) { "$($best.tag_name)" } else { $null })
    }
    [IO.File]::WriteAllText($OutFile, (ConvertTo-Json -InputObject $out -Depth 6))
}

if ($failed -gt 0) { Write-Host "$failed check(s) failed" -ForegroundColor Red; exit 1 }
Write-Host 'all version checks passed'
exit 0
