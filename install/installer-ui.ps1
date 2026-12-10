<#
.SYNOPSIS
  True Kafka TTS by TJX - Graphical Installer (WPF).
  Matches tutorial.html's Deep Storm Slate / Electric Magenta / Neon Cyan / Industrial Rust HUD,
  runs install.ps1 -Yes cleanly in the background with live 7-step progress and terminal telemetry,
  and finishes with an interactive launchpad.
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
$HeroPath = Join-Path $Assets 'kafka_hero.png'
$LogoPath = Join-Path $Assets 'tjx_logo.png'
$AvatarPath = Join-Path $Assets 'kafka_avatar.png'
$FontsDir = Join-Path $Assets 'fonts'
$FontUri = if (Test-Path -LiteralPath $FontsDir) { (New-Object Uri(($FontsDir.TrimEnd('\') + '\'))).AbsoluteUri } else { '' }
$DisplayFontSpec = if ($FontUri) { "$FontUri#Exo 2, Exo 2, Segoe UI" } else { 'Exo 2, Segoe UI' }
$MonoFontSpec    = if ($FontUri) { "$FontUri#JetBrains Mono, JetBrains Mono, Cascadia Code, Consolas" } else { 'JetBrains Mono, Cascadia Code, Consolas' }

# Pre-flight hardware telemetry (fast, read-only)
$gpus = @(Get-NvidiaGpus)
$gpuText = if ($gpus.Count -gt 0) {
    $f = @($gpus[0].Split(',') | ForEach-Object { $_.Trim() })
    $mib = 0.0
    if ($f.Count -ge 3 -and [double]::TryParse($f[2], [ref]$mib) -and $mib -gt 0) {
        "$($f[0]) ($([Math]::Round($mib / 1024, 1)) GB VRAM, driver $($f[1]))"
    } else { $gpus[0] }
} else { 'No NVIDIA GPU detected (requires RTX 20-series or newer)' }

$drive = [IO.Path]::GetPathRoot($InstallDir)
$freeGB = try { [Math]::Floor((New-Object IO.DriveInfo $drive).AvailableFreeSpace / 1GB) } catch { 0 }
$existingInstall = Test-Path (Join-Path $InstallDir 'server\kafka_server.py')
$existingVenv = Test-Path (Join-Path $InstallDir 'venv\Scripts\python.exe')
$hasOfflineKit = Test-Path (Join-Path $Kit 'wheels\torch-*.whl')
$savedPlayer = Get-RegValue $SettingsKey 'PlayerName'
if ($savedPlayer -and -not $PSBoundParameters.ContainsKey('PlayerName')) { $PlayerName = "$savedPlayer" }
$modeText = if ($existingInstall) { 'UPGRADE EXISTING INSTALL' } else { 'FRESH INSTALL' }
$sourceText = if ($hasOfflineKit) { 'ALL-IN-ONE OFFLINE KIT (NOTHING EXTRA DOWNLOADED)' } else { 'AUTO-SETUP (DOWNLOADS MODEL & RUNTIME AUTOMATICALLY IF NEEDED)' }

$xamlRaw = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="True Kafka TTS by TJX // Installer"
        Width="940" Height="765"
        WindowStartupLocation="CenterScreen"
        WindowStyle="None"
        AllowsTransparency="True"
        Background="Transparent"
        ResizeMode="NoResize"
        FontFamily="__MONO_FONT__">
  <Window.Resources>
    <FontFamily x:Key="DisplayFont">__DISPLAY_FONT__</FontFamily>
    <FontFamily x:Key="MonoFont">__MONO_FONT__</FontFamily>
    <Style x:Key="PrimaryBtn" TargetType="Button">
      <Setter Property="Background">
        <Setter.Value>
          <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
            <GradientStop Color="#EC45A6" Offset="0"/>
            <GradientStop Color="#C82E86" Offset="0.52"/>
            <GradientStop Color="#891D62" Offset="1"/>
          </LinearGradientBrush>
        </Setter.Value>
      </Setter>
      <Setter Property="Foreground" Value="#F2F5F9"/>
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="ExtraBold"/>
      <Setter Property="FontSize" Value="12.5"/>
      <Setter Property="Padding" Value="20,10"/>
      <Setter Property="BorderThickness" Value="1.2"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="BorderBrush">
        <Setter.Value>
          <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
            <GradientStop Color="#AA3EE6FF" Offset="0"/>
            <GradientStop Color="#AAFFFFFF" Offset="0.5"/>
            <GradientStop Color="#CCFF70C6" Offset="1"/>
          </LinearGradientBrush>
        </Setter.Value>
      </Setter>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="9" SnapsToDevicePixels="True">
              <Border.Effect>
                <DropShadowEffect Color="#C82E86" BlurRadius="18" ShadowDepth="0" Opacity="0.58"/>
              </Border.Effect>
              <Grid>
                <Border Height="1" VerticalAlignment="Top" Margin="8,1,8,0" Background="#66FFFFFF" CornerRadius="1" IsHitTestVisible="False"/>
                <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background">
                  <Setter.Value>
                    <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                      <GradientStop Color="#FF5CBE" Offset="0"/>
                      <GradientStop Color="#E2399A" Offset="0.55"/>
                      <GradientStop Color="#A82479" Offset="1"/>
                    </LinearGradientBrush>
                  </Setter.Value>
                </Setter>
                <Setter TargetName="bd" Property="BorderBrush" Value="#3EE6FF"/>
                <Setter TargetName="bd" Property="Effect">
                  <Setter.Value>
                    <DropShadowEffect Color="#3EE6FF" BlurRadius="22" ShadowDepth="0" Opacity="0.78"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="bd" Property="RenderTransform">
                  <Setter.Value>
                    <TranslateTransform Y="1"/>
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

    <Style x:Key="GhostBtn" TargetType="Button">
      <Setter Property="Background">
        <Setter.Value>
          <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
            <GradientStop Color="#2B3856" Offset="0"/>
            <GradientStop Color="#192236" Offset="1"/>
          </LinearGradientBrush>
        </Setter.Value>
      </Setter>
      <Setter Property="Foreground" Value="#3EE6FF"/>
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="FontSize" Value="11.5"/>
      <Setter Property="Padding" Value="15,9"/>
      <Setter Property="BorderBrush" Value="#663EE6FF"/>
      <Setter Property="BorderThickness" Value="1.1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="9" SnapsToDevicePixels="True">
              <Border.Effect>
                <DropShadowEffect Color="#3EE6FF" BlurRadius="10" ShadowDepth="0" Opacity="0.16"/>
              </Border.Effect>
              <Grid>
                <Border Height="1" VerticalAlignment="Top" Margin="8,1,8,0" Background="#30F2F5F9" CornerRadius="1" IsHitTestVisible="False"/>
                <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background">
                  <Setter.Value>
                    <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                      <GradientStop Color="#35466B" Offset="0"/>
                      <GradientStop Color="#212D47" Offset="1"/>
                    </LinearGradientBrush>
                  </Setter.Value>
                </Setter>
                <Setter TargetName="bd" Property="BorderBrush" Value="#3EE6FF"/>
                <Setter Property="Foreground" Value="#F2F5F9"/>
                <Setter TargetName="bd" Property="Effect">
                  <Setter.Value>
                    <DropShadowEffect Color="#3EE6FF" BlurRadius="18" ShadowDepth="0" Opacity="0.52"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="bd" Property="RenderTransform">
                  <Setter.Value>
                    <TranslateTransform Y="1"/>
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

    <Style x:Key="RustBtn" TargetType="Button">
      <Setter Property="Background">
        <Setter.Value>
          <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
            <GradientStop Color="#C2663F" Offset="0"/>
            <GradientStop Color="#8C4225" Offset="0.58"/>
            <GradientStop Color="#692F19" Offset="1"/>
          </LinearGradientBrush>
        </Setter.Value>
      </Setter>
      <Setter Property="Foreground" Value="#F2F5F9"/>
      <Setter Property="FontFamily" Value="{StaticResource DisplayFont}"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="FontSize" Value="11.5"/>
      <Setter Property="Padding" Value="16,9"/>
      <Setter Property="BorderBrush" Value="#99F4B99D"/>
      <Setter Property="BorderThickness" Value="1.1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="9" SnapsToDevicePixels="True">
              <Border.Effect>
                <DropShadowEffect Color="#C2663F" BlurRadius="12" ShadowDepth="0" Opacity="0.30"/>
              </Border.Effect>
              <Grid>
                <Border Height="1" VerticalAlignment="Top" Margin="8,1,8,0" Background="#55FFD8C2" CornerRadius="1" IsHitTestVisible="False"/>
                <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" Margin="{TemplateBinding Padding}"/>
              </Grid>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background">
                  <Setter.Value>
                    <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                      <GradientStop Color="#D9784E" Offset="0"/>
                      <GradientStop Color="#A85230" Offset="1"/>
                    </LinearGradientBrush>
                  </Setter.Value>
                </Setter>
                <Setter TargetName="bd" Property="BorderBrush" Value="#FFD8C2"/>
                <Setter TargetName="bd" Property="Effect">
                  <Setter.Value>
                    <DropShadowEffect Color="#C2663F" BlurRadius="18" ShadowDepth="0" Opacity="0.62"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
              <Trigger Property="IsPressed" Value="True">
                <Setter TargetName="bd" Property="RenderTransform">
                  <Setter.Value>
                    <TranslateTransform Y="1"/>
                  </Setter.Value>
                </Setter>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="WinCtrlBtn" TargetType="Button">
      <Setter Property="Background" Value="Transparent"/>
      <Setter Property="Foreground" Value="#9BA8C2"/>
      <Setter Property="FontSize" Value="13"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="Width" Value="32"/>
      <Setter Property="Height" Value="26"/>
      <Setter Property="BorderThickness" Value="0"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" CornerRadius="5">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#33C82E86"/>
                <Setter Property="Foreground" Value="#F2F5F9"/>
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="HudTextBox" TargetType="TextBox">
      <Setter Property="Background" Value="#121826"/>
      <Setter Property="Foreground" Value="#F2F5F9"/>
      <Setter Property="CaretBrush" Value="#3EE6FF"/>
      <Setter Property="BorderBrush" Value="#3A4A6B"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Padding" Value="9,6"/>
      <Setter Property="FontSize" Value="12"/>
    </Style>
  </Window.Resources>

  <!-- Outer frame with Storm Slate + Cyan/Magenta drop shadow -->
  <Border CornerRadius="16" Background="#141A28" BorderBrush="#443EE6FF" BorderThickness="1.2" Margin="10">
    <Border.Effect>
      <DropShadowEffect Color="#000000" BlurRadius="28" ShadowDepth="6" Opacity="0.72"/>
    </Border.Effect>

    <Grid>
      <Grid.RowDefinitions>
        <RowDefinition Height="315"/>
        <RowDefinition Height="*"/>
        <RowDefinition Height="50"/>
      </Grid.RowDefinitions>

      <!-- ==================== ROW 0: CINEMATIC HERO ==================== -->
      <Border Grid.Row="0" CornerRadius="15,15,0,0" ClipToBounds="True" Background="#121826">
        <Grid>
          <!-- Hero artwork aligned to TOP so 100% of Kafka's face, sunglasses, smirk & conduit pipe show cleanly -->
          <Image x:Name="HeroImage" Stretch="UniformToFill" HorizontalAlignment="Right" VerticalAlignment="Top"/>

          <!-- Storm Slate directional scrim (keeps left HUD legible while leaving Kafka crisp & bright) -->
          <Rectangle>
            <Rectangle.Fill>
              <LinearGradientBrush StartPoint="0,0.5" EndPoint="1,0.5">
                <GradientStop Color="#CC121826" Offset="0.0"/>
                <GradientStop Color="#77182033" Offset="0.44"/>
                <GradientStop Color="#141E2638" Offset="0.68"/>
                <GradientStop Color="#00121826" Offset="1.0"/>
              </LinearGradientBrush>
            </Rectangle.Fill>
          </Rectangle>
          <Rectangle>
            <Rectangle.Fill>
              <LinearGradientBrush StartPoint="0.5,0" EndPoint="0.5,1">
                <GradientStop Color="#660D121D" Offset="0.0"/>
                <GradientStop Color="#00121826" Offset="0.22"/>
                <GradientStop Color="#BB141A28" Offset="1.0"/>
              </LinearGradientBrush>
            </Rectangle.Fill>
          </Rectangle>

          <!-- Animated VHS tracking bar -->
          <Rectangle x:Name="VhsTrackBar" Height="22" VerticalAlignment="Top" IsHitTestVisible="False" Opacity="0.18">
            <Rectangle.Fill>
              <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                <GradientStop Color="#003EE6FF" Offset="0"/>
                <GradientStop Color="#AA3EE6FF" Offset="0.45"/>
                <GradientStop Color="#CCC82E86" Offset="0.55"/>
                <GradientStop Color="#00C82E86" Offset="1"/>
              </LinearGradientBrush>
            </Rectangle.Fill>
            <Rectangle.RenderTransform>
              <TranslateTransform x:Name="VhsTrackY" Y="-26"/>
            </Rectangle.RenderTransform>
          </Rectangle>

          <!-- Top draggable VHS OSD titlebar -->
          <Border x:Name="DragBar" VerticalAlignment="Top" Height="36" Background="#660D121D" Padding="16,0,10,0">
            <Grid>
              <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                <TextBlock Text="&#x25B6;" Foreground="#3EE6FF" FontSize="11" FontWeight="Bold" Margin="0,0,7,0"/>
                <TextBlock x:Name="OsdClock" Text="PLAY  SP // 24KHZ HI-FI  00:00:00" Foreground="#F2F5F9" FontSize="11" FontWeight="Bold"/>
                <Border Background="#389B5334" BorderBrush="#AA9B5334" BorderThickness="1" CornerRadius="4" Padding="7,1" Margin="14,0,0,0">
                  <TextBlock Text="CH-03 // SPOKEN PLAYERS" Foreground="#F4B99D" FontSize="10" FontWeight="Bold"/>
                </Border>
              </StackPanel>
              <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
                <Button x:Name="MinBtn" Content="&#x2014;" Style="{StaticResource WinCtrlBtn}" ToolTip="Minimize"/>
                <Button x:Name="CloseBtn" Content="&#x2715;" Style="{StaticResource WinCtrlBtn}" ToolTip="Close"/>
              </StackPanel>
            </Grid>
          </Border>

          <!-- HUD bracketed title card (mid-left) -->
          <Border HorizontalAlignment="Left" VerticalAlignment="Bottom" Margin="22,0,0,18"
                  Background="#AA141A28" BorderBrush="#443EE6FF" BorderThickness="1" CornerRadius="10" Padding="18,12">
            <StackPanel>
              <TextBlock Text="POWERED BY QWEN 1.7B TTS // CUSTOM RUST SAPI-5 BRIDGE" Foreground="#3EE6FF" FontSize="10" FontWeight="Bold"/>
              <TextBlock x:Name="HeroTitle" Text="TRUE KAFKA TTS" Foreground="#F2F5F9"
                         FontFamily="{StaticResource DisplayFont}" FontSize="30" FontWeight="ExtraBold" Margin="0,2,0,4"/>
              <Border Height="2" Margin="0,0,0,6">
                <Border.Background>
                  <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                    <GradientStop Color="#C82E86" Offset="0"/>
                    <GradientStop Color="#3EE6FF" Offset="0.7"/>
                    <GradientStop Color="#003EE6FF" Offset="1"/>
                  </LinearGradientBrush>
                </Border.Background>
              </Border>
              <TextBlock Text="WOW ADDON: SPOKEN PLAYERS CHAT TTS  &#x00B7;  PIPER CPU FALLBACK  &#x00B7;  PC-SIGNED" Foreground="#CBD5E7" FontSize="10.5"/>
            </StackPanel>
          </Border>

          <!-- Floating Animated Chromatic BY TJX Chrome Logo (matches tutorial.html) -->
          <StackPanel x:Name="TjxBadge" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Bottom"
                      Margin="0,0,22,14" Cursor="Hand" ToolTip="Open https://github.com/T-J-X/True-Kafka-TTS" Background="Transparent">
            <TextBlock Text="BY" Foreground="#F2F5F9" FontFamily="{StaticResource DisplayFont}" FontSize="12" FontWeight="ExtraBold"
                       VerticalAlignment="Center" Margin="0,0,8,0">
              <TextBlock.Effect><DropShadowEffect Color="#000000" BlurRadius="8" ShadowDepth="0" Opacity="0.95"/></TextBlock.Effect>
            </TextBlock>
            <Grid Width="168" Height="72">
              <Image x:Name="LogoCyan" Stretch="Uniform" Opacity="0" RenderOptions.BitmapScalingMode="HighQuality">
                <Image.RenderTransform><TranslateTransform x:Name="LogoCyanTx" X="-5" Y="-1"/></Image.RenderTransform>
              </Image>
              <Image x:Name="LogoMag" Stretch="Uniform" Opacity="0" RenderOptions.BitmapScalingMode="HighQuality">
                <Image.RenderTransform><TranslateTransform x:Name="LogoMagTx" X="5" Y="1"/></Image.RenderTransform>
              </Image>
              <Image x:Name="LogoBase" Stretch="Uniform" RenderOptions.BitmapScalingMode="HighQuality">
                <Image.Effect><DropShadowEffect Color="#3EE6FF" BlurRadius="18" ShadowDepth="0" Opacity="0.62"/></Image.Effect>
                <Image.RenderTransform><TranslateTransform x:Name="LogoBaseTx" X="0" Y="0"/></Image.RenderTransform>
              </Image>
            </Grid>
          </StackPanel>
        </Grid>
      </Border>

      <!-- ==================== ROW 1: DYNAMIC CONTENT BODY ==================== -->
      <Grid Grid.Row="1" Margin="20,16,20,10">

        <!-- VIEW 1: SETUP & OPTIONS -->
        <Grid x:Name="SetupPanel" Visibility="Visible">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>

          <!-- Hardware Telemetry Card -->
          <Border Grid.Row="0" Background="#1E2638" BorderBrush="#33415E" BorderThickness="1" CornerRadius="12" Padding="14,11" Margin="0,0,0,12">
            <Grid>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>
              <Border Width="54" Height="54" CornerRadius="27" BorderBrush="#3EE6FF" BorderThickness="2" Margin="0,0,14,0" ClipToBounds="True">
                <Image x:Name="AvatarImg" Stretch="UniformToFill"/>
              </Border>
              <StackPanel Grid.Column="1" VerticalAlignment="Center">
                <StackPanel Orientation="Horizontal">
                  <Border Background="#2EC82E86" BorderBrush="#C82E86" BorderThickness="1" CornerRadius="4" Padding="7,1" Margin="0,0,8,0">
                    <TextBlock x:Name="ModeBadge" Text="FRESH INSTALL" Foreground="#F2F5F9" FontSize="10" FontWeight="Bold"/>
                  </Border>
                  <TextBlock x:Name="GpuLabel" Text="NVIDIA GPU" Foreground="#3EE6FF" FontSize="12" FontWeight="Bold" VerticalAlignment="Center"/>
                </StackPanel>
                <TextBlock x:Name="SourceLabel" Text="" Foreground="#CBD5E7" FontSize="10.5" Margin="0,5,0,0" TextTrimming="CharacterEllipsis"/>
                <TextBlock x:Name="DiskLabel" Text="" Foreground="#9BA8C2" FontSize="10.5" Margin="0,2,0,0"/>
              </StackPanel>
            </Grid>
          </Border>

          <!-- Options Grid -->
          <Border Grid.Row="1" Background="#1A2233" BorderBrush="#2C3954" BorderThickness="1" CornerRadius="12" Padding="16,14">
            <Grid>
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="18"/>
                <ColumnDefinition Width="*"/>
              </Grid.ColumnDefinitions>

              <!-- Left: Personalize & Location -->
              <StackPanel Grid.Column="0">
                <TextBlock Text="PERSONALIZE YOUR SETUP" Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontSize="14" FontWeight="Bold" Margin="0,0,0,10"/>
                <TextBlock Text="YOUR NAME (HOW KAFKA GREETS YOU)" Foreground="#9BA8C2" FontSize="10" Margin="0,0,0,4"/>
                <TextBox x:Name="PlayerNameBox" Style="{StaticResource HudTextBox}" Margin="0,0,0,4"/>
                <TextBlock Text="Used in voice tests &amp; warmup alerts (e.g. 'Louis' is spoken as 'Louie')." Foreground="#9BA8C2" FontSize="9.5" Margin="0,0,0,12"/>

                <TextBlock Text="INSTALL FOLDER (CLICK BROWSE TO CHANGE)" Foreground="#9BA8C2" FontSize="10" Margin="0,0,0,4"/>
                <Grid Margin="0,0,0,10">
                  <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                  </Grid.ColumnDefinitions>
                  <TextBox x:Name="InstallDirBox" Grid.Column="0" Style="{StaticResource HudTextBox}" Margin="0,0,8,0"/>
                  <Button x:Name="BrowseDirBtn" Grid.Column="1" Content="BROWSE..." Style="{StaticResource GhostBtn}" Padding="12,6" FontSize="10.5"/>
                </Grid>
              </StackPanel>

              <!-- Right: Startup & Plain-English Summary -->
              <StackPanel Grid.Column="2">
                <TextBlock Text="STARTUP &amp; WHAT'S INCLUDED" Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontSize="14" FontWeight="Bold" Margin="0,0,0,10"/>

                <CheckBox x:Name="ChkTasks" IsChecked="True" Foreground="#F2F5F9" FontSize="11.5" Margin="0,2,0,12">
                  <TextBlock Text="Start automatically when Windows boots (recommended)" TextWrapping="Wrap"/>
                </CheckBox>

                <Border Background="#253047" BorderBrush="#33415E" BorderThickness="1" CornerRadius="8" Padding="12,10">
                  <StackPanel>
                    <TextBlock Foreground="#F2F5F9" FontSize="10.5" TextWrapping="Wrap" Margin="0,0,0,6"
                               Text="&#x2022; True Kafka Voice: fast neural voice on your NVIDIA card, with an instant CPU backup while it warms up."/>
                    <TextBlock Foreground="#CBD5E7" FontSize="10.5" TextWrapping="Wrap" Margin="0,0,0,6"
                               Text="&#x2022; WoW Ready: installs &amp; signs 'Spoken Players Kafka' so World of Warcraft and Spoken Players work right away."/>
                    <TextBlock Foreground="#F4B99D" FontSize="10.5" TextWrapping="Wrap"
                               Text="&#x2022; Avatar Tray Icon: Red = offline, Amber = Piper backup, Green/Blue/Purple = full Kafka ready."/>
                  </StackPanel>
                </Border>
              </StackPanel>
            </Grid>
          </Border>

          <!-- Action Buttons -->
          <Grid Grid.Row="2" Margin="0,12,0,0">
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Left">
              <Button x:Name="InstallBtn" Content="&#x25B6;  INSTALL TRUE KAFKA TTS" Style="{StaticResource PrimaryBtn}" Margin="0,0,10,0"/>
              <Button x:Name="GuidePreviewBtn" Content="&#x25C8;  OPEN SETUP GUIDE" Style="{StaticResource GhostBtn}" Margin="0,0,10,0"/>
              <Button x:Name="HelperPreviewBtn" Content="PREVIEW TRAY HELPER" Style="{StaticResource GhostBtn}"/>
            </StackPanel>
            <Button x:Name="CancelBtn" Content="CANCEL" Style="{StaticResource RustBtn}" HorizontalAlignment="Right"/>
          </Grid>
        </Grid>

        <!-- VIEW 2: LIVE INSTALLATION PROGRESS -->
        <Grid x:Name="ProgressPanel" Visibility="Collapsed">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>

          <!-- Active step + gradient bar -->
          <Border Grid.Row="0" Background="#1E2638" BorderBrush="#3EE6FF" BorderThickness="1" CornerRadius="12" Padding="16,12" Margin="0,0,0,10">
            <StackPanel>
              <Grid>
                <TextBlock x:Name="StepTitle" Text="INITIALIZING TRUE KAFKA TTS INSTALLER..." Foreground="#F2F5F9"
                           FontFamily="{StaticResource DisplayFont}" FontSize="15.5" FontWeight="ExtraBold"/>
                <TextBlock x:Name="StepPct" Text="0%" Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontSize="16" FontWeight="ExtraBold" HorizontalAlignment="Right"/>
              </Grid>
              <Border Height="12" Background="#121826" CornerRadius="6" Margin="0,9,0,4" ClipToBounds="True">
                <Border x:Name="ProgressFill" HorizontalAlignment="Left" Width="20" CornerRadius="6">
                  <Border.Background>
                    <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                      <GradientStop Color="#C82E86" Offset="0"/>
                      <GradientStop Color="#3EE6FF" Offset="1"/>
                    </LinearGradientBrush>
                  </Border.Background>
                </Border>
              </Border>
              <TextBlock x:Name="StepSub" Text="Hands-free installation running... please keep this window open." Foreground="#9BA8C2" FontSize="10.5"/>
            </StackPanel>
          </Border>

          <!-- 7-Step compact status chips (Exo 2 ExtraBold index numerals) -->
          <UniformGrid Grid.Row="1" Columns="7" Margin="0,0,0,10">
            <Border x:Name="Chip1" Background="#1E2638" BorderBrush="#33415E" BorderThickness="1" CornerRadius="6" Padding="6,5" Margin="0,0,4,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="01 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10.5"/><TextBlock x:Name="Chip1T" Text="CHECK" Foreground="#9BA8C2" FontSize="9.5" VerticalAlignment="Center"/></StackPanel></Border>
            <Border x:Name="Chip2" Background="#1E2638" BorderBrush="#33415E" BorderThickness="1" CornerRadius="6" Padding="6,5" Margin="2,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="02 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10.5"/><TextBlock x:Name="Chip2T" Text="SIGN" Foreground="#9BA8C2" FontSize="9.5" VerticalAlignment="Center"/></StackPanel></Border>
            <Border x:Name="Chip3" Background="#1E2638" BorderBrush="#33415E" BorderThickness="1" CornerRadius="6" Padding="6,5" Margin="2,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="03 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10.5"/><TextBlock x:Name="Chip3T" Text="PYTHON" Foreground="#9BA8C2" FontSize="9.5" VerticalAlignment="Center"/></StackPanel></Border>
            <Border x:Name="Chip4" Background="#1E2638" BorderBrush="#33415E" BorderThickness="1" CornerRadius="6" Padding="6,5" Margin="2,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="04 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10.5"/><TextBlock x:Name="Chip4T" Text="SERVER" Foreground="#9BA8C2" FontSize="9.5" VerticalAlignment="Center"/></StackPanel></Border>
            <Border x:Name="Chip5" Background="#1E2638" BorderBrush="#33415E" BorderThickness="1" CornerRadius="6" Padding="6,5" Margin="2,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="05 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10.5"/><TextBlock x:Name="Chip5T" Text="SAPI-5" Foreground="#9BA8C2" FontSize="9.5" VerticalAlignment="Center"/></StackPanel></Border>
            <Border x:Name="Chip6" Background="#1E2638" BorderBrush="#33415E" BorderThickness="1" CornerRadius="6" Padding="6,5" Margin="2,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="06 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10.5"/><TextBlock x:Name="Chip6T" Text="TRAY" Foreground="#9BA8C2" FontSize="9.5" VerticalAlignment="Center"/></StackPanel></Border>
            <Border x:Name="Chip7" Background="#1E2638" BorderBrush="#33415E" BorderThickness="1" CornerRadius="6" Padding="6,5" Margin="4,0,0,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="07 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10.5"/><TextBlock x:Name="Chip7T" Text="TEST" Foreground="#9BA8C2" FontSize="9.5" VerticalAlignment="Center"/></StackPanel></Border>
          </UniformGrid>

          <!-- Live VHS terminal log feed -->
          <Border Grid.Row="2" Background="#0D121D" BorderBrush="#2C3954" BorderThickness="1" CornerRadius="10" Padding="8">
            <TextBox x:Name="LogBox" Background="Transparent" Foreground="#D7E2F4" BorderThickness="0"
                     IsReadOnly="True" TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" FontSize="11"/>
          </Border>

          <!-- Post-install action dock (enabled once finished) -->
          <Grid x:Name="DoneDock" Grid.Row="3" Margin="0,12,0,0" Visibility="Collapsed">
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Left">
              <Button x:Name="DoneGuideBtn" Content="OPEN SETUP GUIDE" Style="{StaticResource PrimaryBtn}" Margin="0,0,8,0"/>
              <Button x:Name="DoneHelperBtn" Content="OPEN TRAY HELPER" Style="{StaticResource GhostBtn}" Margin="0,0,8,0"/>
              <Button x:Name="DoneTestBtn" Content="TEST VOICE" Style="{StaticResource GhostBtn}" Margin="0,0,8,0"/>
              <Button x:Name="DoneSimBtn" Content="SIMULATE WOW" Style="{StaticResource GhostBtn}"/>
            </StackPanel>
            <Button x:Name="DoneCloseBtn" Content="FINISH" Style="{StaticResource RustBtn}" HorizontalAlignment="Right"/>
          </Grid>
        </Grid>

      </Grid>

      <!-- ==================== ROW 2: FOOTER BAR ==================== -->
      <Border Grid.Row="2" Background="#0F1420" BorderBrush="#263149" BorderThickness="0,1,0,0" CornerRadius="0,0,15,15" Padding="20,0">
        <Grid>
          <TextBlock Text="TRUE KAFKA TTS // BY TJX // QWEN3-TTS 1.7B + PIPER CPU FALLBACK" Foreground="#9BA8C2" FontSize="10.5" VerticalAlignment="Center"/>
          <TextBlock x:Name="FooterGh" Text="https://github.com/T-J-X/True-Kafka-TTS" Foreground="#3EE6FF" FontSize="10.5"
                     HorizontalAlignment="Right" VerticalAlignment="Center" Cursor="Hand" TextDecorations="Underline"/>
        </Grid>
      </Border>
    </Grid>
  </Border>
</Window>
'@
[xml]$xaml = $xamlRaw.Replace('__DISPLAY_FONT__', $DisplayFontSpec).Replace('__MONO_FONT__', $MonoFontSpec)
$reader = New-Object System.Xml.XmlNodeReader $xaml
$window = [Windows.Markup.XamlReader]::Load($reader)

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
if ($heroBmp) { (Find-El 'HeroImage').Source = $heroBmp }
$avBmp = Load-Bitmap $AvatarPath
if ($avBmp) { (Find-El 'AvatarImg').Source = $avBmp }
$icoBmp = Load-Bitmap (Join-Path $Assets 'kafka_app.ico')
if (-not $icoBmp) { $icoBmp = Load-Bitmap (Join-Path $Assets 'kafka_ring_green.png') }
if ($icoBmp) { $window.Icon = $icoBmp }
$logoBmp = Load-Bitmap $LogoPath
$logoCyanBmp = Load-Bitmap (Join-Path $Assets 'tjx_logo_cyan.png')
$logoMagBmp  = Load-Bitmap (Join-Path $Assets 'tjx_logo_mag.png')
if ($logoBmp) {
    (Find-El 'LogoBase').Source = $logoBmp
    (Find-El 'LogoCyan').Source = if ($logoCyanBmp) { $logoCyanBmp } else { $logoBmp }
    (Find-El 'LogoMag').Source  = if ($logoMagBmp)  { $logoMagBmp }  else { $logoBmp }
}

# Populate telemetry & defaults
(Find-El 'ModeBadge').Text = $modeText
(Find-El 'GpuLabel').Text = $gpuText
(Find-El 'SourceLabel').Text = $sourceText
(Find-El 'DiskLabel').Text = "DISK $drive : $freeGB GB FREE  //  TARGET USER: $(Get-PlayingUser)"
(Find-El 'PlayerNameBox').Text = $PlayerName
(Find-El 'InstallDirBox').Text = $InstallDir

# Dragging & window controls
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
    (Find-El 'ModeBadge').Text = if ($ex) { 'UPGRADE EXISTING INSTALL' } else { 'FRESH INSTALL' }
    (Find-El 'DiskLabel').Text = "DISK $drv : $gb GB FREE  //  TARGET USER: $(Get-PlayingUser)"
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

# ---- Live VHS animations (clock, tracking sweep, TJX logo glitch burst) ----
$startUtc = Get-Date
$script:tickCount = 0
$script:trackY = -26.0
$timer = New-Object Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(75)
$timer.Add_Tick({
    $script:tickCount++
    # Tracking bar sweep
    $script:trackY += 3.5
    if ($script:trackY -gt 340) { $script:trackY = -120 }
    (Find-El 'VhsTrackY').Y = $script:trackY

    # Tape counter every ~1s
    if ($script:tickCount % 13 -eq 0) {
        $el = (Get-Date) - $startUtc
        (Find-El 'OsdClock').Text = ('PLAY  SP // 24KHZ HI-FI  {0:00}:{1:00}:{2:00}' -f [int]$el.TotalHours, $el.Minutes, $el.Seconds)
    }

    # Periodic VHS RGB-split glitch burst on TJX chrome logo + title
    $phase = $script:tickCount % 52
    if ($phase -eq 46) {
        (Find-El 'LogoCyan').Opacity = 0.78; (Find-El 'LogoCyanTx').X = -6
        (Find-El 'LogoMag').Opacity  = 0.78; (Find-El 'LogoMagTx').X  = 6
        (Find-El 'LogoBaseTx').X = -2
        (Find-El 'HeroTitle').Text = 'T#U3 K@FK^ TTS'
    } elseif ($phase -eq 47) {
        (Find-El 'LogoCyan').Opacity = 0.65; (Find-El 'LogoCyanTx').X = 5
        (Find-El 'LogoMag').Opacity  = 0.65; (Find-El 'LogoMagTx').X  = -5
        (Find-El 'LogoBaseTx').X = 2
        (Find-El 'HeroTitle').Text = 'TR_E KAFK# T7S'
    } elseif ($phase -eq 48) {
        (Find-El 'LogoCyan').Opacity = 0; (Find-El 'LogoMag').Opacity = 0; (Find-El 'LogoBaseTx').X = 0
        (Find-El 'HeroTitle').Text = 'TRUE KAFKA TTS'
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
            if ($clean -match 'PLAY\s+0?(\d)/0?7') {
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
    (Find-El 'ProgressFill').Width = [Math]::Max(20, [int](840 * $pct / 100.0))
    for ($i = 1; $i -le 7; $i++) {
        $chip = Find-El "Chip$i"
        $txt  = Find-El "Chip${i}T"
        if ($i -lt $step) {
            $chip.Background = '#2432E67C'; $chip.BorderBrush = '#32E67C'; $txt.Foreground = '#32E67C'
        } elseif ($i -eq $step) {
            $chip.Background = '#44C82E86'; $chip.BorderBrush = '#3EE6FF'; $txt.Foreground = '#F2F5F9'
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
            (Find-El 'Chip7').Background = '#2432E67C'; (Find-El 'Chip7').BorderBrush = '#32E67C'; (Find-El 'Chip7T').Foreground = '#32E67C'
            (Find-El 'StepTitle').Text = 'INSTALLATION COMPLETE // TRUE KAFKA TTS READY'
            (Find-El 'StepTitle').Foreground = '#32E67C'
            (Find-El 'StepPct').Text = '100%'
            (Find-El 'ProgressFill').Width = 840
            (Find-El 'StepSub').Text = "Restart WoW, type /sp, and select '$($script:finalVoice)'. Kafka's avatar tray icon is live by your clock."
        } else {
            (Find-El 'StepTitle').Text = "INSTALL STOPPED (EXIT CODE $code) // SEE LOG BELOW"
            (Find-El 'StepTitle').Foreground = '#FF4265'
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

[void]$window.ShowDialog()
if (-not $PreviewOnly -and -not $script:installSucceeded) { exit 1 }
