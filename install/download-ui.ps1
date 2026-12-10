<#
.SYNOPSIS
  True Kafka TTS by TJX - GitHub Kit Downloader HUD (WPF).
  Shown automatically by get-kafka.ps1 while downloading, joining, SHA-256 verifying,
  and unpacking the release kit from GitHub. Matches installer-ui.ps1 and helper-ui.ps1.
#>
[CmdletBinding()]
param(
    [string]$StateFile = '',
    [int]$OwnerPid = 0,
    [switch]$Preview
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase
try {
    Add-Type -Namespace KafkaDlShell -Name AppId -MemberDefinition @'
[DllImport("shell32.dll", CharSet = CharSet.Unicode)]
public static extern int SetCurrentProcessExplicitAppUserModelID(string AppID);
'@ -ErrorAction SilentlyContinue
    [KafkaDlShell.AppId]::SetCurrentProcessExplicitAppUserModelID('TJX.TrueKafkaTTS.Downloader') | Out-Null
} catch { }

$ProjectGitHub = 'https://github.com/T-J-X/True-Kafka-TTS'
$Here = $PSScriptRoot
$Assets = Join-Path $Here 'assets'
if (-not (Test-Path -LiteralPath $Assets)) { $Assets = $Here }

$FontsDir = Join-Path $Assets 'fonts'
$FontUri = if (Test-Path -LiteralPath $FontsDir) { (New-Object Uri(($FontsDir.TrimEnd('\') + '\'))).AbsoluteUri } else { '' }
$DisplayFontSpec = if ($FontUri) { "$FontUri#Exo 2, Exo 2, Segoe UI" } else { 'Exo 2, Segoe UI' }
$MonoFontSpec    = if ($FontUri) { "$FontUri#JetBrains Mono, JetBrains Mono, Cascadia Code, Consolas" } else { 'JetBrains Mono, Cascadia Code, Consolas' }

$xamlRaw = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="True Kafka TTS by TJX // Downloading Kit"
        Width="880" Height="560"
        WindowStartupLocation="CenterScreen"
        WindowStyle="None"
        AllowsTransparency="True"
        Background="Transparent"
        ResizeMode="NoResize"
        FontFamily="__MONO_FONT__">
  <Window.Resources>
    <FontFamily x:Key="DisplayFont">__DISPLAY_FONT__</FontFamily>
    <FontFamily x:Key="MonoFont">__MONO_FONT__</FontFamily>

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
  </Window.Resources>

  <Border CornerRadius="16" Background="#141A28" BorderBrush="#443EE6FF" BorderThickness="1.2" Margin="10">
    <Border.Effect>
      <DropShadowEffect Color="#000000" BlurRadius="28" ShadowDepth="6" Opacity="0.72"/>
    </Border.Effect>

    <Grid>
      <Grid.RowDefinitions>
        <RowDefinition Height="295"/>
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

          <!-- Subtle sweeping tracking bar -->
          <Rectangle x:Name="TrackBar" Height="20" VerticalAlignment="Top" IsHitTestVisible="False" Opacity="0.16">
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
                <Button x:Name="CloseBtn" Content="&#x2715;" Style="{StaticResource WinCtrlBtn}" ToolTip="Hide Window"/>
              </StackPanel>
            </Grid>
          </Border>

          <!-- Bottom-left HUD Title Card -->
          <Border HorizontalAlignment="Left" VerticalAlignment="Bottom" Margin="20,0,0,18"
                  Background="#AA141A28" BorderBrush="#443EE6FF" BorderThickness="1" CornerRadius="10" Padding="18,12">
            <StackPanel>
              <TextBlock Text="DOWNLOADING FROM GITHUB // AUTO-RESUME + SHA-256 VERIFIED" Foreground="#3EE6FF" FontSize="9.5" FontWeight="Bold"/>
              <TextBlock x:Name="HeroTitle" Text="TRUE KAFKA TTS" Foreground="#F2F5F9"
                         FontFamily="{StaticResource DisplayFont}" FontSize="28" FontWeight="ExtraBold" Margin="0,2,0,4"/>
              <Border Height="2" Margin="0,0,0,6">
                <Border.Background>
                  <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                    <GradientStop Color="#C82E86" Offset="0"/>
                    <GradientStop Color="#3EE6FF" Offset="0.7"/>
                    <GradientStop Color="#003EE6FF" Offset="1"/>
                  </LinearGradientBrush>
                </Border.Background>
              </Border>
              <TextBlock Text="QWEN3-TTS 1.7B GPU  &#x00B7;  PIPER CPU BACKUP  &#x00B7;  SIGNED RUST SAPI-5 BRIDGE" Foreground="#CBD5E7" FontSize="10"/>
            </StackPanel>
          </Border>

          <!-- Floating Animated Chromatic BY TJX Chrome Logo (matches tutorial.html) -->
          <StackPanel x:Name="TjxBadge" Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Bottom"
                      Margin="0,0,20,14" Cursor="Hand" ToolTip="Open https://github.com/T-J-X/True-Kafka-TTS" Background="Transparent">
            <TextBlock Text="BY" Foreground="#F2F5F9" FontFamily="{StaticResource DisplayFont}" FontSize="12" FontWeight="ExtraBold"
                       VerticalAlignment="Center" Margin="0,0,8,0">
              <TextBlock.Effect><DropShadowEffect Color="#000000" BlurRadius="8" ShadowDepth="0" Opacity="0.95"/></TextBlock.Effect>
            </TextBlock>
            <Grid Width="166" Height="70">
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

      <!-- ==================== ROW 1: LIVE PROGRESS DECK ==================== -->
      <Grid Grid.Row="1" Margin="20,16,20,12">
        <Grid.RowDefinitions>
          <RowDefinition Height="*"/>
          <RowDefinition Height="Auto"/>
        </Grid.RowDefinitions>

        <!-- Active Download Status Card -->
        <Border Grid.Row="0" Background="#1E2638" BorderBrush="#443EE6FF" BorderThickness="1" CornerRadius="12" Padding="16,14" Margin="0,0,0,12">
          <Grid>
            <Grid.RowDefinitions>
              <RowDefinition Height="Auto"/>
              <RowDefinition Height="Auto"/>
              <RowDefinition Height="*"/>
            </Grid.RowDefinitions>

            <!-- Top Row: Avatar + Stage Headline + Big % -->
            <Grid Grid.Row="0">
              <Grid.ColumnDefinitions>
                <ColumnDefinition Width="Auto"/>
                <ColumnDefinition Width="*"/>
                <ColumnDefinition Width="Auto"/>
              </Grid.ColumnDefinitions>

              <Image x:Name="AvatarImg" Grid.Column="0" Width="54" Height="54" Stretch="Uniform" Margin="0,0,14,0" VerticalAlignment="Center">
                <Image.Effect>
                  <DropShadowEffect Color="#3EE6FF" BlurRadius="14" ShadowDepth="0" Opacity="0.65"/>
                </Image.Effect>
              </Image>

              <StackPanel Grid.Column="1" VerticalAlignment="Center">
                <TextBlock x:Name="StageHeadline" Text="CONNECTING TO GITHUB..." Foreground="#F2F5F9"
                           FontFamily="{StaticResource DisplayFont}" FontSize="15.5" FontWeight="ExtraBold" TextTrimming="CharacterEllipsis"/>
                <TextBlock x:Name="SpeedLine" Text="Finding the latest True Kafka TTS release kit..." Foreground="#3EE6FF" FontSize="10.5" Margin="0,3,0,0"/>
              </StackPanel>

              <TextBlock x:Name="PctLabel" Grid.Column="2" Text="0%" Foreground="#3EE6FF"
                         FontFamily="{StaticResource DisplayFont}" FontSize="26" FontWeight="Black" VerticalAlignment="Center" Margin="12,0,0,0"/>
            </Grid>

            <!-- Middle Row: Smooth Gradient Progress Bar -->
            <Border x:Name="BarTrack" Grid.Row="1" Height="14" Background="#121826" BorderBrush="#2C3954" BorderThickness="1"
                    CornerRadius="7" Margin="0,12,0,10" ClipToBounds="True">
              <Border x:Name="BarFill" HorizontalAlignment="Left" Width="18" CornerRadius="6">
                <Border.Background>
                  <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                    <GradientStop Color="#C82E86" Offset="0"/>
                    <GradientStop Color="#3EE6FF" Offset="0.85"/>
                    <GradientStop Color="#F2F5F9" Offset="1"/>
                  </LinearGradientBrush>
                </Border.Background>
              </Border>
            </Border>

            <!-- Bottom Row: Clean Status Detail -->
            <TextBlock x:Name="DetailLine" Grid.Row="2" Text="Downloads auto-resume if your internet drops and every part is SHA-256 checked."
                       Foreground="#CBD5E7" FontSize="10.5" TextWrapping="Wrap" VerticalAlignment="Center"/>
          </Grid>
        </Border>

        <!-- 5 Compact Stage Chips -->
        <UniformGrid Grid.Row="1" Columns="5">
          <Border x:Name="Chip1" Background="#1E2638" BorderBrush="#33415E" BorderThickness="1" CornerRadius="7" Padding="8,6" Margin="0,0,5,0">
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Center">
              <TextBlock Text="01 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="Black" FontSize="11"/>
              <TextBlock x:Name="Chip1T" Text="FIND KIT" Foreground="#9BA8C2" FontSize="10" VerticalAlignment="Center"/>
            </StackPanel>
          </Border>
          <Border x:Name="Chip2" Background="#1E2638" BorderBrush="#33415E" BorderThickness="1" CornerRadius="7" Padding="8,6" Margin="3,0">
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Center">
              <TextBlock Text="02 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="Black" FontSize="11"/>
              <TextBlock x:Name="Chip2T" Text="DOWNLOAD" Foreground="#9BA8C2" FontSize="10" VerticalAlignment="Center"/>
            </StackPanel>
          </Border>
          <Border x:Name="Chip3" Background="#1E2638" BorderBrush="#33415E" BorderThickness="1" CornerRadius="7" Padding="8,6" Margin="3,0">
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Center">
              <TextBlock Text="03 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="Black" FontSize="11"/>
              <TextBlock x:Name="Chip3T" Text="JOIN PARTS" Foreground="#9BA8C2" FontSize="10" VerticalAlignment="Center"/>
            </StackPanel>
          </Border>
          <Border x:Name="Chip4" Background="#1E2638" BorderBrush="#33415E" BorderThickness="1" CornerRadius="7" Padding="8,6" Margin="3,0">
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Center">
              <TextBlock Text="04 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="Black" FontSize="11"/>
              <TextBlock x:Name="Chip4T" Text="VERIFY SHA" Foreground="#9BA8C2" FontSize="10" VerticalAlignment="Center"/>
            </StackPanel>
          </Border>
          <Border x:Name="Chip5" Background="#1E2638" BorderBrush="#33415E" BorderThickness="1" CornerRadius="7" Padding="8,6" Margin="5,0,0,0">
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Center">
              <TextBlock Text="05 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="Black" FontSize="11"/>
              <TextBlock x:Name="Chip5T" Text="UNPACK" Foreground="#9BA8C2" FontSize="10" VerticalAlignment="Center"/>
            </StackPanel>
          </Border>
        </UniformGrid>
      </Grid>

      <!-- ==================== ROW 2: FOOTER BAR ==================== -->
      <Border Grid.Row="2" Background="#0F1420" BorderBrush="#263149" BorderThickness="0,1,0,0" CornerRadius="0,0,15,15" Padding="20,0">
        <Grid>
          <TextBlock Text="TRUE KAFKA TTS // BY TJX // GITHUB ONE-LINE DOWNLOADER" Foreground="#9BA8C2" FontSize="10" VerticalAlignment="Center"/>
          <TextBlock x:Name="FooterGh" Text="https://github.com/T-J-X/True-Kafka-TTS" Foreground="#3EE6FF" FontSize="10"
                     HorizontalAlignment="Right" VerticalAlignment="Center" Cursor="Hand" TextDecorations="Underline"/>
        </Grid>
      </Border>
    </Grid>
  </Border>
</Window>
'@

[xml]$xaml = $xamlRaw.Replace('__DISPLAY_FONT__', $DisplayFontSpec).Replace('__MONO_FONT__', $MonoFontSpec)
$window = [Windows.Markup.XamlReader]::Load((New-Object System.Xml.XmlNodeReader $xaml))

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
$avBmp = Load-Bitmap (Join-Path $Assets 'kafka_ring_green.png')
if (-not $avBmp) { $avBmp = Load-Bitmap (Join-Path $Assets 'kafka_avatar.png') }
if ($avBmp) { (Find-El 'AvatarImg').Source = $avBmp }
$icoBmp = Load-Bitmap (Join-Path $Assets 'kafka_app.ico')
if (-not $icoBmp) { $icoBmp = $avBmp }
if ($icoBmp) { $window.Icon = $icoBmp }
$logoBmp = Load-Bitmap (Join-Path $Assets 'tjx_logo.png')
$logoCyanBmp = Load-Bitmap (Join-Path $Assets 'tjx_logo_cyan.png')
$logoMagBmp  = Load-Bitmap (Join-Path $Assets 'tjx_logo_mag.png')
if ($logoBmp) {
    (Find-El 'LogoBase').Source = $logoBmp
    (Find-El 'LogoCyan').Source = if ($logoCyanBmp) { $logoCyanBmp } else { $logoBmp }
    (Find-El 'LogoMag').Source  = if ($logoMagBmp)  { $logoMagBmp }  else { $logoBmp }
}

(Find-El 'DragBar').Add_MouseLeftButtonDown({ try { $window.DragMove() } catch { } })
(Find-El 'MinBtn').Add_Click({ $window.WindowState = 'Minimized' })
(Find-El 'CloseBtn').Add_Click({ $window.Close() })
(Find-El 'TjxBadge').Add_MouseLeftButtonUp({ Start-Process $ProjectGitHub })
(Find-El 'FooterGh').Add_MouseLeftButtonUp({ Start-Process $ProjectGitHub })

function Set-StageChips([int]$stage, [bool]$allDone = $false) {
    for ($i = 1; $i -le 5; $i++) {
        $chip = Find-El "Chip$i"
        $txt  = Find-El "Chip${i}T"
        if ($allDone -or $i -lt $stage) {
            $chip.Background = '#2432E67C'; $chip.BorderBrush = '#32E67C'; $txt.Foreground = '#32E67C'
        } elseif ($i -eq $stage) {
            $chip.Background = '#44C82E86'; $chip.BorderBrush = '#3EE6FF'; $txt.Foreground = '#F2F5F9'
        } else {
            $chip.Background = '#1E2638'; $chip.BorderBrush = '#33415E'; $txt.Foreground = '#9BA8C2'
        }
    }
}

function Set-ProgressBar([double]$pct) {
    $clamped = [Math]::Max(0.0, [Math]::Min(100.0, $pct))
    $trackW = (Find-El 'BarTrack').ActualWidth
    if ($trackW -lt 100) { $trackW = 784.0 }
    (Find-El 'BarFill').Width = [Math]::Max(18.0, ($trackW - 2.0) * $clamped / 100.0)
    (Find-El 'PctLabel').Text = "$([int][Math]::Round($clamped))%"
}

function Format-GB([double]$bytes) { return ('{0:N2} GB' -f ($bytes / 1GB)) }

# ---- HUD Animation Timer ----
$startUtc = Get-Date
$script:tickCount = 0
$script:trackY = -24.0
$script:lastBytes = 0.0
$script:lastSample = Get-Date
$script:smoothBps = 0.0
$script:previewPct = 0.0

$animTimer = New-Object Windows.Threading.DispatcherTimer
$animTimer.Interval = [TimeSpan]::FromMilliseconds(75)
$animTimer.Add_Tick({
    $script:tickCount++
    $script:trackY += 3.2
    if ($script:trackY -gt 315) { $script:trackY = -110 }
    (Find-El 'TrackY').Y = $script:trackY

    if ($script:tickCount % 13 -eq 0) {
        $el = (Get-Date) - $startUtc
        (Find-El 'OsdClock').Text = ('PLAY  SP // 24KHZ HI-FI  {0:00}:{1:00}:{2:00}' -f [int]$el.TotalHours, $el.Minutes, $el.Seconds)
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

# ---- Live State Poll Timer (200 ms) ----
$pollTimer = New-Object Windows.Threading.DispatcherTimer
$pollTimer.Interval = [TimeSpan]::FromMilliseconds(200)
$pollTimer.Add_Tick({
    if ($Preview) {
        $script:previewPct = ($script:previewPct + 1.4) % 104
        $p = [Math]::Min(100.0, $script:previewPct)
        $stage = if ($p -lt 10) { 1 } elseif ($p -lt 70) { 2 } elseif ($p -lt 82) { 3 } elseif ($p -lt 92) { 4 } else { 5 }
        Set-StageChips $stage ($p -ge 100)
        Set-ProgressBar $p
        $doneGb = 7.79 * $p / 100.0
        $partIdx = [Math]::Min(5, [Math]::Max(1, [int][Math]::Ceiling($p / 14.0)))
        $heads = @('', 'FOUND RELEASE KIT-V1 (5 PARTS)', "DOWNLOADING PART $partIdx OF 5 // KafkaTTS_v1.zip.00$partIdx", 'JOINING 5 PARTS INTO KAFKATTS_V1.ZIP', 'VERIFYING SHA-256 CHECKSUMS', 'UNPACKING TRUE KAFKA TTS KIT')
        (Find-El 'StageHeadline').Text = if ($p -ge 100) { 'KIT READY // LAUNCHING INSTALLER...' } else { $heads[$stage] }
        (Find-El 'SpeedLine').Text = ('{0:N2} GB / 7.79 GB  //  46.8 MB/s  //  PREVIEW MODE' -f $doneGb)
        return
    }

    if ($OwnerPid -gt 0) {
        $alive = Get-Process -Id $OwnerPid -ErrorAction SilentlyContinue
        if (-not $alive) { $window.Close(); return }
    }

    if (-not $StateFile -or -not (Test-Path -LiteralPath $StateFile)) { return }
    try {
        $raw = Get-Content -LiteralPath $StateFile -Raw -ErrorAction Stop
        if (-not $raw -or -not $raw.Trim()) { return }
        $st = $raw | ConvertFrom-Json
    } catch { return }

    if ($st.PSObject.Properties['close'] -and $st.close) {
        $window.Close()
        return
    }

    $stage = if ($st.PSObject.Properties['stage'] -and $st.stage) { [int]$st.stage } else { 1 }
    $isErr = ($st.PSObject.Properties['error'] -and $st.error)
    $isDone = ($st.PSObject.Properties['done'] -and $st.done)
    Set-StageChips $stage $isDone

    if ($st.PSObject.Properties['title'] -and $st.title) {
        (Find-El 'StageHeadline').Text = "$($st.title)"
    }
    if ($st.PSObject.Properties['detail'] -and $st.detail) {
        (Find-El 'DetailLine').Text = "$($st.detail)"
    }
    if ($isErr) {
        (Find-El 'StageHeadline').Foreground = '#FF4265'
        (Find-El 'PctLabel').Foreground = '#FF4265'
        (Find-El 'SpeedLine').Text = "$($st.error)"
        (Find-El 'SpeedLine').Foreground = '#FF879E'
        return
    }

    # Compute live byte-exact progress during download (stage 2) or join (stage 3)
    $pct = if ($st.PSObject.Properties['pct'] -and $null -ne $st.pct) { [double]$st.pct } else { 0.0 }
    $speedText = if ($st.PSObject.Properties['sub'] -and $st.sub) { "$($st.sub)" } else { '' }

    if ($stage -eq 2 -and $st.PSObject.Properties['totalBytes'] -and [double]$st.totalBytes -gt 0) {
        $doneB = if ($st.PSObject.Properties['doneBytes']) { [double]$st.doneBytes } else { 0.0 }
        $partB = 0.0
        if ($st.PSObject.Properties['partialPath'] -and $st.partialPath) {
            $fi = Get-Item -LiteralPath "$($st.partialPath)" -ErrorAction SilentlyContinue
            if ($fi) { $partB = [double]$fi.Length }
        }
        $curB = [Math]::Min([double]$st.totalBytes, $doneB + $partB)
        $now = Get-Date
        $dt = ($now - $script:lastSample).TotalSeconds
        if ($dt -ge 0.6) {
            $delta = $curB - $script:lastBytes
            if ($delta -ge 0) {
                $inst = $delta / $dt
                $script:smoothBps = if ($script:smoothBps -le 0) { $inst } else { $script:smoothBps * 0.65 + $inst * 0.35 }
            }
            $script:lastBytes = $curB
            $script:lastSample = $now
        }
        $dlFrac = $curB / [double]$st.totalBytes
        $pct = 5.0 + $dlFrac * 70.0   # Stage 2 spans 5% -> 75%
        $mbps = $script:smoothBps / 1MB
        $etaStr = ''
        if ($script:smoothBps -gt 100KB) {
            $remSec = [int](([double]$st.totalBytes - $curB) / $script:smoothBps)
            if ($remSec -ge 60) { $etaStr = "  //  ~$([int][Math]::Floor($remSec / 60))m $($remSec % 60)s left" }
            else { $etaStr = "  //  ~${remSec}s left" }
        }
        $spdPart = if ($mbps -ge 0.1) { ('  //  {0:N1} MB/s' -f $mbps) } else { '' }
        $speedText = "$(Format-GB $curB) / $(Format-GB ([double]$st.totalBytes))$spdPart$etaStr"
    } elseif ($stage -eq 3 -and $st.PSObject.Properties['watchFile'] -and $st.watchFile -and $st.PSObject.Properties['totalBytes'] -and [double]$st.totalBytes -gt 0) {
        $fi = Get-Item -LiteralPath "$($st.watchFile)" -ErrorAction SilentlyContinue
        if ($fi) {
            $frac = [Math]::Min(1.0, [double]$fi.Length / [double]$st.totalBytes)
            $pct = 75.0 + $frac * 10.0
            $speedText = "$(Format-GB ([double]$fi.Length)) / $(Format-GB ([double]$st.totalBytes)) joined"
        }
    }

    if ($speedText) { (Find-El 'SpeedLine').Text = $speedText }
    Set-ProgressBar $pct
    if ($isDone) {
        (Find-El 'StageHeadline').Foreground = '#32E67C'
        (Find-El 'PctLabel').Foreground = '#32E67C'
    }
})
$pollTimer.Start()

$window.Add_Closed({
    $animTimer.Stop()
    $pollTimer.Stop()
})

Set-StageChips 1 $false
[void]$window.ShowDialog()
