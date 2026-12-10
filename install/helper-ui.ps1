<#
.SYNOPSIS
  True Kafka TTS by TJX - Live Voice Studio Helper (Windows 11 Full-Bleed Glass WPF).
  Full 16:9 cinematic backdrop showing Kafka uncropped on the open right stage with
  animated glowing Electric Blue & Neon Purple orbital rings (shifting to Amber for
  Piper CPU backup and Crimson Red when offline), true multi-slice chromatic VHS
  glitching on the BY TJX chrome logo, liquid-glass capsule buttons, airy frosted-glass
  Voice Studio chatbox (Enter to speak, Up/Down history, Esc to stop), one-click /sp
  WoW setup, and live 6-point Windows SAPI 5 + Authenticode trust diagnostics.
#>
[CmdletBinding()]
param(
    [int]$Port = 41729,
    [string]$VoiceName = '',
    [string]$PlayerName = '',
    [ValidateSet('auto', 'green', 'amber', 'red')]
    [string]$PreviewState = 'auto'
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common.ps1')

# Single-instance mutex so clicking or double-clicking the tray icon focuses cleanly
$createdNew = $false
$mutex = New-Object System.Threading.Mutex($true, 'Local\KafkaTTS-HelperUI', [ref]$createdNew)
if (-not $createdNew) {
    try {
        Add-Type -Namespace KafkaWin -Name Focus -MemberDefinition @'
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);
'@ -ErrorAction SilentlyContinue
        Get-Process -Name powershell -ErrorAction SilentlyContinue | Where-Object {
            $_.MainWindowTitle -like 'True Kafka TTS*' -and $_.MainWindowHandle -ne [IntPtr]::Zero
        } | Select-Object -First 1 | ForEach-Object {
            [KafkaWin.Focus]::ShowWindow($_.MainWindowHandle, 9) | Out-Null
            [KafkaWin.Focus]::SetForegroundWindow($_.MainWindowHandle) | Out-Null
        }
    } catch { }
    return
}

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase

# Give this window its own Windows Taskbar AppUserModelID so it displays Kafka's real icon instead of PowerShell
try {
    Add-Type -Namespace KafkaShell -Name AppId -MemberDefinition @'
[DllImport("shell32.dll", CharSet = CharSet.Unicode)]
public static extern int SetCurrentProcessExplicitAppUserModelID(string AppID);
'@ -ErrorAction SilentlyContinue
    [KafkaShell.AppId]::SetCurrentProcessExplicitAppUserModelID('TJX.TrueKafkaTTS.VoiceStudio') | Out-Null
} catch { }

# Resolve install folder (works both from C:\Program Files\KafkaTTS and from a repo checkout)
$Here = $PSScriptRoot
$InstalledRoot = Join-Path $env:ProgramFiles 'KafkaTTS'
$AppRoot = if (Test-Path -LiteralPath (Join-Path $Here 'server\kafka_server.py')) {
    $Here
} elseif (Test-Path -LiteralPath (Join-Path $InstalledRoot 'server\kafka_server.py')) {
    $InstalledRoot
} else {
    $Here
}

$Assets = Join-Path $Here 'assets'
if (-not (Test-Path -LiteralPath $Assets)) { $Assets = Join-Path $AppRoot 'assets' }
$FontsDir = Join-Path $Assets 'fonts'
$FontUri = if (Test-Path -LiteralPath $FontsDir) { (New-Object Uri(($FontsDir.TrimEnd('\') + '\'))).AbsoluteUri } else { '' }
$DisplayFontSpec = if ($FontUri) { "$FontUri#Exo 2, Exo 2, Segoe UI Variable Display, Segoe UI" } else { 'Exo 2, Segoe UI Variable Display, Segoe UI' }
$MonoFontSpec    = if ($FontUri) { "$FontUri#JetBrains Mono, JetBrains Mono, Cascadia Code, Consolas" } else { 'JetBrains Mono, Cascadia Code, Consolas' }
$LogDir = Join-Path $env:LOCALAPPDATA 'KafkaTTS'

# Read saved settings from registry (HKCU overrides HKLM so PlayerName saves without UAC)
$savedPort = Get-RegValue $SettingsKey 'Port'
if ($savedPort -and -not $PSBoundParameters.ContainsKey('Port')) {
    $pVal = 0; if ([int]::TryParse("$savedPort", [ref]$pVal) -and $pVal -gt 0) { $Port = $pVal }
}
$UserSettingsKey = 'HKCU:\SOFTWARE\KafkaTTS'
$savedName = Get-RegValue $UserSettingsKey 'PlayerName'
if (-not $savedName -or -not "$savedName".Trim()) { $savedName = Get-RegValue $SettingsKey 'PlayerName' }
if (-not $PlayerName) { $PlayerName = if ($savedName -and "$savedName".Trim()) { "$savedName".Trim() } else { 'Louie' } }
$script:playerName = $PlayerName
$savedToken = Get-RegValue $SettingsKey 'TokenKey'
$TokenKey = if ($savedToken) { "$savedToken" } else { 'SpokenPlayers_kafka' }
if (-not $VoiceName) {
    $vVal = Get-RegValue (Join-Path $VoicesTokens $TokenKey) ''
    $VoiceName = if ($vVal) { "$vVal" } else { 'Spoken Players Kafka' }
}

$xamlRaw = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="True Kafka TTS by TJX // Voice Studio"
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
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="Padding" Value="20,9"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="BorderBrush">
        <Setter.Value>
          <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
            <GradientStop Color="#AAFFFFFF" Offset="0"/>
            <GradientStop Color="#AA3EE6FF" Offset="1"/>
          </LinearGradientBrush>
        </Setter.Value>
      </Setter>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="18"
                    RenderTransformOrigin="0.5,0.5" SnapsToDevicePixels="True">
              <Border.Effect>
                <DropShadowEffect Color="#9A3CF5" BlurRadius="18" ShadowDepth="2" Direction="270" Opacity="0.58"/>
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
                  <Setter.Value>
                    <ScaleTransform ScaleX="0.965" ScaleY="0.965"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="bd" Property="Opacity" Value="0.38"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Frosted Smoked-Glass Pill Button (Cyan-Violet hover halo) -->
    <Style x:Key="GlassPillBtn" TargetType="Button">
      <Setter Property="Background" Value="#6E141C30"/>
      <Setter Property="Foreground" Value="#E8F0FC"/>
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="Padding" Value="15,8"/>
      <Setter Property="BorderBrush" Value="#32FFFFFF"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="16"
                    RenderTransformOrigin="0.5,0.5" SnapsToDevicePixels="True">
              <Grid>
                <Border Height="1" VerticalAlignment="Top" Margin="12,1,12,0" Background="#28FFFFFF" CornerRadius="1" IsHitTestVisible="False"/>
                <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#9E1E2B4A"/>
                <Setter TargetName="bd" Property="BorderBrush">
                  <Setter.Value>
                    <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                      <GradientStop Color="#3EE6FF" Offset="0"/>
                      <GradientStop Color="#B159FF" Offset="1"/>
                    </LinearGradientBrush>
                  </Setter.Value>
                </Setter>
                <Setter Property="Foreground" Value="#FFFFFF"/>
                <Setter TargetName="bd" Property="Effect">
                  <Setter.Value>
                    <DropShadowEffect Color="#3EE6FF" BlurRadius="14" ShadowDepth="0" Opacity="0.38"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="bd" Property="RenderTransform">
                  <Setter.Value>
                    <ScaleTransform ScaleX="0.97" ScaleY="0.97"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="bd" Property="Opacity" Value="0.35"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Electric Blue-Violet Luminous Accent Pill (Play Greeting / Copy /sp) -->
    <Style x:Key="GlowBluePurplePill" TargetType="Button">
      <Setter Property="Background">
        <Setter.Value>
          <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
            <GradientStop Color="#303EE6FF" Offset="0"/>
            <GradientStop Color="#389B4DFF" Offset="1"/>
          </LinearGradientBrush>
        </Setter.Value>
      </Setter>
      <Setter Property="Foreground" Value="#E8F9FF"/>
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="ExtraBold"/>
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="Padding" Value="15,8"/>
      <Setter Property="BorderThickness" Value="1.1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="BorderBrush">
        <Setter.Value>
          <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
            <GradientStop Color="#CC3EE6FF" Offset="0"/>
            <GradientStop Color="#CCB44CFF" Offset="1"/>
          </LinearGradientBrush>
        </Setter.Value>
      </Setter>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="16"
                    RenderTransformOrigin="0.5,0.5" SnapsToDevicePixels="True">
              <Border.Effect>
                <DropShadowEffect Color="#5E9BFF" BlurRadius="14" ShadowDepth="0" Opacity="0.34"/>
              </Border.Effect>
              <Grid>
                <Border Height="1" VerticalAlignment="Top" Margin="12,1,12,0" Background="#44FFFFFF" CornerRadius="1" IsHitTestVisible="False"/>
                <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background">
                  <Setter.Value>
                    <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                      <GradientStop Color="#553EE6FF" Offset="0"/>
                      <GradientStop Color="#5C9B4DFF" Offset="1"/>
                    </LinearGradientBrush>
                  </Setter.Value>
                </Setter>
                <Setter TargetName="bd" Property="Effect">
                  <Setter.Value>
                    <DropShadowEffect Color="#3EE6FF" BlurRadius="18" ShadowDepth="0" Opacity="0.62"/>
                  </Setter.Value>
                </Setter>
                <Setter Property="Foreground" Value="#FFFFFF"/>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="bd" Property="RenderTransform">
                  <Setter.Value>
                    <ScaleTransform ScaleX="0.965" ScaleY="0.965"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Sleek Translucent Crimson-Glass Stop Icon Pill -->
    <Style x:Key="StopGlassPill" TargetType="Button">
      <Setter Property="Background" Value="#36FF4265"/>
      <Setter Property="Foreground" Value="#FFD2DC"/>
      <Setter Property="Width" Value="38"/>
      <Setter Property="Height" Value="36"/>
      <Setter Property="BorderBrush" Value="#88FF4265"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="18"
                    RenderTransformOrigin="0.5,0.5" SnapsToDevicePixels="True">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#66FF4265"/>
                <Setter TargetName="bd" Property="BorderBrush" Value="#FF6B86"/>
                <Setter TargetName="bd" Property="Effect">
                  <Setter.Value>
                    <DropShadowEffect Color="#FF4265" BlurRadius="14" ShadowDepth="0" Opacity="0.62"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="bd" Property="RenderTransform">
                  <Setter.Value>
                    <ScaleTransform ScaleX="0.95" ScaleY="0.95"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="bd" Property="Opacity" Value="0.28"/>
                <Setter TargetName="bd" Property="Background" Value="#24FFFFFF"/>
                <Setter TargetName="bd" Property="BorderBrush" Value="#22FFFFFF"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Floating Quick-Prompt Capsule Chip -->
    <Style x:Key="PromptChip" TargetType="Button">
      <Setter Property="Background" Value="#64121A2E"/>
      <Setter Property="Foreground" Value="#CBD5E7"/>
      <Setter Property="FontSize" Value="10.5"/>
      <Setter Property="Padding" Value="12,5"/>
      <Setter Property="BorderBrush" Value="#28FFFFFF"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="14"
                    Padding="{TemplateBinding Padding}" RenderTransformOrigin="0.5,0.5">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#96202E4F"/>
                <Setter TargetName="bd" Property="BorderBrush" Value="#AA3EE6FF"/>
                <Setter Property="Foreground" Value="#FFFFFF"/>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="bd" Property="RenderTransform">
                  <Setter.Value>
                    <ScaleTransform ScaleX="0.96" ScaleY="0.96"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Segmented Glass Navigation Tab Pill -->
    <Style x:Key="SegTabBtn" TargetType="Button">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Foreground" Value="#9BA8C2"/>
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="FontSize" Value="11.5"/>
      <Setter Property="Padding" Value="14,7"/>
      <Setter Property="BorderBrush" Value="Transparent"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="14"
                    Padding="{TemplateBinding Padding}" RenderTransformOrigin="0.5,0.5" SnapsToDevicePixels="True">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#24FFFFFF"/>
                <Setter Property="Foreground" Value="#FFFFFF"/>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="bd" Property="RenderTransform">
                  <Setter.Value>
                    <ScaleTransform ScaleX="0.97" ScaleY="0.97"/>
                  </Setter.Value>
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

    <!-- Borderless TextBox with Live Placeholder (lives inside unified glass composer capsule) -->
    <Style x:Key="CapsuleInput" TargetType="TextBox">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Foreground" Value="#F2F5F9"/>
      <Setter Property="CaretBrush" Value="#3EE6FF"/>
      <Setter Property="SelectionBrush" Value="#889B4DFF"/>
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Padding" Value="6,4"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Grid VerticalAlignment="Center" Margin="{TemplateBinding Padding}">
              <TextBlock x:Name="placeholder" Text="{TemplateBinding Tag}" Foreground="#6D80A6"
                         FontSize="{TemplateBinding FontSize}" IsHitTestVisible="False"
                         VerticalAlignment="Center" TextTrimming="CharacterEllipsis" Visibility="Collapsed"/>
              <ScrollViewer x:Name="PART_ContentHost" VerticalAlignment="Center" Margin="0"
                            HorizontalScrollBarVisibility="Hidden" VerticalScrollBarVisibility="Hidden"/>
            </Grid>
            <ControlTemplate.Triggers>
              <Trigger Property="Text" Value="">
                <Setter TargetName="placeholder" Property="Visibility" Value="Visible"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <!-- Outer Full-Bleed 16:9 Cinematic Storm Glass Shell (1200x676 inner matches 1344x756 kafka_hero.png 1:1) -->
  <Border CornerRadius="20" Background="#0C111D" BorderBrush="#483EE6FF" BorderThickness="1.1" Margin="12">
    <Border.Effect>
      <DropShadowEffect Color="#000000" BlurRadius="28" ShadowDepth="6" Direction="270" Opacity="0.78"/>
    </Border.Effect>

    <Border CornerRadius="19" ClipToBounds="True">
      <Grid>
        <!-- ====================================================================== -->
        <!-- LAYER 0: FULL-BLEED BESPOKE KAFKA STUDIO HERO + LEFT FROSTED BLUR LENS -->
        <!-- ====================================================================== -->
        <Image x:Name="HeroImage" Stretch="UniformToFill" HorizontalAlignment="Right" VerticalAlignment="Center"/>
        <!-- Each tab has its own Kafka art: the next one fades in on this layer, then becomes the base -->
        <Image x:Name="HeroImageNext" Stretch="UniformToFill" HorizontalAlignment="Right" VerticalAlignment="Center" Opacity="0"/>

        <!-- Real GPU Backdrop Blur Lens behind the left UI studio (Kafka on right stays 100% razor-sharp!) -->
        <Border HorizontalAlignment="Left" Width="676" Margin="12,12,0,12" CornerRadius="18" ClipToBounds="True" Opacity="0.78" IsHitTestVisible="False">
          <Grid>
            <Image x:Name="HeroBlurImage" Width="1200" Height="676" HorizontalAlignment="Left" VerticalAlignment="Center" Stretch="UniformToFill" Margin="-12,-12,0,0">
              <Image.Effect>
                <BlurEffect Radius="26" RenderingBias="Performance"/>
              </Image.Effect>
            </Image>
            <Image x:Name="HeroBlurImageNext" Width="1200" Height="676" HorizontalAlignment="Left" VerticalAlignment="Center" Stretch="UniformToFill" Margin="-12,-12,0,0" Opacity="0">
              <Image.Effect>
                <BlurEffect Radius="26" RenderingBias="Performance"/>
              </Image.Effect>
            </Image>
          </Grid>
        </Border>

        <!-- Tinted Indigo-Violet Liquid Glass Scrim on left, 100% transparent over Kafka on right -->
        <Rectangle x:Name="LeftScrim" IsHitTestVisible="False">
          <Rectangle.Fill>
            <LinearGradientBrush StartPoint="0,0.5" EndPoint="1,0.5">
              <GradientStop Color="#C40A1022" Offset="0.00"/>
              <GradientStop Color="#AC0E162E" Offset="0.46"/>
              <GradientStop Color="#58121B36" Offset="0.56"/>
              <GradientStop Color="#000C111D" Offset="0.65"/>
              <GradientStop Color="#000C111D" Offset="1.00"/>
            </LinearGradientBrush>
          </Rectangle.Fill>
        </Rectangle>
        <Rectangle IsHitTestVisible="False">
          <Rectangle.Fill>
            <LinearGradientBrush StartPoint="0.5,0" EndPoint="0.5,1">
              <GradientStop Color="#550A0E19" Offset="0.00"/>
              <GradientStop Color="#000A0E19" Offset="0.16"/>
              <GradientStop Color="#000A0E19" Offset="0.82"/>
              <GradientStop Color="#660A0E19" Offset="1.00"/>
            </LinearGradientBrush>
          </Rectangle.Fill>
        </Rectangle>

        <!-- ====================================================================== -->
        <!-- LAYER 1: GLOWING BLUE & PURPLE ORBITAL ENERGY RINGS AROUND KAFKA!      -->
        <!-- Translucent stroked energy arcs on the open right showcase stage       -->
        <!-- ====================================================================== -->
        <Canvas IsHitTestVisible="False" HorizontalAlignment="Right" VerticalAlignment="Center" Width="560" Height="640" Margin="0,0,-10,0">
          <!-- Outer soft glowing Electric Blue -> Neon Purple orbital arc -->
          <Ellipse x:Name="StageRingOuter" Canvas.Left="95" Canvas.Top="18" Width="455" Height="455"
                   StrokeThickness="2.2" StrokeDashArray="24 8 6 10" Opacity="0.46" RenderTransformOrigin="0.5,0.5">
            <Ellipse.Stroke>
              <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                <GradientStop Color="#3EE6FF" Offset="0"/>
                <GradientStop Color="#6378FF" Offset="0.42"/>
                <GradientStop Color="#A855F7" Offset="0.75"/>
                <GradientStop Color="#C82E86" Offset="1"/>
              </LinearGradientBrush>
            </Ellipse.Stroke>
            <Ellipse.Effect>
              <DropShadowEffect x:Name="StageGlowOuter" Color="#3EE6FF" BlurRadius="22" ShadowDepth="0" Opacity="0.85"/>
            </Ellipse.Effect>
            <Ellipse.RenderTransform>
              <RotateTransform x:Name="StageOuterRot" Angle="0"/>
            </Ellipse.RenderTransform>
          </Ellipse>

          <!-- Counter-rotating Neon Purple -> Electric Blue inner halo ring -->
          <Ellipse x:Name="StageRingInner" Canvas.Left="138" Canvas.Top="61" Width="369" Height="369"
                   StrokeThickness="1.8" StrokeDashArray="12 10 3 8" Opacity="0.42" RenderTransformOrigin="0.5,0.5">
            <Ellipse.Stroke>
              <LinearGradientBrush StartPoint="1,0" EndPoint="0,1">
                <GradientStop Color="#B44CFF" Offset="0"/>
                <GradientStop Color="#3EE6FF" Offset="0.55"/>
                <GradientStop Color="#C82E86" Offset="1"/>
              </LinearGradientBrush>
            </Ellipse.Stroke>
            <Ellipse.Effect>
              <DropShadowEffect x:Name="StageGlowInner" Color="#A855F7" BlurRadius="20" ShadowDepth="0" Opacity="0.85"/>
            </Ellipse.Effect>
            <Ellipse.RenderTransform>
              <RotateTransform x:Name="StageInnerRot" Angle="45"/>
            </Ellipse.RenderTransform>
          </Ellipse>

          <!-- Subtle luminous ring whisper around her lower conduit / full pose -->
          <Ellipse x:Name="StageRingHalo" Canvas.Left="68" Canvas.Top="115" Width="495" Height="495"
                   StrokeThickness="1.2" StrokeDashArray="4 14" Opacity="0.24" RenderTransformOrigin="0.5,0.5">
            <Ellipse.Stroke>
              <LinearGradientBrush StartPoint="0,1" EndPoint="1,0">
                <GradientStop Color="#3EE6FF" Offset="0"/>
                <GradientStop Color="#9B4DFF" Offset="0.6"/>
                <GradientStop Color="#00A855F7" Offset="1"/>
              </LinearGradientBrush>
            </Ellipse.Stroke>
            <Ellipse.RenderTransform>
              <RotateTransform x:Name="StageHaloRot" Angle="120"/>
            </Ellipse.RenderTransform>
          </Ellipse>
        </Canvas>

        <!-- Subtle sweeping storm-light beam across the full window -->
        <Rectangle Height="14" VerticalAlignment="Top" IsHitTestVisible="False" Opacity="0.11">
          <Rectangle.Fill>
            <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
              <GradientStop Color="#003EE6FF" Offset="0"/>
              <GradientStop Color="#AA3EE6FF" Offset="0.5"/>
              <GradientStop Color="#AA9B4DFF" Offset="0.6"/>
              <GradientStop Color="#00C82E86" Offset="1"/>
            </LinearGradientBrush>
          </Rectangle.Fill>
          <Rectangle.RenderTransform>
            <TranslateTransform x:Name="TrackY" Y="-24"/>
          </Rectangle.RenderTransform>
        </Rectangle>

        <!-- ====================================================================== -->
        <!-- LAYER 2: MINIMAL 2027 LIQUID-GLASS TOP BAR (Zero VCR/PLAY clutter!)    -->
        <!-- ====================================================================== -->
        <Border x:Name="DragBar" VerticalAlignment="Top" Height="44" Background="Transparent" Padding="24,10,16,0">
          <Grid>
            <Border HorizontalAlignment="Left" VerticalAlignment="Center" Background="#5210182E" BorderBrush="#34FFFFFF" BorderThickness="1" CornerRadius="12" Padding="11,4">
              <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                <Ellipse Width="6" Height="6" Fill="#3EE6FF" Margin="0,0,8,0"/>
                <TextBlock Text="VOICE STUDIO  &#x00B7;  SPOKEN PLAYERS SAPI-5" Foreground="#D4E2FA" FontSize="9.5" FontWeight="Bold"/>
              </StackPanel>
            </Border>

            <!-- Floating translucent caption pills (open top-right sky, never touches Kafka) -->
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
              <Button x:Name="ThemeBtn" Style="{StaticResource WinCtrlBtn}" ToolTip="Match Windows Dark / Light glass theme" Margin="0,0,6,0">
                <Path x:Name="ThemeIcon" Width="12" Height="12" Stretch="Uniform" Fill="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}"
                      Data="M12,3A9,9 0 0,0 3,12A9,9 0 0,0 12,21A9,9 0 0,0 21,12C21,11.5 20.96,11 20.87,10.5C20.22,11.4 19.18,12 18,12A6,6 0 0,1 12,6C12,4.82 12.6,3.78 13.5,3.13C13,3.04 12.5,3 12,3Z"/>
              </Button>
              <Button x:Name="RefreshBtn" Style="{StaticResource WinCtrlBtn}" ToolTip="Refresh live status (F5)" Margin="0,0,6,0">
                <Path Width="12" Height="12" Stretch="Uniform" Fill="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}"
                      Data="M17.65,6.35A7.958,7.958 0 0,0 12,4A8,8 0 0,0 4,12A8,8 0 0,0 12,20C15.73,20 18.84,17.45 19.73,14H17.65C16.83,16.33 14.61,18 12,18A6,6 0 0,1 6,12A6,6 0 0,1 12,6C13.66,6 15.14,6.69 16.22,7.78L13,11H20V4L17.65,6.35Z"/>
              </Button>
              <Button x:Name="MinBtn" Style="{StaticResource WinCtrlBtn}" ToolTip="Minimize" Margin="0,0,6,0">
                <Path Width="10" Height="2" Stretch="Uniform" Fill="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}" Data="M0,0 H10 V1.5 H0 Z"/>
              </Button>
              <Button x:Name="CloseBtn" Style="{StaticResource WinCloseBtn}" ToolTip="Close (Alt+F4)">
                <Path Width="10" Height="10" Stretch="Uniform" Stroke="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}" StrokeThickness="1.7" Data="M1,1 L9,9 M9,1 L1,9"/>
              </Button>
            </StackPanel>
          </Grid>
        </Border>

        <!-- ====================================================================== -->
        <!-- LAYER 3: SPACIOUS AIRY LEFT GLASS STUDIO (640px wide, 560px open right)-->
        <!-- ====================================================================== -->
        <Grid HorizontalAlignment="Left" Width="648" Margin="24,44,0,16">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>

          <!-- ROW 0: GLOWING BLUE & PURPLE AVATAR RINGS + TITLE (Spacious, uncluttered!) -->
          <Grid Grid.Row="0" Margin="0,4,0,14">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="*"/>
            </Grid.ColumnDefinitions>

            <!-- 104x104 Kafka Portrait inside Animated Dual Electric Blue & Neon Purple Glowing Rings -->
            <Grid Grid.Column="0" Width="104" Height="104" Margin="0,0,16,0" VerticalAlignment="Center">
              <!-- Outer glowing Electric Blue -> Neon Purple ring -->
              <Ellipse x:Name="AvRingOuter" Width="102" Height="102" StrokeThickness="2.8" StrokeDashArray="18 5 4 5" RenderTransformOrigin="0.5,0.5">
                <Ellipse.Stroke>
                  <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                    <GradientStop Color="#3EE6FF" Offset="0"/>
                    <GradientStop Color="#5B7CFF" Offset="0.42"/>
                    <GradientStop Color="#A855F7" Offset="0.78"/>
                    <GradientStop Color="#E03B9D" Offset="1"/>
                  </LinearGradientBrush>
                </Ellipse.Stroke>
                <Ellipse.Effect>
                  <DropShadowEffect x:Name="AvatarGlow" Color="#3EE6FF" BlurRadius="20" ShadowDepth="0" Opacity="0.88"/>
                </Ellipse.Effect>
                <Ellipse.RenderTransform>
                  <RotateTransform x:Name="AvOuterRot" Angle="0"/>
                </Ellipse.RenderTransform>
              </Ellipse>

              <!-- Counter-rotating Inner Neon Purple -> Cyan ring -->
              <Ellipse x:Name="AvRingInner" Width="90" Height="90" StrokeThickness="2.0" StrokeDashArray="10 6" RenderTransformOrigin="0.5,0.5">
                <Ellipse.Stroke>
                  <LinearGradientBrush StartPoint="1,0" EndPoint="0,1">
                    <GradientStop Color="#C084FC" Offset="0"/>
                    <GradientStop Color="#3EE6FF" Offset="0.55"/>
                    <GradientStop Color="#9A3CF5" Offset="1"/>
                  </LinearGradientBrush>
                </Ellipse.Stroke>
                <Ellipse.Effect>
                  <DropShadowEffect x:Name="AvatarGlowInner" Color="#A855F7" BlurRadius="14" ShadowDepth="0" Opacity="0.82"/>
                </Ellipse.Effect>
                <Ellipse.RenderTransform>
                  <RotateTransform x:Name="AvInnerRot" Angle="90"/>
                </Ellipse.RenderTransform>
              </Ellipse>

              <!-- Circular clipped Kafka Avatar -->
              <Grid Width="78" Height="78">
                <Grid.Clip>
                  <EllipseGeometry Center="39,39" RadiusX="39" RadiusY="39"/>
                </Grid.Clip>
                <Image x:Name="AvatarImg" Width="96" Height="96" Margin="-9" Stretch="UniformToFill"/>
              </Grid>
            </Grid>

            <!-- Clean Typographic Status + Live Inline Equalizer (ZERO boxy green pill!) -->
            <StackPanel Grid.Column="1" VerticalAlignment="Center">
              <TextBlock x:Name="HeroTitleText" Text="TRUE KAFKA TTS" Foreground="#F8FAFC"
                         FontFamily="{StaticResource DisplayFont}" FontSize="26" FontWeight="Black">
                <TextBlock.Effect>
                  <DropShadowEffect Color="#060912" BlurRadius="18" ShadowDepth="2" Direction="270" Opacity="0.96"/>
                </TextBlock.Effect>
              </TextBlock>

              <!-- Clean glowing inline engine status -->
              <StackPanel Orientation="Horizontal" VerticalAlignment="Center" Margin="0,3,0,7">
                <Ellipse x:Name="StateDot" Width="8" Height="8" Fill="#3EE6FF" Margin="0,0,8,0">
                  <Ellipse.Effect>
                    <DropShadowEffect x:Name="StateDotGlow" Color="#3EE6FF" BlurRadius="10" ShadowDepth="0" Opacity="0.95"/>
                  </Ellipse.Effect>
                </Ellipse>
                <TextBlock x:Name="StateLineText" Text="Checking Kafka server..." Foreground="#7CEBFF"
                           FontFamily="{StaticResource DisplayFont}" FontSize="13" FontWeight="Bold"/>
              </StackPanel>

              <!-- Open Floating 11-Bar Reactive Audio Equalizer + Quiet Counters -->
              <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                <StackPanel Orientation="Horizontal" VerticalAlignment="Bottom" Height="18" Margin="0,0,14,0">
                  <Border x:Name="EqBar0" Width="3.5" Height="6" CornerRadius="1.8" Margin="2,0" VerticalAlignment="Bottom" Background="#3EE6FF"/>
                  <Border x:Name="EqBar1" Width="3.5" Height="11" CornerRadius="1.8" Margin="2,0" VerticalAlignment="Bottom" Background="#48C9FF"/>
                  <Border x:Name="EqBar2" Width="3.5" Height="8" CornerRadius="1.8" Margin="2,0" VerticalAlignment="Bottom" Background="#639BFF"/>
                  <Border x:Name="EqBar3" Width="3.5" Height="15" CornerRadius="1.8" Margin="2,0" VerticalAlignment="Bottom" Background="#8B6EFF"/>
                  <Border x:Name="EqBar4" Width="3.5" Height="10" CornerRadius="1.8" Margin="2,0" VerticalAlignment="Bottom" Background="#A855F7"/>
                  <Border x:Name="EqBar5" Width="3.5" Height="16" CornerRadius="1.8" Margin="2,0" VerticalAlignment="Bottom" Background="#C82E86"/>
                  <Border x:Name="EqBar6" Width="3.5" Height="11" CornerRadius="1.8" Margin="2,0" VerticalAlignment="Bottom" Background="#A855F7"/>
                  <Border x:Name="EqBar7" Width="3.5" Height="14" CornerRadius="1.8" Margin="2,0" VerticalAlignment="Bottom" Background="#8B6EFF"/>
                  <Border x:Name="EqBar8" Width="3.5" Height="8" CornerRadius="1.8" Margin="2,0" VerticalAlignment="Bottom" Background="#639BFF"/>
                  <Border x:Name="EqBar9" Width="3.5" Height="11" CornerRadius="1.8" Margin="2,0" VerticalAlignment="Bottom" Background="#48C9FF"/>
                  <Border x:Name="EqBar10" Width="3.5" Height="6" CornerRadius="1.8" Margin="2,0" VerticalAlignment="Bottom" Background="#3EE6FF"/>
                </StackPanel>
                <TextBlock x:Name="InlineStatsText" Text="Qwen 0  &#x00B7;  Piper 0" Foreground="#8FA3C8" FontSize="10.5" VerticalAlignment="Center"/>
              </StackPanel>
            </StackPanel>
          </Grid>

          <!-- ROW 1: CLEAN FLOATING SEGMENTED NAV BAR + INLINE EDITABLE NAME + UTILITIES -->
          <Grid Grid.Row="1" Margin="0,0,0,14">
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>

            <!-- Frosted Segmented Navigation Capsule -->
            <Border x:Name="NavCapsule" Grid.Column="0" Background="#820E1526" BorderBrush="#2CFFFFFF" BorderThickness="1" CornerRadius="18" Padding="4">
              <StackPanel Orientation="Horizontal">
                <Button x:Name="TabVoiceBtn" Content="Voice Studio" Style="{StaticResource SegTabBtn}" Margin="0,0,3,0"/>
                <Button x:Name="TabWowBtn" Content="WoW Setup" Style="{StaticResource SegTabBtn}" Margin="0,0,3,0"/>
                <Button x:Name="TabToolsBtn" Content="Bridge &amp; Health" Style="{StaticResource SegTabBtn}"/>
              </StackPanel>
            </Border>

            <!-- Compact Inline Editable Player Name Pill -->
            <Border x:Name="UtilCapsule" Grid.Column="2" Background="#820E1526" BorderBrush="#2CFFFFFF" BorderThickness="1" CornerRadius="18" Padding="11,3,5,3">
              <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                <TextBlock Text="NAME" Foreground="#7A8EB4" FontSize="9" FontWeight="Bold" VerticalAlignment="Center" Margin="0,0,6,0"/>
                <TextBox x:Name="PlayerEditBox" Width="76" Style="{StaticResource CapsuleInput}" Padding="2,2" FontSize="11"
                         Tag="Louie" ToolTip="Edit your greeting name and press Enter (e.g. Louis is spoken as Louie)"/>
                <TextBlock x:Name="NameSavedBadge" Text="&#x2713;" Foreground="#32E67C" FontSize="11" FontWeight="Bold"
                           VerticalAlignment="Center" Margin="3,0,4,0" Visibility="Collapsed"/>
                <Border Width="1" Height="16" Background="#24FFFFFF" Margin="4,0,6,0"/>
                <Button x:Name="OpenGuideBtn" Content="Guide" Style="{StaticResource SegTabBtn}" Padding="9,4" FontSize="10.5" ToolTip="Open interactive Setup Guide"/>
                <Button x:Name="RestartSrvBtn" Content="Restart" Style="{StaticResource SegTabBtn}" Foreground="#F4B99D" Padding="9,4" FontSize="10.5" ToolTip="Start or restart TTS server"/>
              </StackPanel>
            </Border>
          </Grid>

          <!-- ROW 2: AIRY ANIMATED WORKSPACE CONTENT -->
          <Grid x:Name="WorkspaceHost" Grid.Row="2">
            <Grid.RenderTransform>
              <TranslateTransform x:Name="WorkspaceSlide" Y="0"/>
            </Grid.RenderTransform>

            <!-- ======================================================== -->
            <!-- VIEW 0: VOICE STUDIO (GREETING + FROSTED CHAT + CAPSULE) -->
            <!-- ======================================================== -->
            <Grid x:Name="PanelVoice" Visibility="Visible">
              <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
              </Grid.RowDefinitions>

              <!-- Floating Tinted Liquid-Glass Live Greeting Strip with Top-Rim Specular Stroke -->
              <Border x:Name="GreetingCard" Grid.Row="0" BorderThickness="1.1"
                      CornerRadius="18" Margin="0,0,0,12" ClipToBounds="True">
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
                    <GradientStop Color="#72101830" Offset="0.55"/>
                    <GradientStop Color="#7A181636" Offset="1"/>
                  </LinearGradientBrush>
                </Border.Background>
                <Grid>
                  <Rectangle IsHitTestVisible="False">
                    <Rectangle.Fill>
                      <LinearGradientBrush StartPoint="0,0" EndPoint="0.6,1">
                        <GradientStop Color="#22FFFFFF" Offset="0"/>
                        <GradientStop Color="#063EE6FF" Offset="0.38"/>
                        <GradientStop Color="#00FFFFFF" Offset="0.65"/>
                      </LinearGradientBrush>
                    </Rectangle.Fill>
                  </Rectangle>
                  <Grid Margin="16,12">
                    <Grid.ColumnDefinitions>
                      <ColumnDefinition Width="*"/>
                      <ColumnDefinition Width="Auto"/>
                    </Grid.ColumnDefinitions>
                    <TextBlock x:Name="GreetingText" Grid.Column="0" Text="Checking Kafka TTS status..." Foreground="#F4F8FF"
                               FontSize="11.5" LineHeight="17.5" TextWrapping="Wrap" VerticalAlignment="Center" Margin="0,0,14,0"/>
                    <Button x:Name="PlayGreetingBtn" Grid.Column="1" Style="{StaticResource GlowBluePurplePill}" VerticalAlignment="Center"
                            ToolTip="Speak this live status greeting through Spoken Players Kafka">
                      <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                        <Path Width="8" Height="10" Stretch="Uniform" Fill="#E8F9FF" Data="M1,0 L10,5.5 L1,11 Z" Margin="1,0,7,0"/>
                        <TextBlock Text="PLAY GREETING" VerticalAlignment="Center"/>
                      </StackPanel>
                    </Button>
                  </Grid>
                </Grid>
              </Border>

              <!-- Spacious Tinted Liquid-Glass Voice Chat Stage -->
              <Border x:Name="ChatStageCard" Grid.Row="1" BorderThickness="1.1"
                      CornerRadius="20" Margin="0,0,0,11" ClipToBounds="True">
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
                  <Grid Margin="14,12">
                    <Grid.RowDefinitions>
                      <RowDefinition Height="Auto"/>
                      <RowDefinition Height="*"/>
                    </Grid.RowDefinitions>
                    <Grid Grid.Row="0" Margin="4,0,2,8">
                      <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                        <TextBlock x:Name="ChatHeaderLabel" Text="VOICE CHAT" Foreground="#F4F8FF" FontFamily="{StaticResource DisplayFont}" FontSize="11.5" FontWeight="ExtraBold"/>
                        <TextBlock x:Name="SpeakFeedback" Text="  &#x00B7;  Ready through Spoken Players Kafka" Foreground="#9AB0D6" FontSize="10" VerticalAlignment="Center"/>
                      </StackPanel>
                      <Button x:Name="ClearChatBtn" Content="Clear" Style="{StaticResource PromptChip}" Padding="10,3" FontSize="9.5" HorizontalAlignment="Right"/>
                    </Grid>
                    <ScrollViewer x:Name="ChatScroll" Grid.Row="1" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                      <StackPanel x:Name="ChatList" Margin="0,0,6,0"/>
                    </ScrollViewer>
                  </Grid>
                </Grid>
              </Border>

              <!-- Floating Capsule Quick-Test Prompts -->
              <StackPanel Grid.Row="2" Orientation="Horizontal" Margin="2,0,0,11">
                <TextBlock Text="QUICK TEST" Foreground="#7A8EB4" FontSize="9.5" FontWeight="Bold" VerticalAlignment="Center" Margin="0,0,10,0"/>
                <Button x:Name="PresetRaidBtn" Content="Raid Callout" Style="{StaticResource PromptChip}" Margin="0,0,7,0"/>
                <Button x:Name="PresetItemBtn" Content="Thunderfury" Style="{StaticResource PromptChip}" Margin="0,0,7,0"/>
                <Button x:Name="PresetPullBtn" Content="Pull Timer" Style="{StaticResource PromptChip}" Margin="0,0,7,0"/>
                <Button x:Name="PresetWelcomeBtn" Content="Guild Whisper" Style="{StaticResource PromptChip}"/>
              </StackPanel>

              <!-- Unified Liquid-Glass Chat Composer Capsule -->
              <Border x:Name="ComposerShell" Grid.Row="3" Background="#B60B1120" BorderBrush="#48739BFF" BorderThickness="1.2"
                      CornerRadius="24" Padding="14,5,6,5">
                <Border.Effect>
                  <DropShadowEffect x:Name="ComposerGlow" Color="#5B7CFF" BlurRadius="16" ShadowDepth="0" Opacity="0.24"/>
                </Border.Effect>
                <Grid>
                  <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                    <ColumnDefinition Width="Auto"/>
                  </Grid.ColumnDefinitions>
                  <TextBox x:Name="SpeakInput" Grid.Column="0" Style="{StaticResource CapsuleInput}" Margin="0,0,8,0"
                           Tag="Type anything for Kafka to say... (Enter to speak)"/>
                  <Button x:Name="StopSpeakBtn" Grid.Column="1" Style="{StaticResource StopGlassPill}" Margin="0,0,7,0"
                          IsEnabled="False" ToolTip="Stop speech (Esc)">
                    <Rectangle Width="9" Height="9" RadiusX="2" RadiusY="2" Fill="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}"/>
                  </Button>
                  <Button x:Name="SpeakBtn" Grid.Column="2" Style="{StaticResource LuminousPrimaryPill}" Padding="20,9">
                    <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                      <Path Width="9" Height="10" Stretch="Uniform" Fill="#FFFFFF" Data="M1,0 L10,5.5 L1,11 Z" Margin="1,0,7,0"/>
                      <TextBlock Text="SPEAK" VerticalAlignment="Center"/>
                    </StackPanel>
                  </Button>
                </Grid>
              </Border>
            </Grid>

            <!-- ======================================================== -->
            <!-- VIEW 1: WOW SPOKEN PLAYERS SETUP                         -->
            <!-- ======================================================== -->
            <Grid x:Name="PanelWow" Visibility="Collapsed">
              <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
              </Grid.RowDefinitions>

              <Grid Grid.Row="0" Margin="2,0,0,14">
                <StackPanel>
                  <TextBlock Text="World of Warcraft Setup" Foreground="#F8FAFC" FontFamily="{StaticResource DisplayFont}" FontSize="17" FontWeight="ExtraBold"/>
                  <TextBlock Text="Three quick steps to hear Kafka inside Spoken Players - Chat TTS." Foreground="#96AAD0" FontSize="10.5" Margin="0,2,0,0"/>
                </StackPanel>
                <Button x:Name="CopySpBtn" Style="{StaticResource GlowBluePurplePill}" HorizontalAlignment="Right" VerticalAlignment="Center"
                        ToolTip="Copy /sp to clipboard to paste directly into WoW chat">
                  <TextBlock x:Name="CopySpLabel" Text="COPY  /sp"/>
                </Button>
              </Grid>

              <UniformGrid Grid.Row="1" Columns="3" Margin="0,0,0,14">
                <Border x:Name="WowStep1Card" Background="#9210182B" BorderBrush="#26FFFFFF" BorderThickness="1" CornerRadius="16" Padding="15,14" Margin="0,0,7,0">
                  <Grid>
                    <Grid.RowDefinitions>
                      <RowDefinition Height="Auto"/>
                      <RowDefinition Height="Auto"/>
                      <RowDefinition Height="*"/>
                      <RowDefinition Height="Auto"/>
                    </Grid.RowDefinitions>
                    <Grid Grid.Row="0" Margin="0,0,0,6">
                      <TextBlock Text="01" Foreground="#E052A8" FontFamily="{StaticResource DisplayFont}" FontSize="19" FontWeight="Black"/>
                      <TextBlock x:Name="AddonStatusBadge" Text="CHECKING..." Foreground="#3EE6FF" FontSize="9" FontWeight="Bold" HorizontalAlignment="Right" VerticalAlignment="Center"/>
                    </Grid>
                    <TextBlock x:Name="AddonStepTitle" Grid.Row="1" Text="Install Addon" Foreground="#F8FAFC" FontFamily="{StaticResource DisplayFont}" FontSize="14" FontWeight="ExtraBold" Margin="0,0,0,6"/>
                    <TextBlock x:Name="AddonStepDesc" Grid.Row="2" Text="Install Spoken Players - Chat TTS from CurseForge. Using the Voicepack too? Install it first." Foreground="#CBD5E7" FontSize="10" LineHeight="15.5" TextWrapping="Wrap"/>
                    <Button x:Name="CurseBtn" Grid.Row="3" Content="CURSEFORGE" Style="{StaticResource LuminousPrimaryPill}" HorizontalAlignment="Left" Padding="14,7" FontSize="10.5" Margin="0,10,0,0"/>
                  </Grid>
                </Border>

                <Border Background="#9210182B" BorderBrush="#26FFFFFF" BorderThickness="1" CornerRadius="16" Padding="15,14" Margin="3.5,0">
                  <Grid>
                    <Grid.RowDefinitions>
                      <RowDefinition Height="Auto"/>
                      <RowDefinition Height="Auto"/>
                      <RowDefinition Height="*"/>
                      <RowDefinition Height="Auto"/>
                    </Grid.RowDefinitions>
                    <TextBlock Grid.Row="0" Text="02" Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontSize="19" FontWeight="Black" Margin="0,0,0,6"/>
                    <TextBlock Grid.Row="1" Text="Restart WoW" Foreground="#F8FAFC" FontFamily="{StaticResource DisplayFont}" FontSize="14" FontWeight="ExtraBold" Margin="0,0,0,6"/>
                    <TextBlock Grid.Row="2" Text="Close World of Warcraft completely and launch again. WoW only scans Windows 64-bit SAPI voices at startup." Foreground="#CBD5E7" FontSize="10.5" LineHeight="16" TextWrapping="Wrap"/>
                    <TextBlock Grid.Row="3" Text="One-time scan on launch" Foreground="#7A8EB4" FontSize="9.5" Margin="0,12,0,0"/>
                  </Grid>
                </Border>

                <Border Background="#9210182B" BorderBrush="#26FFFFFF" BorderThickness="1" CornerRadius="16" Padding="15,14" Margin="7,0,0,0">
                  <Grid>
                    <Grid.RowDefinitions>
                      <RowDefinition Height="Auto"/>
                      <RowDefinition Height="Auto"/>
                      <RowDefinition Height="*"/>
                      <RowDefinition Height="Auto"/>
                    </Grid.RowDefinitions>
                    <TextBlock Grid.Row="0" Text="03" Foreground="#B47CFF" FontFamily="{StaticResource DisplayFont}" FontSize="19" FontWeight="Black" Margin="0,0,0,6"/>
                    <TextBlock Grid.Row="1" Text="Pick Kafka" Foreground="#F8FAFC" FontFamily="{StaticResource DisplayFont}" FontSize="14" FontWeight="ExtraBold" Margin="0,0,0,6"/>
                    <TextBlock x:Name="WowPickStepText" Grid.Row="2" Text="Type /sp in WoW chat and select 'Spoken Players Kafka'. Also under Esc -> Options -> Accessibility -> TTS." Foreground="#CBD5E7" FontSize="10.5" LineHeight="16" TextWrapping="Wrap"/>
                    <TextBlock x:Name="WowVoiceBadge" Grid.Row="3" Text="Spoken Players Kafka" Foreground="#3EE6FF" FontSize="9.5" FontWeight="Bold" Margin="0,12,0,0"/>
                  </Grid>
                </Border>
              </UniformGrid>

              <!-- Custom Pronunciation Lexicon Strip -->
              <Border Grid.Row="2" Background="#92131A2C" BorderBrush="#489B5334" BorderThickness="1" CornerRadius="16" Padding="16,12" Margin="0,0,0,12">
                <Grid>
                  <StackPanel VerticalAlignment="Center" Margin="0,0,145,0">
                    <TextBlock Text="CUSTOM PRONUNCIATIONS (LEXICON.TXT)" Foreground="#F4B99D" FontFamily="{StaticResource DisplayFont}" FontSize="11" FontWeight="ExtraBold"/>
                    <TextBlock Text="Fix guild names, raid callouts, or player names (e.g. Louis = Louie). Live on the very next spoken line." Foreground="#CBD5E7" FontSize="10" TextWrapping="Wrap" Margin="0,3,0,0"/>
                  </StackPanel>
                  <Button x:Name="LexiconBtn" Content="EDIT LEXICON" Style="{StaticResource GlassPillBtn}" HorizontalAlignment="Right" VerticalAlignment="Center"/>
                </Grid>
              </Border>

              <!-- Glowing Ring Colour Legend -->
              <Border Grid.Row="3" Background="#800B101E" BorderBrush="#20FFFFFF" BorderThickness="1" CornerRadius="14" Padding="14,9">
                <Grid>
                  <TextBlock Text="KAFKA RING GLOW" Foreground="#7A8EB4" FontSize="9.5" FontWeight="Bold" VerticalAlignment="Center"/>
                  <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
                    <Ellipse Width="9" Height="9" Margin="0,0,6,0">
                      <Ellipse.Fill>
                        <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                          <GradientStop Color="#3EE6FF" Offset="0"/>
                          <GradientStop Color="#A855F7" Offset="1"/>
                        </LinearGradientBrush>
                      </Ellipse.Fill>
                    </Ellipse>
                    <TextBlock Text="Full Qwen 1.7B" Foreground="#E8F0FC" FontSize="10" Margin="0,0,15,0"/>
                    <Ellipse Width="9" Height="9" Fill="#F5B726" Margin="0,0,6,0"/>
                    <TextBlock Text="Piper Backup" Foreground="#E8F0FC" FontSize="10" Margin="0,0,15,0"/>
                    <Ellipse Width="9" Height="9" Fill="#FF4265" Margin="0,0,6,0"/>
                    <TextBlock Text="Offline" Foreground="#E8F0FC" FontSize="10"/>
                  </StackPanel>
                </Grid>
              </Border>
            </Grid>

            <!-- ======================================================== -->
            <!-- VIEW 2: BRIDGE ARCHITECTURE, LIVE TRUST CHECKS & TOOLS   -->
            <!-- ======================================================== -->
            <Grid x:Name="PanelTools" Visibility="Collapsed">
              <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
                <RowDefinition Height="Auto"/>
              </Grid.RowDefinitions>

              <!-- 3-Tier Engine Pipeline Cards -->
              <UniformGrid Grid.Row="0" Columns="3" Margin="0,0,0,12">
                <Border x:Name="TierQwenCard" Background="#9210182B" BorderBrush="#26FFFFFF" BorderThickness="1.2" CornerRadius="14" Padding="13,11" Margin="0,0,6,0">
                  <StackPanel>
                    <Grid Margin="0,0,0,4">
                      <TextBlock Text="01  QWEN 1.7B" Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontSize="11.5" FontWeight="ExtraBold"/>
                      <TextBlock x:Name="TierQwenTag" Text="ACTIVE" Foreground="#C084FC" FontSize="8.5" FontWeight="Bold" HorizontalAlignment="Right" Visibility="Collapsed"/>
                    </Grid>
                    <TextBlock Text="NVIDIA CUDA neural voice (~150 ms). Ring: blue-purple glow." Foreground="#CBD5E7" FontSize="9.5" LineHeight="14" TextWrapping="Wrap"/>
                  </StackPanel>
                </Border>
                <Border x:Name="TierPiperCard" Background="#9210182B" BorderBrush="#26FFFFFF" BorderThickness="1.2" CornerRadius="14" Padding="13,11" Margin="3,0">
                  <StackPanel>
                    <Grid Margin="0,0,0,4">
                      <TextBlock Text="02  PIPER CPU" Foreground="#F5B726" FontFamily="{StaticResource DisplayFont}" FontSize="11.5" FontWeight="ExtraBold"/>
                      <TextBlock x:Name="TierPiperTag" Text="ACTIVE" Foreground="#F5B726" FontSize="8.5" FontWeight="Bold" HorizontalAlignment="Right" Visibility="Collapsed"/>
                    </Grid>
                    <TextBlock Text="Instant CPU fallback (~75 ms) during warmup. Ring: amber." Foreground="#CBD5E7" FontSize="9.5" LineHeight="14" TextWrapping="Wrap"/>
                  </StackPanel>
                </Border>
                <Border x:Name="TierWinCard" Background="#9210182B" BorderBrush="#26FFFFFF" BorderThickness="1.2" CornerRadius="14" Padding="13,11" Margin="6,0,0,0">
                  <StackPanel>
                    <Grid Margin="0,0,0,4">
                      <TextBlock Text="03  AUTO-WAKE" Foreground="#FF6B86" FontFamily="{StaticResource DisplayFont}" FontSize="11.5" FontWeight="ExtraBold"/>
                      <TextBlock x:Name="TierWinTag" Text="ACTIVE" Foreground="#FF6B86" FontSize="8.5" FontWeight="Bold" HorizontalAlignment="Right" Visibility="Collapsed"/>
                    </Grid>
                    <TextBlock Text="Rust bridge speaks backup &amp; wakes server. Ring: red." Foreground="#CBD5E7" FontSize="9.5" LineHeight="14" TextWrapping="Wrap"/>
                  </StackPanel>
                </Border>
              </UniformGrid>

              <!-- Live 6-Point PC SAPI & Authenticode Health Checklist -->
              <Border Grid.Row="1" Background="#960C1222" BorderBrush="#24FFFFFF" BorderThickness="1" CornerRadius="16" Padding="16,13" Margin="0,0,0,12">
                <Grid>
                  <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="*"/>
                    <RowDefinition Height="Auto"/>
                  </Grid.RowDefinitions>
                  <Grid Grid.Row="0" Margin="0,0,0,10">
                    <TextBlock Text="WINDOWS SAPI-5 &amp; CERTIFICATE HEALTH" Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontSize="11.5" FontWeight="ExtraBold"/>
                    <TextBlock x:Name="HealthSummaryText" Text="Scanning this PC..." Foreground="#96AAD0" FontSize="9.5" HorizontalAlignment="Right" VerticalAlignment="Center"/>
                  </Grid>

                  <UniformGrid Grid.Row="1" Columns="2" Rows="3" VerticalAlignment="Center">
                    <Border Background="#7A152038" BorderBrush="#20FFFFFF" BorderThickness="1" CornerRadius="11" Padding="10,9" Margin="0,0,5,6">
                      <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                        <Border x:Name="ChkDot0" Width="22" Height="22" CornerRadius="11" Background="#283EE6FF" Margin="0,0,9,0">
                          <TextBlock x:Name="ChkMark0" Text="?" Foreground="#3EE6FF" FontSize="9.5" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <TextBlock x:Name="ChkText0" Text="64-bit SAPI registered (WoW)" Foreground="#E8F0FC" FontSize="10" VerticalAlignment="Center"/>
                      </StackPanel>
                    </Border>
                    <Border Background="#7A152038" BorderBrush="#20FFFFFF" BorderThickness="1" CornerRadius="11" Padding="10,9" Margin="5,0,0,6">
                      <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                        <Border x:Name="ChkDot1" Width="22" Height="22" CornerRadius="11" Background="#283EE6FF" Margin="0,0,9,0">
                          <TextBlock x:Name="ChkMark1" Text="?" Foreground="#3EE6FF" FontSize="9.5" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <TextBlock x:Name="ChkText1" Text="Rust COM engine (kafka_sapi.dll)" Foreground="#E8F0FC" FontSize="10" VerticalAlignment="Center"/>
                      </StackPanel>
                    </Border>
                    <Border Background="#7A152038" BorderBrush="#20FFFFFF" BorderThickness="1" CornerRadius="11" Padding="10,9" Margin="0,3,5,3">
                      <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                        <Border x:Name="ChkDot2" Width="22" Height="22" CornerRadius="11" Background="#283EE6FF" Margin="0,0,9,0">
                          <TextBlock x:Name="ChkMark2" Text="?" Foreground="#3EE6FF" FontSize="9.5" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <TextBlock x:Name="ChkText2" Text="Authenticode signature valid" Foreground="#E8F0FC" FontSize="10" VerticalAlignment="Center"/>
                      </StackPanel>
                    </Border>
                    <Border Background="#7A152038" BorderBrush="#20FFFFFF" BorderThickness="1" CornerRadius="11" Padding="10,9" Margin="5,3,0,3">
                      <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                        <Border x:Name="ChkDot3" Width="22" Height="22" CornerRadius="11" Background="#283EE6FF" Margin="0,0,9,0">
                          <TextBlock x:Name="ChkMark3" Text="?" Foreground="#3EE6FF" FontSize="9.5" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <TextBlock x:Name="ChkText3" Text="Per-PC signing cert trusted" Foreground="#E8F0FC" FontSize="10" VerticalAlignment="Center"/>
                      </StackPanel>
                    </Border>
                    <Border Background="#7A152038" BorderBrush="#20FFFFFF" BorderThickness="1" CornerRadius="11" Padding="10,9" Margin="0,6,5,0">
                      <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                        <Border x:Name="ChkDot4" Width="22" Height="22" CornerRadius="11" Background="#283EE6FF" Margin="0,0,9,0">
                          <TextBlock x:Name="ChkMark4" Text="?" Foreground="#3EE6FF" FontSize="9.5" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <TextBlock x:Name="ChkText4" Text="Windows lists Kafka voice" Foreground="#E8F0FC" FontSize="10" VerticalAlignment="Center"/>
                      </StackPanel>
                    </Border>
                    <Border Background="#7A152038" BorderBrush="#20FFFFFF" BorderThickness="1" CornerRadius="11" Padding="10,9" Margin="5,6,0,0">
                      <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                        <Border x:Name="ChkDot5" Width="22" Height="22" CornerRadius="11" Background="#283EE6FF" Margin="0,0,9,0">
                          <TextBlock x:Name="ChkMark5" Text="?" Foreground="#3EE6FF" FontSize="9.5" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <TextBlock x:Name="ChkText5" Text="WoW allowed to list voices" Foreground="#E8F0FC" FontSize="10" VerticalAlignment="Center"/>
                      </StackPanel>
                    </Border>
                  </UniformGrid>

                  <TextBlock Grid.Row="2" Margin="0,10,0,0" Foreground="#7A8EB4" FontSize="9" TextWrapping="Wrap"
                             Text="WoW Spoken Players  --&gt;  64-bit SAPI 5  --&gt;  signed kafka_sapi.dll  --&gt;  127.0.0.1:41729 (Qwen / Piper)"/>
                </Grid>
              </Border>

              <!-- Sleek Glass Pill Tools Row -->
              <UniformGrid Grid.Row="2" Columns="4">
                <Button x:Name="ToolDoctorBtn" Content="KAFKA DOCTOR" Style="{StaticResource LuminousPrimaryPill}" Margin="0,0,6,0" Padding="8,9" FontSize="10.5"/>
                <Button x:Name="ToolConsoleBtn" Content="VOICE CONSOLE" Style="{StaticResource GlassPillBtn}" Margin="3,0" Padding="8,9" FontSize="10.5"/>
                <Button x:Name="ToolLogsBtn" Content="OPEN LOGS" Style="{StaticResource GlassPillBtn}" Margin="3,0" Padding="8,9" FontSize="10.5"/>
                <Button x:Name="ToolSimBtn" Content="SIMULATE WOW" Style="{StaticResource GlassPillBtn}" Margin="6,0,0,0" Padding="8,9" FontSize="10.5"/>
              </UniformGrid>
            </Grid>
          </Grid>

          <!-- ROW 3: WHISPER-QUIET TELEMETRY & KEYBOARD HINTS -->
          <Grid Grid.Row="3" Margin="4,10,4,0">
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Left">
              <TextBlock x:Name="MetaWow" Text="WoW: waiting" Foreground="#8EA3C9" FontSize="9.5" Margin="0,0,12,0"/>
              <TextBlock x:Name="MetaLast" Text="Last: none yet" Foreground="#7387AD" FontSize="9.5"/>
            </StackPanel>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
              <TextBlock Text="Up History  &#x00B7;  Esc Stop  &#x00B7;  " Foreground="#607294" FontSize="9.5"/>
              <TextBlock x:Name="FooterGh" Text="github.com/T-J-X/True-Kafka-TTS" Foreground="#3EE6FF" FontSize="9.5" Cursor="Hand"/>
            </StackPanel>
          </Grid>
        </Grid>

        <!-- ====================================================================== -->
        <!-- LAYER 4: SIGNATURE BOTTOM-RIGHT FROSTED-GLASS BY TJX LOCKUP            -->
        <!-- Consistent across Helper, Installer, Downloader, and Web Setup Guide!  -->
        <!-- ====================================================================== -->
        <Border x:Name="TjxBadge" HorizontalAlignment="Right" VerticalAlignment="Bottom" Margin="0,0,22,16"
                Background="#9E090E1C" BorderBrush="#38FFFFFF" BorderThickness="1" CornerRadius="15" Padding="13,5"
                Cursor="Hand" ToolTip="Open https://github.com/T-J-X/True-Kafka-TTS">
          <Border.Effect>
            <DropShadowEffect Color="#000000" BlurRadius="18" ShadowDepth="3" Direction="270" Opacity="0.72"/>
          </Border.Effect>
          <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
            <TextBlock Text="BY" Foreground="#D4E2FA" FontFamily="{StaticResource DisplayFont}" FontSize="10.5" FontWeight="ExtraBold"
                       VerticalAlignment="Center" Margin="0,0,8,0"/>
            <Grid Width="134" Height="54" ClipToBounds="False">
              <Image x:Name="LogoCyan" Width="134" Height="54" Stretch="Uniform" Opacity="0">
                <Image.RenderTransform>
                  <TransformGroup>
                    <SkewTransform x:Name="LogoCyanSkew" AngleX="0"/>
                    <TranslateTransform x:Name="LogoCyanTx" X="0" Y="0"/>
                  </TransformGroup>
                </Image.RenderTransform>
              </Image>
              <Image x:Name="LogoMag" Width="134" Height="54" Stretch="Uniform" Opacity="0">
                <Image.RenderTransform>
                  <TransformGroup>
                    <SkewTransform x:Name="LogoMagSkew" AngleX="0"/>
                    <TranslateTransform x:Name="LogoMagTx" X="0" Y="0"/>
                  </TransformGroup>
                </Image.RenderTransform>
              </Image>
              <Image x:Name="LogoBase" Width="134" Height="54" Stretch="Uniform">
                <Image.Effect>
                  <DropShadowEffect x:Name="LogoHalo" Color="#7C6BFF" BlurRadius="16" ShadowDepth="0" Opacity="0.72"/>
                </Image.Effect>
                <Image.RenderTransform>
                  <TransformGroup>
                    <SkewTransform x:Name="LogoBaseSkew" AngleX="0"/>
                    <TranslateTransform x:Name="LogoBaseTx" X="0" Y="0"/>
                  </TransformGroup>
                </Image.RenderTransform>
              </Image>
              <Image x:Name="LogoTear" Width="134" Height="54" Stretch="Uniform" Opacity="0">
                <Image.RenderTransform>
                  <TranslateTransform x:Name="LogoTearTx" X="0" Y="0"/>
                </Image.RenderTransform>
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

$heroBmp = Load-Bitmap (Join-Path $Assets 'kafka_studio_hero.jpg')
if (-not $heroBmp) { $heroBmp = Load-Bitmap (Join-Path $Assets 'kafka_hero.png') }
if ($heroBmp) {
    (Find-El 'HeroImage').Source = $heroBmp
    (Find-El 'HeroBlurImage').Source = $heroBmp
}
# One Kafka backdrop per tab (Voice Studio, WoW Setup, Bridge & Health). A missing file falls back to the studio art.
$script:tabArt = @(
    $heroBmp,
    (Load-Bitmap (Join-Path $Assets 'kafka_studio_hero_wow.jpg')),
    (Load-Bitmap (Join-Path $Assets 'kafka_studio_hero_health.jpg'))
)
for ($artIdx = 0; $artIdx -lt $script:tabArt.Count; $artIdx++) { if (-not $script:tabArt[$artIdx]) { $script:tabArt[$artIdx] = $heroBmp } }
$script:shownArt = $heroBmp
$avBmp = Load-Bitmap (Join-Path $Assets 'kafka_avatar.png')
if ($avBmp) { (Find-El 'AvatarImg').Source = $avBmp }

$taskbarIcons = @{
    green = Load-Bitmap (Join-Path $Assets 'kafka_ring_green.png')
    amber = Load-Bitmap (Join-Path $Assets 'kafka_ring_amber.png')
    red   = Load-Bitmap (Join-Path $Assets 'kafka_ring_red.png')
    app   = Load-Bitmap (Join-Path $Assets 'kafka_app.ico')
}
if ($taskbarIcons.app) { $window.Icon = $taskbarIcons.app } elseif ($taskbarIcons.green) { $window.Icon = $taskbarIcons.green }

$logoBmp     = Load-Bitmap (Join-Path $Assets 'tjx_logo.png')
$logoCyanBmp = Load-Bitmap (Join-Path $Assets 'tjx_logo_cyan.png')
$logoMagBmp  = Load-Bitmap (Join-Path $Assets 'tjx_logo_mag.png')
if ($logoBmp) {
    (Find-El 'LogoBase').Source = $logoBmp
    (Find-El 'LogoTear').Source = $logoBmp
    (Find-El 'LogoCyan').Source = if ($logoCyanBmp) { $logoCyanBmp } else { $logoBmp }
    (Find-El 'LogoMag').Source  = if ($logoMagBmp)  { $logoMagBmp }  else { $logoBmp }
}

$eqBars = @(0..10 | ForEach-Object { Find-El "EqBar$_" })
$bc = New-Object Windows.Media.BrushConverter
function Brush([string]$hex) { return $bc.ConvertFromString($hex) }
function Col([string]$hex) { return [Windows.Media.ColorConverter]::ConvertFromString($hex) }

function Make-GradBrush([string]$c0, [string]$c1, [string]$c2, [double]$x0 = 0, [double]$y0 = 0, [double]$x1 = 1, [double]$y1 = 1) {
    $lg = New-Object Windows.Media.LinearGradientBrush
    $lg.StartPoint = New-Object Windows.Point($x0, $y0)
    $lg.EndPoint   = New-Object Windows.Point($x1, $y1)
    [void]$lg.GradientStops.Add((New-Object Windows.Media.GradientStop((Col $c0), 0.0)))
    [void]$lg.GradientStops.Add((New-Object Windows.Media.GradientStop((Col $c1), 0.52)))
    [void]$lg.GradientStops.Add((New-Object Windows.Media.GradientStop((Col $c2), 1.0)))
    return $lg
}

(Find-El 'PlayerEditBox').Text = $script:playerName
(Find-El 'WowPickStepText').Text = "Type /sp in WoW chat and select '$VoiceName'. Also under Esc -> Options -> Accessibility -> TTS."
(Find-El 'WowVoiceBadge').Text = $VoiceName
(Find-El 'SpeakFeedback').Text = "  $([char]0x00B7)  Ready through '$VoiceName'"

# ---- Smooth 60 FPS GPU-Accelerated Orbital Ring Animations ----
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
Start-RingSpin 'StageHaloRot'  0   360  54

# ---- Composer Focus Glow Feedback ----
(Find-El 'SpeakInput').Add_GotKeyboardFocus({
    (Find-El 'ComposerShell').BorderBrush = Make-GradBrush '#3EE6FF' '#A855F7' '#E03B9D' 0 0 1 0
    (Find-El 'ComposerGlow').Color = Col '#3EE6FF'
    (Find-El 'ComposerGlow').Opacity = 0.45
})
(Find-El 'SpeakInput').Add_LostKeyboardFocus({
    (Find-El 'ComposerShell').BorderBrush = Brush '#48739BFF'
    (Find-El 'ComposerGlow').Color = Col '#5B7CFF'
    (Find-El 'ComposerGlow').Opacity = 0.24
})

# ---- Per-Tab Kafka Backdrop Crossfade (sharp stage art + the blurred copy behind the glass) ----
function Set-TabBackdrop([int]$idx) {
    try {
        if ($idx -lt 0 -or $idx -ge $script:tabArt.Count) { return }
        $art = $script:tabArt[$idx]
        if (-not $art -or [object]::ReferenceEquals($art, $script:shownArt)) { return }
        $script:shownArt = $art
        $next = Find-El 'HeroImageNext'
        $nextBlur = Find-El 'HeroBlurImageNext'
        $next.Source = $art
        $nextBlur.Source = $art
        $ease = New-Object Windows.Media.Animation.CubicEase
        $ease.EasingMode = [Windows.Media.Animation.EasingMode]::EaseInOut
        $fade = New-Object Windows.Media.Animation.DoubleAnimation(0.0, 1.0, [TimeSpan]::FromMilliseconds(420))
        $fade.EasingFunction = $ease
        $fade.Add_Completed({
            # The newest art becomes the base layer; the fading layer goes back to invisible for the next change.
            (Find-El 'HeroImage').Source = $script:shownArt
            (Find-El 'HeroBlurImage').Source = $script:shownArt
            $n = Find-El 'HeroImageNext'; $nb = Find-El 'HeroBlurImageNext'
            if ([object]::ReferenceEquals($n.Source, $script:shownArt)) {
                $n.BeginAnimation([Windows.UIElement]::OpacityProperty, $null); $n.Opacity = 0
                $nb.BeginAnimation([Windows.UIElement]::OpacityProperty, $null); $nb.Opacity = 0
            }
        })
        $next.BeginAnimation([Windows.UIElement]::OpacityProperty, $fade)
        $nextBlur.BeginAnimation([Windows.UIElement]::OpacityProperty, $fade)
    } catch { }
}

# ---- Smooth Ease-Out Segmented Navigation ----
$script:tabs = @(
    @{ Btn = (Find-El 'TabVoiceBtn'); Panel = (Find-El 'PanelVoice') },
    @{ Btn = (Find-El 'TabWowBtn');   Panel = (Find-El 'PanelWow') },
    @{ Btn = (Find-El 'TabToolsBtn'); Panel = (Find-El 'PanelTools') }
)
$script:activeTabIdx = -1

function Start-ViewEntrance([Windows.UIElement]$el) {
    try {
        $ease = New-Object Windows.Media.Animation.CubicEase
        $ease.EasingMode = [Windows.Media.Animation.EasingMode]::EaseOut
        $fade = New-Object Windows.Media.Animation.DoubleAnimation(0.0, 1.0, [TimeSpan]::FromMilliseconds(185))
        $fade.EasingFunction = $ease
        $el.BeginAnimation([Windows.UIElement]::OpacityProperty, $fade)

        $slide = New-Object Windows.Media.Animation.DoubleAnimation(7.0, 0.0, [TimeSpan]::FromMilliseconds(200))
        $slide.EasingFunction = $ease
        (Find-El 'WorkspaceSlide').BeginAnimation([Windows.Media.TranslateTransform]::YProperty, $slide)
    } catch { }
}

function Select-HelperTab([int]$idx) {
    if ($idx -eq $script:activeTabIdx) { return }
    $script:activeTabIdx = $idx
    for ($i = 0; $i -lt $script:tabs.Count; $i++) {
        $active = ($i -eq $idx)
        $script:tabs[$i].Panel.Visibility = if ($active) { 'Visible' } else { 'Collapsed' }
        if ($active) {
            $script:tabs[$i].Btn.Background  = Make-GradBrush '#423EE6FF' '#489B4DFF' '#42C82E86' 0 0 1 1
            $script:tabs[$i].Btn.BorderBrush = Make-GradBrush '#AA3EE6FF' '#AAA855F7' '#AA3EE6FF' 0 0 1 0
            $script:tabs[$i].Btn.Foreground  = Brush '#FFFFFF'
        } else {
            $script:tabs[$i].Btn.Background  = Brush 'Transparent'
            $script:tabs[$i].Btn.BorderBrush = Brush 'Transparent'
            $script:tabs[$i].Btn.Foreground  = Brush '#96AAD0'
        }
    }
    Start-ViewEntrance $script:tabs[$idx].Panel
    Set-TabBackdrop $idx
    if ($idx -eq 0) { (Find-El 'SpeakInput').Focus() | Out-Null }
}
(Find-El 'TabVoiceBtn').Add_Click({ Select-HelperTab 0 })
(Find-El 'TabWowBtn').Add_Click({ Select-HelperTab 1 })
(Find-El 'TabToolsBtn').Add_Click({ Select-HelperTab 2 })

# ---- Fast Loopback Health Probe ----
function Get-LiveHealth {
    if ($PreviewState -eq 'green') {
        return [pscustomobject]@{ state = 'ready'; backend = 'faster-qwen3-tts'; speed = 1.4; voice = 'qwen'; lines = 18; lines_by_voice = [pscustomobject]@{ qwen = 18; piper = 1 } }
    }
    if ($PreviewState -eq 'amber') {
        return [pscustomobject]@{ state = 'loading'; voice = 'piper'; loading_s = 12; last_load_s = 28; lines = 2; lines_by_voice = [pscustomobject]@{ qwen = 0; piper = 2 } }
    }
    if ($PreviewState -eq 'red') { return $null }
    try {
        $req = [Net.WebRequest]::Create("http://127.0.0.1:$Port/health")
        $req.Timeout = 450
        $req.ReadWriteTimeout = 450
        $resp = $req.GetResponse()
        try {
            $sr = New-Object IO.StreamReader($resp.GetResponseStream())
            $json = $sr.ReadToEnd()
            $sr.Close()
            return ($json | ConvertFrom-Json)
        } finally {
            $resp.Close()
        }
    } catch { return $null }
}

function Format-EtaText($health) {
    if ($null -eq $health) { return 'a few minutes' }
    $loadingS = $null; $lastLoadS = $null
    if ($health.PSObject.Properties['loading_s'] -and $null -ne $health.loading_s) { $loadingS = [double]$health.loading_s }
    if ($health.PSObject.Properties['last_load_s'] -and $null -ne $health.last_load_s) { $lastLoadS = [double]$health.last_load_s }
    if ($null -ne $lastLoadS -and $null -ne $loadingS) {
        $left = [Math]::Max(0.0, $lastLoadS - $loadingS)
        if ($left -lt 45) { return 'less than a minute' }
        $mins = [Math]::Max(1, [int][Math]::Round($left / 60.0))
        if ($mins -eq 1) { return 'about 1 minute' }
        return "about $mins minutes"
    }
    if ($null -ne $loadingS -and $loadingS -ge 120) { return 'just a few more minutes' }
    return 'a few minutes'
}

function Format-GreetingLine($health) {
    $who = if ($script:playerName) { $script:playerName } else { 'Louie' }
    if ($null -eq $health) {
        return "Hi $who, the TTS server is not running yet. Click Restart above or wait a moment for it to warm up."
    }
    $st = "$($health.state)"
    if ($st -eq 'ready') {
        return "Hi $who, I've been waiting for you. This is the real Kafka using a bridge and not Piper, ready to use with World of Warcraft."
    }
    if ($st -eq 'loading') {
        $eta = Format-EtaText $health
        return "Hi $who, take your time, relax, and the TTS server will be on in $eta."
    }
    $err = if ($health.PSObject.Properties['error'] -and $health.error) { "$($health.error)" } else { 'warming up' }
    if ($err -match 'starting it again in (\d+)\s*s') {
        $mins = [Math]::Max(1, [int][Math]::Ceiling([int]$Matches[1] / 60.0))
        $unit = if ($mins -eq 1) { 'minute' } else { 'minutes' }
        return "Hi $who, take your time, relax, and the TTS server will be on in about $mins $unit."
    }
    return "Hi $who, the TTS server is not running yet. It needs attention ($err)."
}

function Read-BridgeSummary {
    $out = @{ Last = 'Last: none yet'; Wow = 'WoW: waiting' }
    $logFile = Join-Path $LogDir 'bridge.log'
    if (-not (Test-Path -LiteralPath $logFile)) { return $out }
    try {
        $lines = @(Get-Content -LiteralPath $logFile -Tail 80 -ErrorAction Stop)
        for ($i = $lines.Count - 1; $i -ge 0; $i--) {
            $ln = $lines[$i]
            if ($out.Last -eq 'Last: none yet' -and $ln -match '^(\d\d:\d\d):\d\dZ.*said\s+"([^"]*)"') {
                $t = $Matches[1]
                $who = if ($ln -match 'fallback voice') { 'Backup' } else { 'Kafka' }
                $out.Last = "Last: $who ($t)"
            }
            if ($out.Wow -eq 'WoW: waiting' -and $ln -match 'loaded into .*Wow.*\.exe') {
                $out.Wow = 'WoW: voice loaded'
            }
        }
    } catch { }
    return $out
}

# ---- Match Windows Dark / Light System Theme Automatically (with one-click toggle) ----
function Test-WindowsLightMode {
    try {
        $v = Get-ItemPropertyValue -Path 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -Name 'AppsUseLightTheme' -ErrorAction Stop
        return ([int]$v -eq 1)
    } catch { return $false }
}
$script:isLightGlass = Test-WindowsLightMode

function Apply-GlassTheme([bool]$lightMode) {
    $script:isLightGlass = $lightMode
    $scrim = New-Object Windows.Media.LinearGradientBrush
    $scrim.StartPoint = New-Object Windows.Point(0, 0.5); $scrim.EndPoint = New-Object Windows.Point(1, 0.5)
    if ($lightMode) {
        # Frosted 2027 Anime Crystal Ice-Glass (matches Windows Light Mode while Kafka shines vibrant on right!)
        [void]$scrim.GradientStops.Add((New-Object Windows.Media.GradientStop((Col '#E6ECF4FF'), 0.00)))
        [void]$scrim.GradientStops.Add((New-Object Windows.Media.GradientStop((Col '#CCE0ECFF'), 0.44)))
        [void]$scrim.GradientStops.Add((New-Object Windows.Media.GradientStop((Col '#70D6E4FF'), 0.55)))
        [void]$scrim.GradientStops.Add((New-Object Windows.Media.GradientStop((Col '#00ECF4FF'), 0.70)))
        (Find-El 'LeftScrim').Fill = $scrim
        (Find-El 'HeroTitleText').Foreground = Brush '#10182B'
        (Find-El 'NavCapsule').Background    = Brush '#CCF4F8FF'
        (Find-El 'UtilCapsule').Background   = Brush '#CCF4F8FF'
        (Find-El 'GreetingCard').Background  = Make-GradBrush '#DCF6FAFF' '#CCE6F0FF' '#D4EEF8FF' 0 0 1 1
        (Find-El 'ChatStageCard').Background = Make-GradBrush '#DAF2F7FF' '#CCE4EEFF' '#D4ECF9FF' 0 0 0.4 1
        (Find-El 'ComposerShell').Background = Brush '#E8FFFFFF'
        (Find-El 'GreetingText').Foreground  = Brush '#111A2E'
        (Find-El 'ChatHeaderLabel').Foreground = Brush '#111A2E'
        (Find-El 'SpeakInput').Foreground    = Brush '#111A2E'
        (Find-El 'PlayerEditBox').Foreground = Brush '#111A2E'
        (Find-El 'ThemeIcon').Data = [Windows.Media.Geometry]::Parse('M12,7A5,5 0 0,1 17,12A5,5 0 0,1 12,17A5,5 0 0,1 7,12A5,5 0 0,1 12,7M12,1L14.39,5.42L19.53,4.47L18.58,9.61L23,12L18.58,14.39L19.53,19.53L14.39,18.58L12,23L9.61,18.58L4.47,19.53L5.42,14.39L1,12L5.42,9.61L4.47,4.47L9.61,5.42L12,1Z')
    } else {
        # Midnight Liquid-Glass Tinted Panels (matches Windows Dark Mode)
        [void]$scrim.GradientStops.Add((New-Object Windows.Media.GradientStop((Col '#C40A1022'), 0.00)))
        [void]$scrim.GradientStops.Add((New-Object Windows.Media.GradientStop((Col '#AC0E162E'), 0.46)))
        [void]$scrim.GradientStops.Add((New-Object Windows.Media.GradientStop((Col '#58121B36'), 0.56)))
        [void]$scrim.GradientStops.Add((New-Object Windows.Media.GradientStop((Col '#000C111D'), 0.65)))
        (Find-El 'LeftScrim').Fill = $scrim
        (Find-El 'HeroTitleText').Foreground = Brush '#F8FAFC'
        (Find-El 'NavCapsule').Background    = Brush '#72121B34'
        (Find-El 'UtilCapsule').Background   = Brush '#72121B34'
        (Find-El 'GreetingCard').Background  = Make-GradBrush '#8C182442' '#72101830' '#7A181636' 0 0 1 1
        (Find-El 'ChatStageCard').Background = Make-GradBrush '#88121B34' '#7E0E162B' '#780C1225' 0 0 0.5 1
        (Find-El 'ComposerShell').Background = Brush '#9A0D152A'
        (Find-El 'GreetingText').Foreground  = Brush '#F4F8FF'
        (Find-El 'ChatHeaderLabel').Foreground = Brush '#F4F8FF'
        (Find-El 'SpeakInput').Foreground    = Brush '#F4F8FF'
        (Find-El 'PlayerEditBox').Foreground = Brush '#F4F8FF'
        (Find-El 'ThemeIcon').Data = [Windows.Media.Geometry]::Parse('M12,3A9,9 0 0,0 3,12A9,9 0 0,0 12,21A9,9 0 0,0 21,12C21,11.5 20.96,11 20.87,10.5C20.22,11.4 19.18,12 18,12A6,6 0 0,1 12,6C12,4.82 12.6,3.78 13.5,3.13C13,3.04 12.5,3 12,3Z')
    }
}

# ---- Apply State Palette to the Glowing Blue/Purple (or Amber / Red) Rings ----
function Set-RingStateTheme([string]$colour) {
    if ($colour -eq 'green') {
        # Radiant Electric Blue + Neon Purple glow around Kafka!
        $outerB = Make-GradBrush '#3EE6FF' '#6C7CFF' '#B44CFF' 0 0 1 1
        $innerB = Make-GradBrush '#C084FC' '#3EE6FF' '#E03B9D' 1 0 0 1
        $glow1  = '#3EE6FF'
        $glow2  = '#A855F7'
    } elseif ($colour -eq 'amber') {
        $outerB = Make-GradBrush '#FFD166' '#F5B726' '#D97706' 0 0 1 1
        $innerB = Make-GradBrush '#F59E0B' '#FFE08A' '#C2663F' 1 0 0 1
        $glow1  = '#F5B726'
        $glow2  = '#FF9F1C'
    } else {
        $outerB = Make-GradBrush '#FF4265' '#E11D48' '#9F1239' 0 0 1 1
        $innerB = Make-GradBrush '#FF6B86' '#FF4265' '#C82E86' 1 0 0 1
        $glow1  = '#FF4265'
        $glow2  = '#E11D48'
    }
    (Find-El 'AvRingOuter').Stroke    = $outerB
    (Find-El 'AvRingInner').Stroke    = $innerB
    (Find-El 'AvatarGlow').Color      = Col $glow1
    (Find-El 'AvatarGlowInner').Color = Col $glow2
    (Find-El 'StageRingOuter').Stroke = $outerB
    (Find-El 'StageRingInner').Stroke = $innerB
    (Find-El 'StageGlowOuter').Color  = Col $glow1
    (Find-El 'StageGlowInner').Color  = Col $glow2
    (Find-El 'StateDot').Fill         = Brush $glow1
    (Find-El 'StateDotGlow').Color    = Col $glow1
    # Update Windows taskbar & Alt+Tab icon dynamically to match Kafka's live ring colour!
    if ($taskbarIcons[$colour]) { $window.Icon = $taskbarIcons[$colour] }
}

# ---- Detect World of Warcraft & Spoken Players Addon Automatically ----
function Find-WowSpokenPlayers {
    $wowRoots = New-Object System.Collections.Generic.List[string]
    foreach ($rk in @(
        'HKLM:\SOFTWARE\WOW6432Node\Blizzard Entertainment\World of Warcraft',
        'HKLM:\SOFTWARE\Blizzard Entertainment\World of Warcraft'
    )) {
        try {
            $p = Get-RegValue $rk 'InstallPath'
            if ($p -and (Test-Path -LiteralPath $p)) {
                $norm = ("$p").TrimEnd('\')
                # InstallPath often ends in \_retail_\; walk up to the main WoW folder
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

    $foundFlavors = New-Object System.Collections.Generic.List[string]
    $addonFlavors = New-Object System.Collections.Generic.List[string]
    foreach ($root in $wowRoots) {
        foreach ($flav in @('_retail_', '_classic_', '_classic_era_', '_cata_', '_anniversary_', '_ptr_')) {
            $fDir = Join-Path $root $flav
            if (-not (Test-Path -LiteralPath $fDir)) { continue }
            $label = $flav.Trim('_')
            if (-not $foundFlavors.Contains($label)) { [void]$foundFlavors.Add($label) }
            $addonsDir = Join-Path $fDir 'Interface\AddOns'
            if (Test-Path -LiteralPath $addonsDir) {
                $hit = Get-ChildItem -LiteralPath $addonsDir -Directory -ErrorAction SilentlyContinue | Where-Object {
                    $_.Name -match 'Spoken.*Player|SpokenPlayers'
                } | Select-Object -First 1
                if ($hit -and (-not $addonFlavors.Contains($label))) { [void]$addonFlavors.Add($label) }
            }
        }
    }
    return [pscustomobject]@{
        WowFound     = ($foundFlavors.Count -gt 0)
        WowFlavors   = @($foundFlavors)
        AddonFound   = ($addonFlavors.Count -gt 0)
        AddonFlavors = @($addonFlavors)
    }
}

function Update-WowAddonDetection {
    $info = Find-WowSpokenPlayers
    $card  = Find-El 'WowStep1Card'
    $badge = Find-El 'AddonStatusBadge'
    $title = Find-El 'AddonStepTitle'
    $desc  = Find-El 'AddonStepDesc'
    $btn   = Find-El 'CurseBtn'

    if ($info.AddonFound) {
        $fl = ($info.AddonFlavors -join ', ')
        $badge.Text = 'INSTALLED'
        $badge.Foreground = Brush '#3EE6FF'
        $card.BorderBrush = Make-GradBrush '#663EE6FF' '#66A855F7' '#553EE6FF' 0 0 1 1
        $title.Text = "Addon Ready ($fl)"
        $desc.Text  = "Spoken Players is already installed next to WoW! Just restart WoW and pick Kafka in /sp. If you ever do a new install or update of the Voicepack, re-run True Kafka TTS once after."
        $btn.Content = 'ADDON PAGE'
    } elseif ($info.WowFound) {
        $fl = ($info.WowFlavors -join ', ')
        $badge.Text = "WOW FOUND ($($fl.ToUpper()))"
        $badge.Foreground = Brush '#F5B726'
        $card.BorderBrush = Brush '#44F5B726'
        $title.Text = 'Install Addon'
        $desc.Text  = "WoW ($fl) detected, but Spoken Players was not found in Interface\AddOns yet. Install it from CurseForge (Voicepack first if using it), then restart WoW."
        $btn.Content = 'INSTALL ADDON'
    } else {
        $badge.Text = 'ADDON NEEDED'
        $badge.Foreground = Brush '#E052A8'
        $card.BorderBrush = Brush '#26FFFFFF'
        $title.Text = 'Install Addon'
        $desc.Text  = "Install Spoken Players - Chat TTS from CurseForge. Already installed? Skip to Step 02, and re-run True Kafka TTS if you ever install or update the Voicepack."
        $btn.Content = 'CURSEFORGE'
    }
}

# ---- Live 6-Point PC SAPI & Authenticode Health Scanner ----
function Set-CheckBadge([int]$idx, [bool]$ok, [string]$label) {
    $dot  = Find-El "ChkDot$idx"
    $mark = Find-El "ChkMark$idx"
    $txt  = Find-El "ChkText$idx"
    if ($ok) {
        $dot.Background  = Brush '#283EE6FF'
        $mark.Foreground = Brush '#3EE6FF'
        $mark.Text       = 'OK'
        $mark.FontSize   = 7.5
        $txt.Foreground  = Brush '#E8F0FC'
    } else {
        $dot.Background  = Brush '#2CFF4265'
        $mark.Foreground = Brush '#FF4265'
        $mark.Text       = '!'
        $mark.FontSize   = 10.5
        $txt.Foreground  = Brush '#FFB4C2'
    }
    $txt.Text = $label
}

function Update-PcHealthChecks {
    $passed = 0
    $tokPath = Join-Path $VoicesTokens $TokenKey
    $c0 = Test-Path -LiteralPath $tokPath
    Set-CheckBadge 0 $c0 '64-bit SAPI registered (WoW)'
    if ($c0) { $passed++ }

    $dllPath = Join-Path $AppRoot 'kafka_sapi.dll'
    if (-not (Test-Path -LiteralPath $dllPath)) { $dllPath = Join-Path $InstalledRoot 'kafka_sapi.dll' }
    $c1 = Test-Path -LiteralPath $dllPath
    Set-CheckBadge 1 $c1 'Rust COM engine (kafka_sapi.dll)'
    if ($c1) { $passed++ }

    $c2 = $false; $c3 = $false
    if ($c1) {
        try {
            $sig = Get-AuthenticodeSignature -LiteralPath $dllPath
            $c2 = ($sig.Status -eq 'Valid')
            $c3 = ($sig.Status -eq 'Valid' -and $null -ne $sig.SignerCertificate)
        } catch { }
    }
    Set-CheckBadge 2 $c2 'Authenticode signature valid'
    Set-CheckBadge 3 $c3 'Per-PC signing cert trusted'
    if ($c2) { $passed++ }
    if ($c3) { $passed++ }

    $c4 = $false
    try {
        $sp = New-Object -ComObject SAPI.SpVoice
        $c4 = (@($sp.GetVoices() | Where-Object { $_.GetDescription() -eq $VoiceName }).Count -gt 0)
    } catch { }
    Set-CheckBadge 4 $c4 "Windows lists '$VoiceName'"
    if ($c4) { $passed++ }

    $c5 = -not (Test-Path -LiteralPath 'HKLM:\SOFTWARE\Wine')
    Set-CheckBadge 5 $c5 'WoW allowed to list voices'
    if ($c5) { $passed++ }

    $sum = Find-El 'HealthSummaryText'
    if ($passed -eq 6) {
        $sum.Text = '6 / 6 CHECKS PASSED'
        $sum.Foreground = Brush '#3EE6FF'
    } else {
        $sum.Text = "$passed / 6 PASSED - RUN KAFKA DOCTOR"
        $sum.Foreground = Brush '#F5B726'
    }
}

$script:lastHealth = $null
$script:currentColour = 'grey'
function Update-LiveStatus {
    $h = Get-LiveHealth
    $script:lastHealth = $h
    $colour = 'red'
    $stateLine = "Server offline (port $Port)"
    $lineFg = '#FF7A94'
    $qwenLines = '0'
    $piperLines = '0'
    $dot = [char]0x00B7

    if ($null -ne $h) {
        $st = "$($h.state)"
        if ($h.PSObject.Properties['lines_by_voice'] -and $null -ne $h.lines_by_voice) {
            if ($h.lines_by_voice.PSObject.Properties['qwen'])  { $qwenLines  = "$($h.lines_by_voice.qwen)" }
            if ($h.lines_by_voice.PSObject.Properties['piper']) { $piperLines = "$($h.lines_by_voice.piper)" }
        } elseif ($h.PSObject.Properties['lines'] -and $null -ne $h.lines) {
            $qwenLines = "$($h.lines)"
        }
        $spdTxt = if ($h.PSObject.Properties['speed'] -and $h.speed) { "  $dot  $([Math]::Round([double]$h.speed, 1))x realtime" } else { '' }

        if ($st -eq 'ready') {
            $colour = 'green'
            $stateLine = "Qwen 1.7B Neural Ready$spdTxt"
            $lineFg = '#7CEBFF'
        } elseif ($st -eq 'loading') {
            $colour = 'amber'
            $eta = Format-EtaText $h
            $stateLine = "Piper Backup Active  $dot  Full Kafka in $eta"
            $lineFg = '#FFD166'
        } elseif ("$($h.voice)" -eq 'piper') {
            $colour = 'amber'
            $stateLine = 'Kafka Piper CPU Backup Active'
            $lineFg = '#FFD166'
        } else {
            $colour = 'red'
            $errMsg = if ($h.PSObject.Properties['error'] -and $h.error) { "$($h.error)" } else { 'Server error' }
            $stateLine = "Server issue: $errMsg"
        }
    }

    if ($colour -ne $script:currentColour) {
        $script:currentColour = $colour
        Set-RingStateTheme $colour
    }

    (Find-El 'StateLineText').Text       = $stateLine
    (Find-El 'StateLineText').Foreground = Brush $lineFg
    (Find-El 'InlineStatsText').Text     = "Qwen $qwenLines  $dot  Piper $piperLines"
    (Find-El 'GreetingText').Text        = Format-GreetingLine $h
    (Find-El 'GreetingCard').BorderBrush = if ($colour -eq 'green') { Make-GradBrush '#553EE6FF' '#55A855F7' '#44E03B9D' 0 0 1 0 } elseif ($colour -eq 'amber') { Brush '#66F5B726' } else { Brush '#66FF4265' }
    (Find-El 'RestartSrvBtn').Content    = if ($null -ne $h) { 'Restart' } else { 'Start' }

    (Find-El 'TierQwenCard').BorderBrush  = if ($colour -eq 'green') { Make-GradBrush '#3EE6FF' '#A855F7' '#3EE6FF' 0 0 1 1 } else { Brush '#26FFFFFF' }
    (Find-El 'TierPiperCard').BorderBrush = Brush $(if ($colour -eq 'amber') { '#F5B726' } else { '#26FFFFFF' })
    (Find-El 'TierWinCard').BorderBrush   = Brush $(if ($colour -eq 'red')   { '#FF4265' } else { '#26FFFFFF' })
    (Find-El 'TierQwenTag').Visibility    = if ($colour -eq 'green') { 'Visible' } else { 'Collapsed' }
    (Find-El 'TierPiperTag').Visibility   = if ($colour -eq 'amber') { 'Visible' } else { 'Collapsed' }
    (Find-El 'TierWinTag').Visibility     = if ($colour -eq 'red')   { 'Visible' } else { 'Collapsed' }

    $b = Read-BridgeSummary
    (Find-El 'MetaLast').Text = $b.Last
    (Find-El 'MetaWow').Text  = $b.Wow
}

# ---- Interactive Voice Chatbox + WoW-style Up/Down History ----
$script:speakProc = $null
$script:speakStartedAt = $null
$script:activeReplyTag = $null
$script:activeVoiceLabel = 'KAFKA'
$script:chatHistory = New-Object System.Collections.Generic.List[string]
$script:historyIdx = -1

function Add-ChatBubble([string]$Sender, [string]$Body, [bool]$IsPlayer = $false, [string]$Accent = '#3EE6FF') {
    $list = Find-El 'ChatList'
    $border = New-Object Windows.Controls.Border
    $border.CornerRadius = if ($IsPlayer) { New-Object Windows.CornerRadius(14, 14, 4, 14) } else { New-Object Windows.CornerRadius(14, 14, 14, 4) }
    $border.Padding = New-Object Windows.Thickness(13, 9, 13, 9)
    $border.Margin  = if ($IsPlayer) { New-Object Windows.Thickness(78, 0, 0, 9) } else { New-Object Windows.Thickness(0, 0, 78, 9) }
    $border.HorizontalAlignment = if ($IsPlayer) { 'Right' } else { 'Left' }
    $border.Background  = Brush $(if ($IsPlayer) { '#8E2D1A44' } else { '#8E13203A' })
    $border.BorderBrush = Brush $(if ($IsPlayer) { '#66C82E86' } else { '#443EE6FF' })
    $border.BorderThickness = New-Object Windows.Thickness(1)
    $tx = New-Object Windows.Media.TranslateTransform(0, 6)
    $border.RenderTransform = $tx

    $sp = New-Object Windows.Controls.StackPanel
    $hdr = New-Object Windows.Controls.TextBlock
    $hdr.Text = "$Sender  $([char]0x00B7)  $((Get-Date).ToString('HH:mm:ss'))"
    $hdr.Foreground = Brush $(if ($IsPlayer) { '#F4B99D' } else { $Accent })
    $hdr.FontSize = 9
    $hdr.FontWeight = 'Bold'
    $hdr.Margin = New-Object Windows.Thickness(0, 0, 0, 3)

    $msg = New-Object Windows.Controls.TextBlock
    $msg.Text = $Body
    $msg.Foreground = Brush '#F2F6FC'
    $msg.FontSize = 11.5
    $msg.LineHeight = 17
    $msg.TextWrapping = 'Wrap'

    [void]$sp.Children.Add($hdr)
    [void]$sp.Children.Add($msg)
    $border.Child = $sp
    [void]$list.Children.Add($border)

    try {
        $ease = New-Object Windows.Media.Animation.CubicEase
        $ease.EasingMode = [Windows.Media.Animation.EasingMode]::EaseOut
        $fade = New-Object Windows.Media.Animation.DoubleAnimation(0.0, 1.0, [TimeSpan]::FromMilliseconds(170))
        $fade.EasingFunction = $ease
        $border.BeginAnimation([Windows.UIElement]::OpacityProperty, $fade)
        $rise = New-Object Windows.Media.Animation.DoubleAnimation(6.0, 0.0, [TimeSpan]::FromMilliseconds(185))
        $rise.EasingFunction = $ease
        $tx.BeginAnimation([Windows.Media.TranslateTransform]::YProperty, $rise)
    } catch { }

    (Find-El 'ChatScroll').ScrollToEnd()
    return $hdr
}

function Stop-ActiveSpeech {
    if ($script:speakProc -and -not $script:speakProc.HasExited) {
        try { $script:speakProc.Kill() } catch { }
        if ($script:activeReplyTag) {
            $script:activeReplyTag.Text = "$($script:activeVoiceLabel)  $([char]0x00B7)  STOPPED"
            $script:activeReplyTag = $null
        }
        (Find-El 'StopSpeakBtn').IsEnabled = $false
        (Find-El 'SpeakFeedback').Text = "  $([char]0x00B7)  Speech stopped"
        (Find-El 'SpeakFeedback').Foreground = Brush '#F4B99D'
    }
}

function Invoke-SpeakLine([string]$line) {
    if (-not $line -or -not $line.Trim()) { return }
    $cleanLine = $line.Trim()
    Stop-ActiveSpeech
    Select-HelperTab 0

    if ($script:chatHistory.Count -eq 0 -or $script:chatHistory[$script:chatHistory.Count - 1] -ne $cleanLine) {
        [void]$script:chatHistory.Add($cleanLine)
    }
    $script:historyIdx = $script:chatHistory.Count

    $engineTag = 'KAFKA'
    $shortTag  = 'KAFKA'
    $accent    = '#3EE6FF'
    if ($null -ne $script:lastHealth) {
        if ("$($script:lastHealth.state)" -eq 'ready') {
            $engineTag = 'KAFKA // QWEN 1.7B'; $shortTag = 'QWEN 1.7B'; $accent = '#7CEBFF'
        } elseif ("$($script:lastHealth.voice)" -eq 'piper') {
            $engineTag = 'KAFKA // PIPER CPU'; $shortTag = 'PIPER CPU'; $accent = '#FFD166'
        }
    } else {
        $engineTag = 'KAFKA // BACKUP'; $shortTag = 'BACKUP'; $accent = '#FF7A94'
    }
    $script:activeVoiceLabel = $engineTag

    [void](Add-ChatBubble $script:playerName.ToUpper() $cleanLine $true '#E03B9D')
    $script:activeReplyTag = Add-ChatBubble "$engineTag  $([char]0x00B7)  SPEAKING..." $cleanLine $false $accent
    $script:speakStartedAt = Get-Date
    (Find-El 'StopSpeakBtn').IsEnabled = $true
    (Find-El 'SpeakFeedback').Text = "  $([char]0x00B7)  Speaking via $shortTag..."
    (Find-El 'SpeakFeedback').Foreground = Brush $accent

    $vEsc = $VoiceName.Replace("'", "''")
    $tEsc = $cleanLine.Replace("'", "''")
    $cmd = @"
`$sp = New-Object -ComObject SAPI.SpVoice
`$v = @(`$sp.GetVoices() | Where-Object { `$_.GetDescription() -eq '$vEsc' }) | Select-Object -First 1
if (`$v) { `$sp.Voice = `$v }
`$sp.Speak('$tEsc') | Out-Null
"@
    $b64 = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($cmd))
    $script:speakProc = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -WindowStyle Hidden -PassThru `
        -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', $b64
}

# ---- Window Chrome, Global Keyboard Shortcuts & Actions ----
(Find-El 'DragBar').Add_MouseLeftButtonDown({ try { $window.DragMove() } catch { } })
(Find-El 'MinBtn').Add_Click({ $window.WindowState = 'Minimized' })
(Find-El 'CloseBtn').Add_Click({ Stop-ActiveSpeech; $window.Close() })
(Find-El 'TjxBadge').Add_MouseLeftButtonUp({ Start-Process $ProjectGitHub })
(Find-El 'FooterGh').Add_MouseLeftButtonUp({ Start-Process $ProjectGitHub })
(Find-El 'ThemeBtn').Add_Click({ Apply-GlassTheme (-not $script:isLightGlass) })
(Find-El 'RefreshBtn').Add_Click({ Update-LiveStatus; Update-PcHealthChecks; Update-WowAddonDetection })

$window.Add_PreviewKeyDown({
    param($s, $e)
    $ctrl = ([Windows.Input.Keyboard]::Modifiers -band [Windows.Input.ModifierKeys]::Control) -ne 0
    if ($ctrl -and $e.Key -eq [Windows.Input.Key]::D1) { $e.Handled = $true; Select-HelperTab 0; return }
    if ($ctrl -and $e.Key -eq [Windows.Input.Key]::D2) { $e.Handled = $true; Select-HelperTab 1; return }
    if ($ctrl -and $e.Key -eq [Windows.Input.Key]::D3) { $e.Handled = $true; Select-HelperTab 2; return }
    if ($e.Key -eq [Windows.Input.Key]::F5) { $e.Handled = $true; Update-LiveStatus; Update-PcHealthChecks; Update-WowAddonDetection; return }
    if ($e.Key -eq [Windows.Input.Key]::Escape) {
        if ($script:speakProc -and -not $script:speakProc.HasExited) {
            $e.Handled = $true
            Stop-ActiveSpeech
        }
    }
})

function Send-ChatInput {
    $box = Find-El 'SpeakInput'
    $txt = $box.Text.Trim()
    if (-not $txt) { return }
    $box.Text = ''
    Invoke-SpeakLine $txt
    $box.Focus() | Out-Null
}
(Find-El 'SpeakBtn').Add_Click({ Send-ChatInput })
(Find-El 'StopSpeakBtn').Add_Click({ Stop-ActiveSpeech })
(Find-El 'ClearChatBtn').Add_Click({ (Find-El 'ChatList').Children.Clear() })
(Find-El 'PlayGreetingBtn').Add_Click({ Invoke-SpeakLine (Format-GreetingLine $script:lastHealth) })

(Find-El 'SpeakInput').Add_PreviewKeyDown({
    param($s, $e)
    if ($e.Key -eq [Windows.Input.Key]::Return) {
        $e.Handled = $true
        Send-ChatInput
    } elseif ($e.Key -eq [Windows.Input.Key]::Up -and $script:chatHistory.Count -gt 0) {
        $e.Handled = $true
        if ($script:historyIdx -gt 0) { $script:historyIdx-- }
        $s.Text = $script:chatHistory[$script:historyIdx]
        $s.CaretIndex = $s.Text.Length
    } elseif ($e.Key -eq [Windows.Input.Key]::Down -and $script:chatHistory.Count -gt 0) {
        $e.Handled = $true
        if ($script:historyIdx -lt ($script:chatHistory.Count - 1)) {
            $script:historyIdx++
            $s.Text = $script:chatHistory[$script:historyIdx]
            $s.CaretIndex = $s.Text.Length
        } else {
            $script:historyIdx = $script:chatHistory.Count
            $s.Text = ''
        }
    }
})

$script:savedBadgeTicks = 0
function Save-PlayerName {
    $val = (Find-El 'PlayerEditBox').Text.Trim()
    if (-not $val) { $val = 'Louie'; (Find-El 'PlayerEditBox').Text = $val }
    if ($val -eq $script:playerName) { return }
    $script:playerName = $val
    try {
        if (-not (Test-Path $UserSettingsKey)) { New-Item -Path $UserSettingsKey -Force | Out-Null }
        Set-ItemProperty -Path $UserSettingsKey -Name 'PlayerName' -Value $val
    } catch { }
    (Find-El 'GreetingText').Text = Format-GreetingLine $script:lastHealth
    (Find-El 'NameSavedBadge').Visibility = 'Visible'
    $script:savedBadgeTicks = 30
    (Find-El 'SpeakFeedback').Text = "  $([char]0x00B7)  Greeting name saved as '$val'"
    (Find-El 'SpeakFeedback').Foreground = Brush '#3EE6FF'
}
(Find-El 'PlayerEditBox').Add_KeyDown({
    param($s, $e)
    if ($e.Key -eq [Windows.Input.Key]::Return) { $e.Handled = $true; Save-PlayerName; (Find-El 'SpeakInput').Focus() | Out-Null }
})
(Find-El 'PlayerEditBox').Add_LostFocus({ Save-PlayerName })

(Find-El 'PresetRaidBtn').Add_Click({ Invoke-SpeakLine "Kill {skull} first, then {cross}. $($script:playerName), you tank the adds." })
(Find-El 'PresetItemBtn').Add_Click({ Invoke-SpeakLine 'Did someone say [Thunderfury, Blessed Blade of the Windseeker]?' })
(Find-El 'PresetPullBtn').Add_Click({ Invoke-SpeakLine 'Pulling in three, two, one. Pop lust on pull!' })
(Find-El 'PresetWelcomeBtn').Add_Click({ Invoke-SpeakLine "Hey $($script:playerName), ready check is up. Drop a feast when you zone in." })

$script:copySpTicks = 0
(Find-El 'CopySpBtn').Add_Click({
    try { [Windows.Clipboard]::SetText('/sp') } catch { }
    (Find-El 'CopySpLabel').Text = 'COPIED  /sp !'
    $script:copySpTicks = 26
})

(Find-El 'OpenGuideBtn').Add_Click({
    $g = Join-Path $Here 'tutorial.html'
    if (-not (Test-Path -LiteralPath $g)) { $g = Join-Path $AppRoot 'tutorial.html' }
    if (Test-Path -LiteralPath $g) { Start-Process $g }
})
(Find-El 'RestartSrvBtn').Add_Click({
    $helper = Join-Path $AppRoot 'tray-helper.ps1'
    if (-not (Test-Path -LiteralPath $helper)) { $helper = Join-Path $Here 'tray-helper.ps1' }
    if (Test-Path -LiteralPath $helper) {
        $action = if ($null -ne $script:lastHealth) { 'Restart' } else { 'Start' }
        (Find-El 'StateLineText').Text = ($action + 'ing Kafka server...')
        (Find-El 'StateLineText').Foreground = Brush '#FFD166'
        Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -WindowStyle Hidden `
            -ArgumentList '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$helper`"", '-Action', $action, '-TokenKey', "`"$TokenKey`""
    }
})

(Find-El 'CurseBtn').Add_Click({ Start-Process 'https://www.curseforge.com/wow/addons/spoken-players-chat-tts' })
(Find-El 'LexiconBtn').Add_Click({
    $lex = Join-Path $AppRoot 'server\lexicon.txt'
    if (-not (Test-Path -LiteralPath $lex)) { $lex = Join-Path (Split-Path $Here -Parent) 'server\lexicon.txt' }
    if (Test-Path -LiteralPath $lex) { Start-Process notepad.exe "`"$lex`"" }
})
(Find-El 'ToolConsoleBtn').Add_Click({
    $cmd = Join-Path $AppRoot 'Test Kafka Voice.cmd'
    if (-not (Test-Path -LiteralPath $cmd)) { $cmd = Join-Path $Here 'Test Kafka Voice.cmd' }
    if (Test-Path -LiteralPath $cmd) { Start-Process -FilePath 'cmd.exe' -ArgumentList '/d', '/c', "`"$cmd`"" -WorkingDirectory (Split-Path $cmd -Parent) }
})
(Find-El 'ToolDoctorBtn').Add_Click({
    $cmd = Join-Path $AppRoot 'Kafka Doctor.cmd'
    if (-not (Test-Path -LiteralPath $cmd)) { $cmd = Join-Path $Here 'Kafka Doctor.cmd' }
    if (Test-Path -LiteralPath $cmd) { Start-Process -FilePath 'cmd.exe' -ArgumentList '/d', '/c', "`"$cmd`"" -WorkingDirectory (Split-Path $cmd -Parent) }
})
(Find-El 'ToolLogsBtn').Add_Click({
    New-Item -ItemType Directory -Force -Path $LogDir | Out-Null
    Start-Process explorer.exe "`"$LogDir`""
})
(Find-El 'ToolSimBtn').Add_Click({
    $sim = Join-Path $AppRoot 'simulate-wow.ps1'
    if (-not (Test-Path -LiteralPath $sim)) { $sim = Join-Path $Here 'simulate-wow.ps1' }
    if (Test-Path -LiteralPath $sim) {
        Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList '-NoExit', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', "`"$sim`"", '-Voice', "`"$VoiceName`""
    }
})

# ---- Live Motion Timer (Equalizer, Pulsing Blue/Purple Kafka Rings, True Sliced VHS Glitch TJX Logo) ----
$startUtc = Get-Date
$script:tickCount = 0
$script:trackY = -24.0
$rng = New-Object System.Random
$logoCyanEl = Find-El 'LogoCyan'
$logoMagEl  = Find-El 'LogoMag'
$logoTearEl = Find-El 'LogoTear'

$animTimer = New-Object Windows.Threading.DispatcherTimer
$animTimer.Interval = [TimeSpan]::FromMilliseconds(65)
$animTimer.Add_Tick({
    $script:tickCount++
    $script:trackY += 3.0
    if ($script:trackY -gt 710) { $script:trackY = -140 }
    (Find-El 'TrackY').Y = $script:trackY

    $isSpeaking = ($null -ne $script:speakProc -and -not $script:speakProc.HasExited)

    # Pulse the glowing Blue & Purple orbital rings around Kafka's portrait & full body (brighter when speaking!)
    $pulse = 0.5 + 0.5 * [Math]::Sin($script:tickCount * 0.16)
    if ($isSpeaking) {
        (Find-El 'StageRingOuter').Opacity = 0.64 + 0.28 * $pulse
        (Find-El 'StageRingInner').Opacity = 0.58 + 0.28 * (1.0 - $pulse)
        (Find-El 'AvatarGlow').Opacity     = 0.92 + 0.08 * $pulse
    } else {
        (Find-El 'StageRingOuter').Opacity = 0.36 + 0.16 * $pulse
        (Find-El 'StageRingInner').Opacity = 0.32 + 0.14 * (1.0 - $pulse)
        (Find-El 'AvatarGlow').Opacity     = 0.72 + 0.18 * $pulse
    }

    # Reactive 11-bar equalizer
    for ($i = 0; $i -lt $eqBars.Count; $i++) {
        if ($isSpeaking) {
            $eqBars[$i].Height = 4 + $rng.Next(0, 14)
            $eqBars[$i].Opacity = 1.0
        } elseif ($script:currentColour -eq 'green' -or $script:currentColour -eq 'amber') {
            $eqBars[$i].Height = 5.0 + 6.5 * [Math]::Abs([Math]::Sin(($script:tickCount * 0.15) + ($i * 0.58)))
            $eqBars[$i].Opacity = 0.78
        } else {
            $eqBars[$i].Height = 3.0
            $eqBars[$i].Opacity = 0.26
        }
    }

    if ($script:savedBadgeTicks -gt 0) {
        $script:savedBadgeTicks--
        if ($script:savedBadgeTicks -eq 0) { (Find-El 'NameSavedBadge').Visibility = 'Collapsed' }
    }
    if ($script:copySpTicks -gt 0) {
        $script:copySpTicks--
        if ($script:copySpTicks -eq 0) { (Find-El 'CopySpLabel').Text = 'COPY  /sp' }
    }

    if ($script:speakProc -and $script:speakProc.HasExited -and $script:activeReplyTag) {
        $secs = [Math]::Round(((Get-Date) - $script:speakStartedAt).TotalSeconds, 1)
        $script:activeReplyTag.Text = "$($script:activeVoiceLabel)  $([char]0x00B7)  SPOKEN ($($secs)s)"
        $script:activeReplyTag = $null
        (Find-El 'StopSpeakBtn').IsEnabled = $false
        (Find-El 'SpeakFeedback').Text = "  $([char]0x00B7)  Spoken cleanly ($($secs)s)"
        (Find-El 'SpeakFeedback').Foreground = Brush '#7CEBFF'
        Update-LiveStatus
    }

    # True Multi-Slice VHS Chromatic Glitch Burst on BY TJX Chrome Logo (matches tutorial.html!)
    $phase = $script:tickCount % 58
    if ($phase -eq 51) {
        $logoCyanEl.Clip = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect(0, 4, 134, 22))
        $logoMagEl.Clip  = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect(0, 28, 134, 24))
        $logoTearEl.Clip = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect(0, 18, 134, 11))
        $logoCyanEl.Opacity = 0.92; (Find-El 'LogoCyanTx').X = -8; (Find-El 'LogoCyanTx').Y = -1; (Find-El 'LogoCyanSkew').AngleX = -5
        $logoMagEl.Opacity  = 0.92; (Find-El 'LogoMagTx').X  = 8;  (Find-El 'LogoMagTx').Y  = 1;  (Find-El 'LogoMagSkew').AngleX  = 4
        $logoTearEl.Opacity = 0.85; (Find-El 'LogoTearTx').X = 10
        (Find-El 'LogoBaseTx').X = -2; (Find-El 'LogoBaseSkew').AngleX = -4
    } elseif ($phase -eq 52) {
        $logoCyanEl.Clip = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect(0, 24, 134, 22))
        $logoMagEl.Clip  = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect(0, 6, 134, 24))
        $logoTearEl.Clip = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect(0, 36, 134, 10))
        $logoCyanEl.Opacity = 0.88; (Find-El 'LogoCyanTx').X = 7;  (Find-El 'LogoCyanTx').Y = 1;  (Find-El 'LogoCyanSkew').AngleX = 4
        $logoMagEl.Opacity  = 0.88; (Find-El 'LogoMagTx').X  = -7; (Find-El 'LogoMagTx').Y  = -1; (Find-El 'LogoMagSkew').AngleX  = -4
        $logoTearEl.Opacity = 0.78; (Find-El 'LogoTearTx').X = -9
        (Find-El 'LogoBaseTx').X = 3; (Find-El 'LogoBaseSkew').AngleX = 3
    } elseif ($phase -eq 53) {
        $logoCyanEl.Clip = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect(0, 12, 134, 30))
        $logoMagEl.Clip  = New-Object Windows.Media.RectangleGeometry (New-Object Windows.Rect(0, 16, 134, 26))
        $logoCyanEl.Opacity = 0.65; (Find-El 'LogoCyanTx').X = -5; (Find-El 'LogoCyanSkew').AngleX = 0
        $logoMagEl.Opacity  = 0.65; (Find-El 'LogoMagTx').X  = 5;  (Find-El 'LogoMagSkew').AngleX  = 0
        $logoTearEl.Opacity = 0
        (Find-El 'LogoBaseTx').X = -1; (Find-El 'LogoBaseSkew').AngleX = 0
    } elseif ($phase -eq 54) {
        $logoCyanEl.Opacity = 0; $logoMagEl.Opacity = 0; $logoTearEl.Opacity = 0
        (Find-El 'LogoBaseTx').X = 0; (Find-El 'LogoBaseSkew').AngleX = 0
    }
})
$animTimer.Start()

# ---- Live Health Poll Timer ----
$pollTimer = New-Object Windows.Threading.DispatcherTimer
$pollTimer.Interval = [TimeSpan]::FromMilliseconds(3500)
$pollTimer.Add_Tick({ Update-LiveStatus })
$pollTimer.Start()

$window.Add_Closed({
    $animTimer.Stop()
    $pollTimer.Stop()
    try { $mutex.ReleaseMutex(); $mutex.Dispose() } catch { }
})

if ($env:KAFKA_UI_THEME) { $script:isLightGlass = ($env:KAFKA_UI_THEME -eq 'light') }
Apply-GlassTheme $script:isLightGlass
Select-HelperTab 0
if ($env:KAFKA_UI_TAB) { $shotTab = 0; if ([int]::TryParse($env:KAFKA_UI_TAB, [ref]$shotTab)) { Select-HelperTab $shotTab } }
Update-LiveStatus
Update-PcHealthChecks
Update-WowAddonDetection
[void](Add-ChatBubble 'KAFKA // VOICE STUDIO' "Type any sentence below and press Enter to test my voice live through Spoken Players, or click Play Greeting above." $false '#7CEBFF')
(Find-El 'SpeakInput').Focus() | Out-Null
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
