<#
.SYNOPSIS
  True Kafka TTS by TJX - GitHub Kit Downloader HUD (Windows 11 Full-Bleed 2027 Glassy Anime WPF).
  Shown automatically by get-kafka.ps1 while downloading, joining, SHA-256 verifying,
  and unpacking the release kit from GitHub. Matches helper-ui.ps1, installer-ui.ps1,
  and tutorial.html with uncropped full-body Kafka, glowing Blue & Purple orbital rings,
  and signature bottom-right frosted-glass BY TJX lockup.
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
$DisplayFontSpec = if ($FontUri) { "$FontUri#Exo 2, Exo 2, Segoe UI Variable Display, Segoe UI" } else { 'Exo 2, Segoe UI Variable Display, Segoe UI' }
$MonoFontSpec    = if ($FontUri) { "$FontUri#JetBrains Mono, JetBrains Mono, Cascadia Code, Consolas" } else { 'JetBrains Mono, Cascadia Code, Consolas' }

$xamlRaw = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="True Kafka TTS by TJX // Downloading Kit"
        Width="1104" Height="634"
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

  <!-- Outer Full-Bleed 16:9 Glass Shell (1080x610 inner matches kafka_hero.png 1:1) -->
  <Border CornerRadius="20" Background="#0C111D" BorderBrush="#483EE6FF" BorderThickness="1.1" Margin="12">
    <Border.Effect>
      <DropShadowEffect Color="#000000" BlurRadius="28" ShadowDepth="6" Direction="270" Opacity="0.78"/>
    </Border.Effect>

    <Border CornerRadius="19" ClipToBounds="True">
      <Grid>
        <!-- LAYER 0: FULL-BLEED BESPOKE KAFKA DOWNLOADER HERO + LEFT FROSTED BLUR LENS -->
        <Image x:Name="HeroImage" Stretch="UniformToFill" HorizontalAlignment="Right" VerticalAlignment="Center"/>

        <Border HorizontalAlignment="Left" Width="612" Margin="12,12,0,12" CornerRadius="18" ClipToBounds="True" Opacity="0.78" IsHitTestVisible="False">
          <Image x:Name="HeroBlurImage" Width="1080" Height="610" HorizontalAlignment="Left" VerticalAlignment="Center" Stretch="UniformToFill" Margin="-12,-12,0,0">
            <Image.Effect><BlurEffect Radius="26" RenderingBias="Performance"/></Image.Effect>
          </Image>
        </Border>

        <Rectangle IsHitTestVisible="False">
          <Rectangle.Fill>
            <LinearGradientBrush StartPoint="0,0.5" EndPoint="1,0.5">
              <GradientStop Color="#C20A1022" Offset="0.00"/>
              <GradientStop Color="#A80E162E" Offset="0.46"/>
              <GradientStop Color="#52121B36" Offset="0.56"/>
              <GradientStop Color="#000C111D" Offset="0.65"/>
              <GradientStop Color="#000C111D" Offset="1.00"/>
            </LinearGradientBrush>
          </Rectangle.Fill>
        </Rectangle>

        <!-- LAYER 1: GLOWING BLUE & PURPLE ORBITAL RINGS AROUND KAFKA -->
        <Canvas IsHitTestVisible="False" HorizontalAlignment="Right" VerticalAlignment="Center" Width="510" Height="580" Margin="0,0,-10,0">
          <Ellipse Canvas.Left="80" Canvas.Top="16" Width="415" Height="415"
                   StrokeThickness="2.1" StrokeDashArray="24 8 6 10" Opacity="0.46" RenderTransformOrigin="0.5,0.5">
            <Ellipse.Stroke>
              <LinearGradientBrush StartPoint="0,0" EndPoint="1,1">
                <GradientStop Color="#3EE6FF" Offset="0"/>
                <GradientStop Color="#6378FF" Offset="0.42"/>
                <GradientStop Color="#A855F7" Offset="0.75"/>
                <GradientStop Color="#C82E86" Offset="1"/>
              </LinearGradientBrush>
            </Ellipse.Stroke>
            <Ellipse.Effect><DropShadowEffect Color="#3EE6FF" BlurRadius="20" ShadowDepth="0" Opacity="0.85"/></Ellipse.Effect>
            <Ellipse.RenderTransform><RotateTransform x:Name="StageOuterRot" Angle="0"/></Ellipse.RenderTransform>
          </Ellipse>
          <Ellipse Canvas.Left="122" Canvas.Top="58" Width="331" Height="331"
                   StrokeThickness="1.7" StrokeDashArray="12 10 3 8" Opacity="0.42" RenderTransformOrigin="0.5,0.5">
            <Ellipse.Stroke>
              <LinearGradientBrush StartPoint="1,0" EndPoint="0,1">
                <GradientStop Color="#B44CFF" Offset="0"/>
                <GradientStop Color="#3EE6FF" Offset="0.55"/>
                <GradientStop Color="#C82E86" Offset="1"/>
              </LinearGradientBrush>
            </Ellipse.Stroke>
            <Ellipse.Effect><DropShadowEffect Color="#A855F7" BlurRadius="18" ShadowDepth="0" Opacity="0.85"/></Ellipse.Effect>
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
          <Rectangle.RenderTransform><TranslateTransform x:Name="TrackY" Y="-24"/></Rectangle.RenderTransform>
        </Rectangle>

        <!-- MINIMAL 2027 LIQUID-GLASS TOP BAR (Zero VCR/PLAY clutter!) -->
        <Border x:Name="DragBar" VerticalAlignment="Top" Height="44" Background="Transparent" Padding="24,10,16,0">
          <Grid>
            <Border HorizontalAlignment="Left" VerticalAlignment="Center" Background="#5210182E" BorderBrush="#34FFFFFF" BorderThickness="1" CornerRadius="12" Padding="11,4">
              <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
                <Ellipse Width="6" Height="6" Fill="#3EE6FF" Margin="0,0,8,0"/>
                <TextBlock Text="KIT DOWNLOADER  &#x00B7;  GITHUB RELEASE" Foreground="#D4E2FA" FontSize="9.5" FontWeight="Bold"/>
              </StackPanel>
            </Border>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
              <Button x:Name="MinBtn" Style="{StaticResource WinCtrlBtn}" ToolTip="Minimize" Margin="0,0,6,0">
                <Path Width="10" Height="2" Stretch="Uniform" Fill="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}" Data="M0,0 H10 V1.5 H0 Z"/>
              </Button>
              <Button x:Name="CloseBtn" Style="{StaticResource WinCloseBtn}" ToolTip="Hide progress window (download continues in PowerShell)">
                <Path Width="10" Height="10" Stretch="Uniform" Stroke="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}" StrokeThickness="1.7" Data="M1,1 L9,9 M9,1 L1,9"/>
              </Button>
            </StackPanel>
          </Grid>
        </Border>

        <!-- LEFT FROSTED GLASS DOWNLOAD STUDIO (584px wide, leaving Kafka 100% open on right) -->
        <Grid HorizontalAlignment="Left" Width="584" Margin="24,52,0,18">
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto"/>
            <RowDefinition Height="*"/>
            <RowDefinition Height="Auto"/>
          </Grid.RowDefinitions>

          <!-- HEADER: GLOWING BLUE-PURPLE AVATAR RINGS + TITLE -->
          <Grid Grid.Row="0" Margin="0,4,0,22">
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
              <TextBlock Text="Downloading All-in-One Neural Voice Kit" Foreground="#7CEBFF"
                         FontFamily="{StaticResource DisplayFont}" FontSize="13" FontWeight="Bold" Margin="0,3,0,4"/>
              <TextBlock Text="Qwen3-TTS 1.7B  &#x00B7;  Kafka Piper CPU  &#x00B7;  Signed Rust SAPI-5" Foreground="#8FA3C8" FontSize="10"/>
            </StackPanel>
          </Grid>

          <!-- MAIN TINTED LIQUID-GLASS PROGRESS DECK -->
          <StackPanel Grid.Row="1" VerticalAlignment="Center">
            <Border BorderThickness="1.1" CornerRadius="20" Margin="0,0,0,14" ClipToBounds="True">
              <Border.BorderBrush>
                <LinearGradientBrush StartPoint="0,0" EndPoint="0,1">
                  <GradientStop Color="#72FFFFFF" Offset="0"/>
                  <GradientStop Color="#3A3EE6FF" Offset="0.5"/>
                  <GradientStop Color="#30A855F7" Offset="1"/>
                </LinearGradientBrush>
              </Border.BorderBrush>
              <Border.Background>
                <LinearGradientBrush StartPoint="0,0" EndPoint="0.5,1">
                  <GradientStop Color="#8C182442" Offset="0"/>
                  <GradientStop Color="#780D1428" Offset="1"/>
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
                <StackPanel Margin="20,18">
                  <Grid Margin="0,0,0,10">
                    <TextBlock x:Name="StageHeadline" Text="CONNECTING TO GITHUB RELEASES..." Foreground="#F8FAFC"
                               FontFamily="{StaticResource DisplayFont}" FontSize="15" FontWeight="ExtraBold" VerticalAlignment="Center" Margin="0,0,70,0" TextTrimming="CharacterEllipsis"/>
                    <TextBlock x:Name="PctLabel" Text="0%" Foreground="#7CEBFF"
                               FontFamily="{StaticResource DisplayFont}" FontSize="20" FontWeight="Black" HorizontalAlignment="Right" VerticalAlignment="Center"/>
                  </Grid>

                  <!-- Glowing Blue-Purple-Magenta Glass Progress Track -->
                  <Border x:Name="BarTrack" Height="14" Background="#90070B15" BorderBrush="#28FFFFFF" BorderThickness="1" CornerRadius="7" ClipToBounds="True" Margin="0,0,0,12">
                    <Border x:Name="BarFill" HorizontalAlignment="Left" Width="18" CornerRadius="6">
                      <Border.Background>
                        <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                          <GradientStop Color="#E03B9D" Offset="0"/>
                          <GradientStop Color="#9A3CF5" Offset="0.5"/>
                          <GradientStop Color="#3EE6FF" Offset="1"/>
                        </LinearGradientBrush>
                      </Border.Background>
                    </Border>
                  </Border>

                  <TextBlock x:Name="SpeedLine" Text="Probing latest release kit..." Foreground="#E8F0FC" FontSize="11.5" FontWeight="Bold" Margin="0,0,0,5"/>
                  <TextBlock x:Name="DetailLine" Text="Resumable download - once verified, the True Kafka TTS Installer opens automatically." Foreground="#8FA3C8" FontSize="10" LineHeight="15" TextWrapping="Wrap"/>
                </StackPanel>
              </Grid>
            </Border>

            <!-- 5 Frosted Stage Capsules -->
            <UniformGrid Columns="5">
              <Border x:Name="Chip1" Background="#80131C31" BorderBrush="#26FFFFFF" BorderThickness="1" CornerRadius="12" Padding="8,7" Margin="0,0,4,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="01 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10.5"/><TextBlock x:Name="Chip1T" Text="PROBE" Foreground="#96AAD0" FontSize="9.5" VerticalAlignment="Center"/></StackPanel></Border>
              <Border x:Name="Chip2" Background="#80131C31" BorderBrush="#26FFFFFF" BorderThickness="1" CornerRadius="12" Padding="8,7" Margin="2,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="02 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10.5"/><TextBlock x:Name="Chip2T" Text="DOWNLOAD" Foreground="#96AAD0" FontSize="9.5" VerticalAlignment="Center"/></StackPanel></Border>
              <Border x:Name="Chip3" Background="#80131C31" BorderBrush="#26FFFFFF" BorderThickness="1" CornerRadius="12" Padding="8,7" Margin="2,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="03 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10.5"/><TextBlock x:Name="Chip3T" Text="JOIN" Foreground="#96AAD0" FontSize="9.5" VerticalAlignment="Center"/></StackPanel></Border>
              <Border x:Name="Chip4" Background="#80131C31" BorderBrush="#26FFFFFF" BorderThickness="1" CornerRadius="12" Padding="8,7" Margin="2,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="04 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10.5"/><TextBlock x:Name="Chip4T" Text="SHA-256" Foreground="#96AAD0" FontSize="9.5" VerticalAlignment="Center"/></StackPanel></Border>
              <Border x:Name="Chip5" Background="#80131C31" BorderBrush="#26FFFFFF" BorderThickness="1" CornerRadius="12" Padding="8,7" Margin="4,0,0,0"><StackPanel Orientation="Horizontal" HorizontalAlignment="Center"><TextBlock Text="05 " Foreground="#3EE6FF" FontFamily="{StaticResource DisplayFont}" FontWeight="ExtraBold" FontSize="10.5"/><TextBlock x:Name="Chip5T" Text="UNPACK" Foreground="#96AAD0" FontSize="9.5" VerticalAlignment="Center"/></StackPanel></Border>
            </UniformGrid>
          </StackPanel>

          <!-- FOOTER -->
          <Grid Grid.Row="2" Margin="4,12,4,0">
            <TextBlock Text="TRUE KAFKA TTS  &#x00B7;  SPOKEN PLAYERS SAPI-5" Foreground="#7387AD" FontSize="9.5"/>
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

$heroBmp = Load-Bitmap (Join-Path $Assets 'kafka_download_hero.jpg')
if (-not $heroBmp) { $heroBmp = Load-Bitmap (Join-Path $Assets 'kafka_hero.png') }
if ($heroBmp) {
    (Find-El 'HeroImage').Source = $heroBmp
    (Find-El 'HeroBlurImage').Source = $heroBmp
}
$avBmp = Load-Bitmap (Join-Path $Assets 'kafka_avatar.png')
if (-not $avBmp) { $avBmp = Load-Bitmap (Join-Path $Assets 'kafka_ring_green.png') }
if ($avBmp) { (Find-El 'AvatarImg').Source = $avBmp }
$icoBmp = Load-Bitmap (Join-Path $Assets 'kafka_app.ico')
if (-not $icoBmp) { $icoBmp = Load-Bitmap (Join-Path $Assets 'kafka_ring_green.png') }
if ($icoBmp) { $window.Icon = $icoBmp }
$logoBmp     = Load-Bitmap (Join-Path $Assets 'tjx_logo.png')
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

(Find-El 'DragBar').Add_MouseLeftButtonDown({ try { $window.DragMove() } catch { } })
(Find-El 'MinBtn').Add_Click({ $window.WindowState = 'Minimized' })
(Find-El 'CloseBtn').Add_Click({ $window.Close() })
(Find-El 'TjxBadge').Add_MouseLeftButtonUp({ Start-Process $ProjectGitHub })
(Find-El 'FooterGh').Add_MouseLeftButtonUp({ Start-Process $ProjectGitHub })

$bc = New-Object Windows.Media.BrushConverter
function Brush([string]$h) { return $bc.ConvertFromString($h) }

function Set-StageChips([int]$stage, [bool]$allDone = $false) {
    for ($i = 1; $i -le 5; $i++) {
        $chip = Find-El "Chip$i"
        $txt  = Find-El "Chip${i}T"
        if ($allDone -or $i -lt $stage) {
            $chip.Background = Brush '#2C3EE6FF'; $chip.BorderBrush = Brush '#883EE6FF'; $txt.Foreground = Brush '#7CEBFF'
        } elseif ($i -eq $stage) {
            $chip.Background = Brush '#4A9A3CF5'; $chip.BorderBrush = Brush '#3EE6FF'; $txt.Foreground = Brush '#FFFFFF'
        } else {
            $chip.Background = Brush '#80131C31'; $chip.BorderBrush = Brush '#26FFFFFF'; $txt.Foreground = Brush '#96AAD0'
        }
    }
}

function Set-ProgressBar([double]$pct) {
    $clamped = [Math]::Max(0.0, [Math]::Min(100.0, $pct))
    $trackW = (Find-El 'BarTrack').ActualWidth
    if ($trackW -lt 100) { $trackW = 542.0 }
    (Find-El 'BarFill').Width = [Math]::Max(18.0, ($trackW - 2.0) * $clamped / 100.0)
    (Find-El 'PctLabel').Text = "$([int][Math]::Round($clamped))%"
}

function Format-GB([double]$bytes) { return ('{0:N2} GB' -f ($bytes / 1GB)) }

# ---- HUD Motion Timer ----
$startUtc = Get-Date
$script:tickCount = 0
$script:trackY = -24.0
$script:lastBytes = 0.0
$script:lastSample = Get-Date
$script:smoothBps = 0.0
$script:previewPct = 0.0
$logoCyanEl = Find-El 'LogoCyan'
$logoMagEl  = Find-El 'LogoMag'
$logoTearEl = Find-El 'LogoTear'

$animTimer = New-Object Windows.Threading.DispatcherTimer
$animTimer.Interval = [TimeSpan]::FromMilliseconds(65)
$animTimer.Add_Tick({
    $script:tickCount++
    $script:trackY += 2.8
    if ($script:trackY -gt 650) { $script:trackY = -120 }
    (Find-El 'TrackY').Y = $script:trackY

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
        $heads = @('', 'FOUND RELEASE KIT (5 PARTS)', "DOWNLOADING PART $partIdx OF 5", 'JOINING 5 PARTS INTO KAFKATTS.ZIP', 'VERIFYING SHA-256 CHECKSUMS', 'UNPACKING TRUE KAFKA TTS KIT')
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

    if ($st.PSObject.Properties['title'] -and $st.title) { (Find-El 'StageHeadline').Text = "$($st.title)" }
    if ($st.PSObject.Properties['detail'] -and $st.detail) { (Find-El 'DetailLine').Text = "$($st.detail)" }
    if ($isErr) {
        (Find-El 'StageHeadline').Foreground = Brush '#FF4265'
        (Find-El 'PctLabel').Foreground = Brush '#FF4265'
        (Find-El 'SpeedLine').Text = "$($st.error)"
        (Find-El 'SpeedLine').Foreground = Brush '#FF879E'
        return
    }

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
        $pct = 5.0 + $dlFrac * 70.0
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
        (Find-El 'StageHeadline').Foreground = Brush '#7CEBFF'
        (Find-El 'PctLabel').Foreground = Brush '#7CEBFF'
    }
})
$pollTimer.Start()

$window.Add_Closed({
    $animTimer.Stop()
    $pollTimer.Stop()
})

Set-StageChips 1 $false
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
