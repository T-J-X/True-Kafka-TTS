<#
.SYNOPSIS
  True Kafka TTS by TJX - Graphical Installer (Windows 11 Full-Bleed 2027 Glassy Anime WPF).
  Matches helper-ui.ps1, download-ui.ps1, and tutorial.html with a full 16:9 uncropped
  Kafka backdrop, animated glowing Electric Blue & Neon Purple orbital rings, signature
  bottom-right frosted-glass BY TJX lockup with multi-slice VHS chromatic glitching,
  auto-detected WoW & Spoken Players Addon guidance, liquid-glass capsule buttons, and
  live 7-step background install streaming.
#>
[CmdletBinding()]
param(
    [string]$InstallDir = (Join-Path $env:ProgramFiles 'KafkaTTS'),
    [string]$PlayerName = 'Louie',
    [string]$VoiceName = 'Spoken Players Kafka',
    [switch]$PreviewOnly
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')

if (-not $PreviewOnly) {
    Assert-Admin
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms
try {
    Add-Type -Namespace KafkaInstShell -Name AppId -MemberDefinition @'
[DllImport("shell32.dll", CharSet = CharSet.Unicode)]
public static extern int SetCurrentProcessExplicitAppUserModelID(string AppID);
'@ -ErrorAction SilentlyContinue
    [KafkaInstShell.AppId]::SetCurrentProcessExplicitAppUserModelID('TJX.TrueKafkaTTS.Installer') | Out-Null
} catch { }

$Kit = Split-Path $PSScriptRoot -Parent
$Assets = Join-Path $PSScriptRoot 'assets'
$HeroPath = Join-Path $Assets 'kafka_install_hero.jpg'
if (-not (Test-Path -LiteralPath $HeroPath)) { $HeroPath = Join-Path $Assets 'kafka_hero.png' }
$LogoPath = Join-Path $Assets 'tjx_logo.png'
$AvatarPath = Join-Path $Assets 'kafka_avatar.png'
$FontsDir = Join-Path $Assets 'fonts'
$FontUri = if (Test-Path -LiteralPath $FontsDir) { (New-Object Uri(($FontsDir.TrimEnd('\') + '\'))).AbsoluteUri } else { '' }
$DisplayFontSpec = if ($FontUri) { "$FontUri#Exo 2, Exo 2, Segoe UI Variable Display, Segoe UI" } else { 'Exo 2, Segoe UI Variable Display, Segoe UI' }
$MonoFontSpec    = if ($FontUri) { "$FontUri#JetBrains Mono, JetBrains Mono, Cascadia Code, Consolas" } else { 'JetBrains Mono, Cascadia Code, Consolas' }

# Pre-flight hardware + WoW Spoken Players addon telemetry (fast, read-only)
$gpus = @(Get-NvidiaGpus)
$gpuText = if ($gpus.Count -gt 0) {
    $f = @($gpus[0].Split(',') | ForEach-Object { $_.Trim() })
    $mib = 0.0
    if ($f.Count -ge 3 -and [double]::TryParse($f[2], [ref]$mib) -and $mib -gt 0) {
        "$($f[0]) ($([Math]::Round($mib / 1024, 1)) GB VRAM)"
    } else { $gpus[0] }
} else { 'No NVIDIA GPU detected (requires RTX 20-series+)' }

$drive = [IO.Path]::GetPathRoot($InstallDir)
$freeGB = try { [Math]::Floor((New-Object IO.DriveInfo $drive).AvailableFreeSpace / 1GB) } catch { 0 }
$existingInstall = Test-Path (Join-Path $InstallDir 'server\kafka_server.py')
$hasOfflineKit = Test-Path (Join-Path $Kit 'wheels\torch-*.whl')
$savedPlayer = Get-RegValue 'HKCU:\SOFTWARE\KafkaTTS' 'PlayerName'
if (-not $savedPlayer) { $savedPlayer = Get-RegValue $SettingsKey 'PlayerName' }
if ($savedPlayer -and -not $PSBoundParameters.ContainsKey('PlayerName')) { $PlayerName = "$savedPlayer" }
$modeText = if ($existingInstall) { 'UPGRADE READY' } else { 'FRESH INSTALL' }
$sourceText = if ($hasOfflineKit) { 'Offline Kit Ready' } else { 'Auto-Download Mode' }

function Find-WowAddonStatus {
    $wowRoots = New-Object System.Collections.Generic.List[string]
    foreach ($rk in @('HKLM:\SOFTWARE\WOW6432Node\Blizzard Entertainment\World of Warcraft', 'HKLM:\SOFTWARE\Blizzard Entertainment\World of Warcraft')) {
        try {
            $p = Get-RegValue $rk 'InstallPath'
            if ($p -and (Test-Path -LiteralPath $p)) {
                $norm = ("$p").TrimEnd('\')
                if ((Split-Path $norm -Leaf) -match '^_.*_$') { $norm = Split-Path $norm -Parent }
                if (-not $wowRoots.Contains($norm)) { [void]$wowRoots.Add($norm) }
            }
        } catch { }
    }
    foreach ($drv in @('C:', 'D:', 'E:', 'F:')) {
        foreach ($rel in @('Program Files (x86)\World of Warcraft', 'Program Files\World of Warcraft', 'World of Warcraft', 'Games\World of Warcraft', 'Battle.net\World of Warcraft')) {
            # Plain string join: Join-Path throws on a drive letter this PC does not have
            $cand = $drv + '\' + $rel
            if ((Test-Path -LiteralPath $cand) -and (-not $wowRoots.Contains($cand))) { [void]$wowRoots.Add($cand) }
        }
    }
    $wowFl = @(); $addFl = @()
    foreach ($r in $wowRoots) {
        foreach ($fl in @('_retail_', '_classic_', '_classic_era_', '_cata_', '_anniversary_')) {
            $d = Join-Path $r $fl
            if (-not (Test-Path -LiteralPath $d)) { continue }
            $lbl = $fl.Trim('_'); if ($wowFl -notcontains $lbl) { $wowFl += $lbl }
            $ad = Join-Path $d 'Interface\AddOns'
            if (Test-Path -LiteralPath $ad) {
                $hit = Get-ChildItem -LiteralPath $ad -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match 'Spoken.*Player|SpokenPlayers' } | Select-Object -First 1
                if ($hit -and ($addFl -notcontains $lbl)) { $addFl += $lbl }
            }
        }
    }
    if ($addFl.Count -gt 0) {
        return "Spoken Players addon already installed ($($addFl -join ', ')) - right next to WoW! Re-run this installer after any Voicepack update."
    } elseif ($wowFl.Count -gt 0) {
        return "WoW ($($wowFl -join ', ')) detected - install Spoken Players from CurseForge (Voicepack first if used), then restart WoW."
    }
    return "Works with WoW Spoken Players - Chat TTS (if you use the Voicepack, install it first; re-run this after Voicepack updates)."
}
$wowAddonHint = Find-WowAddonStatus

$xamlRaw = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="True Kafka TTS by TJX // Installer"
        Width="1224" Height="700"
        WindowStartupLocation="CenterScreen"
        WindowStyle="None"
        AllowsTransparency="True"
        Background="Transparent"
        ResizeMode="CanMinimize"
        UseLayoutRounding="True"
        SnapsToDevicePixels="True"
        TextOptions.TextFormattingMode="Display"
        TextOptions.TextRenderingMode="ClearType"
        RenderOptions.BitmapScalingMode="HighQuality"
        FontFamily="__MONO_FONT__">
  <Window.Resources>
    <FontFamily x:Key="DisplayFont">__DISPLAY_FONT__</FontFamily>
    <FontFamily x:Key="MonoFont">__MONO_FONT__</FontFamily>

    <!-- KIT:BEGIN  Kafka Glass kit. This block is byte-identical in helper-ui.ps1, installer-ui.ps1 and download-ui.ps1
         (install/tests/test_ui_design.py checks it). Change it in all three or not at all. -->
    <!-- Ink: four steps, light to faint. Text never uses another grey. -->
    <SolidColorBrush x:Key="KInkHi" Color="#F5F7FC"/>
    <SolidColorBrush x:Key="KInk" Color="#D5DCEB"/>
    <SolidColorBrush x:Key="KInkMuted" Color="#93A0BC"/>
    <SolidColorBrush x:Key="KInkFaint" Color="#64718F"/>
    <!-- Brand magenta is for the one primary action and for progress. Cyan means "this responds to you". -->
    <SolidColorBrush x:Key="KBrand" Color="#EC5AA8"/>
    <SolidColorBrush x:Key="KAccent" Color="#5EE1FF"/>
    <SolidColorBrush x:Key="KOk" Color="#4FD8A0"/>
    <SolidColorBrush x:Key="KWarn" Color="#F5B544"/>
    <SolidColorBrush x:Key="KBad" Color="#FF6B81"/>
    <LinearGradientBrush x:Key="KBrandFill" StartPoint="0,0" EndPoint="1,1">
      <GradientStop Color="#DB2F8C" Offset="0"/>
      <GradientStop Color="#8B3FE8" Offset="1"/>
    </LinearGradientBrush>
    <!-- Glass: one card surface, one raised surface, one inset well. Edges are white light only, never coloured. -->
    <LinearGradientBrush x:Key="KGlass" StartPoint="0,0" EndPoint="0,1">
      <GradientStop Color="#8F151D35" Offset="0"/>
      <GradientStop Color="#8F0D1427" Offset="1"/>
    </LinearGradientBrush>
    <LinearGradientBrush x:Key="KGlassRaised" StartPoint="0,0" EndPoint="0,1">
      <GradientStop Color="#A8222C4A" Offset="0"/>
      <GradientStop Color="#A8141C33" Offset="1"/>
    </LinearGradientBrush>
    <SolidColorBrush x:Key="KWell" Color="#B8070B16"/>
    <SolidColorBrush x:Key="KHairline" Color="#2EFFFFFF"/>
    <LinearGradientBrush x:Key="KEdge" StartPoint="0,0" EndPoint="0,1">
      <GradientStop Color="#5CFFFFFF" Offset="0"/>
      <GradientStop Color="#1FFFFFFF" Offset="0.4"/>
      <GradientStop Color="#14FFFFFF" Offset="1"/>
    </LinearGradientBrush>

    <Style x:Key="KCard" TargetType="Border">
      <Setter Property="Background" Value="{StaticResource KGlass}"/>
      <Setter Property="BorderBrush" Value="{StaticResource KEdge}"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="18"/>
      <Setter Property="SnapsToDevicePixels" Value="True"/>
    </Style>
    <Style x:Key="KWellCard" TargetType="Border">
      <Setter Property="Background" Value="{StaticResource KWell}"/>
      <Setter Property="BorderBrush" Value="#1FFFFFFF"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CornerRadius" Value="12"/>
      <Setter Property="SnapsToDevicePixels" Value="True"/>
    </Style>

    <!-- Type: Exo 2 speaks for the app (titles, labels, buttons); JetBrains Mono carries sentences and data.
         Sizes come from one scale only: 10, 11, 12, 13, 15, 20, 26. -->
    <Style x:Key="KTextTitle" TargetType="TextBlock">
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="Black"/>
      <Setter Property="FontSize" Value="26"/>
      <Setter Property="Foreground" Value="{StaticResource KInkHi}"/>
    </Style>
    <Style x:Key="KTextHeading" TargetType="TextBlock">
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="ExtraBold"/>
      <Setter Property="FontSize" Value="15"/>
      <Setter Property="Foreground" Value="{StaticResource KInkHi}"/>
    </Style>
    <Style x:Key="KTextLabel" TargetType="TextBlock">
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="FontSize" Value="10"/>
      <Setter Property="Foreground" Value="{StaticResource KInkMuted}"/>
    </Style>
    <Style x:Key="KTextBody" TargetType="TextBlock">
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="LineHeight" Value="18"/>
      <Setter Property="TextWrapping" Value="Wrap"/>
      <Setter Property="Foreground" Value="{StaticResource KInk}"/>
    </Style>
    <Style x:Key="KTextMeta" TargetType="TextBlock">
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="Foreground" Value="{StaticResource KInkMuted}"/>
    </Style>

    <!-- Keyboard focus ring (Tab only, never on a mouse click): capsule for buttons, soft rectangle for fields. -->
    <Style x:Key="KFocusRing">
      <Setter Property="Control.Template">
        <Setter.Value>
          <ControlTemplate>
            <Border Margin="-3" CornerRadius="21" BorderBrush="#5EE1FF" BorderThickness="2" SnapsToDevicePixels="True"/>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="KFocusRingField">
      <Setter Property="Control.Template">
        <Setter.Value>
          <ControlTemplate>
            <Border Margin="-3" CornerRadius="15" BorderBrush="#5EE1FF" BorderThickness="2" SnapsToDevicePixels="True"/>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Buttons. Every one has the same states: hover and press are a veil of the button's own text colour
         (so they work on dark and light glass), press also sinks 3%, disabled fades, Tab shows the ring.
         KBtnPrimary: the one main action of a screen. KBtnGlass: other actions. KBtnGhost: quiet actions
         in a row or a card corner. KBtnChip: small presets. KBtnIcon / KBtnIconClose: round icon buttons. -->
    <Style x:Key="KBtnPrimary" TargetType="Button">
      <Setter Property="Height" Value="36"/>
      <Setter Property="Padding" Value="20,0"/>
      <Setter Property="Foreground" Value="#FFFFFF"/>
      <Setter Property="Background" Value="{StaticResource KBrandFill}"/>
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="ExtraBold"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="SnapsToDevicePixels" Value="True"/>
      <Setter Property="FocusVisualStyle" Value="{StaticResource KFocusRing}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Grid x:Name="root" RenderTransformOrigin="0.5,0.5">
              <Border x:Name="lift" CornerRadius="18" Background="#8B3FE8" Opacity="0" Margin="8,10,8,-3" IsHitTestVisible="False">
                <Border.Effect>
                  <BlurEffect Radius="12"/>
                </Border.Effect>
              </Border>
              <Border CornerRadius="18" Background="{TemplateBinding Background}"/>
              <Border CornerRadius="18" IsHitTestVisible="False">
                <Border.Background>
                  <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                    <GradientStop Color="#38FFFFFF" Offset="0"/>
                    <GradientStop Color="#00FFFFFF" Offset="0.6"/>
                    <GradientStop Color="#26000000" Offset="1"/>
                  </LinearGradientBrush>
                </Border.Background>
              </Border>
              <Border x:Name="sheen" CornerRadius="18" Opacity="0" IsHitTestVisible="False">
                <Border.Background>
                  <LinearGradientBrush StartPoint="0,0" EndPoint="1,0.35">
                    <GradientStop Color="#00FFFFFF" Offset="-0.3"/>
                    <GradientStop Color="#59FFFFFF" Offset="-0.15"/>
                    <GradientStop Color="#00FFFFFF" Offset="0"/>
                  </LinearGradientBrush>
                </Border.Background>
              </Border>
              <Border x:Name="hov" CornerRadius="18" Background="{TemplateBinding Foreground}" Opacity="0" IsHitTestVisible="False"/>
              <Border CornerRadius="18" BorderThickness="1" IsHitTestVisible="False">
                <Border.BorderBrush>
                  <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                    <GradientStop Color="#A6FFFFFF" Offset="0"/>
                    <GradientStop Color="#33FFFFFF" Offset="0.45"/>
                    <GradientStop Color="#1AFFFFFF" Offset="1"/>
                  </LinearGradientBrush>
                </Border.BorderBrush>
              </Border>
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Trigger.EnterActions>
                  <BeginStoryboard>
                    <Storyboard>
                      <DoubleAnimation Storyboard.TargetName="hov" Storyboard.TargetProperty="Opacity" To="0.10" Duration="0:0:0.12"/>
                      <DoubleAnimation Storyboard.TargetName="lift" Storyboard.TargetProperty="Opacity" To="0.6" Duration="0:0:0.2"/>
                      <DoubleAnimation Storyboard.TargetName="sheen" Storyboard.TargetProperty="Opacity" To="1" Duration="0:0:0.05"/>
                      <DoubleAnimation Storyboard.TargetName="sheen" Storyboard.TargetProperty="(Panel.Background).(GradientBrush.GradientStops)[0].(GradientStop.Offset)" From="-0.3" To="1" Duration="0:0:0.6"/>
                      <DoubleAnimation Storyboard.TargetName="sheen" Storyboard.TargetProperty="(Panel.Background).(GradientBrush.GradientStops)[1].(GradientStop.Offset)" From="-0.15" To="1.15" Duration="0:0:0.6"/>
                      <DoubleAnimation Storyboard.TargetName="sheen" Storyboard.TargetProperty="(Panel.Background).(GradientBrush.GradientStops)[2].(GradientStop.Offset)" From="0" To="1.3" Duration="0:0:0.6"/>
                    </Storyboard>
                  </BeginStoryboard>
                </Trigger.EnterActions>
                <Trigger.ExitActions>
                  <BeginStoryboard>
                    <Storyboard>
                      <DoubleAnimation Storyboard.TargetName="hov" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.18"/>
                      <DoubleAnimation Storyboard.TargetName="lift" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.18"/>
                      <DoubleAnimation Storyboard.TargetName="sheen" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.1"/>
                    </Storyboard>
                  </BeginStoryboard>
                </Trigger.ExitActions>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="root" Property="RenderTransform">
                  <Setter.Value>
                    <ScaleTransform ScaleX="0.97" ScaleY="0.97"/>
                  </Setter.Value>
                </Setter>
                <Setter TargetName="root" Property="Opacity" Value="0.88"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="root" Property="Opacity" Value="0.4"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="KBtnGlass" TargetType="Button">
      <Setter Property="Height" Value="36"/>
      <Setter Property="Padding" Value="16,0"/>
      <Setter Property="Foreground" Value="#F5F7FC"/>
      <Setter Property="Background" Value="{StaticResource KGlassRaised}"/>
      <Setter Property="BorderBrush" Value="{StaticResource KEdge}"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="SnapsToDevicePixels" Value="True"/>
      <Setter Property="FocusVisualStyle" Value="{StaticResource KFocusRing}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Grid x:Name="root" RenderTransformOrigin="0.5,0.5">
              <Border CornerRadius="18" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                      BorderThickness="{TemplateBinding BorderThickness}"/>
              <Border x:Name="hov" CornerRadius="18" Background="{TemplateBinding Foreground}" Opacity="0" IsHitTestVisible="False"/>
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Trigger.EnterActions>
                  <BeginStoryboard>
                    <Storyboard>
                      <DoubleAnimation Storyboard.TargetName="hov" Storyboard.TargetProperty="Opacity" To="0.10" Duration="0:0:0.12"/>
                    </Storyboard>
                  </BeginStoryboard>
                </Trigger.EnterActions>
                <Trigger.ExitActions>
                  <BeginStoryboard>
                    <Storyboard>
                      <DoubleAnimation Storyboard.TargetName="hov" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.18"/>
                    </Storyboard>
                  </BeginStoryboard>
                </Trigger.ExitActions>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="root" Property="RenderTransform">
                  <Setter.Value>
                    <ScaleTransform ScaleX="0.97" ScaleY="0.97"/>
                  </Setter.Value>
                </Setter>
                <Setter TargetName="root" Property="Opacity" Value="0.85"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="root" Property="Opacity" Value="0.4"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="KBtnGhost" TargetType="Button">
      <Setter Property="Height" Value="28"/>
      <Setter Property="Padding" Value="12,0"/>
      <Setter Property="Foreground" Value="#D5DCEB"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="SnapsToDevicePixels" Value="True"/>
      <Setter Property="FocusVisualStyle" Value="{StaticResource KFocusRing}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Grid x:Name="root" RenderTransformOrigin="0.5,0.5">
              <Border CornerRadius="14" Background="{TemplateBinding Background}"/>
              <Border x:Name="hov" CornerRadius="14" Background="{TemplateBinding Foreground}" Opacity="0" IsHitTestVisible="False"/>
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Trigger.EnterActions>
                  <BeginStoryboard>
                    <Storyboard>
                      <DoubleAnimation Storyboard.TargetName="hov" Storyboard.TargetProperty="Opacity" To="0.12" Duration="0:0:0.12"/>
                    </Storyboard>
                  </BeginStoryboard>
                </Trigger.EnterActions>
                <Trigger.ExitActions>
                  <BeginStoryboard>
                    <Storyboard>
                      <DoubleAnimation Storyboard.TargetName="hov" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.18"/>
                    </Storyboard>
                  </BeginStoryboard>
                </Trigger.ExitActions>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="root" Property="RenderTransform">
                  <Setter.Value>
                    <ScaleTransform ScaleX="0.97" ScaleY="0.97"/>
                  </Setter.Value>
                </Setter>
                <Setter TargetName="root" Property="Opacity" Value="0.85"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="root" Property="Opacity" Value="0.4"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="KBtnChip" TargetType="Button">
      <Setter Property="Height" Value="28"/>
      <Setter Property="Padding" Value="12,0"/>
      <Setter Property="Foreground" Value="#D5DCEB"/>
      <Setter Property="Background" Value="#70101729"/>
      <Setter Property="BorderBrush" Value="{StaticResource KHairline}"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="FontFamily" Value="{StaticResource MonoFont}"/>
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="SnapsToDevicePixels" Value="True"/>
      <Setter Property="FocusVisualStyle" Value="{StaticResource KFocusRing}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Grid x:Name="root" RenderTransformOrigin="0.5,0.5">
              <Border CornerRadius="14" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                      BorderThickness="{TemplateBinding BorderThickness}"/>
              <Border x:Name="hov" CornerRadius="14" Background="{TemplateBinding Foreground}" Opacity="0" IsHitTestVisible="False"/>
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Trigger.EnterActions>
                  <BeginStoryboard>
                    <Storyboard>
                      <DoubleAnimation Storyboard.TargetName="hov" Storyboard.TargetProperty="Opacity" To="0.12" Duration="0:0:0.12"/>
                    </Storyboard>
                  </BeginStoryboard>
                </Trigger.EnterActions>
                <Trigger.ExitActions>
                  <BeginStoryboard>
                    <Storyboard>
                      <DoubleAnimation Storyboard.TargetName="hov" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.18"/>
                    </Storyboard>
                  </BeginStoryboard>
                </Trigger.ExitActions>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="root" Property="RenderTransform">
                  <Setter.Value>
                    <ScaleTransform ScaleX="0.97" ScaleY="0.97"/>
                  </Setter.Value>
                </Setter>
                <Setter TargetName="root" Property="Opacity" Value="0.85"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="root" Property="Opacity" Value="0.4"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="KBtnIcon" TargetType="Button">
      <Setter Property="Width" Value="30"/>
      <Setter Property="Height" Value="30"/>
      <Setter Property="Foreground" Value="#D5DCEB"/>
      <Setter Property="Background" Value="#70101729"/>
      <Setter Property="BorderBrush" Value="{StaticResource KHairline}"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="SnapsToDevicePixels" Value="True"/>
      <Setter Property="FocusVisualStyle" Value="{StaticResource KFocusRing}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Grid x:Name="root" RenderTransformOrigin="0.5,0.5">
              <Border CornerRadius="15" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                      BorderThickness="{TemplateBinding BorderThickness}"/>
              <Border x:Name="hov" CornerRadius="15" Background="{TemplateBinding Foreground}" Opacity="0" IsHitTestVisible="False"/>
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Trigger.EnterActions>
                  <BeginStoryboard>
                    <Storyboard>
                      <DoubleAnimation Storyboard.TargetName="hov" Storyboard.TargetProperty="Opacity" To="0.14" Duration="0:0:0.12"/>
                    </Storyboard>
                  </BeginStoryboard>
                </Trigger.EnterActions>
                <Trigger.ExitActions>
                  <BeginStoryboard>
                    <Storyboard>
                      <DoubleAnimation Storyboard.TargetName="hov" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.18"/>
                    </Storyboard>
                  </BeginStoryboard>
                </Trigger.ExitActions>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="root" Property="RenderTransform">
                  <Setter.Value>
                    <ScaleTransform ScaleX="0.94" ScaleY="0.94"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="root" Property="Opacity" Value="0.4"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="KBtnIconClose" TargetType="Button" BasedOn="{StaticResource KBtnIcon}">
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Grid x:Name="root" RenderTransformOrigin="0.5,0.5">
              <Border CornerRadius="15" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                      BorderThickness="{TemplateBinding BorderThickness}"/>
              <Border x:Name="hov" CornerRadius="15" Background="#E5484D" Opacity="0" IsHitTestVisible="False"/>
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter Property="Foreground" Value="#FFFFFF"/>
                <Trigger.EnterActions>
                  <BeginStoryboard>
                    <Storyboard>
                      <DoubleAnimation Storyboard.TargetName="hov" Storyboard.TargetProperty="Opacity" To="1" Duration="0:0:0.12"/>
                    </Storyboard>
                  </BeginStoryboard>
                </Trigger.EnterActions>
                <Trigger.ExitActions>
                  <BeginStoryboard>
                    <Storyboard>
                      <DoubleAnimation Storyboard.TargetName="hov" Storyboard.TargetProperty="Opacity" To="0" Duration="0:0:0.18"/>
                    </Storyboard>
                  </BeginStoryboard>
                </Trigger.ExitActions>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="root" Property="RenderTransform">
                  <Setter.Value>
                    <ScaleTransform ScaleX="0.94" ScaleY="0.94"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Text field: a soft rectangle (buttons are capsules, fields are not), dark well, cyan caret and focus edge. -->
    <Style x:Key="KInput" TargetType="TextBox">
      <Setter Property="Height" Value="36"/>
      <Setter Property="Padding" Value="12,0"/>
      <Setter Property="Background" Value="{StaticResource KWell}"/>
      <Setter Property="Foreground" Value="#F5F7FC"/>
      <Setter Property="BorderBrush" Value="{StaticResource KHairline}"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="CaretBrush" Value="#5EE1FF"/>
      <Setter Property="SelectionBrush" Value="#885EE1FF"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="SnapsToDevicePixels" Value="True"/>
      <Setter Property="FocusVisualStyle" Value="{x:Null}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border x:Name="bd" CornerRadius="12" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" Padding="{TemplateBinding Padding}">
              <ScrollViewer x:Name="PART_ContentHost" VerticalAlignment="Center" Margin="0"
                            HorizontalScrollBarVisibility="Hidden" VerticalScrollBarVisibility="Hidden"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="BorderBrush" Value="#59FFFFFF"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="bd" Property="BorderBrush" Value="#5EE1FF"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="bd" Property="Opacity" Value="0.5"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Check box: glass box, brand fill and a white tick when on. -->
    <Style x:Key="KCheck" TargetType="CheckBox">
      <Setter Property="Foreground" Value="#D5DCEB"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="SnapsToDevicePixels" Value="True"/>
      <Setter Property="FocusVisualStyle" Value="{StaticResource KFocusRingField}"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="CheckBox">
            <Grid Background="Transparent">
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="*"/>
              </Grid.ColumnDefinitions>
              <Grid Grid.Column="0" Width="18" Height="18" VerticalAlignment="Top" Margin="0,1,10,0">
                <Border x:Name="box" CornerRadius="5" Background="{StaticResource KWell}" BorderBrush="#59FFFFFF" BorderThickness="1"/>
                <Border x:Name="fill" CornerRadius="5" Background="{StaticResource KBrandFill}" Opacity="0"/>
                <Path x:Name="tick" Data="M4.2,9.4 L7.6,12.6 L13.8,5.8" Stroke="#FFFFFF" StrokeThickness="2"
                      StrokeStartLineCap="Round" StrokeEndLineCap="Round" StrokeLineJoin="Round" Opacity="0"/>
              </Grid>
              <ContentPresenter Grid.Column="1" VerticalAlignment="Center"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="IsChecked" Value="True">
                <Setter TargetName="fill" Property="Opacity" Value="1"/>
                <Setter TargetName="tick" Property="Opacity" Value="1"/>
              </Trigger>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="box" Property="BorderBrush" Value="#5EE1FF"/>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter Property="Opacity" Value="0.45"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Slim scroll bar for logs and long panels. -->
    <Style x:Key="KScrollThumb" TargetType="Thumb">
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Thumb">
            <Border x:Name="thumbBd" Background="#4DFFFFFF" CornerRadius="3" Margin="2,1"/>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="thumbBd" Property="Background" Value="#99FFFFFF"/>
              </Trigger>
              <Trigger Property="IsDragging" Value="True">
                <Setter TargetName="thumbBd" Property="Background" Value="#5EE1FF"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style x:Key="KScrollTrackBtn" TargetType="RepeatButton">
      <Setter Property="OverridesDefaultStyle" Value="True"/>
      <Setter Property="Focusable" Value="False"/>
      <Setter Property="IsTabStop" Value="False"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="RepeatButton">
            <Rectangle Fill="Transparent"/>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <Style TargetType="ScrollBar">
      <Setter Property="Width" Value="8"/>
      <Setter Property="MinWidth" Value="8"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Grid Background="Transparent" Margin="0,4">
              <Track x:Name="PART_Track" IsDirectionReversed="True">
                <Track.DecreaseRepeatButton>
                  <RepeatButton Style="{StaticResource KScrollTrackBtn}" Command="ScrollBar.PageUpCommand"/>
                </Track.DecreaseRepeatButton>
                <Track.Thumb>
                  <Thumb Style="{StaticResource KScrollThumb}" MinHeight="28"/>
                </Track.Thumb>
                <Track.IncreaseRepeatButton>
                  <RepeatButton Style="{StaticResource KScrollTrackBtn}" Command="ScrollBar.PageDownCommand"/>
                </Track.IncreaseRepeatButton>
              </Track>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Tooltip: the same glass, so a hint never pops up as a pale system box. -->
    <Style TargetType="ToolTip">
      <Setter Property="OverridesDefaultStyle" Value="True"/>
      <Setter Property="HasDropShadow" Value="False"/>
      <Setter Property="Foreground" Value="#F5F7FC"/>
      <Setter Property="FontFamily" Value="{StaticResource MonoFont}"/>
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ToolTip">
            <Border Background="#F20E1424" BorderBrush="#40FFFFFF" BorderThickness="1" CornerRadius="8" Padding="10,6">
              <ContentPresenter/>
            </Border>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
    <!-- KIT:END -->


    <!-- Luminous Neon-Glass Primary Pill CTA (Magenta -> Violet -> Electric Blue) -->
    <Style x:Key="LuminousPrimaryPill" TargetType="Button">
      <Setter Property="Background">
        <Setter.Value>
          <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
            <GradientStop Color="#E03B9D" Offset="0"/>
            <GradientStop Color="#9A3CF5" Offset="0.55"/>
            <GradientStop Color="#2B9BFF" Offset="1"/>
          </LinearGradientBrush>
        </Setter.Value>
      </Setter>
      <Setter Property="Foreground" Value="#F8FAFC"/>
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="ExtraBold"/>
      <Setter Property="FontSize" Value="12.5"/>
      <Setter Property="Padding" Value="22,10"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="BorderBrush" Value="#AAFFFFFF"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="19"
                    RenderTransformOrigin="0.5,0.5" SnapsToDevicePixels="True">
              <Border.Effect>
                <DropShadowEffect Color="#9A3CF5" BlurRadius="18" ShadowDepth="2" Direction="270" Opacity="0.60"/>
              </Border.Effect>
              <Grid>
                <Border Height="1" VerticalAlignment="Top" Margin="14,1,14,0" Background="#77FFFFFF" CornerRadius="1" IsHitTestVisible="False"/>
                <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background">
                  <Setter.Value>
                    <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                      <GradientStop Color="#F252B1" Offset="0"/>
                      <GradientStop Color="#B159FF" Offset="0.52"/>
                      <GradientStop Color="#47C2FF" Offset="1"/>
                    </LinearGradientBrush>
                  </Setter.Value>
                </Setter>
                <Setter TargetName="bd" Property="BorderBrush" Value="#3EE6FF"/>
                <Setter TargetName="bd" Property="Effect">
                  <Setter.Value>
                    <DropShadowEffect Color="#3EE6FF" BlurRadius="22" ShadowDepth="0" Opacity="0.72"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="bd" Property="RenderTransform">
                  <Setter.Value><ScaleTransform ScaleX="0.965" ScaleY="0.965"/></Setter.Value>
                </Setter>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Frosted Smoked-Glass Pill Button -->
    <Style x:Key="GlassPillBtn" TargetType="Button">
      <Setter Property="Background" Value="#78141C30"/>
      <Setter Property="Foreground" Value="#E8F0FC"/>
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="FontSize" Value="11.5"/>
      <Setter Property="Padding" Value="16,9"/>
      <Setter Property="BorderBrush" Value="#34FFFFFF"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="18"
                    RenderTransformOrigin="0.5,0.5" SnapsToDevicePixels="True">
              <Grid>
                <Border Height="1" VerticalAlignment="Top" Margin="12,1,12,0" Background="#28FFFFFF" CornerRadius="1" IsHitTestVisible="False"/>
                <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#A81E2B4A"/>
                <Setter TargetName="bd" Property="BorderBrush" Value="#AA3EE6FF"/>
                <Setter Property="Foreground" Value="#FFFFFF"/>
                <Setter TargetName="bd" Property="Effect">
                  <Setter.Value><DropShadowEffect Color="#3EE6FF" BlurRadius="14" ShadowDepth="0" Opacity="0.38"/></Setter.Value>
                </Setter>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="bd" Property="RenderTransform">
                  <Setter.Value><ScaleTransform ScaleX="0.97" ScaleY="0.97"/></Setter.Value>
                </Setter>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Frosted Glass Input Capsule -->
    <Style x:Key="GlassInputBox" TargetType="TextBox">
      <Setter Property="Background" Value="#9E090E1C"/>
      <Setter Property="Foreground" Value="#F4F7FC"/>
      <Setter Property="CaretBrush" Value="#3EE6FF"/>
      <Setter Property="SelectionBrush" Value="#889B4DFF"/>
      <Setter Property="BorderBrush" Value="#34FFFFFF"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Padding" Value="13,8"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="13"
                    Padding="{TemplateBinding Padding}" SnapsToDevicePixels="True">
              <ScrollViewer x:Name="PART_ContentHost" VerticalAlignment="Center" Margin="0"
                            HorizontalScrollBarVisibility="Hidden" VerticalScrollBarVisibility="Hidden"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="BorderBrush" Value="#773EE6FF"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="bd" Property="BorderBrush" Value="#3EE6FF"/>
                <Setter TargetName="bd" Property="Effect">
                  <Setter.Value><DropShadowEffect Color="#3EE6FF" BlurRadius="12" ShadowDepth="0" Opacity="0.35"/></Setter.Value>
                </Setter>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Translucent Floating Window Controls -->
    <Style x:Key="WinCtrlBtn" TargetType="Button">
      <Setter Property="Background" Value="#550C111D"/>
      <Setter Property="Foreground" Value="#D6E0F2"/>
      <Setter Property="Width" Value="32"/>
      <Setter Property="Height" Value="28"/>
      <Setter Property="BorderBrush" Value="#26FFFFFF"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="14">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#AA1E2A44"/>
                <Setter TargetName="bd" Property="BorderBrush" Value="#AA3EE6FF"/>
                <Setter Property="Foreground" Value="#FFFFFF"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="WinCloseBtn" TargetType="Button" BasedOn="{StaticResource WinCtrlBtn}">
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="14">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#E03850"/>
                <Setter TargetName="bd" Property="BorderBrush" Value="#FF8599"/>
                <Setter Property="Foreground" Value="#FFFFFF"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <!-- Outer Full-Bleed 16:9 Cinematic Storm Glass Shell (1200x676 inner matches kafka_hero.png 1:1) -->
  <Border CornerRadius="20" Background="#0C111D" BorderBrush="#483EE6FF" BorderThickness="1.1" Margin="12">
    <Border.Effect>
      <DropShadowEffect Color="#000000" BlurRadius="28" ShadowDepth="6" Direction="270" Opacity="0.78"/>
    </Border.Effect>

    <Border CornerRadius="19" ClipToBounds="True">
      <Grid>
        <!-- LAYER 0: FULL-BLEED BESPOKE KAFKA INSTALLER HERO + LEFT FROSTED BLUR LENS -->
        <Image x:Name="HeroImage" Stretch="UniformToFill" HorizontalAlignment="Right" VerticalAlignment="Center"/>

        <Border HorizontalAlignment="Left" Width="676" Margin="12,12,0,12" CornerRadius="18" ClipToBounds="True" Opacity="0.78" IsHitTestVisible="False">
          <Image x:Name="HeroBlurImage" Width="1200" Height="676" HorizontalAlignment="Left" VerticalAlignment="Center" Stretch="UniformToFill" Margin="-12,-12,0,0">
            <Image.Effect><BlurEffect Radius="26" RenderingBias="Performance"/></Image.Effect>
          </Image>
        </Border>

        <Rectangle IsHitTestVisible="False">
          <Rectangle.Fill>
            <LinearGradientBrush StartPoint="0,0.5" EndPoint="1,0.5">
              <GradientStop Color="#C20A1022" Offset="0.00"/>
              <GradientStop Color="#AA0E162E" Offset="0.46"/>
              <GradientStop Color="#54121B36" Offset="0.56"/>
              <GradientStop Color="#000C111D" Offset="0.65"/>
              <GradientStop Color="#000C111D" Offset="1.00"/>
            </LinearGradientBrush>
          </Rectangle.Fill>
        </Rectangle>

        <!-- LAYER 1: GLOWING BLUE & PURPLE ORBITAL ENERGY RINGS AROUND KAFKA -->
        <Canvas IsHitTestVisible="False" HorizontalAlignment="Right" VerticalAlignment="Center" Width="560" Height="640" Margin="0,0,-10,0">
          <Ellipse Canvas.Left="95" Canvas.Top="18" Width="455" Height="455"
                   StrokeThickness="2.2" StrokeDashArray="24 8 6 10" Opacity="0.46" RenderTransformOrigin="0.5,0.5">
            <Ellipse.Stroke>
              <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                <GradientStop Color="#3EE6FF" Offset="0"/>
                <GradientStop Color="#6378FF" Offset="0.42"/>
                <GradientStop Color="#A855F7" Offset="0.75"/>
                <GradientStop Color="#C82E86" Offset="1"/>
              </LinearGradientBrush>
            </Ellipse.Stroke>
            <Ellipse.Effect><DropShadowEffect Color="#3EE6FF" BlurRadius="22" ShadowDepth="0" Opacity="0.85"/></Ellipse.Effect>
            <Ellipse.RenderTransform><RotateTransform x:Name="StageOuterRot" Angle="0"/></Ellipse.RenderTransform>
          </Ellipse>
          <Ellipse Canvas.Left="138" Canvas.Top="61" Width="369" Height="369"
                   StrokeThickness="1.8" StrokeDashArray="12 10 3 8" Opacity="0.42" RenderTransformOrigin="0.5,0.5">
            <Ellipse.Stroke>
              <LinearGradientBrush StartPoint="1,0" EndPoint="0,1">
                <GradientStop Color="#B44CFF" Offset="0"/>
                <GradientStop Color="#3EE6FF" Offset="0.55"/>
                <GradientStop Color="#C82E86" Offset="1"/>
              </LinearGradientBrush>
            </Ellipse.Stroke>
            <Ellipse.Effect><DropShadowEffect Color="#A855F7" BlurRadius="20" ShadowDepth="0" Opacity="0.85"/></Ellipse.Effect>
            <Ellipse.RenderTransform><RotateTransform x:Name="StageInnerRot" Angle="45"/></Ellipse.RenderTransform>
          </Ellipse>
        </Canvas>

        <!-- Sweeping storm-light beam -->
        <Rectangle Height="14" VerticalAlignment="Top" IsHitTestVisible="False" Opacity="0.11">
          <Rectangle.Fill>
            <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
              <GradientStop Color="#003EE6FF" Offset="0"/>
              <GradientStop Color="#AA3EE6FF" Offset="0.5"/>
              <GradientStop Color="#AA9B4DFF" Offset="0.6"/>
              <GradientStop Color="#00C82E86" Offset="1"/>
            </LinearGradientBrush>
          </Rectangle.Fill>
          <Rectangle.RenderTransform><TranslateTransform x:Name="VhsTrackY" Y="-24"/></Rectangle.RenderTransform>
        </Rectangle>

        <!-- MINIMAL 2027 LIQUID-GLASS TOP BAR (Zero VCR/PLAY clutter!) -->
        <Border x:Name="DragBar" VerticalAlignment="Top" Height="44" Background="Transparent" Padding="24,10,16,0">
          <Grid>
            <Border HorizontalAlignment="Left" VerticalAlignment="Center" Background="#5210182E" BorderBrush="#34FFFFFF" BorderThickness="1" CornerRadius="12" Padding="11,4">
              <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                <Ellipse Width="6" Height="6" Fill="#A855F7" Margin="0,0,8,0"/>
                <TextBlock Text="INSTALLER  &#x00B7;  SPOKEN PLAYERS SAPI-5" Foreground="#D4E2FA" FontSize="9.5" FontWeight="Bold"/>
              </StackPanel>
            </Border>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
              <Button x:Name="MinBtn" Style="{StaticResource WinCtrlBtn}" ToolTip="Minimize" Margin="0,0,6,0">
                <Path Width="10" Height="2" Stretch="Uniform" Fill="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}" Data="M0,0 H10 V1.5 H0 Z"/>
              </Button>
              <Button x:Name="CloseBtn" Style="{StaticResource WinCloseBtn}" ToolTip="Close">
                <Path Width="10" Height="10" Stretch="Uniform" Stroke="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}" StrokeThickness="1.7" Data="M1,1 L9,9 M9,1 L1,9"/>
              </Button>
            </StackPanel>
          </Grid>
        </Border>

        <!-- LEFT FROSTED GLASS INSTALLER STUDIO (648px wide, leaving Kafka 100% open on right) -->
        <Grid HorizontalAlignment="Left" Width="648" Margin="24,44,0,16">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>

          <!-- HEADER: GLOWING BLUE-PURPLE AVATAR RINGS + TITLE -->
          <Grid Grid.Row="0" Margin="0,4,0,14">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="*"/>
            </Grid.ColumnDefinitions>
            <Grid Grid.Column="0" Width="96" Height="96" Margin="0,0,16,0" VerticalAlignment="Center">
              <Ellipse Width="94" Height="94" StrokeThickness="2.6" StrokeDashArray="18 5 4 5" RenderTransformOrigin="0.5,0.5">
                <Ellipse.Stroke>
                  <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                    <GradientStop Color="#3EE6FF" Offset="0"/>
                    <GradientStop Color="#6378FF" Offset="0.45"/>
                    <GradientStop Color="#A855F7" Offset="0.8"/>
                    <GradientStop Color="#E03B9D" Offset="1"/>
                  </LinearGradientBrush>
                </Ellipse.Stroke>
                <Ellipse.Effect><DropShadowEffect Color="#3EE6FF" BlurRadius="18" ShadowDepth="0" Opacity="0.85"/></Ellipse.Effect>
                <Ellipse.RenderTransform><RotateTransform x:Name="AvOuterRot" Angle="0"/></Ellipse.RenderTransform>
              </Ellipse>
              <Ellipse Width="82" Height="82" StrokeThickness="1.8" StrokeDashArray="10 6" RenderTransformOrigin="0.5,0.5">
                <Ellipse.Stroke>
                  <LinearGradientBrush StartPoint="1,0" EndPoint="0,1">
                    <GradientStop Color="#C084FC" Offset="0"/>
                    <GradientStop Color="#3EE6FF" Offset="0.55"/>
                    <GradientStop Color="#9A3CF5" Offset="1"/>
                  </LinearGradientBrush>
                </Ellipse.Stroke>
                <Ellipse.RenderTransform><RotateTransform x:Name="AvInnerRot" Angle="90"/></Ellipse.RenderTransform>
              </Ellipse>
              <Grid Width="72" Height="72">
                <Grid.Clip><EllipseGeometry Center="36,36" RadiusX="36" RadiusY="36"/></Grid.Clip>
                <Image x:Name="AvatarImg" Width="88" Height="88" Margin="-8" Stretch="UniformToFill"/>
              </Grid>
            </Grid>

            <StackPanel Grid.Column="1" VerticalAlignment="Center">
              <TextBlock x:Name="HeroTitle" Text="TRUE KAFKA TTS" Foreground="#F8FAFC"
                         FontFamily="{StaticResource DisplayFont}" FontSize="26" FontWeight="Black">
                <TextBlock.Effect><DropShadowEffect Color="#060912" BlurRadius="18" ShadowDepth="2" Direction="270" Opacity="0.95"/></TextBlock.Effect>
              </TextBlock>
              <StackPanel Orientation="Horizontal" Margin="0,3,0,5">
                <TextBlock x:Name="ModeBadge" Text="FRESH INSTALL" Foreground="#7CEBFF" FontFamily="{StaticResource DisplayFont}" FontSize="12" FontWeight="ExtraBold"/>
                <TextBlock Text="  &#x00B7;  " Foreground="#607294" FontSize="12"/>
                <TextBlock x:Name="GpuLabel" Text="Scanning GPU..." Foreground="#D8E4FA" FontSize="11" VerticalAlignment="Center"/>
              </StackPanel>
              <TextBlock x:Name="DiskLabel" Text="Checking disk..." Foreground="#8FA3C8" FontSize="10"/>
            </StackPanel>
          </Grid>

          <!-- ==================== PANEL A: PERSONALIZE & INSTALL ==================== -->
          <Grid x:Name="SetupPanel" Grid.Row="1" Visibility="Visible">
            <Grid.RowDefinitions>
              <RowDefinition Height="Auto"/>
              <RowDefinition Height="*"/>
              <RowDefinition Height="Auto"/>
            </Grid.RowDefinitions>

            <!-- Auto-detected WoW & Spoken Players Addon Tinted Liquid-Glass Strip -->
            <Border Grid.Row="0" BorderThickness="1.1" CornerRadius="18" Margin="0,0,0,12" ClipToBounds="True">
              <Border.BorderBrush>
                <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                  <GradientStop Color="#72FFFFFF" Offset="0"/>
                  <GradientStop Color="#3A3EE6FF" Offset="0.5"/>
                  <GradientStop Color="#30A855F7" Offset="1"/>
                </LinearGradientBrush>
              </Border.BorderBrush>
              <Border.Background>
                <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                  <GradientStop Color="#8C182442" Offset="0"/>
                  <GradientStop Color="#74101830" Offset="1"/>
                </LinearGradientBrush>
              </Border.Background>
              <Grid>
                <Rectangle IsHitTestVisible="False">
                  <Rectangle.Fill>
                    <LinearGradientBrush StartPoint="0,0" EndPoint="0.6,1">
                      <GradientStop Color="#22FFFFFF" Offset="0"/>
                      <GradientStop Color="#00FFFFFF" Offset="0.6"/>
                    </LinearGradientBrush>
                  </Rectangle.Fill>
                </Rectangle>
                <StackPanel Margin="16,11">
                  <StackPanel Orientation="Horizontal" Margin="0,0,0,3">
                    <TextBlock Text="WORLD OF WARCRAFT &amp; ADDON CHECK" Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontSize="10.5" FontWeight="ExtraBold"/>
                    <TextBlock Text="  &#x00B7;  " Foreground="#607294" FontSize="10.5"/>
                    <TextBlock x:Name="SourceLabel" Text="Offline Kit Ready" Foreground="#C084FC" FontSize="10" FontWeight="Bold" VerticalAlignment="Center"/>
                  </StackPanel>
                  <TextBlock x:Name="WowHintLabel" Text="Checking WoW..." Foreground="#E8F0FC" FontSize="10.5" LineHeight="15.5" TextWrapping="Wrap"/>
                </StackPanel>
              </Grid>
            </Border>

            <!-- Tinted Liquid-Glass Configuration Card -->
            <Border Grid.Row="1" BorderThickness="1.1" CornerRadius="20" Margin="0,0,0,14" ClipToBounds="True">
              <Border.BorderBrush>
                <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                  <GradientStop Color="#5EFFFFFF" Offset="0"/>
                  <GradientStop Color="#283EE6FF" Offset="0.5"/>
                  <GradientStop Color="#24A855F7" Offset="1"/>
                </LinearGradientBrush>
              </Border.BorderBrush>
              <Border.Background>
                <LinearGradientBrush StartPoint="0,0" EndPoint="0.5,1">
                  <GradientStop Color="#88121B34" Offset="0"/>
                  <GradientStop Color="#780C1225" Offset="1"/>
                </LinearGradientBrush>
              </Border.Background>
              <Grid>
                <Rectangle IsHitTestVisible="False">
                  <Rectangle.Fill>
                    <LinearGradientBrush StartPoint="0,0" EndPoint="0.5,0.8">
                      <GradientStop Color="#1AFFFFFF" Offset="0"/>
                      <GradientStop Color="#00FFFFFF" Offset="0.5"/>
                    </LinearGradientBrush>
                  </Rectangle.Fill>
                </Rectangle>
                <StackPanel Margin="18,15">
                  <TextBlock Text="YOUR NAME (HOW KAFKA GREETS YOU)" Foreground="#8FA3C8" FontSize="9.5" FontWeight="Bold" Margin="2,0,0,5"/>
                  <TextBox x:Name="PlayerNameBox" Style="{StaticResource GlassInputBox}" Text="Louie" Margin="0,0,0,4"/>
                  <TextBlock Text="Used in voice tests &amp; greetings (e.g. Louis is automatically spoken as Louie; editable anytime)." Foreground="#6F82A8" FontSize="9.5" Margin="2,0,0,13"/>

                  <TextBlock Text="INSTALL FOLDER" Foreground="#8FA3C8" FontSize="9.5" FontWeight="Bold" Margin="2,0,0,5"/>
                  <Grid Margin="0,0,0,14">
                    <Grid.ColumnDefinitions>
                      <ColumnDefinition Width="*"/>
                      <ColumnDefinition Width="Auto"/>
                    </Grid.ColumnDefinitions>
                    <TextBox x:Name="InstallDirBox" Grid.Column="0" Style="{StaticResource GlassInputBox}" Margin="0,0,8,0"/>
                    <Button x:Name="BrowseDirBtn" Grid.Column="1" Content="BROWSE..." Style="{StaticResource GlassPillBtn}" Padding="15,8" FontSize="10.5"/>
                  </Grid>

                  <CheckBox x:Name="ChkTasks" IsChecked="True" Foreground="#F2F6FC" FontSize="11.5" Margin="2,0,0,12">
                    <TextBlock Text="Start Kafka voice server &amp; glowing tray icon automatically when Windows boots (recommended)" TextWrapping="Wrap"/>
                  </CheckBox>

                  <Border Background="#700B1120" BorderBrush="#22FFFFFF" BorderThickness="1" CornerRadius="12" Padding="13,10">
                    <TextBlock Foreground="#CBD5E7" FontSize="10" LineHeight="15.5" TextWrapping="Wrap"
                               Text="Includes Qwen3-TTS 1.7B GPU voice + instant Kafka Piper CPU fallback + per-PC signed 64-bit Rust SAPI 5 bridge ('Spoken Players Kafka') + live Voice Studio chatbox."/>
                  </Border>
                </StackPanel>
              </Grid>
            </Border>

            <!-- Action Capsule Row -->
            <Grid Grid.Row="2">
              <StackPanel Orientation="Horizontal" HorizontalAlignment="Left">
                <Button x:Name="InstallBtn" Style="{StaticResource LuminousPrimaryPill}" Margin="0,0,9,0">
                  <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                    <Path Width="9" Height="10" Stretch="Uniform" Fill="#FFFFFF" Data="M1,0 L10,5.5 L1,11 Z" Margin="1,0,8,0"/>
                    <TextBlock Text="INSTALL TRUE KAFKA TTS" VerticalAlignment="Center"/>
                  </StackPanel>
                </Button>
                <Button x:Name="GuidePreviewBtn" Content="SETUP GUIDE" Style="{StaticResource GlassPillBtn}" Margin="0,0,8,0"/>
                <Button x:Name="HelperPreviewBtn" Content="VOICE STUDIO" Style="{StaticResource GlassPillBtn}"/>
              </StackPanel>
              <Button x:Name="CancelBtn" Content="CANCEL" Style="{StaticResource GlassPillBtn}" Foreground="#F4B99D" HorizontalAlignment="Right"/>
            </Grid>
          </Grid>

          <!-- ==================== PANEL B: LIVE 7-STEP PROGRESS ==================== -->
          <Grid x:Name="ProgressPanel" Grid.Row="1" Visibility="Collapsed">
            <Grid.RowDefinitions>
              <RowDefinition Height="Auto"/>
              <RowDefinition Height="Auto"/>
              <RowDefinition Height="*"/>
              <RowDefinition Height="Auto"/>
            </Grid.RowDefinitions>

            <Border Grid.Row="0" Background="#A211192E" BorderBrush="#3E58A6FF" BorderThickness="1" CornerRadius="16" Padding="16,12" Margin="0,0,0,10">
              <StackPanel>
                <Grid>
                  <TextBlock x:Name="StepTitle" Text="INITIALIZING TRUE KAFKA TTS..." Foreground="#F8FAFC"
                             FontFamily="{StaticResource DisplayFont}" FontSize="14.5" FontWeight="ExtraBold"/>
                  <TextBlock x:Name="StepPct" Text="0%" Foreground="#7CEBFF" FontFamily="{StaticResource DisplayFont}" FontSize="15.5" FontWeight="ExtraBold" HorizontalAlignment="Right"/>
                </Grid>
                <Border x:Name="ProgTrack" Height="10" Background="#90080D18" CornerRadius="5" Margin="0,9,0,6" ClipToBounds="True">
                  <Border x:Name="ProgressFill" HorizontalAlignment="Left" Width="20" CornerRadius="5">
                    <Border.Background>
                      <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                        <GradientStop Color="#E03B9D" Offset="0"/>
                        <GradientStop Color="#9A3CF5" Offset="0.5"/>
                        <GradientStop Color="#3EE6FF" Offset="1"/>
                      </LinearGradientBrush>
                    </Border.Background>
                  </Border>
                </Border>
                <TextBlock x:Name="StepSub" Text="Hands-free setup running... keep this window open." Foreground="#96AAD0" FontSize="10"/>
              </StackPanel>
            </Border>

            <UniformGrid Grid.Row="1" Columns="7" Margin="0,0,0,10">
              <Border x:Name="Chip1" Background="#80131C31" BorderBrush="#26FFFFFF" BorderThickness="1" CornerRadius="10" Padding="5,5" Margin="0,0,3,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="01 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10"/><TextBlock x:Name="Chip1T" Text="CHECK" Foreground="#96AAD0" FontSize="9" VerticalAlignment="Center"/></StackPanel></Border>
              <Border x:Name="Chip2" Background="#80131C31" BorderBrush="#26FFFFFF" BorderThickness="1" CornerRadius="10" Padding="5,5" Margin="2,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="02 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10"/><TextBlock x:Name="Chip2T" Text="SIGN" Foreground="#96AAD0" FontSize="9" VerticalAlignment="Center"/></StackPanel></Border>
              <Border x:Name="Chip3" Background="#80131C31" BorderBrush="#26FFFFFF" BorderThickness="1" CornerRadius="10" Padding="5,5" Margin="2,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="03 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10"/><TextBlock x:Name="Chip3T" Text="PYTHON" Foreground="#96AAD0" FontSize="9" VerticalAlignment="Center"/></StackPanel></Border>
              <Border x:Name="Chip4" Background="#80131C31" BorderBrush="#26FFFFFF" BorderThickness="1" CornerRadius="10" Padding="5,5" Margin="2,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="04 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10"/><TextBlock x:Name="Chip4T" Text="SERVER" Foreground="#96AAD0" FontSize="9" VerticalAlignment="Center"/></StackPanel></Border>
              <Border x:Name="Chip5" Background="#80131C31" BorderBrush="#26FFFFFF" BorderThickness="1" CornerRadius="10" Padding="5,5" Margin="2,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="05 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10"/><TextBlock x:Name="Chip5T" Text="SAPI-5" Foreground="#96AAD0" FontSize="9" VerticalAlignment="Center"/></StackPanel></Border>
              <Border x:Name="Chip6" Background="#80131C31" BorderBrush="#26FFFFFF" BorderThickness="1" CornerRadius="10" Padding="5,5" Margin="2,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="06 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10"/><TextBlock x:Name="Chip6T" Text="TRAY" Foreground="#96AAD0" FontSize="9" VerticalAlignment="Center"/></StackPanel></Border>
              <Border x:Name="Chip7" Background="#80131C31" BorderBrush="#26FFFFFF" BorderThickness="1" CornerRadius="10" Padding="5,5" Margin="3,0,0,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="07 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10"/><TextBlock x:Name="Chip7T" Text="TEST" Foreground="#96AAD0" FontSize="9" VerticalAlignment="Center"/></StackPanel></Border>
            </UniformGrid>

            <Border Grid.Row="2" Background="#A6090E1B" BorderBrush="#24FFFFFF" BorderThickness="1" CornerRadius="16" Padding="10">
              <TextBox x:Name="LogBox" Background="Transparent" Foreground="#DCE6F8" BorderThickness="0"
                       IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" FontSize="10.5"/>
            </Border>

            <Grid x:Name="DoneDock" Grid.Row="3" Margin="0,12,0,0" Visibility="Collapsed">
              <StackPanel Orientation="Horizontal" HorizontalAlignment="Left">
                <Button x:Name="DoneHelperBtn" Content="OPEN VOICE STUDIO" Style="{StaticResource LuminousPrimaryPill}" Margin="0,0,8,0"/>
                <Button x:Name="DoneGuideBtn" Content="SETUP GUIDE" Style="{StaticResource GlassPillBtn}" Margin="0,0,8,0"/>
                <Button x:Name="DoneTestBtn" Content="TEST VOICE" Style="{StaticResource GlassPillBtn}" Margin="0,0,8,0"/>
                <Button x:Name="DoneSimBtn" Content="SIMULATE WOW" Style="{StaticResource GlassPillBtn}"/>
              </StackPanel>
              <Button x:Name="DoneCloseBtn" Content="FINISH" Style="{StaticResource GlassPillBtn}" Foreground="#7CEBFF" HorizontalAlignment="Right"/>
            </Grid>
          </Grid>

          <!-- FOOTER TELEMETRY -->
          <Grid Grid.Row="2" Margin="4,10,4,0">
            <TextBlock Text="QWEN3-TTS 1.7B GPU  &#x00B7;  PIPER CPU BACKUP  &#x00B7;  SIGNED RUST SAPI-5" Foreground="#7387AD" FontSize="9.5"/>
            <TextBlock x:Name="FooterGh" Text="github.com/T-J-X/True-Kafka-TTS" Foreground="#3EE6FF" FontSize="9.5" HorizontalAlignment="Right" Cursor="Hand"/>
          </Grid>
        </Grid>

        <!-- SIGNATURE BOTTOM-RIGHT FROSTED-GLASS BY TJX LOCKUP -->
        <Border x:Name="TjxBadge" HorizontalAlignment="Right" VerticalAlignment="Bottom" Margin="0,0,22,16"
                Background="#9E090E1C" BorderBrush="#38FFFFFF" BorderThickness="1" CornerRadius="15" Padding="13,5"
                Cursor="Hand" ToolTip="Open https://github.com/T-J-X/True-Kafka-TTS">
          <Border.Effect><DropShadowEffect Color="#000000" BlurRadius="18" ShadowDepth="3" Direction="270" Opacity="0.72"/></Border.Effect>
          <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
            <TextBlock Text="BY" Foreground="#D4E2FA" FontFamily="{StaticResource DisplayFont}" FontSize="10.5" FontWeight="ExtraBold"
                       VerticalAlignment="Center" Margin="0,0,8,0"/>
            <Grid Width="134" Height="54" ClipToBounds="False">
              <Image x:Name="LogoCyan" Width="134" Height="54" Stretch="Uniform" Opacity="0">
                <Image.RenderTransform>
                  <TransformGroup><SkewTransform x:Name="LogoCyanSkew" AngleX="0"/><TranslateTransform x:Name="LogoCyanTx" X="0" Y="0"/></TransformGroup>
                </Image.RenderTransform>
              </Image>
              <Image x:Name="LogoMag" Width="134" Height="54" Stretch="Uniform" Opacity="0">
                <Image.RenderTransform>
                  <TransformGroup><SkewTransform x:Name="LogoMagSkew" AngleX="0"/><TranslateTransform x:Name="LogoMagTx" X="0" Y="0"/></TransformGroup>
                </Image.RenderTransform>
              </Image>
              <Image x:Name="LogoBase" Width="134" Height="54" Stretch="Uniform">
                <Image.Effect><DropShadowEffect Color="#7C6BFF" BlurRadius="16" ShadowDepth="0" Opacity="0.72"/></Image.Effect>
                <Image.RenderTransform>
                  <TransformGroup><SkewTransform x:Name="LogoBaseSkew" AngleX="0"/><TranslateTransform x:Name="LogoBaseTx" X="0" Y="0"/></TransformGroup>
                </Image.RenderTransform>
              </Image>
              <Image x:Name="LogoTear" Width="134" Height="54" Stretch="Uniform" Opacity="0">
                <Image.RenderTransform><TranslateTransform x:Name="LogoTearTx" X="0" Y="0"/></Image.RenderTransform>
              </Image>
            </Grid>
          </StackPanel>
        </Border>
      </Grid>
    </Border>
  </Border>
</Window>
'@
$xamlResolved = $xamlRaw.Replace('__DISPLAY_FONT__', $DisplayFontSpec).Replace('__MONO_FONT__', $MonoFontSpec)
$window = [Windows.Markup.XamlReader]::Parse($xamlResolved)

function Find-El([string]$name) { return $window.FindName($name) }

function Load-Bitmap([string]$path) {
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    $bi = New-Object Windows.Media.Imaging.BitmapImage
    $bi.BeginInit()
    $bi.UriSource = New-Object Uri($path)
    $bi.CacheOption = [Windows.Media.Imaging.BitmapCacheOption]::OnLoad
    $bi.EndInit()
    $bi.Freeze()
    return $bi
}

$heroBmp = Load-Bitmap $HeroPath
if ($heroBmp) {
    (Find-El 'HeroImage').Source = $heroBmp
    (Find-El 'HeroBlurImage').Source = $heroBmp
}
$avBmp = Load-Bitmap $AvatarPath
if ($avBmp) { (Find-El 'AvatarImg').Source = $avBmp }
$icoBmp = Load-Bitmap (Join-Path $Assets 'kafka_app.ico')
if (-not $icoBmp) { $icoBmp = Load-Bitmap (Join-Path $Assets 'kafka_ring_green.png') }
if ($icoBmp) { $window.Icon = $icoBmp }
$logoBmp     = Load-Bitmap $LogoPath
$logoCyanBmp = Load-Bitmap (Join-Path $Assets 'tjx_logo_cyan.png')
$logoMagBmp  = Load-Bitmap (Join-Path $Assets 'tjx_logo_mag.png')
if ($logoBmp) {
    (Find-El 'LogoBase').Source = $logoBmp
    (Find-El 'LogoTear').Source = $logoBmp
    (Find-El 'LogoCyan').Source = if ($logoCyanBmp) { $logoCyanBmp } else { $logoBmp }
    (Find-El 'LogoMag').Source  = if ($logoMagBmp)  { $logoMagBmp }  else { $logoBmp }
}

function Start-RingSpin([string]$rotName, [double]$from, [double]$to, [double]$seconds) {
    try {
        $anim = New-Object Windows.Media.Animation.DoubleAnimation($from, $to, [TimeSpan]::FromSeconds($seconds))
        $anim.RepeatBehavior = [Windows.Media.Animation.RepeatBehavior]::Forever
        (Find-El $rotName).BeginAnimation([Windows.Media.RotateTransform]::AngleProperty, $anim)
    } catch { }
}
Start-RingSpin 'AvOuterRot'    0   360  16
Start-RingSpin 'AvInnerRot'    360 0    11
Start-RingSpin 'StageOuterRot' 0   360  38
Start-RingSpin 'StageInnerRot' 360 0    26

$dot = [char]0x00B7
(Find-El 'ModeBadge').Text = $modeText
(Find-El 'GpuLabel').Text = $gpuText
(Find-El 'SourceLabel').Text = $sourceText
(Find-El 'DiskLabel').Text = "Disk $drive $freeGB GB free  $dot  User: $(Get-PlayingUser)"
(Find-El 'WowHintLabel').Text = $wowAddonHint
(Find-El 'PlayerNameBox').Text = $PlayerName
(Find-El 'InstallDirBox').Text = $InstallDir

(Find-El 'DragBar').Add_MouseLeftButtonDown({ try { $window.DragMove() } catch { } })
(Find-El 'MinBtn').Add_Click({ $window.WindowState = 'Minimized' })
(Find-El 'CloseBtn').Add_Click({ $window.Close() })
(Find-El 'CancelBtn').Add_Click({ $window.Close() })
(Find-El 'DoneCloseBtn').Add_Click({ $window.Close() })
(Find-El 'TjxBadge').Add_MouseLeftButtonUp({ Start-Process $ProjectGitHub })
(Find-El 'FooterGh').Add_MouseLeftButtonUp({ Start-Process $ProjectGitHub })

function Update-DirTelemetry([string]$dirPath) {
    if (-not $dirPath -or -not $dirPath.Trim()) { return }
    $cleanDir = $dirPath.Trim().TrimEnd('\')
    $drv = try { [IO.Path]::GetPathRoot($cleanDir) } catch { $drive }
    $gb = try { [Math]::Floor((New-Object IO.DriveInfo $drv).AvailableFreeSpace / 1GB) } catch { 0 }
    $ex = Test-Path -LiteralPath (Join-Path $cleanDir 'server\kafka_server.py')
    (Find-El 'ModeBadge').Text = if ($ex) { 'UPGRADE READY' } else { 'FRESH INSTALL' }
    (Find-El 'DiskLabel').Text = "Disk $drv $gb GB free  $dot  User: $(Get-PlayingUser)"
}

(Find-El 'BrowseDirBtn').Add_Click({
    $dlg = New-Object System.Windows.Forms.FolderBrowserDialog
    $dlg.Description = 'Choose where to install True Kafka TTS'
    $dlg.ShowNewFolderButton = $true
    $cur = (Find-El 'InstallDirBox').Text.Trim()
    if ($cur -and (Test-Path -LiteralPath $cur)) {
        $dlg.SelectedPath = $cur
    } else {
        $parent = try { Split-Path $cur -Parent } catch { $env:ProgramFiles }
        if ($parent -and (Test-Path -LiteralPath $parent)) { $dlg.SelectedPath = $parent }
    }
    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK -and $dlg.SelectedPath) {
        $picked = $dlg.SelectedPath.TrimEnd('\')
        if ((Split-Path $picked -Leaf) -ine 'KafkaTTS') { $picked = Join-Path $picked 'KafkaTTS' }
        (Find-El 'InstallDirBox').Text = $picked
        Update-DirTelemetry $picked
    }
    $dlg.Dispose()
})
(Find-El 'InstallDirBox').Add_LostFocus({ Update-DirTelemetry (Find-El 'InstallDirBox').Text })

(Find-El 'GuidePreviewBtn').Add_Click({
    $g = Join-Path $PSScriptRoot 'tutorial.html'
    if (Test-Path -LiteralPath $g) { Start-Process $g }
})
(Find-El 'HelperPreviewBtn').Add_Click({
    $ui = Join-Path $PSScriptRoot 'helper-ui.ps1'
    if (Test-Path -LiteralPath $ui) {
        Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -WindowStyle Hidden `
            -ArgumentList '-STA', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$ui`""
    } else { Start-Process (Join-Path $PSScriptRoot 'tutorial.html') }
})

# ---- Live Motion Timer (sweeping storm beam, clock, multi-slice VHS glitch on BY TJX logo) ----
$startUtc = Get-Date
$script:tickCount = 0
$script:trackY = -24.0
$logoCyanEl = Find-El 'LogoCyan'
$logoMagEl  = Find-El 'LogoMag'
$logoTearEl = Find-El 'LogoTear'

$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(65)
$timer.Add_Tick({
    $script:tickCount++
    $script:trackY += 3.0
    if ($script:trackY -gt 710) { $script:trackY = -140 }
    (Find-El 'VhsTrackY').Y = $script:trackY

    $phase = $script:tickCount % 58
    if ($phase -eq 51) {
        $logoCyanEl.Clip = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect(0, 4, 134, 20))
        $logoMagEl.Clip  = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect(0, 26, 134, 22))
        $logoTearEl.Clip = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect(0, 17, 134, 10))
        $logoCyanEl.Opacity = 0.92; (Find-El 'LogoCyanTx').X = -8; (Find-El 'LogoCyanSkew').AngleX = -5
        $logoMagEl.Opacity  = 0.92; (Find-El 'LogoMagTx').X  = 8;  (Find-El 'LogoMagSkew').AngleX  = 4
        $logoTearEl.Opacity = 0.85; (Find-El 'LogoTearTx').X = 10
        (Find-El 'LogoBaseTx').X = -2; (Find-El 'LogoBaseSkew').AngleX = -4
    } elseif ($phase -eq 52) {
        $logoCyanEl.Clip = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect(0, 22, 134, 20))
        $logoMagEl.Clip  = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect(0, 6, 134, 22))
        $logoCyanEl.Opacity = 0.88; (Find-El 'LogoCyanTx').X = 7;  (Find-El 'LogoCyanSkew').AngleX = 4
        $logoMagEl.Opacity  = 0.88; (Find-El 'LogoMagTx').X  = -7; (Find-El 'LogoMagSkew').AngleX  = -4
        $logoTearEl.Opacity = 0.75; (Find-El 'LogoTearTx').X = -9
        (Find-El 'LogoBaseTx').X = 3; (Find-El 'LogoBaseSkew').AngleX = 3
    } elseif ($phase -eq 53) {
        $logoCyanEl.Opacity = 0; $logoMagEl.Opacity = 0; $logoTearEl.Opacity = 0
        (Find-El 'LogoBaseTx').X = 0; (Find-El 'LogoBaseSkew').AngleX = 0
    }
})
$timer.Start()

# ---- Background install runner (streams stdout/stderr via shared log file; thread-safe in PS 5.1) ----
$script:proc = $null
$script:logFile = $null
$script:logOffset = [int64]0
$script:logTail = ''
$script:currentStep = 0
$script:finalDir = $InstallDir
$script:finalVoice = $VoiceName
$script:installSucceeded = $false
$script:ansiRx = [regex]'(\x1B\[[0-9;]*[A-Za-z])'
$bc = New-Object Windows.Media.BrushConverter
function Brush([string]$h) { return $bc.ConvertFromString($h) }

function Read-InstallLog {
    if (-not $script:logFile -or -not (Test-Path -LiteralPath $script:logFile)) { return }
    $fs = $null
    try {
        $fs = New-Object IO.FileStream($script:logFile, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::ReadWrite)
        if ($fs.Length -le $script:logOffset) { return }
        [void]$fs.Seek($script:logOffset, [IO.SeekOrigin]::Begin)
        $len = [int]($fs.Length - $script:logOffset)
        $buf = New-Object byte[] $len
        $got = $fs.Read($buf, 0, $len)
        $script:logOffset += $got
        if ($got -le 0) { return }
        $chunk = $script:logTail + [Text.Encoding]::UTF8.GetString($buf, 0, $got)
        $parts = $chunk -split "`r?`n"
        if ($chunk -match "`n$") {
            $script:logTail = ''
        } else {
            $script:logTail = $parts[$parts.Length - 1]
            if ($parts.Length -gt 1) { $parts = $parts[0..($parts.Length - 2)] } else { $parts = @() }
        }
        $box = Find-El 'LogBox'
        $added = $false
        foreach ($line in $parts) {
            $clean = $script:ansiRx.Replace($line, '')
            if ($clean -match '(?:STEP|PLAY)\s+0?(\d)/0?7') {
                $n = [int]$Matches[1]
                $names = @('', 'PRE-FLIGHT CHECK', 'RUST BRIDGE & SIGNING', 'PYTHON & PYTORCH', 'LOGON SERVER TASK', '64-BIT SAPI VOICE', 'WOW VERIFY & TRAY', 'LIVE VOICE TEST')
                Set-StepUi $n $names[$n]
            }
            $box.AppendText($clean + "`r`n")
            $added = $true
        }
        if ($added) { $box.ScrollToEnd() }
    } catch { } finally {
        if ($fs) { $fs.Dispose() }
    }
}

function Set-StepUi([int]$step, [string]$title) {
    $script:currentStep = $step
    $pct = [Math]::Min(100, [int][Math]::Round($step * 100.0 / 7.0))
    (Find-El 'StepTitle').Text = "STEP 0$step / 07  //  $title"
    (Find-El 'StepPct').Text = "$pct%"
    $trackW = (Find-El 'ProgTrack').ActualWidth
    if ($trackW -lt 100) { $trackW = 612.0 }
    (Find-El 'ProgressFill').Width = [Math]::Max(20, [int]($trackW * $pct / 100.0))
    for ($i = 1; $i -le 7; $i++) {
        $chip = Find-El "Chip$i"
        $txt  = Find-El "Chip${i}T"
        if ($i -lt $step) {
            $chip.Background = Brush '#2C3EE6FF'; $chip.BorderBrush = Brush '#883EE6FF'; $txt.Foreground = Brush '#7CEBFF'
        } elseif ($i -eq $step) {
            $chip.Background = Brush '#4A9A3CF5'; $chip.BorderBrush = Brush '#3EE6FF'; $txt.Foreground = Brush '#FFFFFF'
        }
    }
}

$pollTimer = New-Object Windows.Threading.DispatcherTimer
$pollTimer.Interval = [TimeSpan]::FromMilliseconds(150)
$pollTimer.Add_Tick({
    Read-InstallLog
    if ($script:proc -and $script:proc.HasExited) {
        $pollTimer.Stop()
        Read-InstallLog
        if ($script:logTail) {
            $box = Find-El 'LogBox'
            $box.AppendText($script:ansiRx.Replace($script:logTail, '') + "`r`n")
            $box.ScrollToEnd()
            $script:logTail = ''
        }
        $code = $script:proc.ExitCode
        if ($code -eq 0) {
            $script:installSucceeded = $true
            Set-StepUi 7 'COMPLETE // SIGNAL LOCKED'
            (Find-El 'Chip7').Background = Brush '#2C3EE6FF'; (Find-El 'Chip7').BorderBrush = Brush '#883EE6FF'; (Find-El 'Chip7T').Foreground = Brush '#7CEBFF'
            (Find-El 'StepTitle').Text = 'INSTALLATION COMPLETE // TRUE KAFKA TTS READY'
            (Find-El 'StepTitle').Foreground = Brush '#7CEBFF'
            (Find-El 'StepPct').Text = '100%'
            $trackW = (Find-El 'ProgTrack').ActualWidth; if ($trackW -lt 100) { $trackW = 612.0 }
            (Find-El 'ProgressFill').Width = $trackW
            (Find-El 'StepSub').Text = "Restart WoW, type /sp, and select '$($script:finalVoice)'. Click Kafka's tray icon anytime for Voice Studio."
        } else {
            (Find-El 'StepTitle').Text = "INSTALL STOPPED (EXIT CODE $code) // SEE LOG BELOW"
            (Find-El 'StepTitle').Foreground = Brush '#FF4265'
            (Find-El 'StepSub').Text = 'Review the message in the log above, fix the issue, and run Install Kafka again.'
        }
        (Find-El 'DoneDock').Visibility = 'Visible'
    }
})

(Find-El 'InstallBtn').Add_Click({
    if ($PreviewOnly) {
        [Windows.MessageBox]::Show('Running in -PreviewOnly mode (no Admin changes). Launch Install.cmd as Administrator to install.', 'True Kafka TTS by TJX') | Out-Null
        return
    }
    $script:finalDir = (Find-El 'InstallDirBox').Text.Trim()
    $chosenName = (Find-El 'PlayerNameBox').Text.Trim()
    if (-not $script:finalDir) { $script:finalDir = Join-Path $env:ProgramFiles 'KafkaTTS' }
    if (-not $chosenName) { $chosenName = 'Louie' }
    $script:finalVoice = $VoiceName

    (Find-El 'SetupPanel').Visibility = 'Collapsed'
    (Find-El 'ProgressPanel').Visibility = 'Visible'
    Set-StepUi 1 'PRE-FLIGHT CHECK'

    $logRoot = Join-Path $env:LOCALAPPDATA 'KafkaTTS'
    New-Item -ItemType Directory -Force -Path $logRoot | Out-Null
    $script:logFile = Join-Path $logRoot 'install-live.log'
    $script:logOffset = [int64]0
    $script:logTail = ''
    [IO.File]::WriteAllText($script:logFile, '')

    $instScript = Join-Path $PSScriptRoot 'install.ps1'
    $noTaskFlag = if (-not (Find-El 'ChkTasks').IsChecked) { ' -NoTask' } else { '' }
    $psExe = Join-Path $PSHOME 'powershell.exe'

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = Join-Path $env:SystemRoot 'System32\cmd.exe'
    $psi.Arguments = "/d /c `"`"$psExe`" -NoProfile -ExecutionPolicy Bypass -File `"$instScript`" -InstallDir `"$($script:finalDir)`" -VoiceName `"$($script:finalVoice)`" -PlayerName `"$chosenName`" -Yes$noTaskFlag > `"$($script:logFile)`" 2>&1`""
    $psi.WorkingDirectory = $PSScriptRoot
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true

    $p = New-Object System.Diagnostics.Process
    $p.StartInfo = $psi
    [void]$p.Start()
    $script:proc = $p
    $pollTimer.Start()
})

(Find-El 'DoneGuideBtn').Add_Click({
    $g = Join-Path $script:finalDir 'tutorial.html'
    if (-not (Test-Path -LiteralPath $g)) { $g = Join-Path $PSScriptRoot 'tutorial.html' }
    if (Test-Path -LiteralPath $g) { Start-Process $g }
})
(Find-El 'DoneHelperBtn').Add_Click({
    $ui = Join-Path $script:finalDir 'helper-ui.ps1'
    if (-not (Test-Path -LiteralPath $ui)) { $ui = Join-Path $PSScriptRoot 'helper-ui.ps1' }
    if (Test-Path -LiteralPath $ui) {
        Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -WindowStyle Hidden `
            -ArgumentList '-STA', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$ui`""
    }
})
(Find-El 'DoneTestBtn').Add_Click({
    $cmd = Join-Path $script:finalDir 'Test Kafka Voice.cmd'
    if (Test-Path -LiteralPath $cmd) { Start-Process -FilePath 'cmd.exe' -ArgumentList '/d', '/c', "`"$cmd`"" -WorkingDirectory $script:finalDir }
})
(Find-El 'DoneSimBtn').Add_Click({
    $sim = Join-Path $script:finalDir 'simulate-wow.ps1'
    if (Test-Path -LiteralPath $sim) {
        Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList '-NoExit', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$sim`""
    }
})

$window.Add_Closed({
    $timer.Stop()
    $pollTimer.Stop()
})

# ---- Dev / CI screenshot hook (install/tests/ui_checks.ps1): KAFKA_UI_SHOT=<file.png> renders this window once, then closes ----
if ($env:KAFKA_UI_SHOT) {
    $window.Add_ContentRendered({
        $shotTimer = New-Object Windows.Threading.DispatcherTimer
        $shotTimer.Interval = [TimeSpan]::FromMilliseconds(1600)
        $shotTimer.Add_Tick({
            param($sender, $tickArgs)
            $sender.Stop()
            try {
                # The designed size comes from the XAML: a screen smaller than the window (a CI runner) clamps the real one
                $shotW = [int][Math]::Ceiling($window.ActualWidth)
                $shotH = [int][Math]::Ceiling($window.ActualHeight)
                if ($xamlRaw -match '<Window[^>]*?\sWidth="(\d+)"\s+Height="(\d+)"') { $shotW = [int]$Matches[1]; $shotH = [int]$Matches[2] }
                $shotRoot = $window.Content
                if ($window.ActualWidth -lt $shotW -or $window.ActualHeight -lt $shotH) {
                    $shotRoot.Measure((New-Object Windows.Size($shotW, $shotH)))
                    $shotRoot.Arrange((New-Object Windows.Rect(0, 0, $shotW, $shotH)))
                    $shotRoot.UpdateLayout()
                }
                $rtb = New-Object Windows.Media.Imaging.RenderTargetBitmap($shotW, $shotH, 96, 96, [Windows.Media.PixelFormats]::Pbgra32)
                $rtb.Render($shotRoot)
                $enc = New-Object Windows.Media.Imaging.PngBitmapEncoder
                $enc.Frames.Add([Windows.Media.Imaging.BitmapFrame]::Create($rtb))
                $shotStream = [IO.File]::Create($env:KAFKA_UI_SHOT)
                try { $enc.Save($shotStream) } finally { $shotStream.Dispose() }
            } catch {
                [IO.File]::WriteAllText("$($env:KAFKA_UI_SHOT).err", "$_")
            }
            $window.Close()
        })
        $shotTimer.Start()
    })
}

[void]$window.ShowDialog()
if (-not $PreviewOnly -and -not $script:installSucceeded) { exit 1 }
