<#
.SYNOPSIS
  True Kafka TTS by TJX - Live Status & Voice Helper (WPF).
  Matches installer-ui.ps1 and tutorial.html with Deep Storm Slate, Electric Magenta,
  Neon Cyan, Industrial Rust, and HUD White styling, live 3D metallic ring status on
  Kafka's avatar (Red = offline, Amber = Piper backup, Green/Blue/Purple = full Qwen),
  personalized status greeting, instant voice playground, and WoW Spoken Players setup.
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

# Single-instance mutex so clicking the tray icon repeatedly focuses cleanly instead of stacking windows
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
$DisplayFontSpec = if ($FontUri) { "$FontUri#Exo 2, Exo 2, Segoe UI" } else { 'Exo 2, Segoe UI' }
$MonoFontSpec    = if ($FontUri) { "$FontUri#JetBrains Mono, JetBrains Mono, Cascadia Code, Consolas" } else { 'JetBrains Mono, Cascadia Code, Consolas' }
$LogDir = Join-Path $env:LOCALAPPDATA 'KafkaTTS'

# Read saved settings from registry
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
        Title="True Kafka TTS by TJX // Helper"
        Width="880" Height="790"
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
      <Setter Property="FontSize" Value="12"/>
      <Setter Property="Padding" Value="18,9"/>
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
                <DropShadowEffect Color="#C82E86" BlurRadius="16" ShadowDepth="0" Opacity="0.56"/>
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
                    <DropShadowEffect Color="#3EE6FF" BlurRadius="20" ShadowDepth="0" Opacity="0.76"/>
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
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="Padding" Value="14,8"/>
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

    <Style x:Key="ChipBtn" TargetType="Button">
      <Setter Property="Background" Value="#1E2638"/>
      <Setter Property="Foreground" Value="#CBD5E7"/>
      <Setter Property="FontSize" Value="10"/>
      <Setter Property="Padding" Value="10,5"/>
      <Setter Property="BorderBrush" Value="#3A4A6B"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="6" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#2B3752"/>
                <Setter TargetName="bd" Property="BorderBrush" Value="#3EE6FF"/>
                <Setter Property="Foreground" Value="#F2F5F9"/>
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
      <Setter Property="FontSize" Value="11"/>
      <Setter Property="Padding" Value="14,8"/>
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

    <Style x:Key="TabBtn" TargetType="Button">
      <Setter Property="Background" Value="#1A2233"/>
      <Setter Property="Foreground" Value="#9BA8C2"/>
      <Setter Property="FontWeight" Value="Bold"/>
      <Setter Property="FontSize" Value="10.5"/>
      <Setter Property="Padding" Value="14,7"/>
      <Setter Property="BorderBrush" Value="#2C3954"/>
      <Setter Property="BorderThickness" Value="1"/>
      <Setter Property="Cursor" Value="Hand"/>
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}"
                    BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="7" Padding="{TemplateBinding Padding}">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="BorderBrush" Value="#3EE6FF"/>
                <Setter Property="Foreground" Value="#F2F5F9"/>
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
      <Setter Property="Padding" Value="10,7"/>
      <Setter Property="FontSize" Value="11.5"/>
    </Style>
  </Window.Resources>

  <!-- Outer rounded Storm Slate frame with deep drop shadow -->
  <Border CornerRadius="16" Background="#141A28" BorderBrush="#443EE6FF" BorderThickness="1.2" Margin="10">
    <Border.Effect>
      <DropShadowEffect Color="#000000" BlurRadius="28" ShadowDepth="6" Opacity="0.72"/>
    </Border.Effect>

    <Grid>
      <Grid.RowDefinitions>
        <RowDefinition Height="240"/>
        <RowDefinition Height="*"/>
        <RowDefinition Height="46"/>
      </Grid.RowDefinitions>

      <!-- ==================== ROW 0: CINEMATIC HERO BANNER ==================== -->
      <Border Grid.Row="0" CornerRadius="15,15,0,0" ClipToBounds="True" Background="#121826">
        <Grid>
          <Image x:Name="HeroImage" Stretch="UniformToFill" HorizontalAlignment="Right" VerticalAlignment="Top"/>

          <!-- Directional Storm Slate scrim -->
          <Rectangle>
            <Rectangle.Fill>
              <LinearGradientBrush StartPoint="0,0.5" EndPoint="1,0.5">
                <GradientStop Color="#D6121826" Offset="0.0"/>
                <GradientStop Color="#88182033" Offset="0.45"/>
                <GradientStop Color="#141E2638" Offset="0.70"/>
                <GradientStop Color="#00121826" Offset="1.0"/>
              </LinearGradientBrush>
            </Rectangle.Fill>
          </Rectangle>
          <Rectangle>
            <Rectangle.Fill>
              <LinearGradientBrush StartPoint="0.5,0" EndPoint="0.5,1">
                <GradientStop Color="#660D121D" Offset="0.0"/>
                <GradientStop Color="#00121826" Offset="0.25"/>
                <GradientStop Color="#CC141A28" Offset="1.0"/>
              </LinearGradientBrush>
            </Rectangle.Fill>
          </Rectangle>

          <!-- Subtle sweeping tracking bar -->
          <Rectangle x:Name="TrackBar" Height="18" VerticalAlignment="Top" IsHitTestVisible="False" Opacity="0.16">
            <Rectangle.Fill>
              <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                <GradientStop Color="#003EE6FF" Offset="0"/>
                <GradientStop Color="#AA3EE6FF" Offset="0.45"/>
                <GradientStop Color="#CCC82E86" Offset="0.55"/>
                <GradientStop Color="#00C82E86" Offset="1"/>
              </LinearGradientBrush>
            </Rectangle.Fill>
            <Rectangle.RenderTransform>
              <TranslateTransform x:Name="TrackY" Y="-24"/>
            </Rectangle.RenderTransform>
          </Rectangle>

          <!-- Draggable Top OSD Titlebar -->
          <Border x:Name="DragBar" VerticalAlignment="Top" Height="34" Background="#660D121D" Padding="16,0,10,0">
            <Grid>
              <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                <TextBlock Text="&#x25B6;" Foreground="#3EE6FF" FontSize="11" FontWeight="Bold" Margin="0,0,7,0"/>
                <TextBlock x:Name="OsdClock" Text="PLAY  SP // 24KHZ HI-FI  00:00:00" Foreground="#F2F5F9" FontSize="10.5" FontWeight="Bold"/>
                <Border Background="#389B5334" BorderBrush="#AA9B5334" BorderThickness="1" CornerRadius="4" Padding="7,1" Margin="14,0,0,0">
                  <TextBlock Text="CH-03 // SPOKEN PLAYERS" Foreground="#F4B99D" FontSize="9.5" FontWeight="Bold"/>
                </Border>
              </StackPanel>
              <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
                <Button x:Name="MinBtn" Content="&#x2014;" Style="{StaticResource WinCtrlBtn}" ToolTip="Minimize"/>
                <Button x:Name="CloseBtn" Content="&#x2715;" Style="{StaticResource WinCtrlBtn}" ToolTip="Close"/>
              </StackPanel>
            </Grid>
          </Border>

          <!-- Bottom-left HUD Title Card -->
          <Border HorizontalAlignment="Left" VerticalAlignment="Bottom" Margin="20,0,0,16"
                  Background="#AA141A28" BorderBrush="#443EE6FF" BorderThickness="1" CornerRadius="10" Padding="16,10">
            <StackPanel>
              <TextBlock Text="LIVE STATUS &amp; VOICE HELPER // RUST SAPI-5 BRIDGE" Foreground="#3EE6FF" FontSize="9.5" FontWeight="Bold"/>
              <TextBlock x:Name="HeroTitle" Text="TRUE KAFKA TTS" Foreground="#F2F5F9"
                         FontFamily="{StaticResource DisplayFont}" FontSize="26" FontWeight="ExtraBold" Margin="0,1,0,3"/>
              <Border Height="2" Margin="0,0,0,5">
                <Border.Background>
                  <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                    <GradientStop Color="#C82E86" Offset="0"/>
                    <GradientStop Color="#3EE6FF" Offset="0.7"/>
                    <GradientStop Color="#003EE6FF" Offset="1"/>
                  </LinearGradientBrush>
                </Border.Background>
              </Border>
              <TextBlock Text="QWEN3-TTS 1.7B GPU  &#x00B7;  PIPER CPU BACKUP  &#x00B7;  SPOKEN PLAYERS READY" Foreground="#CBD5E7" FontSize="10"/>
            </StackPanel>
          </Border>

          <!-- Floating Animated Chromatic BY TJX Chrome Logo (matches tutorial.html) -->
          <StackPanel x:Name="TjxBadge" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Bottom"
                      Margin="0,0,20,12" Cursor="Hand" ToolTip="Open https://github.com/T-J-X/True-Kafka-TTS" Background="Transparent">
            <TextBlock Text="BY" Foreground="#F2F5F9" FontFamily="{StaticResource DisplayFont}" FontSize="11.5" FontWeight="ExtraBold"
                       VerticalAlignment="Center" Margin="0,0,7,0">
              <TextBlock.Effect><DropShadowEffect Color="#000000" BlurRadius="8" ShadowDepth="0" Opacity="0.95"/></TextBlock.Effect>
            </TextBlock>
            <Grid Width="154" Height="66">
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

      <!-- ==================== ROW 1: LIVE STATUS + TABS + DOCK ==================== -->
      <Grid Grid.Row="1" Margin="18,14,18,10">
        <Grid.RowDefinitions>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="Auto"/>
          <RowDefinition Height="*"/>
          <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <!-- LIVE AVATAR & STATUS HERO CARD -->
        <Border x:Name="StatusCard" Grid.Row="0" Background="#1E2638" BorderBrush="#33415E" BorderThickness="1" CornerRadius="12" Padding="14,12" Margin="0,0,0,12">
          <Grid>
            <Grid.ColumnDefinitions>
              <ColumnDefinition Width="Auto"/>
              <ColumnDefinition Width="*"/>
              <ColumnDefinition Width="Auto"/>
            </Grid.ColumnDefinitions>

            <!-- 96x96 Kafka Avatar with 3D metallic status ring & matching outer glow -->
            <Grid Grid.Column="0" Width="96" Height="96" Margin="0,0,16,0" VerticalAlignment="Center">
              <Image x:Name="AvatarImg" Width="94" Height="94" Stretch="Uniform">
                <Image.Effect>
                  <DropShadowEffect x:Name="AvatarGlow" Color="#3EE6FF" BlurRadius="18" ShadowDepth="0" Opacity="0.72"/>
                </Image.Effect>
              </Image>
            </Grid>

            <!-- Status Headline + Personalized Greeting + Live Telemetry -->
            <StackPanel Grid.Column="1" VerticalAlignment="Center">
              <StackPanel Orientation="Horizontal" Margin="0,0,0,6">
                <Border x:Name="StatePill" Background="#243EE6FF" BorderBrush="#3EE6FF" BorderThickness="1" CornerRadius="5" Padding="8,2" Margin="0,0,10,0">
                  <TextBlock x:Name="StatePillText" Text="CHECKING SERVER..." Foreground="#3EE6FF" FontSize="10" FontWeight="Bold"/>
                </Border>
                <TextBlock x:Name="EngineDetailText" Text="Connecting to 127.0.0.1:41729..." Foreground="#CBD5E7" FontSize="10.5" VerticalAlignment="Center"/>
              </StackPanel>

              <Border x:Name="QuoteBox" Background="#141A28" BorderBrush="#3EE6FF" BorderThickness="3,0,0,0" CornerRadius="4" Padding="10,7" Margin="0,0,0,7">
                <TextBlock x:Name="GreetingText" Text="Checking Kafka TTS status..." Foreground="#F2F5F9" FontSize="11.5" TextWrapping="Wrap"/>
              </Border>

              <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                <TextBlock x:Name="MetaLast" Text="Last spoken: none yet" Foreground="#9BA8C2" FontSize="9.5" VerticalAlignment="Center" Margin="0,0,14,0"/>
                <TextBlock x:Name="MetaWow" Text="WoW: waiting for game" Foreground="#9BA8C2" FontSize="9.5" VerticalAlignment="Center" Margin="0,0,14,0"/>
                <TextBlock Text="NAME:" Foreground="#3EE6FF" FontSize="9.5" FontWeight="Bold" VerticalAlignment="Center" Margin="0,0,5,0"/>
                <TextBox x:Name="PlayerEditBox" Width="96" Background="#121826" Foreground="#F2F5F9" CaretBrush="#3EE6FF"
                         BorderBrush="#3A4A6B" BorderThickness="1" Padding="6,2" FontSize="9.5" VerticalAlignment="Center" Margin="0,0,5,0"
                         ToolTip="Edit your name and press Enter (e.g. Louis is spoken as Louie)"/>
                <Button x:Name="SaveNameBtn" Content="SAVE" Style="{StaticResource ChipBtn}" Padding="7,2" FontSize="9"/>
              </StackPanel>
            </StackPanel>

            <!-- Compact 3-Ring Legend -->
            <Border Grid.Column="2" Background="#141A28" BorderBrush="#2C3954" BorderThickness="1" CornerRadius="8" Padding="10,8" Margin="14,0,0,0" VerticalAlignment="Center">
              <StackPanel>
                <TextBlock Text="RING KEY" Foreground="#9BA8C2" FontSize="8.5" FontWeight="Bold" Margin="0,0,0,5"/>
                <StackPanel Orientation="Horizontal" Margin="0,0,0,4">
                  <Ellipse Width="9" Height="9" Margin="0,0,6,0">
                    <Ellipse.Fill>
                      <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                        <GradientStop Color="#32E67C" Offset="0"/>
                        <GradientStop Color="#3EE6FF" Offset="0.5"/>
                        <GradientStop Color="#BA42F5" Offset="1"/>
                      </LinearGradientBrush>
                    </Ellipse.Fill>
                  </Ellipse>
                  <TextBlock Text="Full Qwen" Foreground="#F2F5F9" FontSize="9.5"/>
                </StackPanel>
                <StackPanel Orientation="Horizontal" Margin="0,0,0,4">
                  <Ellipse Width="9" Height="9" Fill="#F5B726" Margin="0,0,6,0"/>
                  <TextBlock Text="Piper CPU" Foreground="#F2F5F9" FontSize="9.5"/>
                </StackPanel>
                <StackPanel Orientation="Horizontal">
                  <Ellipse Width="9" Height="9" Fill="#FF4265" Margin="0,0,6,0"/>
                  <TextBlock Text="Offline" Foreground="#F2F5F9" FontSize="9.5"/>
                </StackPanel>
              </StackPanel>
            </Border>
          </Grid>
        </Border>

        <!-- TAB SWITCHER ROW (Exo 2 ExtraBold geometric index pills) -->
        <Grid Grid.Row="1" Margin="0,0,0,10">
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Left">
            <Button x:Name="TabVoiceBtn" Style="{StaticResource TabBtn}" Margin="0,0,8,0">
              <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                <Border Background="#263EE6FF" BorderBrush="#663EE6FF" BorderThickness="1" CornerRadius="4" Padding="5,1" Margin="0,0,7,0">
                  <TextBlock Text="01" Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10.5"/>
                </Border>
                <TextBlock Text="VOICE CHAT &amp; TEST" VerticalAlignment="Center"/>
              </StackPanel>
            </Button>
            <Button x:Name="TabWowBtn" Style="{StaticResource TabBtn}" Margin="0,0,8,0">
              <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                <Border Background="#263EE6FF" BorderBrush="#663EE6FF" BorderThickness="1" CornerRadius="4" Padding="5,1" Margin="0,0,7,0">
                  <TextBlock Text="02" Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10.5"/>
                </Border>
                <TextBlock Text="WOW SETUP" VerticalAlignment="Center"/>
              </StackPanel>
            </Button>
            <Button x:Name="TabToolsBtn" Style="{StaticResource TabBtn}">
              <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                <Border Background="#263EE6FF" BorderBrush="#663EE6FF" BorderThickness="1" CornerRadius="4" Padding="5,1" Margin="0,0,7,0">
                  <TextBlock Text="03" Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10.5"/>
                </Border>
                <TextBlock Text="HOW IT WORKS &amp; TOOLS" VerticalAlignment="Center"/>
              </StackPanel>
            </Button>
          </StackPanel>
          <Button x:Name="RefreshBtn" Content="&#x21BB; REFRESH" Style="{StaticResource ChipBtn}" HorizontalAlignment="Right"/>
        </Grid>

        <!-- TAB CONTENT DECK -->
        <Border Grid.Row="2" Background="#1A2233" BorderBrush="#2C3954" BorderThickness="1" CornerRadius="12" Padding="16,14">
          <Grid>
            <!-- TAB 1: INTERACTIVE VOICE CHATBOX -->
            <Grid x:Name="PanelVoice" Visibility="Visible">
              <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
              </Grid.RowDefinitions>

              <!-- Chatbox Header -->
              <Grid Grid.Row="0" Margin="0,0,0,8">
                <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                  <TextBlock Text="KAFKA VOICE CHATBOX" Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontSize="13.5" FontWeight="ExtraBold"/>
                  <TextBlock Text="  //  TYPE ANY SENTENCE AND PRESS ENTER" Foreground="#9BA8C2" FontSize="9.5" VerticalAlignment="Center"/>
                </StackPanel>
                <TextBlock x:Name="SpeakFeedback" Text="Ready to speak through Spoken Players Kafka" Foreground="#9BA8C2" FontSize="9.5" HorizontalAlignment="Right" VerticalAlignment="Center"/>
              </Grid>

              <!-- Scrollable Live Chat Feed -->
              <Border Grid.Row="1" Background="#0E1420" BorderBrush="#2C3954" BorderThickness="1" CornerRadius="10" Padding="10,8" Margin="0,0,0,8">
                <ScrollViewer x:Name="ChatScroll" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                  <StackPanel x:Name="ChatList"/>
                </ScrollViewer>
              </Border>

              <!-- Quick Preset Chips -->
              <Grid Grid.Row="2" Margin="0,0,0,8">
                <StackPanel Orientation="Horizontal" HorizontalAlignment="Left">
                  <TextBlock Text="QUICK TEST:" Foreground="#9BA8C2" FontSize="9.5" VerticalAlignment="Center" Margin="0,0,8,0"/>
                  <Button x:Name="PresetStatusBtn" Content="Status Line" Style="{StaticResource ChipBtn}" Margin="0,0,6,0"/>
                  <Button x:Name="PresetRaidBtn" Content="Raid Callout" Style="{StaticResource ChipBtn}" Margin="0,0,6,0"/>
                  <Button x:Name="PresetItemBtn" Content="Thunderfury" Style="{StaticResource ChipBtn}" Margin="0,0,6,0"/>
                  <Button x:Name="PresetPullBtn" Content="Pull Timer" Style="{StaticResource ChipBtn}"/>
                </StackPanel>
                <Button x:Name="ClearChatBtn" Content="CLEAR CHAT" Style="{StaticResource ChipBtn}" HorizontalAlignment="Right"/>
              </Grid>

              <!-- Chat Input Composer -->
              <Grid Grid.Row="3">
                <Grid.ColumnDefinitions>
                  <ColumnDefinition Width="*"/>
                  <ColumnDefinition Width="Auto"/>
                  <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <TextBox x:Name="SpeakInput" Grid.Column="0" Style="{StaticResource HudTextBox}" Margin="0,0,8,0"
                         Text="" ToolTip="Type any sentence and press Enter to hear Kafka speak it"/>
                <Button x:Name="SpeakBtn" Grid.Column="1" Content="&#x25B6;  SEND" Style="{StaticResource PrimaryBtn}" Margin="0,0,8,0" Padding="18,8"/>
                <Button x:Name="StopSpeakBtn" Grid.Column="2" Content="&#x25A0;  STOP" Style="{StaticResource RustBtn}" Padding="14,8"/>
              </Grid>
            </Grid>

            <!-- TAB 2: WOW SPOKEN PLAYERS SETUP -->
            <Grid x:Name="PanelWow" Visibility="Collapsed">
              <Grid.RowDefinitions>
                <RowDefinition Height="*"/>
                <RowDefinition Height="Auto"/>
              </Grid.RowDefinitions>

              <UniformGrid Grid.Row="0" Columns="3" Margin="0,0,0,12">
                <Border Background="#1E2638" BorderBrush="#33415E" BorderThickness="1" CornerRadius="10" Padding="12,11" Margin="0,0,6,0">
                  <StackPanel>
                    <Border Background="#2AC82E86" BorderBrush="#C82E86" BorderThickness="1" CornerRadius="6" Padding="8,2" HorizontalAlignment="Left" Margin="0,0,0,6">
                      <TextBlock Text="01" Foreground="#F2F5F9" FontFamily="{StaticResource DisplayFont}" FontSize="15" FontWeight="Black"/>
                    </Border>
                    <TextBlock Text="Install Addon" Foreground="#F2F5F9" FontFamily="{StaticResource DisplayFont}" FontSize="14.5" FontWeight="ExtraBold" Margin="0,0,0,6"/>
                    <TextBlock Text="Install Spoken Players - Chat TTS in CurseForge. If you also use the Spoken Players Voicepack, install it first." Foreground="#CBD5E7" FontSize="10" TextWrapping="Wrap" Margin="0,0,0,10"/>
                    <Button x:Name="CurseBtn" Content="OPEN CURSEFORGE" Style="{StaticResource ChipBtn}" HorizontalAlignment="Left"/>
                  </StackPanel>
                </Border>
                <Border Background="#1E2638" BorderBrush="#33415E" BorderThickness="1" CornerRadius="10" Padding="12,11" Margin="3,0">
                  <StackPanel>
                    <Border Background="#223EE6FF" BorderBrush="#3EE6FF" BorderThickness="1" CornerRadius="6" Padding="8,2" HorizontalAlignment="Left" Margin="0,0,0,6">
                      <TextBlock Text="02" Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontSize="15" FontWeight="Black"/>
                    </Border>
                    <TextBlock Text="Restart WoW" Foreground="#F2F5F9" FontFamily="{StaticResource DisplayFont}" FontSize="14.5" FontWeight="ExtraBold" Margin="0,0,0,6"/>
                    <TextBlock Text="Close World of Warcraft completely and launch it again. WoW only scans Windows SAPI voices once at startup." Foreground="#CBD5E7" FontSize="10" TextWrapping="Wrap"/>
                  </StackPanel>
                </Border>
                <Border Background="#1E2638" BorderBrush="#33415E" BorderThickness="1" CornerRadius="10" Padding="12,11" Margin="6,0,0,0">
                  <StackPanel>
                    <Border Background="#2432E67C" BorderBrush="#32E67C" BorderThickness="1" CornerRadius="6" Padding="8,2" HorizontalAlignment="Left" Margin="0,0,0,6">
                      <TextBlock Text="03" Foreground="#32E67C" FontFamily="{StaticResource DisplayFont}" FontSize="15" FontWeight="Black"/>
                    </Border>
                    <TextBlock Text="Pick Kafka in /sp" Foreground="#F2F5F9" FontFamily="{StaticResource DisplayFont}" FontSize="14.5" FontWeight="ExtraBold" Margin="0,0,0,6"/>
                    <TextBlock x:Name="WowPickStepText" Text="Type /sp in WoW chat and select 'Spoken Players Kafka'. Also available in Esc -> Options -> Accessibility -> Text to Speech." Foreground="#CBD5E7" FontSize="10" TextWrapping="Wrap"/>
                  </StackPanel>
                </Border>
              </UniformGrid>

              <Border Grid.Row="1" Background="#141A28" BorderBrush="#559B5334" BorderThickness="1" CornerRadius="10" Padding="14,10">
                <Grid>
                  <StackPanel VerticalAlignment="Center" Margin="0,0,140,0">
                    <TextBlock Text="CUSTOM PRONUNCIATIONS (LEXICON.TXT)" Foreground="#F4B99D" FontSize="10" FontWeight="Bold"/>
                    <TextBlock Text="Fix guild names, boss names, or player names (like Louis = Louie). Changes apply on the very next spoken line - no restart." Foreground="#CBD5E7" FontSize="10" TextWrapping="Wrap" Margin="0,3,0,0"/>
                  </StackPanel>
                  <Button x:Name="LexiconBtn" Content="EDIT LEXICON.TXT" Style="{StaticResource GhostBtn}" HorizontalAlignment="Right" VerticalAlignment="Center"/>
                </Grid>
              </Border>
            </Grid>

            <!-- TAB 3: ARCHITECTURE & DIAGNOSTIC TOOLS -->
            <Grid x:Name="PanelTools" Visibility="Collapsed">
              <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
                <RowDefinition Height="Auto"/>
              </Grid.RowDefinitions>

              <UniformGrid Grid.Row="0" Columns="3" Margin="0,0,0,10">
                <Border x:Name="TierQwenCard" Background="#1E2638" BorderBrush="#33415E" BorderThickness="1.2" CornerRadius="10" Padding="10,8" Margin="0,0,6,0">
                  <StackPanel>
                    <StackPanel Orientation="Horizontal" Margin="0,0,0,2">
                      <Border Background="#2432E67C" BorderBrush="#6632E67C" BorderThickness="1" CornerRadius="4" Padding="5,1" Margin="0,0,6,0">
                        <TextBlock Text="01" Foreground="#32E67C" FontFamily="{StaticResource DisplayFont}" FontSize="10" FontWeight="Black"/>
                      </Border>
                      <TextBlock Text="FULL QWEN 1.7B" Foreground="#F2F5F9" FontFamily="{StaticResource DisplayFont}" FontSize="11.5" FontWeight="ExtraBold" VerticalAlignment="Center"/>
                    </StackPanel>
                    <TextBlock Text="GPU neural voice (~150 ms). Ring: green-blue-purple." Foreground="#CBD5E7" FontSize="9" TextWrapping="Wrap"/>
                  </StackPanel>
                </Border>
                <Border x:Name="TierPiperCard" Background="#1E2638" BorderBrush="#33415E" BorderThickness="1.2" CornerRadius="10" Padding="10,8" Margin="3,0">
                  <StackPanel>
                    <StackPanel Orientation="Horizontal" Margin="0,0,0,2">
                      <Border Background="#26F5B726" BorderBrush="#66F5B726" BorderThickness="1" CornerRadius="4" Padding="5,1" Margin="0,0,6,0">
                        <TextBlock Text="02" Foreground="#F5B726" FontFamily="{StaticResource DisplayFont}" FontSize="10" FontWeight="Black"/>
                      </Border>
                      <TextBlock Text="PIPER CPU BACKUP" Foreground="#F2F5F9" FontFamily="{StaticResource DisplayFont}" FontSize="11.5" FontWeight="ExtraBold" VerticalAlignment="Center"/>
                    </StackPanel>
                    <TextBlock Text="Instant CPU fallback during ~25s warmup. Ring: amber." Foreground="#CBD5E7" FontSize="9" TextWrapping="Wrap"/>
                  </StackPanel>
                </Border>
                <Border x:Name="TierWinCard" Background="#1E2638" BorderBrush="#33415E" BorderThickness="1.2" CornerRadius="10" Padding="10,8" Margin="6,0,0,0">
                  <StackPanel>
                    <StackPanel Orientation="Horizontal" Margin="0,0,0,2">
                      <Border Background="#28FF4265" BorderBrush="#66FF4265" BorderThickness="1" CornerRadius="4" Padding="5,1" Margin="0,0,6,0">
                        <TextBlock Text="03" Foreground="#FF4265" FontFamily="{StaticResource DisplayFont}" FontSize="10" FontWeight="Black"/>
                      </Border>
                      <TextBlock Text="WINDOWS BACKUP" Foreground="#F2F5F9" FontFamily="{StaticResource DisplayFont}" FontSize="11.5" FontWeight="ExtraBold" VerticalAlignment="Center"/>
                    </StackPanel>
                    <TextBlock Text="Auto-wakes server if stopped. Ring: red." Foreground="#CBD5E7" FontSize="9" TextWrapping="Wrap"/>
                  </StackPanel>
                </Border>
              </UniformGrid>

              <Border Grid.Row="1" Background="#141A28" BorderBrush="#33415E" BorderThickness="1" CornerRadius="10" Padding="14,10" Margin="0,0,0,10">
                <StackPanel>
                  <TextBlock Text="SIGNAL PIPELINE // HOW TRUE KAFKA TTS WORKS" Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontSize="12" FontWeight="ExtraBold" Margin="0,0,0,6"/>
                  <TextBlock Foreground="#F2F5F9" FontSize="10" Margin="0,0,0,4"
                             Text="1. WoW + Spoken Players  --&gt;  Windows 64-bit SAPI 5 ('Spoken Players Kafka')"/>
                  <TextBlock Foreground="#CBD5E7" FontSize="10" Margin="0,0,0,4"
                             Text="2. kafka_sapi.dll (Rust COM Bridge, signed on this PC with a unique RSA-3072 cert, private key deleted)"/>
                  <TextBlock Foreground="#CBD5E7" FontSize="10"
                             Text="3. HTTP 127.0.0.1:41729  --&gt;  Qwen3-TTS 1.7B (GPU) with automatic Kafka Piper ONNX (CPU) fallback"/>
                </StackPanel>
              </Border>

              <UniformGrid Grid.Row="2" Columns="4">
                <Button x:Name="ToolConsoleBtn" Content="VOICE CONSOLE" Style="{StaticResource GhostBtn}" Margin="0,0,6,0"/>
                <Button x:Name="ToolDoctorBtn" Content="KAFKA DOCTOR" Style="{StaticResource GhostBtn}" Margin="3,0"/>
                <Button x:Name="ToolLogsBtn" Content="OPEN LOGS" Style="{StaticResource GhostBtn}" Margin="3,0"/>
                <Button x:Name="ToolSimBtn" Content="SIMULATE WOW" Style="{StaticResource GhostBtn}" Margin="6,0,0,0"/>
              </UniformGrid>
            </Grid>
          </Grid>
        </Border>

        <!-- BOTTOM ACTION DOCK -->
        <Grid Grid.Row="3" Margin="0,12,0,0">
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Left">
            <Button x:Name="TestVoiceBtn" Content="&#x25B6;  TEST VOICE NOW" Style="{StaticResource PrimaryBtn}" Margin="0,0,8,0"/>
            <Button x:Name="OpenGuideBtn" Content="&#x25C8;  OPEN SETUP GUIDE" Style="{StaticResource GhostBtn}" Margin="0,0,8,0"/>
            <Button x:Name="RestartSrvBtn" Content="START / RESTART SERVER" Style="{StaticResource RustBtn}"/>
          </StackPanel>
          <Button x:Name="DoneBtn" Content="CLOSE" Style="{StaticResource ChipBtn}" HorizontalAlignment="Right" Padding="18,8"/>
        </Grid>
      </Grid>

      <!-- ==================== ROW 2: FOOTER BAR ==================== -->
      <Border Grid.Row="2" Background="#0F1420" BorderBrush="#263149" BorderThickness="0,1,0,0" CornerRadius="0,0,15,15" Padding="18,0">
        <Grid>
          <TextBlock Text="TRUE KAFKA TTS // BY TJX // QWEN3-TTS 1.7B + PIPER CPU FALLBACK" Foreground="#9BA8C2" FontSize="10" VerticalAlignment="Center"/>
          <TextBlock x:Name="FooterGh" Text="https://github.com/T-J-X/True-Kafka-TTS" Foreground="#3EE6FF" FontSize="10"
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

$heroBmp = Load-Bitmap (Join-Path $Assets 'kafka_hero.png')
if ($heroBmp) { (Find-El 'HeroImage').Source = $heroBmp }
$logoBmp = Load-Bitmap (Join-Path $Assets 'tjx_logo.png')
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

(Find-El 'PlayerEditBox').Text = $script:playerName
(Find-El 'WowPickStepText').Text = "Type /sp in WoW chat and select '$VoiceName'. Also available in Esc -> Options -> Accessibility -> Text to Speech."
(Find-El 'SpeakFeedback').Text = "Ready to speak through '$VoiceName'"

# ---- Tab switching ----
$script:tabs = @(
    @{ Btn = (Find-El 'TabVoiceBtn'); Panel = (Find-El 'PanelVoice') },
    @{ Btn = (Find-El 'TabWowBtn');   Panel = (Find-El 'PanelWow') },
    @{ Btn = (Find-El 'TabToolsBtn'); Panel = (Find-El 'PanelTools') }
)
function Select-HelperTab([int]$idx) {
    for ($i = 0; $i -lt $script:tabs.Count; $i++) {
        $active = ($i -eq $idx)
        $script:tabs[$i].Panel.Visibility = if ($active) { 'Visible' } else { 'Collapsed' }
        $script:tabs[$i].Btn.Background = if ($active) { '#C82E86' } else { '#1A2233' }
        $script:tabs[$i].Btn.Foreground = if ($active) { '#F2F5F9' } else { '#9BA8C2' }
        $script:tabs[$i].Btn.BorderBrush = if ($active) { '#3EE6FF' } else { '#2C3954' }
    }
}
(Find-El 'TabVoiceBtn').Add_Click({ Select-HelperTab 0 })
(Find-El 'TabWowBtn').Add_Click({ Select-HelperTab 1 })
(Find-El 'TabToolsBtn').Add_Click({ Select-HelperTab 2 })
Select-HelperTab 0

# ---- Status helpers ----
function Get-LiveHealth {
    if ($PreviewState -eq 'green') { return [pscustomobject]@{ state = 'ready'; backend = 'faster-qwen3-tts'; speed = 2.4; voice = 'qwen' } }
    if ($PreviewState -eq 'amber') { return [pscustomobject]@{ state = 'loading'; voice = 'piper'; loading_s = 65; last_load_s = 240 } }
    if ($PreviewState -eq 'red')   { return $null }
    try {
        return Invoke-RestMethod -Uri "http://127.0.0.1:$Port/health" -TimeoutSec 1 -ErrorAction Stop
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
        return "Hi $who, the TTS server is not running yet. Click Start / Restart Server or wait a moment for it to warm up."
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

$script:lastHealth = $null
function Update-LiveStatus {
    $h = Get-LiveHealth
    $script:lastHealth = $h
    $colour = 'red'
    $pillText = 'SERVER OFFLINE'
    $pillFg = '#FF4265'
    $pillBg = '#28FF4265'
    $glowCol = '#FF4265'
    $detail = "Not responding on port $Port"

    if ($null -ne $h) {
        $st = "$($h.state)"
        if ($st -eq 'ready') {
            $colour = 'green'
            $pillText = 'FULL KAFKA READY'
            $pillFg = '#32E67C'
            $pillBg = '#2432E67C'
            $glowCol = '#3EE6FF'
            $spd = if ($h.PSObject.Properties['speed'] -and $h.speed) { " // $([Math]::Round([double]$h.speed, 1))x realtime" } else { '' }
            $detail = "Qwen3-TTS 1.7B GPU online$spd"
        } elseif ($st -eq 'loading') {
            $colour = 'amber'
            $pillText = 'PIPER BACKUP // WARMING UP'
            $pillFg = '#F5B726'
            $pillBg = '#28F5B726'
            $glowCol = '#F5B726'
            $eta = Format-EtaText $h
            $detail = "Piper CPU speaking now // full Kafka in $eta"
        } elseif ("$($h.voice)" -eq 'piper') {
            $colour = 'amber'
            $pillText = 'PIPER BACKUP ACTIVE'
            $pillFg = '#F5B726'
            $pillBg = '#28F5B726'
            $glowCol = '#F5B726'
            $detail = "Kafka Piper CPU active ($($h.error))"
        } else {
            $colour = 'red'
            $pillText = 'SERVER ISSUE'
            $detail = if ($h.PSObject.Properties['error'] -and $h.error) { "$($h.error)" } else { 'Server error' }
        }
    }

    $bmp = if ($ringBitmaps[$colour]) { $ringBitmaps[$colour] } else { $fallbackAv }
    if ($bmp) { (Find-El 'AvatarImg').Source = $bmp }
    (Find-El 'AvatarGlow').Color = [Windows.Media.ColorConverter]::ConvertFromString($glowCol)
    (Find-El 'StatePill').Background = $pillBg
    (Find-El 'StatePill').BorderBrush = $pillFg
    (Find-El 'StatePillText').Text = $pillText
    (Find-El 'StatePillText').Foreground = $pillFg
    (Find-El 'QuoteBox').BorderBrush = $pillFg
    (Find-El 'EngineDetailText').Text = $detail
    (Find-El 'GreetingText').Text = Format-GreetingLine $h

    # Highlight active engine tier card
    (Find-El 'TierQwenCard').BorderBrush  = if ($colour -eq 'green') { '#32E67C' } else { '#33415E' }
    (Find-El 'TierPiperCard').BorderBrush = if ($colour -eq 'amber') { '#F5B726' } else { '#33415E' }
    (Find-El 'TierWinCard').BorderBrush   = if ($colour -eq 'red')   { '#FF4265' } else { '#33415E' }

    $b = Read-BridgeSummary
    (Find-El 'MetaLast').Text = $b.Last
    (Find-El 'MetaWow').Text  = $b.Wow
}

# ---- Interactive Chatbox & Non-blocking SAPI speech helper ----
$script:speakProc = $null
$script:speakStartedAt = $null
$script:activeReplyTag = $null
$script:activeVoiceLabel = 'KAFKA'
$script:chatSeeded = $false

function Add-ChatBubble([string]$Sender, [string]$Body, [bool]$IsPlayer = $false, [string]$Accent = '#3EE6FF') {
    $list = Find-El 'ChatList'
    $bc = New-Object Windows.Media.BrushConverter
    $border = New-Object Windows.Controls.Border
    $border.CornerRadius = New-Object Windows.CornerRadius(9)
    $border.Padding = New-Object Windows.Thickness(11, 7, 11, 7)
    $border.Margin = if ($IsPlayer) { New-Object Windows.Thickness(70, 0, 0, 7) } else { New-Object Windows.Thickness(0, 0, 70, 7) }
    $border.HorizontalAlignment = if ($IsPlayer) { 'Right' } else { 'Left' }
    $border.Background = $bc.ConvertFromString($(if ($IsPlayer) { '#2A1D38' } else { '#192236' }))
    $border.BorderBrush = $bc.ConvertFromString($(if ($IsPlayer) { '#88C82E86' } else { $Accent }))
    $border.BorderThickness = New-Object Windows.Thickness(1)

    $sp = New-Object Windows.Controls.StackPanel
    $hdr = New-Object Windows.Controls.TextBlock
    $hdr.Text = "$Sender  //  $((Get-Date).ToString('HH:mm:ss'))"
    $hdr.Foreground = $bc.ConvertFromString($(if ($IsPlayer) { '#F4B99D' } else { $Accent }))
    $hdr.FontSize = 9
    $hdr.FontWeight = 'Bold'
    $hdr.Margin = New-Object Windows.Thickness(0, 0, 0, 3)

    $msg = New-Object Windows.Controls.TextBlock
    $msg.Text = $Body
    $msg.Foreground = $bc.ConvertFromString('#F2F5F9')
    $msg.FontSize = 11
    $msg.TextWrapping = 'Wrap'

    [void]$sp.Children.Add($hdr)
    [void]$sp.Children.Add($msg)
    $border.Child = $sp
    [void]$list.Children.Add($border)
    (Find-El 'ChatScroll').ScrollToEnd()
    return $hdr
}

function Stop-ActiveSpeech {
    if ($script:speakProc -and -not $script:speakProc.HasExited) {
        try { $script:speakProc.Kill() } catch { }
        if ($script:activeReplyTag) {
            $script:activeReplyTag.Text = "$($script:activeVoiceLabel)  //  STOPPED"
            $script:activeReplyTag = $null
        }
        (Find-El 'SpeakFeedback').Text = 'Speech stopped'
        (Find-El 'SpeakFeedback').Foreground = '#F4B99D'
    }
}

function Invoke-SpeakLine([string]$line) {
    if (-not $line -or -not $line.Trim()) { return }
    $cleanLine = $line.Trim()
    Stop-ActiveSpeech
    Select-HelperTab 0

    $engineTag = 'KAFKA'
    $accent = '#3EE6FF'
    if ($null -ne $script:lastHealth) {
        if ("$($script:lastHealth.state)" -eq 'ready') { $engineTag = 'KAFKA // QWEN 1.7B'; $accent = '#32E67C' }
        elseif ("$($script:lastHealth.voice)" -eq 'piper') { $engineTag = 'KAFKA // PIPER CPU'; $accent = '#F5B726' }
    } else {
        $engineTag = 'KAFKA // BACKUP'; $accent = '#FF4265'
    }
    $script:activeVoiceLabel = $engineTag

    [void](Add-ChatBubble $script:playerName.ToUpper() $cleanLine $true '#C82E86')
    $script:activeReplyTag = Add-ChatBubble "$engineTag  //  SPEAKING..." $cleanLine $false $accent
    $script:speakStartedAt = Get-Date
    (Find-El 'SpeakFeedback').Text = "Speaking via $engineTag..."
    (Find-El 'SpeakFeedback').Foreground = $accent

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

# ---- Button & link handlers ----
(Find-El 'DragBar').Add_MouseLeftButtonDown({ try { $window.DragMove() } catch { } })
(Find-El 'MinBtn').Add_Click({ $window.WindowState = 'Minimized' })
(Find-El 'CloseBtn').Add_Click({ Stop-ActiveSpeech; $window.Close() })
(Find-El 'DoneBtn').Add_Click({ Stop-ActiveSpeech; $window.Close() })
(Find-El 'TjxBadge').Add_MouseLeftButtonUp({ Start-Process $ProjectGitHub })
(Find-El 'FooterGh').Add_MouseLeftButtonUp({ Start-Process $ProjectGitHub })
(Find-El 'RefreshBtn').Add_Click({ Update-LiveStatus })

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
(Find-El 'SpeakInput').Add_KeyDown({
    param($s, $e)
    if ($e.Key -eq [Windows.Input.Key]::Return) {
        $e.Handled = $true
        Send-ChatInput
    }
})
function Save-PlayerName {
    $val = (Find-El 'PlayerEditBox').Text.Trim()
    if (-not $val) { $val = 'Louie'; (Find-El 'PlayerEditBox').Text = $val }
    $script:playerName = $val
    try {
        if (-not (Test-Path $UserSettingsKey)) { New-Item -Path $UserSettingsKey -Force | Out-Null }
        Set-ItemProperty -Path $UserSettingsKey -Name 'PlayerName' -Value $val
    } catch { }
    (Find-El 'GreetingText').Text = Format-GreetingLine $script:lastHealth
    (Find-El 'SpeakFeedback').Text = "Greeting name saved as '$val'"
    (Find-El 'SpeakFeedback').Foreground = '#32E67C'
}
(Find-El 'SaveNameBtn').Add_Click({ Save-PlayerName })
(Find-El 'PlayerEditBox').Add_KeyDown({
    param($s, $e)
    if ($e.Key -eq [Windows.Input.Key]::Return) { $e.Handled = $true; Save-PlayerName }
})
(Find-El 'PlayerEditBox').Add_LostFocus({ Save-PlayerName })

(Find-El 'PresetStatusBtn').Add_Click({ Invoke-SpeakLine (Format-GreetingLine $script:lastHealth) })
(Find-El 'PresetRaidBtn').Add_Click({ Invoke-SpeakLine "Kill {skull} first, then {cross}. $($script:playerName), you tank the adds." })
(Find-El 'PresetItemBtn').Add_Click({ Invoke-SpeakLine 'Did someone say [Thunderfury, Blessed Blade of the Windseeker]?' })
(Find-El 'PresetPullBtn').Add_Click({ Invoke-SpeakLine 'Pulling in three, two, one. Pop lust on pull!' })

(Find-El 'TestVoiceBtn').Add_Click({ Invoke-SpeakLine (Format-GreetingLine $script:lastHealth) })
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
        (Find-El 'StatePillText').Foreground = '#F5B726'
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

# ---- Live HUD animation timer (tracking sweep, clock, subtle TJX logo glitch burst) ----
$startUtc = Get-Date
$script:tickCount = 0
$script:trackY = -24.0
$animTimer = New-Object Windows.Threading.DispatcherTimer
$animTimer.Interval = [TimeSpan]::FromMilliseconds(75)
$animTimer.Add_Tick({
    $script:tickCount++
    $script:trackY += 3.2
    if ($script:trackY -gt 260) { $script:trackY = -100 }
    (Find-El 'TrackY').Y = $script:trackY

    if ($script:tickCount % 13 -eq 0) {
        $el = (Get-Date) - $startUtc
        (Find-El 'OsdClock').Text = ('PLAY  SP // 24KHZ HI-FI  {0:00}:{1:00}:{2:00}' -f [int]$el.TotalHours, $el.Minutes, $el.Seconds)
    }

    if ($script:speakProc -and $script:speakProc.HasExited -and $script:activeReplyTag) {
        $secs = [Math]::Round(((Get-Date) - $script:speakStartedAt).TotalSeconds, 1)
        $script:activeReplyTag.Text = "$($script:activeVoiceLabel)  //  SPOKEN ($($secs)s)"
        $script:activeReplyTag = $null
        (Find-El 'SpeakFeedback').Text = "Spoken cleanly ($($secs)s) - type another line"
        (Find-El 'SpeakFeedback').Foreground = '#32E67C'
    }

    $phase = $script:tickCount % 56
    if ($phase -eq 50) {
        (Find-El 'LogoCyan').Opacity = 0.78; (Find-El 'LogoCyanTx').X = -5
        (Find-El 'LogoMag').Opacity  = 0.78; (Find-El 'LogoMagTx').X  = 5
        (Find-El 'LogoBaseTx').X = -2
        (Find-El 'HeroTitle').Text = 'T#U3 K@FK^ TTS'
    } elseif ($phase -eq 51) {
        (Find-El 'LogoCyan').Opacity = 0.65; (Find-El 'LogoCyanTx').X = 4
        (Find-El 'LogoMag').Opacity  = 0.65; (Find-El 'LogoMagTx').X  = -4
        (Find-El 'LogoBaseTx').X = 2
        (Find-El 'HeroTitle').Text = 'TR_E KAFK# T7S'
    } elseif ($phase -eq 52) {
        (Find-El 'LogoCyan').Opacity = 0; (Find-El 'LogoMag').Opacity = 0; (Find-El 'LogoBaseTx').X = 0
        (Find-El 'HeroTitle').Text = 'TRUE KAFKA TTS'
    }
})
$animTimer.Start()

# ---- Live health poll timer (every 4 seconds) ----
$pollTimer = New-Object Windows.Threading.DispatcherTimer
$pollTimer.Interval = [TimeSpan]::FromSeconds(4)
$pollTimer.Add_Tick({ Update-LiveStatus })
$pollTimer.Start()

$window.Add_Closed({
    $animTimer.Stop()
    $pollTimer.Stop()
    try { $mutex.ReleaseMutex(); $mutex.Dispose() } catch { }
})

Update-LiveStatus
[void](Add-ChatBubble 'KAFKA // READY' "Type any sentence below and press Enter to test my voice right here, or try a WoW quick-test chip." $false '#3EE6FF')
(Find-El 'SpeakInput').Focus() | Out-Null
[void]$window.ShowDialog()
