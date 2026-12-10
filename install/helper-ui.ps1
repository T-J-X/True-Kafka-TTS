<#
.SYNOPSIS
  True Kafka TTS by TJX - Live Voice Studio & Status Helper (Windows 11 WPF).
  Flagship desktop layout with a live Presence & Navigation rail (112px 3D metallic
  status ring avatar, reactive 9-bar audio equalizer, live Qwen/Piper/Speed telemetry,
  and dedicated editable greeting name) paired with a panoramic Kafka hero header,
  interactive Voice Studio chatbox (Enter to speak, Up/Down history, Esc to stop),
  WoW Spoken Players quickstart with one-click /sp copy, and live 6-point SAPI health.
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
        Width="1040" Height="730"
        MinWidth="960" MinHeight="680"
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

    <!-- Semantic Storm Conduit Palette Tokens -->
    <SolidColorBrush x:Key="CanvasAbyss" Color="#0C111C"/>
    <SolidColorBrush x:Key="ShellBase" Color="#121826"/>
    <SolidColorBrush x:Key="RailSurface" Color="#151C2C"/>
    <SolidColorBrush x:Key="CardSurface" Color="#1B2336"/>
    <SolidColorBrush x:Key="CardElevated" Color="#202A40"/>
    <SolidColorBrush x:Key="InsetWell" Color="#0B101A"/>
    <SolidColorBrush x:Key="BorderSubtle" Color="#1AFFFFFF"/>
    <SolidColorBrush x:Key="BorderAccent" Color="#3D3EE6FF"/>
    <SolidColorBrush x:Key="InkPrimary" Color="#F2F5F9"/>
    <SolidColorBrush x:Key="InkSecondary" Color="#CBD5E7"/>
    <SolidColorBrush x:Key="InkMuted" Color="#8A9AB8"/>
    <SolidColorBrush x:Key="AccentCyan" Color="#3EE6FF"/>
    <SolidColorBrush x:Key="AccentMagenta" Color="#C82E86"/>
    <SolidColorBrush x:Key="AccentRust" Color="#9B5334"/>
    <SolidColorBrush x:Key="AccentRustLight" Color="#F4B99D"/>
    <SolidColorBrush x:Key="StateReady" Color="#32E67C"/>
    <SolidColorBrush x:Key="StateWarm" Color="#F5B726"/>
    <SolidColorBrush x:Key="StateOff" Color="#FF4265"/>

    <!-- Custom Slim Dark ScrollBar (eliminates Win32 gray chrome) -->
    <Style x:Key="DarkScrollThumb" TargetType="Thumb">
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Thumb">
            <Border x:Name="thumbBd" Background="#3A4A6B" CornerRadius="3" Margin="2,1"/>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="thumbBd" Property="Background" Value="#883EE6FF"/>
              </Trigger>
              <Trigger Property="IsDragging" Value="True">
                <Setter TargetName="thumbBd" Property="Background" Value="#3EE6FF"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="ScrollTrackBtn" TargetType="RepeatButton">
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
      <Setter Property="Width" Value="9"/>
      <Setter Property="MinWidth" Value="9"/>
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="ScrollBar">
            <Grid Background="Transparent" Margin="0,4">
              <Track x:Name="PART_Track" IsDirectionReversed="True">
                <Track.DecreaseRepeatButton>
                  <RepeatButton Style="{StaticResource ScrollTrackBtn}" Command="ScrollBar.PageUpCommand"/>
                </Track.DecreaseRepeatButton>
                <Track.Thumb>
                  <Thumb Style="{StaticResource DarkScrollThumb}" MinHeight="28"/>
                </Track.Thumb>
                <Track.IncreaseRepeatButton>
                  <RepeatButton Style="{StaticResource ScrollTrackBtn}" Command="ScrollBar.PageDownCommand"/>
                </Track.IncreaseRepeatButton>
              </Track>
            </Grid>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Primary CTA Button (SCARCE: Electric Magenta, max 1 primary CTA per screen) -->
    <Style x:Key="PrimaryBtn" TargetType="Button">
      <Setter Property="Background">
        <Setter.Value>
          <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
            <GradientStop Color="#E63E9D" Offset="0"/>
            <GradientStop Color="#C82E86" Offset="0.55"/>
            <GradientStop Color="#921E64" Offset="1"/>
          </LinearGradientBrush>
        </Setter.Value>
      </Setter>
      <Setter Property="Foreground" Value="#F2F5F9"/>
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="ExtraBold"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="Padding" Value="18,9"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="BorderBrush" Value="#66FFFFFF"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="9"
                    RenderTransformOrigin="0.5,0.5" SnapsToDevicePixels="True">
              <Border.Effect>
                <DropShadowEffect Color="#C82E86" BlurRadius="14" ShadowDepth="2" Direction="270" Opacity="0.45"/>
              </Border.Effect>
              <Grid>
                <Border Height="1" VerticalAlignment="Top" Margin="8,1,8,0" Background="#55FFFFFF" CornerRadius="1" IsHitTestVisible="False"/>
                <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background">
                  <Setter.Value>
                    <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                      <GradientStop Color="#F654B0" Offset="0"/>
                      <GradientStop Color="#DB3693" Offset="0.55"/>
                      <GradientStop Color="#A82475" Offset="1"/>
                    </LinearGradientBrush>
                  </Setter.Value>
                </Setter>
                <Setter TargetName="bd" Property="BorderBrush" Value="#AA3EE6FF"/>
                <Setter TargetName="bd" Property="Effect">
                  <Setter.Value>
                    <DropShadowEffect Color="#C82E86" BlurRadius="18" ShadowDepth="2" Direction="270" Opacity="0.68"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="bd" Property="BorderBrush" Value="#3EE6FF"/>
                <Setter TargetName="bd" Property="BorderThickness" Value="1.5"/>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="bd" Property="RenderTransform">
                  <Setter.Value>
                    <ScaleTransform ScaleX="0.975" ScaleY="0.975"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
              <Trigger Property="IsEnabled" Value="False">
                <Setter TargetName="bd" Property="Opacity" Value="0.42"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Quiet Translucent Glass Action Button (Secondary) -->
    <Style x:Key="GlassBtn" TargetType="Button">
      <Setter Property="Background" Value="#1E273B"/>
      <Setter Property="Foreground" Value="#E4ECF8"/>
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="FontSize" Value="11.5"/>
      <Setter Property="Padding" Value="14,8"/>
      <Setter Property="BorderBrush" Value="#2AFFFFFF"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="8"
                    RenderTransformOrigin="0.5,0.5" SnapsToDevicePixels="True">
              <Grid>
                <Border Height="1" VerticalAlignment="Top" Margin="6,1,6,0" Background="#1CFFFFFF" CornerRadius="1" IsHitTestVisible="False"/>
                <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#273450"/>
                <Setter TargetName="bd" Property="BorderBrush" Value="#883EE6FF"/>
                <Setter Property="Foreground" Value="#F2F5F9"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="bd" Property="BorderBrush" Value="#3EE6FF"/>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="bd" Property="RenderTransform">
                  <Setter.Value>
                    <ScaleTransform ScaleX="0.98" ScaleY="0.98"/>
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

    <!-- Cyan Accent Action Pill (e.g. Play Greeting, Copy /sp) -->
    <Style x:Key="CyanBtn" TargetType="Button">
      <Setter Property="Background" Value="#1E3EE6FF"/>
      <Setter Property="Foreground" Value="#3EE6FF"/>
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="ExtraBold"/>
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="Padding" Value="13,7"/>
      <Setter Property="BorderBrush" Value="#663EE6FF"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="8"
                    RenderTransformOrigin="0.5,0.5" SnapsToDevicePixels="True">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#323EE6FF"/>
                <Setter TargetName="bd" Property="BorderBrush" Value="#3EE6FF"/>
                <Setter Property="Foreground" Value="#F2F5F9"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="bd" Property="BorderBrush" Value="#3EE6FF"/>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="bd" Property="RenderTransform">
                  <Setter.Value>
                    <ScaleTransform ScaleX="0.975" ScaleY="0.975"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Industrial Rust Utility / Stop Button -->
    <Style x:Key="RustBtn" TargetType="Button">
      <Setter Property="Background" Value="#2C1D18"/>
      <Setter Property="Foreground" Value="#F4B99D"/>
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="Padding" Value="13,8"/>
      <Setter Property="BorderBrush" Value="#779B5334"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="8"
                    RenderTransformOrigin="0.5,0.5" SnapsToDevicePixels="True">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#4B2B1F"/>
                <Setter TargetName="bd" Property="BorderBrush" Value="#E0865D"/>
                <Setter Property="Foreground" Value="#F2F5F9"/>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="bd" Property="RenderTransform">
                  <Setter.Value>
                    <ScaleTransform ScaleX="0.975" ScaleY="0.975"/>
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

    <!-- Compact Quick-Prompt Chip -->
    <Style x:Key="ChipBtn" TargetType="Button">
      <Setter Property="Background" Value="#161E2F"/>
      <Setter Property="Foreground" Value="#CBD5E7"/>
      <Setter Property="FontSize" Value="10.5"/>
      <Setter Property="Padding" Value="10,5"/>
      <Setter Property="BorderBrush" Value="#24FFFFFF"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="6"
                    Padding="{TemplateBinding Padding}" RenderTransformOrigin="0.5,0.5">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#222E48"/>
                <Setter TargetName="bd" Property="BorderBrush" Value="#883EE6FF"/>
                <Setter Property="Foreground" Value="#F2F5F9"/>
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

    <!-- Fluent 2 Left Navigation Rail Item -->
    <Style x:Key="NavItemBtn" TargetType="Button">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Foreground" Value="#9BA8C2"/>
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="FontSize" Value="12.5"/>
      <Setter Property="Height" Value="42"/>
      <Setter Property="HorizontalContentAlignment" Value="Stretch"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="BorderBrush" Value="Transparent"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="9"
                    RenderTransformOrigin="0.5,0.5" SnapsToDevicePixels="True">
              <ContentPresenter HorizontalAlignment="Stretch" VerticalAlignment="Center" Margin="10,0"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#14FFFFFF"/>
                <Setter Property="Foreground" Value="#F2F5F9"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="bd" Property="BorderBrush" Value="#663EE6FF"/>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="bd" Property="RenderTransform">
                  <Setter.Value>
                    <ScaleTransform ScaleX="0.985" ScaleY="0.985"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Windows 11 Caption Buttons (Minimize / Refresh / Close) -->
    <Style x:Key="WinCtrlBtn" TargetType="Button">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Foreground" Value="#B4C0D8"/>
      <Setter Property="Width" Value="34"/>
      <Setter Property="Height" Value="28"/>
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="6">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#22FFFFFF"/>
                <Setter Property="Foreground" Value="#F2F5F9"/>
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
            <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="6">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#D9364C"/>
                <Setter Property="Foreground" Value="#FFFFFF"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <!-- Inset Dark Input with Live Placeholder (Tag) and Glowing Neon Cyan Focus Ring -->
    <Style x:Key="HudInputBox" TargetType="TextBox">
      <Setter Property="Background" Value="#0B101A"/>
      <Setter Property="Foreground" Value="#F2F5F9"/>
      <Setter Property="CaretBrush" Value="#3EE6FF"/>
      <Setter Property="SelectionBrush" Value="#88C82E86"/>
      <Setter Property="BorderBrush" Value="#2AFFFFFF"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Padding" Value="12,9"/>
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="VerticalContentAlignment" Value="Center"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="9"
                    Padding="{TemplateBinding Padding}" SnapsToDevicePixels="True">
              <Grid VerticalAlignment="Center">
                <TextBlock x:Name="placeholder" Text="{TemplateBinding Tag}" Foreground="#5E6E8E"
                           FontSize="{TemplateBinding FontSize}" IsHitTestVisible="False"
                           VerticalAlignment="Center" TextTrimming="CharacterEllipsis" Visibility="Collapsed"/>
                <ScrollViewer x:Name="PART_ContentHost" VerticalAlignment="Center" Margin="0"
                              HorizontalScrollBarVisibility="Hidden" VerticalScrollBarVisibility="Hidden"/>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="Text" Value="">
                <Setter TargetName="placeholder" Property="Visibility" Value="Visible"/>
              </Trigger>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="BorderBrush" Value="#553EE6FF"/>
              </Trigger>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="bd" Property="BorderBrush" Value="#3EE6FF"/>
                <Setter TargetName="bd" Property="Background" Value="#0E1524"/>
                <Setter TargetName="bd" Property="Effect">
                  <Setter.Value>
                    <DropShadowEffect Color="#3EE6FF" BlurRadius="10" ShadowDepth="0" Opacity="0.30"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>
  </Window.Resources>

  <!-- Outer Windows 11 Rounded Storm Slate Shell -->
  <Border CornerRadius="16" Background="#121826" BorderBrush="#343EE6FF" BorderThickness="1" Margin="12">
    <Border.Effect>
      <DropShadowEffect Color="#000000" BlurRadius="28" ShadowDepth="6" Direction="270" Opacity="0.72"/>
    </Border.Effect>

    <Grid>
      <Grid.ColumnDefinitions>
        <ColumnDefinition Width="264"/>
        <ColumnDefinition Width="*"/>
      </Grid.ColumnDefinitions>

      <!-- ====================================================================== -->
      <!-- COLUMN 0: PRESENCE, TELEMETRY & FLUENT NAVIGATION RAIL                 -->
      <!-- ====================================================================== -->
      <Border Grid.Column="0" Background="#151C2C" BorderBrush="#1AFFFFFF" BorderThickness="0,0,1,0" CornerRadius="15,0,0,15">
        <Grid>
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>

          <!-- Drag Strip + Brand Mark -->
          <Border x:Name="RailDragBar" Grid.Row="0" Height="36" Background="Transparent" Padding="18,0,12,0">
            <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
              <Ellipse x:Name="TopPulseDot" Width="7" Height="7" Fill="#3EE6FF" Margin="0,0,8,0"/>
              <TextBlock Text="KAFKA STUDIO" Foreground="#CBD5E7" FontFamily="{StaticResource DisplayFont}"
                         FontSize="10.5" FontWeight="ExtraBold"/>
              <TextBlock Text=" // v2" Foreground="#6A7A9A" FontSize="9.5" Margin="2,1,0,0"/>
            </StackPanel>
          </Border>

          <!-- LIVE KAFKA PRESENCE CORE (114px 3D Metallic Ring + Equalizer + 2x2 Telemetry) -->
          <StackPanel Grid.Row="1" Margin="18,4,18,14">
            <Grid Width="118" Height="118" HorizontalAlignment="Center" Margin="0,2,0,10">
              <Ellipse x:Name="AvatarAura" Width="114" Height="114" Stroke="#443EE6FF" StrokeThickness="1.5" Fill="Transparent" Opacity="0.55"/>
              <Image x:Name="AvatarImg" Width="110" Height="110" Stretch="Uniform">
                <Image.Effect>
                  <DropShadowEffect x:Name="AvatarGlow" Color="#3EE6FF" BlurRadius="22" ShadowDepth="0" Opacity="0.62"/>
                </Image.Effect>
              </Image>
            </Grid>

            <!-- Status State Pill (Color + Shape + Label for accessibility) -->
            <Border x:Name="StatePill" Background="#203EE6FF" BorderBrush="#663EE6FF" BorderThickness="1"
                    CornerRadius="12" Padding="11,4" HorizontalAlignment="Center" Margin="0,0,0,6">
              <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                <Ellipse x:Name="StateDot" Width="7" Height="7" Fill="#3EE6FF" Margin="0,0,7,0"/>
                <TextBlock x:Name="StatePillText" Text="CHECKING SERVER..." Foreground="#3EE6FF"
                           FontFamily="{StaticResource DisplayFont}" FontSize="10.5" FontWeight="ExtraBold"/>
              </StackPanel>
            </Border>

            <TextBlock x:Name="EngineDetailText" Text="Connecting to 127.0.0.1:41729" Foreground="#8A9AB8"
                       FontSize="9.5" HorizontalAlignment="Center" TextAlignment="Center" TextWrapping="Wrap" Margin="0,0,0,10"/>

            <!-- Reactive 9-Bar Live Audio Equalizer -->
            <Border Background="#0C111C" BorderBrush="#18FFFFFF" BorderThickness="1" CornerRadius="10" Padding="12,9" Margin="0,0,0,10">
              <Grid>
                <Grid.RowDefinitions>
                  <RowDefinition Height="28"/>
                  <RowDefinition Height="Auto"/>
                </Grid.RowDefinitions>
                <StackPanel Grid.Row="0" Orientation="Horizontal" HorizontalAlignment="Center" VerticalAlignment="Bottom" Height="26">
                  <Border x:Name="EqBar0" Width="5" Height="9" CornerRadius="2.5" Margin="3.5,0" VerticalAlignment="Bottom" Background="#3EE6FF"/>
                  <Border x:Name="EqBar1" Width="5" Height="15" CornerRadius="2.5" Margin="3.5,0" VerticalAlignment="Bottom" Background="#3EE6FF"/>
                  <Border x:Name="EqBar2" Width="5" Height="11" CornerRadius="2.5" Margin="3.5,0" VerticalAlignment="Bottom" Background="#6C9DFF"/>
                  <Border x:Name="EqBar3" Width="5" Height="20" CornerRadius="2.5" Margin="3.5,0" VerticalAlignment="Bottom" Background="#9B66FF"/>
                  <Border x:Name="EqBar4" Width="5" Height="14" CornerRadius="2.5" Margin="3.5,0" VerticalAlignment="Bottom" Background="#C82E86"/>
                  <Border x:Name="EqBar5" Width="5" Height="18" CornerRadius="2.5" Margin="3.5,0" VerticalAlignment="Bottom" Background="#9B66FF"/>
                  <Border x:Name="EqBar6" Width="5" Height="12" CornerRadius="2.5" Margin="3.5,0" VerticalAlignment="Bottom" Background="#6C9DFF"/>
                  <Border x:Name="EqBar7" Width="5" Height="16" CornerRadius="2.5" Margin="3.5,0" VerticalAlignment="Bottom" Background="#3EE6FF"/>
                  <Border x:Name="EqBar8" Width="5" Height="9" CornerRadius="2.5" Margin="3.5,0" VerticalAlignment="Bottom" Background="#3EE6FF"/>
                </StackPanel>
                <TextBlock x:Name="EqLabel" Grid.Row="1" Text="24 KHZ NEURAL BRIDGE // STANDBY" Foreground="#6F80A0"
                           FontSize="8.5" HorizontalAlignment="Center" Margin="0,6,0,0"/>
              </Grid>
            </Border>

            <!-- 2x2 Live Telemetry Grid (matches tutorial.html) -->
            <UniformGrid Columns="2" Rows="2">
              <Border Background="#192235" BorderBrush="#14FFFFFF" BorderThickness="1" CornerRadius="8" Padding="9,6" Margin="0,0,4,4">
                <StackPanel>
                  <TextBlock Text="VOICE" Foreground="#7A8AA8" FontSize="8.5" FontWeight="Bold"/>
                  <TextBlock x:Name="StatVoice" Text="--" Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontSize="13" FontWeight="ExtraBold"/>
                </StackPanel>
              </Border>
              <Border Background="#192235" BorderBrush="#14FFFFFF" BorderThickness="1" CornerRadius="8" Padding="9,6" Margin="4,0,0,4">
                <StackPanel>
                  <TextBlock Text="SPEED" Foreground="#7A8AA8" FontSize="8.5" FontWeight="Bold"/>
                  <TextBlock x:Name="StatSpeed" Text="--" Foreground="#32E67C" FontFamily="{StaticResource DisplayFont}" FontSize="13" FontWeight="ExtraBold"/>
                </StackPanel>
              </Border>
              <Border Background="#192235" BorderBrush="#14FFFFFF" BorderThickness="1" CornerRadius="8" Padding="9,6" Margin="0,4,4,0">
                <StackPanel>
                  <TextBlock Text="QWEN LINES" Foreground="#7A8AA8" FontSize="8.5" FontWeight="Bold"/>
                  <TextBlock x:Name="StatQwen" Text="0" Foreground="#F2F5F9" FontFamily="{StaticResource DisplayFont}" FontSize="13" FontWeight="ExtraBold"/>
                </StackPanel>
              </Border>
              <Border Background="#192235" BorderBrush="#14FFFFFF" BorderThickness="1" CornerRadius="8" Padding="9,6" Margin="4,4,0,0">
                <StackPanel>
                  <TextBlock Text="PIPER LINES" Foreground="#7A8AA8" FontSize="8.5" FontWeight="Bold"/>
                  <TextBlock x:Name="StatPiper" Text="0" Foreground="#F5B726" FontFamily="{StaticResource DisplayFont}" FontSize="13" FontWeight="ExtraBold"/>
                </StackPanel>
              </Border>
            </UniformGrid>
          </StackPanel>

          <!-- FLUENT 2 LEFT NAVIGATION RAIL -->
          <StackPanel Grid.Row="2" Margin="14,0,14,8">
            <Border Height="1" Background="#16FFFFFF" Margin="4,0,4,10"/>

            <Button x:Name="TabVoiceBtn" Style="{StaticResource NavItemBtn}" Margin="0,0,0,4">
              <Grid>
                <Border x:Name="NavBar0" Width="3" Height="18" CornerRadius="2" Background="#3EE6FF" HorizontalAlignment="Left" VerticalAlignment="Center"/>
                <StackPanel Orientation="Horizontal" VerticalAlignment="Center" Margin="12,0,0,0">
                  <Path Width="14" Height="14" Stretch="Uniform" Fill="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}"
                        Data="M12,14 C13.66,14 15,12.66 15,11 L15,5 C15,3.34 13.66,2 12,2 C10.34,2 9,3.34 9,5 L9,11 C9,12.66 10.34,14 12,14 Z M17,11 C17,13.76 14.76,16 12,16 C9.24,16 7,13.76 7,11 L5,11 C5,14.53 7.61,17.43 11,17.92 L11,21 L13,21 L13,17.92 C16.39,17.43 19,14.53 19,11 Z"
                        Margin="0,0,10,0"/>
                  <TextBlock Text="Voice Studio" VerticalAlignment="Center"/>
                </StackPanel>
                <TextBlock Text="Ctrl+1" Foreground="#5B6B8A" FontFamily="{StaticResource MonoFont}" FontSize="9" HorizontalAlignment="Right" VerticalAlignment="Center"/>
              </Grid>
            </Button>

            <Button x:Name="TabWowBtn" Style="{StaticResource NavItemBtn}" Margin="0,0,0,4">
              <Grid>
                <Border x:Name="NavBar1" Width="3" Height="18" CornerRadius="2" Background="#3EE6FF" HorizontalAlignment="Left" VerticalAlignment="Center" Visibility="Hidden"/>
                <StackPanel Orientation="Horizontal" VerticalAlignment="Center" Margin="12,0,0,0">
                  <Path Width="14" Height="14" Stretch="Uniform" Fill="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}"
                        Data="M21,6H3A2,2 0 0,0 1,8V16A2,2 0 0,0 3,18H21A2,2 0 0,0 23,16V8A2,2 0 0,0 21,6M11,13H8V16H6V13H3V11H6V8H8V11H11V13M15.5,15A1.5,1.5 0 0,1 14,13.5A1.5,1.5 0 0,1 15.5,12A1.5,1.5 0 0,1 17,13.5A1.5,1.5 0 0,1 15.5,15M19.5,12A1.5,1.5 0 0,1 18,10.5A1.5,1.5 0 0,1 19.5,9A1.5,1.5 0 0,1 21,10.5A1.5,1.5 0 0,1 19.5,12Z"
                        Margin="0,0,10,0"/>
                  <TextBlock Text="WoW Setup" VerticalAlignment="Center"/>
                </StackPanel>
                <TextBlock Text="Ctrl+2" Foreground="#5B6B8A" FontFamily="{StaticResource MonoFont}" FontSize="9" HorizontalAlignment="Right" VerticalAlignment="Center"/>
              </Grid>
            </Button>

            <Button x:Name="TabToolsBtn" Style="{StaticResource NavItemBtn}">
              <Grid>
                <Border x:Name="NavBar2" Width="3" Height="18" CornerRadius="2" Background="#3EE6FF" HorizontalAlignment="Left" VerticalAlignment="Center" Visibility="Hidden"/>
                <StackPanel Orientation="Horizontal" VerticalAlignment="Center" Margin="12,0,0,0">
                  <Path Width="14" Height="14" Stretch="Uniform" Fill="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}"
                        Data="M12,1L3,5V11C3,16.55 6.84,21.74 12,23C17.16,21.74 21,16.55 21,11V5L12,1M10,17L6,13L7.41,11.59L10,14.17L16.59,7.58L18,9L10,17Z"
                        Margin="0,0,10,0"/>
                  <TextBlock Text="Bridge &amp; Health" VerticalAlignment="Center"/>
                </StackPanel>
                <TextBlock Text="Ctrl+3" Foreground="#5B6B8A" FontFamily="{StaticResource MonoFont}" FontSize="9" HorizontalAlignment="Right" VerticalAlignment="Center"/>
              </Grid>
            </Button>
          </StackPanel>

          <!-- DEDICATED PLAYER NAME + RAIL ACTIONS (BOTTOM) -->
          <StackPanel Grid.Row="3" Margin="16,0,16,14">
            <Border Background="#101624" BorderBrush="#1CFFFFFF" BorderThickness="1" CornerRadius="10" Padding="10,9" Margin="0,0,0,10">
              <StackPanel>
                <Grid Margin="0,0,0,5">
                  <TextBlock Text="YOUR NAME" Foreground="#8A9AB8" FontSize="8.5" FontWeight="Bold" VerticalAlignment="Center"/>
                  <TextBlock x:Name="NameSavedBadge" Text="SAVED" Foreground="#32E67C" FontSize="8.5" FontWeight="Bold" HorizontalAlignment="Right" Visibility="Collapsed"/>
                </Grid>
                <Grid>
                  <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                  </Grid.ColumnDefinitions>
                  <TextBox x:Name="PlayerEditBox" Grid.Column="0" Style="{StaticResource HudInputBox}"
                           Padding="8,5" FontSize="11" Tag="e.g. Louie" Margin="0,0,6,0"
                           ToolTip="How Kafka greets you (Enter to save; Louis is spoken as Louie)"/>
                  <Button x:Name="SaveNameBtn" Grid.Column="1" Content="SAVE" Style="{StaticResource ChipBtn}" Padding="9,5" FontSize="9.5"/>
                </Grid>
              </StackPanel>
            </Border>

            <Grid>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="*"/>
              </Grid.ColumnDefinitions>
              <Button x:Name="OpenGuideBtn" Grid.Column="0" Content="SETUP GUIDE" Style="{StaticResource GlassBtn}"
                      Padding="8,8" FontSize="10.5" Margin="0,0,4,0" ToolTip="Open the interactive Setup Guide in your browser"/>
              <Button x:Name="RestartSrvBtn" Grid.Column="1" Content="RESTART" Style="{StaticResource RustBtn}"
                      Padding="8,8" FontSize="10.5" Margin="4,0,0,0" ToolTip="Start or restart the local Kafka TTS server"/>
            </Grid>
          </StackPanel>
        </Grid>
      </Border>

      <!-- ====================================================================== -->
      <!-- COLUMN 1: CINEMATIC HERO + PRIMARY WORKSPACE + SLIM FOOTER             -->
      <!-- ====================================================================== -->
      <Grid Grid.Column="1">
        <Grid.RowDefinitions>
          <RowDefinition Height="186"/>
          <RowDefinition Height="*"/>
          <RowDefinition Height="34"/>
        </Grid.RowDefinitions>

        <!-- ROW 0: PANORAMIC KAFKA HERO STRIP (Kafka 100% framed top-right) -->
        <Border Grid.Row="0" CornerRadius="0,15,0,0" ClipToBounds="True" Background="#0F1522">
          <Grid>
            <Image x:Name="HeroImage" Stretch="UniformToFill" HorizontalAlignment="Right" VerticalAlignment="Top"/>

            <!-- Directional Storm Slate Scrim preserving Kafka crystal clear on the right -->
            <Rectangle>
              <Rectangle.Fill>
                <LinearGradientBrush StartPoint="0,0.5" EndPoint="1,0.5">
                  <GradientStop Color="#E6121826" Offset="0.0"/>
                  <GradientStop Color="#9E161E30" Offset="0.44"/>
                  <GradientStop Color="#1C1E2638" Offset="0.72"/>
                  <GradientStop Color="#00121826" Offset="1.0"/>
                </LinearGradientBrush>
              </Rectangle.Fill>
            </Rectangle>
            <Rectangle>
              <Rectangle.Fill>
                <LinearGradientBrush StartPoint="0.5,0" EndPoint="0.5,1">
                  <GradientStop Color="#770C111C" Offset="0.0"/>
                  <GradientStop Color="#00121826" Offset="0.28"/>
                  <GradientStop Color="#D8121826" Offset="1.0"/>
                </LinearGradientBrush>
              </Rectangle.Fill>
            </Rectangle>

            <!-- Subtle sweeping storm-light beam -->
            <Rectangle x:Name="TrackBar" Height="14" VerticalAlignment="Top" IsHitTestVisible="False" Opacity="0.14">
              <Rectangle.Fill>
                <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                  <GradientStop Color="#003EE6FF" Offset="0"/>
                  <GradientStop Color="#AA3EE6FF" Offset="0.48"/>
                  <GradientStop Color="#BBC82E86" Offset="0.56"/>
                  <GradientStop Color="#00C82E86" Offset="1"/>
                </LinearGradientBrush>
              </Rectangle.Fill>
              <Rectangle.RenderTransform>
                <TranslateTransform x:Name="TrackY" Y="-20"/>
              </Rectangle.RenderTransform>
            </Rectangle>

            <!-- Top Draggable Caption & OSD Bar -->
            <Border x:Name="DragBar" VerticalAlignment="Top" Height="36" Background="#5A0C111C" Padding="18,0,10,0">
              <Grid>
                <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                  <TextBlock Text="&#x25B6;" Foreground="#3EE6FF" FontSize="10" FontWeight="Bold" Margin="0,0,7,0"/>
                  <TextBlock x:Name="OsdClock" Text="PLAY  SP // 24KHZ HI-FI  00:00:00" Foreground="#E4ECF8" FontSize="10" FontWeight="Bold"/>
                  <Border Background="#309B5334" BorderBrush="#889B5334" BorderThickness="1" CornerRadius="4" Padding="7,1" Margin="12,0,0,0">
                    <TextBlock Text="CH-03 // SPOKEN PLAYERS" Foreground="#F4B99D" FontSize="9" FontWeight="Bold"/>
                  </Border>
                </StackPanel>
                <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
                  <Button x:Name="RefreshBtn" Style="{StaticResource WinCtrlBtn}" ToolTip="Refresh live status (F5)" Margin="0,0,2,0">
                    <Path Width="12" Height="12" Stretch="Uniform" Fill="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}"
                          Data="M17.65,6.35A7.958,7.958 0 0,0 12,4A8,8 0 0,0 4,12A8,8 0 0,0 12,20C15.73,20 18.84,17.45 19.73,14H17.65C16.83,16.33 14.61,18 12,18A6,6 0 0,1 6,12A6,6 0 0,1 12,6C13.66,6 15.14,6.69 16.22,7.78L13,11H20V4L17.65,6.35Z"/>
                  </Button>
                  <Button x:Name="MinBtn" Style="{StaticResource WinCtrlBtn}" ToolTip="Minimize">
                    <Path Width="10" Height="2" Stretch="Uniform" Fill="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}" Data="M0,0 H10 V1.5 H0 Z"/>
                  </Button>
                  <Button x:Name="CloseBtn" Style="{StaticResource WinCloseBtn}" ToolTip="Close (Alt+F4)">
                    <Path Width="10" Height="10" Stretch="Uniform" Stroke="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}" StrokeThickness="1.6" Data="M1,1 L9,9 M9,1 L1,9"/>
                  </Button>
                </StackPanel>
              </Grid>
            </Border>

            <!-- Bottom-Left Clean Title Lockup (no noisy eyebrow box) -->
            <StackPanel HorizontalAlignment="Left" VerticalAlignment="Bottom" Margin="22,0,0,18">
              <TextBlock x:Name="HeroTitle" Text="TRUE KAFKA TTS" Foreground="#F2F5F9"
                         FontFamily="{StaticResource DisplayFont}" FontSize="28" FontWeight="Black">
                <TextBlock.Effect>
                  <DropShadowEffect Color="#000000" BlurRadius="14" ShadowDepth="2" Direction="270" Opacity="0.85"/>
                </TextBlock.Effect>
              </TextBlock>
              <Border Height="2" Width="280" HorizontalAlignment="Left" Margin="0,4,0,7" CornerRadius="1">
                <Border.Background>
                  <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                    <GradientStop Color="#C82E86" Offset="0"/>
                    <GradientStop Color="#3EE6FF" Offset="0.65"/>
                    <GradientStop Color="#003EE6FF" Offset="1"/>
                  </LinearGradientBrush>
                </Border.Background>
              </Border>
              <TextBlock Text="QWEN3-TTS 1.7B GPU  &#x00B7;  PIPER CPU BACKUP  &#x00B7;  RUST SAPI-5 BRIDGE" Foreground="#CBD5E7" FontSize="10"/>
            </StackPanel>

            <!-- Floating Animated Chromatic BY TJX Logo (matches tutorial.html) -->
            <StackPanel x:Name="TjxBadge" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Bottom"
                        Margin="0,0,20,10" Cursor="Hand" ToolTip="Open https://github.com/T-J-X/True-Kafka-TTS" Background="Transparent">
              <TextBlock Text="BY" Foreground="#F2F5F9" FontFamily="{StaticResource DisplayFont}" FontSize="11" FontWeight="ExtraBold"
                         VerticalAlignment="Center" Margin="0,0,6,0">
                <TextBlock.Effect><DropShadowEffect Color="#000000" BlurRadius="8" ShadowDepth="0" Opacity="0.95"/></TextBlock.Effect>
              </TextBlock>
              <Grid Width="138" Height="58">
                <Image x:Name="LogoCyan" Stretch="Uniform" Opacity="0">
                  <Image.RenderTransform><TranslateTransform x:Name="LogoCyanTx" X="-5" Y="-1"/></Image.RenderTransform>
                </Image>
                <Image x:Name="LogoMag" Stretch="Uniform" Opacity="0">
                  <Image.RenderTransform><TranslateTransform x:Name="LogoMagTx" X="5" Y="1"/></Image.RenderTransform>
                </Image>
                <Image x:Name="LogoBase" Stretch="Uniform">
                  <Image.Effect><DropShadowEffect Color="#3EE6FF" BlurRadius="16" ShadowDepth="0" Opacity="0.55"/></Image.Effect>
                  <Image.RenderTransform><TranslateTransform x:Name="LogoBaseTx" X="0" Y="0"/></Image.RenderTransform>
                </Image>
              </Grid>
            </StackPanel>
          </Grid>
        </Border>

        <!-- ROW 1: ANIMATED PRIMARY WORKSPACE DECK -->
        <Grid x:Name="WorkspaceHost" Grid.Row="1" Margin="20,14,20,12">
          <Grid.RenderTransform>
            <TranslateTransform x:Name="WorkspaceSlide" Y="0"/>
          </Grid.RenderTransform>

          <!-- ======================================================== -->
          <!-- VIEW 0: VOICE STUDIO (LIVE GREETING + CHATBOX + COMPOSER)-->
          <!-- ======================================================== -->
          <Grid x:Name="PanelVoice" Visibility="Visible">
            <Grid.RowDefinitions>
              <RowDefinition Height="Auto"/>
              <RowDefinition Height="*"/>
              <RowDefinition Height="Auto"/>
              <RowDefinition Height="Auto"/>
              <RowDefinition Height="Auto"/>
            </Grid.RowDefinitions>

            <!-- Live Greeting Card with One-Click Play (replaces redundant bottom button) -->
            <Border x:Name="GreetingCard" Grid.Row="0" Background="#192235" BorderBrush="#283EE6FF" BorderThickness="1"
                    CornerRadius="12" Padding="14,11" Margin="0,0,0,12">
              <Grid>
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <StackPanel Grid.Column="0" VerticalAlignment="Center" Margin="0,0,14,0">
                  <StackPanel Orientation="Horizontal" Margin="0,0,0,4">
                    <TextBlock Text="LIVE GREETING" Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontSize="10" FontWeight="ExtraBold"/>
                    <TextBlock x:Name="GreetingSubTag" Text="  //  READY FOR WORLD OF WARCRAFT" Foreground="#7A8AA8" FontSize="9.5" VerticalAlignment="Center"/>
                  </StackPanel>
                  <TextBlock x:Name="GreetingText" Text="Checking Kafka TTS status..." Foreground="#F2F5F9"
                             FontSize="11.5" LineHeight="17" TextWrapping="Wrap"/>
                </StackPanel>
                <Button x:Name="PlayGreetingBtn" Grid.Column="1" Style="{StaticResource CyanBtn}" VerticalAlignment="Center"
                        ToolTip="Speak this live status greeting through Spoken Players Kafka">
                  <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                    <Path Width="9" Height="10" Stretch="Uniform" Fill="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}"
                          Data="M1,0 L10,5.5 L1,11 Z" Margin="1,0,7,0"/>
                    <TextBlock Text="PLAY GREETING" VerticalAlignment="Center"/>
                  </StackPanel>
                </Button>
              </Grid>
            </Border>

            <!-- Spacious Inset Voice Chat Stage -->
            <Border Grid.Row="1" Background="#0B101A" BorderBrush="#1CFFFFFF" BorderThickness="1"
                    CornerRadius="12" Padding="12,10" Margin="0,0,0,10">
              <Grid>
                <Grid.RowDefinitions>
                  <RowDefinition Height="Auto"/>
                  <RowDefinition Height="*"/>
                </Grid.RowDefinitions>
                <Grid Grid.Row="0" Margin="2,0,2,8">
                  <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                    <TextBlock Text="VOICE CHATBOX" Foreground="#F2F5F9" FontFamily="{StaticResource DisplayFont}" FontSize="12" FontWeight="ExtraBold"/>
                    <TextBlock x:Name="SpeakFeedback" Text="  //  Ready through Spoken Players Kafka" Foreground="#8A9AB8" FontSize="10" VerticalAlignment="Center"/>
                  </StackPanel>
                  <Button x:Name="ClearChatBtn" Content="CLEAR" Style="{StaticResource ChipBtn}" Padding="9,3" FontSize="9.5" HorizontalAlignment="Right"/>
                </Grid>
                <ScrollViewer x:Name="ChatScroll" Grid.Row="1" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                  <StackPanel x:Name="ChatList" Margin="0,0,6,0"/>
                </ScrollViewer>
              </Grid>
            </Border>

            <!-- WoW Quick-Test Prompt Chips -->
            <StackPanel Grid.Row="2" Orientation="Horizontal" Margin="0,0,0,10">
              <TextBlock Text="TRY IN WOW:" Foreground="#7A8AA8" FontSize="9.5" FontWeight="Bold" VerticalAlignment="Center" Margin="2,0,10,0"/>
              <Button x:Name="PresetRaidBtn" Content="Raid Callout" Style="{StaticResource ChipBtn}" Margin="0,0,6,0"/>
              <Button x:Name="PresetItemBtn" Content="Thunderfury" Style="{StaticResource ChipBtn}" Margin="0,0,6,0"/>
              <Button x:Name="PresetPullBtn" Content="Pull Timer" Style="{StaticResource ChipBtn}" Margin="0,0,6,0"/>
              <Button x:Name="PresetWelcomeBtn" Content="Guild Whisper" Style="{StaticResource ChipBtn}"/>
            </StackPanel>

            <!-- Primary Composer Row (Single Electric Magenta CTA on screen!) -->
            <Grid Grid.Row="3" Margin="0,0,0,8">
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>
              <TextBox x:Name="SpeakInput" Grid.Column="0" Style="{StaticResource HudInputBox}" Margin="0,0,8,0"
                       Tag="Type anything for Kafka to say... (Enter to speak)"/>
              <Button x:Name="SpeakBtn" Grid.Column="1" Style="{StaticResource PrimaryBtn}" Margin="0,0,8,0" Padding="20,9">
                <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                  <Path Width="9" Height="10" Stretch="Uniform" Fill="#F2F5F9" Data="M1,0 L10,5.5 L1,11 Z" Margin="1,0,7,0"/>
                  <TextBlock Text="SEND" VerticalAlignment="Center"/>
                </StackPanel>
              </Button>
              <Button x:Name="StopSpeakBtn" Grid.Column="2" Style="{StaticResource RustBtn}" Padding="14,9" IsEnabled="False" ToolTip="Stop speech (Esc)">
                <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                  <Rectangle Width="8" Height="8" RadiusX="1.5" RadiusY="1.5" Fill="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}" Margin="0,0,6,0"/>
                  <TextBlock Text="STOP" VerticalAlignment="Center"/>
                </StackPanel>
              </Button>
            </Grid>

            <!-- Quiet Telemetry & Shortcut Bar -->
            <Grid Grid.Row="4">
              <StackPanel Orientation="Horizontal" HorizontalAlignment="Left">
                <TextBlock x:Name="MetaLast" Text="Last spoken: none yet" Foreground="#7A8AA8" FontSize="9.5" Margin="2,0,16,0"/>
                <TextBlock x:Name="MetaWow" Text="WoW: waiting for game" Foreground="#7A8AA8" FontSize="9.5"/>
              </StackPanel>
              <TextBlock Text="Enter Send  &#x00B7;  Up History  &#x00B7;  Esc Stop" Foreground="#5B6B8A" FontSize="9.5" HorizontalAlignment="Right"/>
            </Grid>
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

            <Grid Grid.Row="0" Margin="0,0,0,12">
              <StackPanel>
                <TextBlock Text="World of Warcraft Setup" Foreground="#F2F5F9" FontFamily="{StaticResource DisplayFont}" FontSize="17" FontWeight="ExtraBold"/>
                <TextBlock Text="Three quick steps to hear Kafka speak live player chat inside Spoken Players - Chat TTS." Foreground="#8A9AB8" FontSize="10.5" Margin="0,2,0,0"/>
              </StackPanel>
              <Button x:Name="CopySpBtn" Style="{StaticResource CyanBtn}" HorizontalAlignment="Right" VerticalAlignment="Center"
                      ToolTip="Copy /sp to clipboard to paste directly into WoW chat">
                <TextBlock x:Name="CopySpLabel" Text="COPY  /sp"/>
              </Button>
            </Grid>

            <UniformGrid Grid.Row="1" Columns="3" Margin="0,0,0,12">
              <Border Background="#1B2336" BorderBrush="#1FFFFFFF" BorderThickness="1" CornerRadius="12" Padding="15,14" Margin="0,0,6,0">
                <Grid>
                  <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="*"/>
                    <RowDefinition Height="Auto"/>
                  </Grid.RowDefinitions>
                  <Border Grid.Row="0" Background="#24C82E86" BorderBrush="#88C82E86" BorderThickness="1" CornerRadius="6" Padding="8,2" HorizontalAlignment="Left" Margin="0,0,0,10">
                    <TextBlock Text="01" Foreground="#F2F5F9" FontFamily="{StaticResource DisplayFont}" FontSize="14" FontWeight="Black"/>
                  </Border>
                  <TextBlock Grid.Row="1" Text="Install Addon" Foreground="#F2F5F9" FontFamily="{StaticResource DisplayFont}" FontSize="14.5" FontWeight="ExtraBold" Margin="0,0,0,6"/>
                  <TextBlock Grid.Row="2" Text="Install Spoken Players - Chat TTS from CurseForge. Using the Spoken Players Voicepack too? Install it first." Foreground="#CBD5E7" FontSize="10.5" LineHeight="16" TextWrapping="Wrap"/>
                  <Button x:Name="CurseBtn" Grid.Row="3" Content="OPEN CURSEFORGE" Style="{StaticResource PrimaryBtn}" HorizontalAlignment="Left" Padding="13,7" FontSize="10.5" Margin="0,10,0,0"/>
                </Grid>
              </Border>

              <Border Background="#1B2336" BorderBrush="#1FFFFFFF" BorderThickness="1" CornerRadius="12" Padding="15,14" Margin="3,0">
                <Grid>
                  <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="*"/>
                    <RowDefinition Height="Auto"/>
                  </Grid.RowDefinitions>
                  <Border Grid.Row="0" Background="#203EE6FF" BorderBrush="#883EE6FF" BorderThickness="1" CornerRadius="6" Padding="8,2" HorizontalAlignment="Left" Margin="0,0,0,10">
                    <TextBlock Text="02" Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontSize="14" FontWeight="Black"/>
                  </Border>
                  <TextBlock Grid.Row="1" Text="Restart WoW Fully" Foreground="#F2F5F9" FontFamily="{StaticResource DisplayFont}" FontSize="14.5" FontWeight="ExtraBold" Margin="0,0,0,6"/>
                  <TextBlock Grid.Row="2" Text="Close World of Warcraft completely and relaunch it. WoW only scans Windows 64-bit SAPI voices once at startup." Foreground="#CBD5E7" FontSize="10.5" LineHeight="16" TextWrapping="Wrap"/>
                  <Border Grid.Row="3" Background="#121928" BorderBrush="#1CFFFFFF" BorderThickness="1" CornerRadius="7" Padding="9,6" Margin="0,10,0,0">
                    <TextBlock Text="One-time scan at game launch" Foreground="#8A9AB8" FontSize="9.5"/>
                  </Border>
                </Grid>
              </Border>

              <Border Background="#1B2336" BorderBrush="#1FFFFFFF" BorderThickness="1" CornerRadius="12" Padding="15,14" Margin="6,0,0,0">
                <Grid>
                  <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="*"/>
                    <RowDefinition Height="Auto"/>
                  </Grid.RowDefinitions>
                  <Border Grid.Row="0" Background="#2032E67C" BorderBrush="#8832E67C" BorderThickness="1" CornerRadius="6" Padding="8,2" HorizontalAlignment="Left" Margin="0,0,0,10">
                    <TextBlock Text="03" Foreground="#32E67C" FontFamily="{StaticResource DisplayFont}" FontSize="14" FontWeight="Black"/>
                  </Border>
                  <TextBlock Grid.Row="1" Text="Pick Kafka in /sp" Foreground="#F2F5F9" FontFamily="{StaticResource DisplayFont}" FontSize="14.5" FontWeight="ExtraBold" Margin="0,0,0,6"/>
                  <TextBlock x:Name="WowPickStepText" Grid.Row="2" Text="Type /sp in WoW chat and select 'Spoken Players Kafka'. Also under Esc -> Options -> Accessibility -> Text to Speech." Foreground="#CBD5E7" FontSize="10.5" LineHeight="16" TextWrapping="Wrap"/>
                  <Border Grid.Row="3" Background="#121928" BorderBrush="#3332E67C" BorderThickness="1" CornerRadius="7" Padding="9,6" Margin="0,10,0,0">
                    <TextBlock x:Name="WowVoiceBadge" Text="Voice: Spoken Players Kafka" Foreground="#32E67C" FontSize="9.5" FontWeight="Bold"/>
                  </Border>
                </Grid>
              </Border>
            </UniformGrid>

            <!-- Custom Pronunciation Lexicon Card -->
            <Border Grid.Row="2" Background="#181F31" BorderBrush="#559B5334" BorderThickness="1" CornerRadius="12" Padding="16,12" Margin="0,0,0,12">
              <Grid>
                <StackPanel VerticalAlignment="Center" Margin="0,0,150,0">
                  <TextBlock Text="CUSTOM PRONUNCIATIONS (LEXICON.TXT)" Foreground="#F4B99D" FontFamily="{StaticResource DisplayFont}" FontSize="11.5" FontWeight="ExtraBold"/>
                  <TextBlock Text="Fix guild names, raid shorthand, or player names (e.g. Louis = Louie). Changes apply on the very next spoken line with zero restart." Foreground="#CBD5E7" FontSize="10.5" TextWrapping="Wrap" Margin="0,3,0,0"/>
                </StackPanel>
                <Button x:Name="LexiconBtn" Content="EDIT LEXICON.TXT" Style="{StaticResource GlassBtn}" HorizontalAlignment="Right" VerticalAlignment="Center"/>
              </Grid>
            </Border>

            <!-- Clean Ring Colour Key Reference Strip -->
            <Border Grid.Row="3" Background="#0F1522" BorderBrush="#18FFFFFF" BorderThickness="1" CornerRadius="10" Padding="14,9">
              <Grid>
                <TextBlock Text="TRAY RING STATUS KEY" Foreground="#7A8AA8" FontSize="9.5" FontWeight="Bold" VerticalAlignment="Center"/>
                <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
                  <Ellipse Width="9" Height="9" Margin="0,0,6,0">
                    <Ellipse.Fill>
                      <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                        <GradientStop Color="#32E67C" Offset="0"/>
                        <GradientStop Color="#3EE6FF" Offset="0.5"/>
                        <GradientStop Color="#BA42F5" Offset="1"/>
                      </LinearGradientBrush>
                    </Ellipse.Fill>
                  </Ellipse>
                  <TextBlock Text="Full Qwen 1.7B" Foreground="#E4ECF8" FontSize="10" Margin="0,0,16,0"/>
                  <Ellipse Width="9" Height="9" Fill="#F5B726" Margin="0,0,6,0"/>
                  <TextBlock Text="Piper CPU Backup" Foreground="#E4ECF8" FontSize="10" Margin="0,0,16,0"/>
                  <Ellipse Width="9" Height="9" Fill="#FF4265" Margin="0,0,6,0"/>
                  <TextBlock Text="Offline / Needs Attention" Foreground="#E4ECF8" FontSize="10"/>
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

            <!-- 3-Tier Engine Pipeline Cards (live-highlighted active tier) -->
            <UniformGrid Grid.Row="0" Columns="3" Margin="0,0,0,12">
              <Border x:Name="TierQwenCard" Background="#1B2336" BorderBrush="#24FFFFFF" BorderThickness="1.2" CornerRadius="11" Padding="12,10" Margin="0,0,6,0">
                <StackPanel>
                  <Grid Margin="0,0,0,4">
                    <TextBlock Text="01  FULL QWEN 1.7B" Foreground="#32E67C" FontFamily="{StaticResource DisplayFont}" FontSize="11.5" FontWeight="ExtraBold"/>
                    <TextBlock x:Name="TierQwenTag" Text="ACTIVE" Foreground="#32E67C" FontSize="8.5" FontWeight="Bold" HorizontalAlignment="Right" Visibility="Collapsed"/>
                  </Grid>
                  <TextBlock Text="NVIDIA CUDA-graph neural voice (~150 ms). Ring: green-blue-purple." Foreground="#CBD5E7" FontSize="9.5" LineHeight="14" TextWrapping="Wrap"/>
                </StackPanel>
              </Border>
              <Border x:Name="TierPiperCard" Background="#1B2336" BorderBrush="#24FFFFFF" BorderThickness="1.2" CornerRadius="11" Padding="12,10" Margin="3,0">
                <StackPanel>
                  <Grid Margin="0,0,0,4">
                    <TextBlock Text="02  PIPER CPU" Foreground="#F5B726" FontFamily="{StaticResource DisplayFont}" FontSize="11.5" FontWeight="ExtraBold"/>
                    <TextBlock x:Name="TierPiperTag" Text="ACTIVE" Foreground="#F5B726" FontSize="8.5" FontWeight="Bold" HorizontalAlignment="Right" Visibility="Collapsed"/>
                  </Grid>
                  <TextBlock Text="Instant CPU fallback (~75 ms) during ~25s GPU warmup. Ring: amber." Foreground="#CBD5E7" FontSize="9.5" LineHeight="14" TextWrapping="Wrap"/>
                </StackPanel>
              </Border>
              <Border x:Name="TierWinCard" Background="#1B2336" BorderBrush="#24FFFFFF" BorderThickness="1.2" CornerRadius="11" Padding="12,10" Margin="6,0,0,0">
                <StackPanel>
                  <Grid Margin="0,0,0,4">
                    <TextBlock Text="03  RUST AUTO-WAKE" Foreground="#FF6B86" FontFamily="{StaticResource DisplayFont}" FontSize="11.5" FontWeight="ExtraBold"/>
                    <TextBlock x:Name="TierWinTag" Text="ACTIVE" Foreground="#FF6B86" FontSize="8.5" FontWeight="Bold" HorizontalAlignment="Right" Visibility="Collapsed"/>
                  </Grid>
                  <TextBlock Text="Windows backup speaks immediately and auto-wakes server. Ring: red." Foreground="#CBD5E7" FontSize="9.5" LineHeight="14" TextWrapping="Wrap"/>
                </StackPanel>
              </Border>
            </UniformGrid>

            <!-- Live 6-Point PC SAPI & Authenticode Health Checklist -->
            <Border Grid.Row="1" Background="#0F1522" BorderBrush="#1CFFFFFF" BorderThickness="1" CornerRadius="12" Padding="16,12" Margin="0,0,0,12">
              <Grid>
                <Grid.RowDefinitions>
                  <RowDefinition Height="Auto"/>
                  <RowDefinition Height="*"/>
                  <RowDefinition Height="Auto"/>
                </Grid.RowDefinitions>
                <Grid Grid.Row="0" Margin="0,0,0,10">
                  <TextBlock Text="LIVE WINDOWS SAPI-5 &amp; CERTIFICATE CHECKS" Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontSize="11.5" FontWeight="ExtraBold"/>
                  <TextBlock x:Name="HealthSummaryText" Text="Scanning this PC..." Foreground="#8A9AB8" FontSize="9.5" HorizontalAlignment="Right" VerticalAlignment="Center"/>
                </Grid>

                <UniformGrid Grid.Row="1" Columns="2" Rows="3" VerticalAlignment="Center">
                  <Border Background="#161F32" BorderBrush="#18FFFFFF" BorderThickness="1" CornerRadius="9" Padding="12,11" Margin="0,0,5,6">
                    <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                      <Border x:Name="ChkDot0" Width="22" Height="22" CornerRadius="11" Background="#243EE6FF" Margin="0,0,10,0">
                        <TextBlock x:Name="ChkMark0" Text="?" Foreground="#3EE6FF" FontSize="10" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                      </Border>
                      <TextBlock x:Name="ChkText0" Text="64-bit SAPI voice registered (WoW)" Foreground="#E4ECF8" FontSize="10.5" VerticalAlignment="Center"/>
                    </StackPanel>
                  </Border>
                  <Border Background="#161F32" BorderBrush="#18FFFFFF" BorderThickness="1" CornerRadius="9" Padding="12,11" Margin="5,0,0,6">
                    <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                      <Border x:Name="ChkDot1" Width="22" Height="22" CornerRadius="11" Background="#243EE6FF" Margin="0,0,10,0">
                        <TextBlock x:Name="ChkMark1" Text="?" Foreground="#3EE6FF" FontSize="10" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                      </Border>
                      <TextBlock x:Name="ChkText1" Text="Rust COM engine (kafka_sapi.dll)" Foreground="#E4ECF8" FontSize="10.5" VerticalAlignment="Center"/>
                    </StackPanel>
                  </Border>
                  <Border Background="#161F32" BorderBrush="#18FFFFFF" BorderThickness="1" CornerRadius="9" Padding="12,11" Margin="0,3,5,3">
                    <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                      <Border x:Name="ChkDot2" Width="22" Height="22" CornerRadius="11" Background="#243EE6FF" Margin="0,0,10,0">
                        <TextBlock x:Name="ChkMark2" Text="?" Foreground="#3EE6FF" FontSize="10" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                      </Border>
                      <TextBlock x:Name="ChkText2" Text="Authenticode DLL signature valid" Foreground="#E4ECF8" FontSize="10.5" VerticalAlignment="Center"/>
                    </StackPanel>
                  </Border>
                  <Border Background="#161F32" BorderBrush="#18FFFFFF" BorderThickness="1" CornerRadius="9" Padding="12,11" Margin="5,3,0,3">
                    <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                      <Border x:Name="ChkDot3" Width="22" Height="22" CornerRadius="11" Background="#243EE6FF" Margin="0,0,10,0">
                        <TextBlock x:Name="ChkMark3" Text="?" Foreground="#3EE6FF" FontSize="10" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                      </Border>
                      <TextBlock x:Name="ChkText3" Text="Per-PC signing cert trusted" Foreground="#E4ECF8" FontSize="10.5" VerticalAlignment="Center"/>
                    </StackPanel>
                  </Border>
                  <Border Background="#161F32" BorderBrush="#18FFFFFF" BorderThickness="1" CornerRadius="9" Padding="12,11" Margin="0,6,5,0">
                    <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                      <Border x:Name="ChkDot4" Width="22" Height="22" CornerRadius="11" Background="#243EE6FF" Margin="0,0,10,0">
                        <TextBlock x:Name="ChkMark4" Text="?" Foreground="#3EE6FF" FontSize="10" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                      </Border>
                      <TextBlock x:Name="ChkText4" Text="Windows SAPI enumerates Kafka" Foreground="#E4ECF8" FontSize="10.5" VerticalAlignment="Center"/>
                    </StackPanel>
                  </Border>
                  <Border Background="#161F32" BorderBrush="#18FFFFFF" BorderThickness="1" CornerRadius="9" Padding="12,11" Margin="5,6,0,0">
                    <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                      <Border x:Name="ChkDot5" Width="22" Height="22" CornerRadius="11" Background="#243EE6FF" Margin="0,0,10,0">
                        <TextBlock x:Name="ChkMark5" Text="?" Foreground="#3EE6FF" FontSize="10" FontWeight="Bold" HorizontalAlignment="Center" VerticalAlignment="Center"/>
                      </Border>
                      <TextBlock x:Name="ChkText5" Text="WoW allowed to list Windows voices" Foreground="#E4ECF8" FontSize="10.5" VerticalAlignment="Center"/>
                    </StackPanel>
                  </Border>
                </UniformGrid>

                <TextBlock Grid.Row="2" Margin="0,10,0,0" Foreground="#7A8AA8" FontSize="9.2" TextWrapping="Wrap"
                           Text="Signal: WoW Spoken Players  --&gt;  64-bit SAPI 5  --&gt;  signed kafka_sapi.dll  --&gt;  127.0.0.1:41729 (Qwen / Piper)"/>
              </Grid>
            </Border>

            <!-- Operator Diagnostic Tools Row -->
            <UniformGrid Grid.Row="2" Columns="4">
              <Button x:Name="ToolDoctorBtn" Content="KAFKA DOCTOR" Style="{StaticResource PrimaryBtn}" Margin="0,0,6,0" Padding="10,9" FontSize="11"/>
              <Button x:Name="ToolConsoleBtn" Content="VOICE CONSOLE" Style="{StaticResource GlassBtn}" Margin="3,0" Padding="10,9" FontSize="11"/>
              <Button x:Name="ToolLogsBtn" Content="OPEN LOGS" Style="{StaticResource GlassBtn}" Margin="3,0" Padding="10,9" FontSize="11"/>
              <Button x:Name="ToolSimBtn" Content="SIMULATE WOW" Style="{StaticResource GlassBtn}" Margin="6,0,0,0" Padding="10,9" FontSize="11"/>
            </UniformGrid>
          </Grid>
        </Grid>

        <!-- ROW 2: SLIM FOOTER BAR -->
        <Border Grid.Row="2" Background="#0D121D" BorderBrush="#16FFFFFF" BorderThickness="0,1,0,0" CornerRadius="0,0,15,0" Padding="20,0">
          <Grid>
            <TextBlock Text="TRUE KAFKA TTS // BY TJX // QWEN3-TTS 1.7B + PIPER CPU BACKUP" Foreground="#6F80A0" FontSize="9.5" VerticalAlignment="Center"/>
            <TextBlock x:Name="FooterGh" Text="github.com/T-J-X/True-Kafka-TTS" Foreground="#3EE6FF" FontSize="9.5"
                       HorizontalAlignment="Right" VerticalAlignment="Center" Cursor="Hand"/>
          </Grid>
        </Border>
      </Grid>
    </Grid>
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

$heroBmp = Load-Bitmap (Join-Path $Assets 'kafka_hero.png')
if ($heroBmp) { (Find-El 'HeroImage').Source = $heroBmp }
$logoBmp     = Load-Bitmap (Join-Path $Assets 'tjx_logo.png')
$logoCyanBmp = Load-Bitmap (Join-Path $Assets 'tjx_logo_cyan.png')
$logoMagBmp  = Load-Bitmap (Join-Path $Assets 'tjx_logo_mag.png')
if ($logoBmp) {
    (Find-El 'LogoBase').Source = $logoBmp
    (Find-El 'LogoCyan').Source = if ($logoCyanBmp) { $logoCyanBmp } else { $logoBmp }
    (Find-El 'LogoMag').Source  = if ($logoMagBmp)  { $logoMagBmp }  else { $logoBmp }
}

$ringBitmaps = @{
    green = Load-Bitmap (Join-Path $Assets 'kafka_ring_green.png')
    amber = Load-Bitmap (Join-Path $Assets 'kafka_ring_amber.png')
    red   = Load-Bitmap (Join-Path $Assets 'kafka_ring_red.png')
    grey  = Load-Bitmap (Join-Path $Assets 'kafka_ring_grey.png')
}
$fallbackAv = Load-Bitmap (Join-Path $Assets 'kafka_avatar.png')

$eqBars = @(0..8 | ForEach-Object { Find-El "EqBar$_" })
$bc = New-Object Windows.Media.BrushConverter
function Brush([string]$hex) { return $bc.ConvertFromString($hex) }

(Find-El 'PlayerEditBox').Text = $script:playerName
(Find-El 'WowPickStepText').Text = "Type /sp in WoW chat and select '$VoiceName'. Also under Esc -> Options -> Accessibility -> Text to Speech."
(Find-El 'WowVoiceBadge').Text = "Voice: $VoiceName"
(Find-El 'SpeakFeedback').Text = "  //  Ready through '$VoiceName'"

# ---- Smooth Ease-Out Navigation Switching ----
$script:tabs = @(
    @{ Btn = (Find-El 'TabVoiceBtn'); Bar = (Find-El 'NavBar0'); Panel = (Find-El 'PanelVoice') },
    @{ Btn = (Find-El 'TabWowBtn');   Bar = (Find-El 'NavBar1'); Panel = (Find-El 'PanelWow') },
    @{ Btn = (Find-El 'TabToolsBtn'); Bar = (Find-El 'NavBar2'); Panel = (Find-El 'PanelTools') }
)
$script:activeTabIdx = -1

function Start-ViewEntrance([Windows.UIElement]$el) {
    try {
        $ease = New-Object Windows.Media.Animation.CubicEase
        $ease.EasingMode = [Windows.Media.Animation.EasingMode]::EaseOut
        $fade = New-Object Windows.Media.Animation.DoubleAnimation(0.0, 1.0, [TimeSpan]::FromMilliseconds(190))
        $fade.EasingFunction = $ease
        $el.BeginAnimation([Windows.UIElement]::OpacityProperty, $fade)

        $slide = New-Object Windows.Media.Animation.DoubleAnimation(8.0, 0.0, [TimeSpan]::FromMilliseconds(210))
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
        $script:tabs[$i].Bar.Visibility   = if ($active) { 'Visible' } else { 'Hidden' }
        $script:tabs[$i].Btn.Background   = if ($active) { Brush '#1F2B44' } else { Brush 'Transparent' }
        $script:tabs[$i].Btn.Foreground   = if ($active) { Brush '#F2F5F9' } else { Brush '#9BA8C2' }
        $script:tabs[$i].Btn.BorderBrush  = if ($active) { Brush '#333EE6FF' } else { Brush 'Transparent' }
    }
    Start-ViewEntrance $script:tabs[$idx].Panel
    if ($idx -eq 0) {
        (Find-El 'SpeakInput').Focus() | Out-Null
    }
}
(Find-El 'TabVoiceBtn').Add_Click({ Select-HelperTab 0 })
(Find-El 'TabWowBtn').Add_Click({ Select-HelperTab 1 })
(Find-El 'TabToolsBtn').Add_Click({ Select-HelperTab 2 })

# ---- Fast Loopback Health Probe (450ms timeout so offline state never hitches UI) ----
function Get-LiveHealth {
    if ($PreviewState -eq 'green') {
        return [pscustomobject]@{ state = 'ready'; backend = 'faster-qwen3-tts'; speed = 1.4; voice = 'qwen'; lines = 12; lines_by_voice = [pscustomobject]@{ qwen = 11; piper = 1 } }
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
        return "Hi $who, the TTS server is not running yet. Click Restart in the sidebar or wait a moment for it to warm up."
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
    $out = @{ Last = 'Last spoken: none yet'; Wow = 'WoW: waiting for game' }
    $logFile = Join-Path $LogDir 'bridge.log'
    if (-not (Test-Path -LiteralPath $logFile)) { return $out }
    try {
        $lines = @(Get-Content -LiteralPath $logFile -Tail 80 -ErrorAction Stop)
        for ($i = $lines.Count - 1; $i -ge 0; $i--) {
            $ln = $lines[$i]
            if ($out.Last -eq 'Last spoken: none yet' -and $ln -match '^(\d\d:\d\d):\d\dZ.*said\s+"([^"]*)"') {
                $t = $Matches[1]
                $who = if ($ln -match 'fallback voice') { 'Windows backup' } else { 'Kafka' }
                $out.Last = "Last spoken: $who ($t UTC)"
            }
            if ($out.Wow -eq 'WoW: waiting for game' -and $ln -match 'loaded into .*Wow.*\.exe') {
                $out.Wow = 'WoW: voice loaded'
            }
        }
    } catch { }
    return $out
}

# ---- Live 6-Point PC SAPI & Authenticode Health Scanner ----
function Set-CheckBadge([int]$idx, [bool]$ok, [string]$label) {
    $dot  = Find-El "ChkDot$idx"
    $mark = Find-El "ChkMark$idx"
    $txt  = Find-El "ChkText$idx"
    if ($ok) {
        $dot.Background  = Brush '#2432E67C'
        $mark.Foreground = Brush '#32E67C'
        $mark.Text       = 'OK'
        $mark.FontSize   = 7.5
        $txt.Foreground  = Brush '#E4ECF8'
    } else {
        $dot.Background  = Brush '#28FF4265'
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
    Set-CheckBadge 0 $c0 '64-bit SAPI voice registered (WoW)'
    if ($c0) { $passed++ }

    $dllPath = Join-Path $AppRoot 'kafka_sapi.dll'
    if (-not (Test-Path -LiteralPath $dllPath)) { $dllPath = Join-Path $InstalledRoot 'kafka_sapi.dll' }
    $c1 = Test-Path -LiteralPath $dllPath
    Set-CheckBadge 1 $c1 'Rust COM engine (kafka_sapi.dll)'
    if ($c1) { $passed++ }

    $c2 = $false
    $c3 = $false
    if ($c1) {
        try {
            $sig = Get-AuthenticodeSignature -LiteralPath $dllPath
            $c2 = ($sig.Status -eq 'Valid')
            $c3 = ($sig.Status -eq 'Valid' -and $null -ne $sig.SignerCertificate)
        } catch { }
    }
    Set-CheckBadge 2 $c2 'Authenticode DLL signature valid'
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
    Set-CheckBadge 5 $c5 'WoW allowed to list Windows voices'
    if ($c5) { $passed++ }

    $sum = Find-El 'HealthSummaryText'
    if ($passed -eq 6) {
        $sum.Text = '6 / 6 CHECKS PASSED'
        $sum.Foreground = Brush '#32E67C'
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
    $pillText = 'SERVER OFFLINE'
    $pillFg = '#FF4265'
    $pillBg = '#24FF4265'
    $glowCol = '#FF4265'
    $detail = "Not responding on port $Port"
    $subTag = '  //  SERVER OFFLINE'
    $voiceStat = 'BACKUP'
    $speedStat = '--'
    $qwenLines = '0'
    $piperLines = '0'

    if ($null -ne $h) {
        $st = "$($h.state)"
        if ($h.PSObject.Properties['lines_by_voice'] -and $null -ne $h.lines_by_voice) {
            if ($h.lines_by_voice.PSObject.Properties['qwen'])  { $qwenLines  = "$($h.lines_by_voice.qwen)" }
            if ($h.lines_by_voice.PSObject.Properties['piper']) { $piperLines = "$($h.lines_by_voice.piper)" }
        } elseif ($h.PSObject.Properties['lines'] -and $null -ne $h.lines) {
            $qwenLines = "$($h.lines)"
        }
        if ($h.PSObject.Properties['speed'] -and $h.speed) {
            $speedStat = "$([Math]::Round([double]$h.speed, 1))x"
        }

        if ($st -eq 'ready') {
            $colour = 'green'
            $pillText = 'FULL KAFKA READY'
            $pillFg = '#32E67C'
            $pillBg = '#2032E67C'
            $glowCol = '#3EE6FF'
            $detail = 'Qwen3-TTS 1.7B GPU online'
            $subTag = '  //  READY FOR WORLD OF WARCRAFT'
            $voiceStat = 'QWEN 1.7B'
        } elseif ($st -eq 'loading') {
            $colour = 'amber'
            $pillText = 'PIPER WARMING UP'
            $pillFg = '#F5B726'
            $pillBg = '#24F5B726'
            $glowCol = '#F5B726'
            $eta = Format-EtaText $h
            $detail = "Piper covering // full Kafka in $eta"
            $subTag = "  //  WARMING GPU ($eta)"
            $voiceStat = 'PIPER CPU'
        } elseif ("$($h.voice)" -eq 'piper') {
            $colour = 'amber'
            $pillText = 'PIPER CPU ACTIVE'
            $pillFg = '#F5B726'
            $pillBg = '#24F5B726'
            $glowCol = '#F5B726'
            $detail = 'Kafka Piper CPU backup active'
            $subTag = '  //  PIPER CPU BACKUP'
            $voiceStat = 'PIPER CPU'
        } else {
            $colour = 'red'
            $pillText = 'SERVER ISSUE'
            $detail = if ($h.PSObject.Properties['error'] -and $h.error) { "$($h.error)" } else { 'Server error' }
            $subTag = '  //  NEEDS ATTENTION'
        }
    }
    $script:currentColour = $colour

    $bmp = if ($ringBitmaps[$colour]) { $ringBitmaps[$colour] } else { $fallbackAv }
    if ($bmp) { (Find-El 'AvatarImg').Source = $bmp }
    (Find-El 'AvatarGlow').Color      = [Windows.Media.ColorConverter]::ConvertFromString($glowCol)
    (Find-El 'AvatarAura').Stroke     = Brush $glowCol
    (Find-El 'TopPulseDot').Fill      = Brush $pillFg
    (Find-El 'StateDot').Fill         = Brush $pillFg
    (Find-El 'StatePill').Background  = Brush $pillBg
    (Find-El 'StatePill').BorderBrush = Brush $pillFg
    (Find-El 'StatePillText').Text    = $pillText
    (Find-El 'StatePillText').Foreground = Brush $pillFg
    (Find-El 'EngineDetailText').Text = $detail
    (Find-El 'GreetingSubTag').Text   = $subTag
    (Find-El 'GreetingText').Text     = Format-GreetingLine $h
    (Find-El 'GreetingCard').BorderBrush = Brush $(if ($colour -eq 'green') { '#3632E67C' } elseif ($colour -eq 'amber') { '#44F5B726' } else { '#44FF4265' })

    (Find-El 'StatVoice').Text = $voiceStat
    (Find-El 'StatVoice').Foreground = Brush $(if ($colour -eq 'green') { '#3EE6FF' } elseif ($colour -eq 'amber') { '#F5B726' } else { '#FF6B86' })
    (Find-El 'StatSpeed').Text = $speedStat
    (Find-El 'StatQwen').Text  = $qwenLines
    (Find-El 'StatPiper').Text = $piperLines

    (Find-El 'RestartSrvBtn').Content = if ($null -ne $h) { 'RESTART' } else { 'START SERVER' }

    # Highlight active tier card in Bridge & Health view
    (Find-El 'TierQwenCard').BorderBrush  = Brush $(if ($colour -eq 'green') { '#32E67C' } else { '#24FFFFFF' })
    (Find-El 'TierPiperCard').BorderBrush = Brush $(if ($colour -eq 'amber') { '#F5B726' } else { '#24FFFFFF' })
    (Find-El 'TierWinCard').BorderBrush   = Brush $(if ($colour -eq 'red')   { '#FF4265' } else { '#24FFFFFF' })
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
    $border.CornerRadius = if ($IsPlayer) { New-Object Windows.CornerRadius(11, 11, 3, 11) } else { New-Object Windows.CornerRadius(11, 11, 11, 3) }
    $border.Padding = New-Object Windows.Thickness(12, 8, 12, 8)
    $border.Margin  = if ($IsPlayer) { New-Object Windows.Thickness(90, 0, 0, 8) } else { New-Object Windows.Thickness(0, 0, 90, 8) }
    $border.HorizontalAlignment = if ($IsPlayer) { 'Right' } else { 'Left' }
    $border.Background  = Brush $(if ($IsPlayer) { '#281B36' } else { '#162033' })
    $border.BorderBrush = Brush $(if ($IsPlayer) { '#66C82E86' } else { '#333EE6FF' })
    $border.BorderThickness = New-Object Windows.Thickness(1)
    $tx = New-Object Windows.Media.TranslateTransform(0, 6)
    $border.RenderTransform = $tx

    $sp = New-Object Windows.Controls.StackPanel
    $hdr = New-Object Windows.Controls.TextBlock
    $hdr.Text = "$Sender  //  $((Get-Date).ToString('HH:mm:ss'))"
    $hdr.Foreground = Brush $(if ($IsPlayer) { '#F4B99D' } else { $Accent })
    $hdr.FontSize = 9
    $hdr.FontWeight = 'Bold'
    $hdr.Margin = New-Object Windows.Thickness(0, 0, 0, 3)

    $msg = New-Object Windows.Controls.TextBlock
    $msg.Text = $Body
    $msg.Foreground = Brush '#F2F5F9'
    $msg.FontSize = 11.5
    $msg.LineHeight = 16.5
    $msg.TextWrapping = 'Wrap'

    [void]$sp.Children.Add($hdr)
    [void]$sp.Children.Add($msg)
    $border.Child = $sp
    [void]$list.Children.Add($border)

    # Smooth 180ms CubicEase bubble entrance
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

function Set-SpeakingVisual([bool]$isSpeaking, [string]$label = '') {
    (Find-El 'StopSpeakBtn').IsEnabled = $isSpeaking
    if ($isSpeaking) {
        (Find-El 'EqLabel').Text = "SPEAKING LIVE // $label"
        (Find-El 'EqLabel').Foreground = Brush '#3EE6FF'
    } else {
        (Find-El 'EqLabel').Text = '24 KHZ NEURAL BRIDGE // STANDBY'
        (Find-El 'EqLabel').Foreground = Brush '#6F80A0'
    }
}

function Stop-ActiveSpeech {
    if ($script:speakProc -and -not $script:speakProc.HasExited) {
        try { $script:speakProc.Kill() } catch { }
        if ($script:activeReplyTag) {
            $script:activeReplyTag.Text = "$($script:activeVoiceLabel)  //  STOPPED"
            $script:activeReplyTag = $null
        }
        Set-SpeakingVisual $false ''
        (Find-El 'SpeakFeedback').Text = '  //  Speech stopped'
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
            $engineTag = 'KAFKA // QWEN 1.7B'; $shortTag = 'QWEN 1.7B'; $accent = '#32E67C'
        } elseif ("$($script:lastHealth.voice)" -eq 'piper') {
            $engineTag = 'KAFKA // PIPER CPU'; $shortTag = 'PIPER CPU'; $accent = '#F5B726'
        }
    } else {
        $engineTag = 'KAFKA // BACKUP'; $shortTag = 'BACKUP'; $accent = '#FF6B86'
    }
    $script:activeVoiceLabel = $engineTag

    [void](Add-ChatBubble $script:playerName.ToUpper() $cleanLine $true '#C82E86')
    $script:activeReplyTag = Add-ChatBubble "$engineTag  //  SPEAKING..." $cleanLine $false $accent
    $script:speakStartedAt = Get-Date
    Set-SpeakingVisual $true $shortTag
    (Find-El 'SpeakFeedback').Text = "  //  Speaking via $shortTag..."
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

# ---- Window Chrome, Global Keyboard Shortcuts & Button Wiring ----
(Find-El 'DragBar').Add_MouseLeftButtonDown({ try { $window.DragMove() } catch { } })
(Find-El 'RailDragBar').Add_MouseLeftButtonDown({ try { $window.DragMove() } catch { } })
(Find-El 'MinBtn').Add_Click({ $window.WindowState = 'Minimized' })
(Find-El 'CloseBtn').Add_Click({ Stop-ActiveSpeech; $window.Close() })
(Find-El 'TjxBadge').Add_MouseLeftButtonUp({ Start-Process $ProjectGitHub })
(Find-El 'FooterGh').Add_MouseLeftButtonUp({ Start-Process $ProjectGitHub })
(Find-El 'RefreshBtn').Add_Click({ Update-LiveStatus; Update-PcHealthChecks })

$window.Add_PreviewKeyDown({
    param($s, $e)
    $ctrl = ([Windows.Input.Keyboard]::Modifiers -band [Windows.Input.ModifierKeys]::Control) -ne 0
    if ($ctrl -and $e.Key -eq [Windows.Input.Key]::D1) { $e.Handled = $true; Select-HelperTab 0; return }
    if ($ctrl -and $e.Key -eq [Windows.Input.Key]::D2) { $e.Handled = $true; Select-HelperTab 1; return }
    if ($ctrl -and $e.Key -eq [Windows.Input.Key]::D3) { $e.Handled = $true; Select-HelperTab 2; return }
    if ($e.Key -eq [Windows.Input.Key]::F5) { $e.Handled = $true; Update-LiveStatus; Update-PcHealthChecks; return }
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
    $script:savedBadgeTicks = 28
    (Find-El 'SpeakFeedback').Text = "  //  Greeting name saved as '$val'"
    (Find-El 'SpeakFeedback').Foreground = Brush '#32E67C'
}
(Find-El 'SaveNameBtn').Add_Click({
    $val = (Find-El 'PlayerEditBox').Text.Trim()
    if (-not $val) { $val = 'Louie'; (Find-El 'PlayerEditBox').Text = $val }
    $script:playerName = ''
    Save-PlayerName
})
(Find-El 'PlayerEditBox').Add_KeyDown({
    param($s, $e)
    if ($e.Key -eq [Windows.Input.Key]::Return) { $e.Handled = $true; Save-PlayerName; (Find-El 'SpeakInput').Focus() | Out-Null }
})
(Find-El 'PlayerEditBox').Add_LostFocus({ Save-PlayerName })

# Quick WoW chat chips
(Find-El 'PresetRaidBtn').Add_Click({ Invoke-SpeakLine "Kill {skull} first, then {cross}. $($script:playerName), you tank the adds." })
(Find-El 'PresetItemBtn').Add_Click({ Invoke-SpeakLine 'Did someone say [Thunderfury, Blessed Blade of the Windseeker]?' })
(Find-El 'PresetPullBtn').Add_Click({ Invoke-SpeakLine 'Pulling in three, two, one. Pop lust on pull!' })
(Find-El 'PresetWelcomeBtn').Add_Click({ Invoke-SpeakLine "Hey $($script:playerName), ready check is up. Drop a feast when you zone in." })

# Copy /sp button with live feedback
$script:copySpTicks = 0
(Find-El 'CopySpBtn').Add_Click({
    try { [Windows.Clipboard]::SetText('/sp') } catch { }
    (Find-El 'CopySpLabel').Text = 'COPIED  /sp !'
    $script:copySpTicks = 24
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
        (Find-El 'StatePillText').Text = ($action.ToUpper() + 'ING SERVER...')
        (Find-El 'StatePillText').Foreground = Brush '#F5B726'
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

# ---- Live HUD Motion Timer (reactive audio equalizer, gentle aura breath, chromatic TJX pulse) ----
$startUtc = Get-Date
$script:tickCount = 0
$script:trackY = -20.0
$rng = New-Object System.Random
$animTimer = New-Object Windows.Threading.DispatcherTimer
$animTimer.Interval = [TimeSpan]::FromMilliseconds(75)
$animTimer.Add_Tick({
    $script:tickCount++
    $script:trackY += 2.8
    if ($script:trackY -gt 220) { $script:trackY = -120 }
    (Find-El 'TrackY').Y = $script:trackY

    # Gentle living aura breath on Kafka's 3D status ring
    $breath = 0.42 + 0.24 * [Math]::Sin($script:tickCount * 0.14)
    (Find-El 'AvatarAura').Opacity = $breath

    # Live equalizer bars (energetic dance while speaking, subtle calm pulse when online, flat when offline)
    $isSpeaking = ($null -ne $script:speakProc -and -not $script:speakProc.HasExited)
    for ($i = 0; $i -lt $eqBars.Count; $i++) {
        if ($isSpeaking) {
            $eqBars[$i].Height = 6 + $rng.Next(0, 20)
            $eqBars[$i].Opacity = 1.0
        } elseif ($script:currentColour -eq 'green' -or $script:currentColour -eq 'amber') {
            $wave = 7.0 + 7.5 * [Math]::Abs([Math]::Sin(($script:tickCount * 0.16) + ($i * 0.65)))
            $eqBars[$i].Height = $wave
            $eqBars[$i].Opacity = 0.68
        } else {
            $eqBars[$i].Height = 4.0
            $eqBars[$i].Opacity = 0.24
        }
    }

    if ($script:tickCount % 13 -eq 0) {
        $el = (Get-Date) - $startUtc
        (Find-El 'OsdClock').Text = ('PLAY  SP // 24KHZ HI-FI  {0:00}:{1:00}:{2:00}' -f [int]$el.TotalHours, $el.Minutes, $el.Seconds)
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
        $script:activeReplyTag.Text = "$($script:activeVoiceLabel)  //  SPOKEN ($($secs)s)"
        $script:activeReplyTag = $null
        Set-SpeakingVisual $false ''
        (Find-El 'SpeakFeedback').Text = "  //  Spoken cleanly ($($secs)s) - type another line"
        (Find-El 'SpeakFeedback').Foreground = Brush '#32E67C'
        Update-LiveStatus
    }

    # Crisp periodic cyan/magenta chromatic glitch pulse on the TJX chrome logo (matches tutorial.html)
    $phase = $script:tickCount % 60
    if ($phase -eq 54) {
        (Find-El 'LogoCyan').Opacity = 0.78; (Find-El 'LogoCyanTx').X = -5
        (Find-El 'LogoMag').Opacity  = 0.78; (Find-El 'LogoMagTx').X  = 5
        (Find-El 'LogoBaseTx').X = -2
    } elseif ($phase -eq 55) {
        (Find-El 'LogoCyan').Opacity = 0.65; (Find-El 'LogoCyanTx').X = 4
        (Find-El 'LogoMag').Opacity  = 0.65; (Find-El 'LogoMagTx').X  = -4
        (Find-El 'LogoBaseTx').X = 2
    } elseif ($phase -eq 56) {
        (Find-El 'LogoCyan').Opacity = 0; (Find-El 'LogoMag').Opacity = 0; (Find-El 'LogoBaseTx').X = 0
    }
})
$animTimer.Start()

# ---- Live Health Poll Timer (every 3.5 seconds) ----
$pollTimer = New-Object Windows.Threading.DispatcherTimer
$pollTimer.Interval = [TimeSpan]::FromMilliseconds(3500)
$pollTimer.Add_Tick({ Update-LiveStatus })
$pollTimer.Start()

$window.Add_Closed({
    $animTimer.Stop()
    $pollTimer.Stop()
    try { $mutex.ReleaseMutex(); $mutex.Dispose() } catch { }
})

Select-HelperTab 0
Update-LiveStatus
Update-PcHealthChecks
[void](Add-ChatBubble 'KAFKA // VOICE STUDIO' "Type any sentence below and press Enter to test my voice live through Spoken Players, or click Play Greeting above." $false '#3EE6FF')
(Find-El 'SpeakInput').Focus() | Out-Null
[void]$window.ShowDialog()
