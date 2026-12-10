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
        Title="True Kafka TTS by TJX - Downloading Kit"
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
         (matching the dark glass kit), press also sinks 3%, disabled fades, Tab shows the ring.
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

        <!-- LAYER 2: TOP BAR (plain KTextLabel caption left, window buttons right, matching Voice Studio) -->
        <Border x:Name="DragBar" VerticalAlignment="Top" Height="44" Background="Transparent" Padding="24,10,16,0">
          <Grid>
            <TextBlock Text="KIT DOWNLOADER" Style="{StaticResource KTextLabel}" VerticalAlignment="Center"/>
            <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
              <Button x:Name="MinBtn" Style="{StaticResource KBtnIcon}" ToolTip="Minimize" Margin="0,0,6,0">
                <Path Width="10" Height="2" Stretch="Uniform" Fill="{Binding Foreground, RelativeSource={RelativeSource AncestorType=Button}}" Data="M0,0 H10 V1.5 H0 Z"/>
              </Button>
              <Button x:Name="CloseBtn" Style="{StaticResource KBtnIconClose}" ToolTip="Hide progress window (download continues in PowerShell)">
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

          <!-- MAIN GLASS PROGRESS DECK (KCard + silk thread with diamond needle + 5-step rail) -->
          <StackPanel Grid.Row="1" VerticalAlignment="Center">
            <Border Style="{StaticResource KCard}" Padding="20,18" Margin="0,0,0,16">
              <StackPanel>
                <Grid Margin="0,0,0,12">
                  <TextBlock x:Name="StageHeadline" Text="CONNECTING TO GITHUB RELEASES..." Style="{StaticResource KTextHeading}"
                             VerticalAlignment="Center" Margin="0,0,74,0" TextTrimming="CharacterEllipsis"/>
                  <TextBlock x:Name="PctLabel" Text="0%" Foreground="{StaticResource KAccent}"
                             FontFamily="{StaticResource DisplayFont}" FontSize="20" FontWeight="Black" HorizontalAlignment="Right" VerticalAlignment="Center"/>
                </Grid>

                <!-- Silk thread progress track with glowing diamond needle node -->
                <Grid x:Name="BarTrack" Height="18" Margin="0,0,0,12">
                  <Border Height="2" Background="#2EFFFFFF" CornerRadius="1" VerticalAlignment="Center"/>
                  <Border x:Name="BarFill" Height="3" HorizontalAlignment="Left" Width="12" CornerRadius="1.5" VerticalAlignment="Center">
                    <Border.Background>
                      <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                        <GradientStop Color="#DB2F8C" Offset="0"/>
                        <GradientStop Color="#8B3FE8" Offset="0.55"/>
                        <GradientStop Color="#5EE1FF" Offset="1"/>
                      </LinearGradientBrush>
                    </Border.Background>
                  </Border>
                  <Border x:Name="BarNode" Width="10" Height="10" CornerRadius="1.5" Background="#FFFFFF"
                          HorizontalAlignment="Left" VerticalAlignment="Center" RenderTransformOrigin="0.5,0.5">
                    <Border.Effect>
                      <DropShadowEffect x:Name="BarNodeGlow" Color="#5EE1FF" BlurRadius="12" ShadowDepth="0" Opacity="0.95"/>
                    </Border.Effect>
                    <Border.RenderTransform>
                      <TransformGroup>
                        <RotateTransform Angle="45"/>
                        <TranslateTransform x:Name="BarNodeTx" X="7" Y="0"/>
                      </TransformGroup>
                    </Border.RenderTransform>
                  </Border>
                </Grid>

                <TextBlock x:Name="SpeedLine" Text="Probing latest release kit..." Foreground="{StaticResource KInkHi}" FontSize="12" FontWeight="Bold" Margin="0,0,0,5"/>
                <TextBlock x:Name="DetailLine" Text="Resumable download - once verified, the True Kafka TTS Installer opens automatically." Style="{StaticResource KTextMeta}" LineHeight="16" TextWrapping="Wrap"/>
              </StackPanel>
            </Border>

            <!-- 5-Step Rail (top rule per step: muted = to do, magenta = current, green + tick = done) -->
            <UniformGrid Columns="5" Margin="2,0">
              <StackPanel Margin="0,0,10,0">
                <Border x:Name="StepRule1" Height="2" CornerRadius="1" Background="#2EFFFFFF" Margin="0,0,0,6"/>
                <StackPanel Orientation="Horizontal">
                  <Path x:Name="StepTick1" Width="9" Height="9" Data="M1,4.5 L3.8,7.5 L8,1.5" Stroke="#4FD8A0" StrokeThickness="1.7" StrokeStartLineCap="Round" StrokeEndLineCap="Round" Visibility="Collapsed" Margin="0,0,5,0" VerticalAlignment="Center"/>
                  <TextBlock x:Name="StepNum1" Text="01" FontFamily="{StaticResource DisplayFont}" FontWeight="Bold" FontSize="10" Foreground="#64718F" Margin="0,0,5,0"/>
                  <TextBlock x:Name="StepName1" Text="PROBE" FontFamily="{StaticResource DisplayFont}" FontWeight="Bold" FontSize="10" Foreground="#64718F"/>
                </StackPanel>
              </StackPanel>
              <StackPanel Margin="0,0,10,0">
                <Border x:Name="StepRule2" Height="2" CornerRadius="1" Background="#2EFFFFFF" Margin="0,0,0,6"/>
                <StackPanel Orientation="Horizontal">
                  <Path x:Name="StepTick2" Width="9" Height="9" Data="M1,4.5 L3.8,7.5 L8,1.5" Stroke="#4FD8A0" StrokeThickness="1.7" StrokeStartLineCap="Round" StrokeEndLineCap="Round" Visibility="Collapsed" Margin="0,0,5,0" VerticalAlignment="Center"/>
                  <TextBlock x:Name="StepNum2" Text="02" FontFamily="{StaticResource DisplayFont}" FontWeight="Bold" FontSize="10" Foreground="#64718F" Margin="0,0,5,0"/>
                  <TextBlock x:Name="StepName2" Text="DOWNLOAD" FontFamily="{StaticResource DisplayFont}" FontWeight="Bold" FontSize="10" Foreground="#64718F"/>
                </StackPanel>
              </StackPanel>
              <StackPanel Margin="0,0,10,0">
                <Border x:Name="StepRule3" Height="2" CornerRadius="1" Background="#2EFFFFFF" Margin="0,0,0,6"/>
                <StackPanel Orientation="Horizontal">
                  <Path x:Name="StepTick3" Width="9" Height="9" Data="M1,4.5 L3.8,7.5 L8,1.5" Stroke="#4FD8A0" StrokeThickness="1.7" StrokeStartLineCap="Round" StrokeEndLineCap="Round" Visibility="Collapsed" Margin="0,0,5,0" VerticalAlignment="Center"/>
                  <TextBlock x:Name="StepNum3" Text="03" FontFamily="{StaticResource DisplayFont}" FontWeight="Bold" FontSize="10" Foreground="#64718F" Margin="0,0,5,0"/>
                  <TextBlock x:Name="StepName3" Text="JOIN" FontFamily="{StaticResource DisplayFont}" FontWeight="Bold" FontSize="10" Foreground="#64718F"/>
                </StackPanel>
              </StackPanel>
              <StackPanel Margin="0,0,10,0">
                <Border x:Name="StepRule4" Height="2" CornerRadius="1" Background="#2EFFFFFF" Margin="0,0,0,6"/>
                <StackPanel Orientation="Horizontal">
                  <Path x:Name="StepTick4" Width="9" Height="9" Data="M1,4.5 L3.8,7.5 L8,1.5" Stroke="#4FD8A0" StrokeThickness="1.7" StrokeStartLineCap="Round" StrokeEndLineCap="Round" Visibility="Collapsed" Margin="0,0,5,0" VerticalAlignment="Center"/>
                  <TextBlock x:Name="StepNum4" Text="04" FontFamily="{StaticResource DisplayFont}" FontWeight="Bold" FontSize="10" Foreground="#64718F" Margin="0,0,5,0"/>
                  <TextBlock x:Name="StepName4" Text="SHA-256" FontFamily="{StaticResource DisplayFont}" FontWeight="Bold" FontSize="10" Foreground="#64718F"/>
                </StackPanel>
              </StackPanel>
              <StackPanel>
                <Border x:Name="StepRule5" Height="2" CornerRadius="1" Background="#2EFFFFFF" Margin="0,0,0,6"/>
                <StackPanel Orientation="Horizontal">
                  <Path x:Name="StepTick5" Width="9" Height="9" Data="M1,4.5 L3.8,7.5 L8,1.5" Stroke="#4FD8A0" StrokeThickness="1.7" StrokeStartLineCap="Round" StrokeEndLineCap="Round" Visibility="Collapsed" Margin="0,0,5,0" VerticalAlignment="Center"/>
                  <TextBlock x:Name="StepNum5" Text="05" FontFamily="{StaticResource DisplayFont}" FontWeight="Bold" FontSize="10" Foreground="#64718F" Margin="0,0,5,0"/>
                  <TextBlock x:Name="StepName5" Text="UNPACK" FontFamily="{StaticResource DisplayFont}" FontWeight="Bold" FontSize="10" Foreground="#64718F"/>
                </StackPanel>
              </StackPanel>
            </UniformGrid>
          </StackPanel>

          <!-- FOOTER -->
          <Grid Grid.Row="2" Margin="4,12,4,0">
            <TextBlock Text="TRUE KAFKA TTS  &#x00B7;  SPOKEN PLAYERS SAPI-5" Foreground="#7387AD" FontSize="10"/>
            <TextBlock x:Name="FooterGh" Text="github.com/T-J-X/True-Kafka-TTS" Foreground="#3EE6FF" FontSize="10" HorizontalAlignment="Right" Cursor="Hand"/>
          </Grid>
        </Grid>

        <!-- SIGNATURE BOTTOM-RIGHT FLOATING BY TJX LOCKUP (NO SLAB) -->
        <Border x:Name="TjxBadge" HorizontalAlignment="Right" VerticalAlignment="Bottom" Margin="0,0,22,16"
                Background="Transparent" BorderBrush="Transparent" BorderThickness="0" Padding="4,2"
                Cursor="Hand" ToolTip="Open https://github.com/T-J-X/True-Kafka-TTS">
          <StackPanel Orientation="Horizontal" VerticalAlignment="Center">
            <TextBlock Text="BY" Foreground="#FFFFFF" FontFamily="{StaticResource DisplayFont}" FontSize="20" FontWeight="Black" FontStyle="Italic"
                       VerticalAlignment="Center" Margin="0,0,10,0" RenderTransformOrigin="0.5,0.5">
              <TextBlock.RenderTransform><SkewTransform AngleX="-10"/></TextBlock.RenderTransform>
              <TextBlock.Effect><DropShadowEffect Color="#000000" BlurRadius="14" ShadowDepth="2" Direction="270" Opacity="0.92"/></TextBlock.Effect>
            </TextBlock>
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

$dot = [char]0x00B7
$bc = New-Object Windows.Media.BrushConverter
function Brush([string]$h) { return $bc.ConvertFromString($h) }

function Set-StageChips([int]$stage, [bool]$allDone = $false, [bool]$isErr = $false) {
    for ($i = 1; $i -le 5; $i++) {
        $rule = Find-El "StepRule$i"
        $tick = Find-El "StepTick$i"
        $num  = Find-El "StepNum$i"
        $name = Find-El "StepName$i"
        if ($allDone -or $i -lt $stage) {
            $rule.Background = Brush '#4FD8A0'
            $tick.Visibility = 'Visible'
            $num.Visibility  = 'Collapsed'
            $name.Foreground = Brush '#D5DCEB'
        } elseif ($i -eq $stage) {
            $tick.Visibility = 'Collapsed'
            $num.Visibility  = 'Visible'
            if ($isErr) {
                $rule.Background = Brush '#FF6B81'
                $num.Foreground  = Brush '#FF6B81'
                $name.Foreground = Brush '#FF6B81'
            } else {
                $rule.Background = Brush '#EC5AA8'
                $num.Foreground  = Brush '#EC5AA8'
                $name.Foreground = Brush '#F5F7FC'
            }
        } else {
            $rule.Background = Brush '#2EFFFFFF'
            $tick.Visibility = 'Collapsed'
            $num.Visibility  = 'Visible'
            $num.Foreground  = Brush '#64718F'
            $name.Foreground = Brush '#64718F'
        }
    }
}

function Set-ProgressBar([double]$pct, [string]$mode = 'running') {
    $clamped = [Math]::Max(0.0, [Math]::Min(100.0, $pct))
    $trackW = (Find-El 'BarTrack').ActualWidth
    if ($trackW -lt 100) { $trackW = 542.0 }
    $fillW = [Math]::Max(10.0, $trackW * $clamped / 100.0)
    $fillEl = Find-El 'BarFill'
    $fillEl.Width = $fillW
    $nodeX = [Math]::Max(0.0, [Math]::Min($trackW - 10.0, $fillW - 5.0))
    (Find-El 'BarNodeTx').X = $nodeX
    $nodeEl = Find-El 'BarNode'
    $glowEl = Find-El 'BarNodeGlow'
    if ($mode -eq 'done') {
        $fillEl.Background = Brush '#4FD8A0'
        $nodeEl.Background = Brush '#4FD8A0'
        $glowEl.Color = [Windows.Media.ColorConverter]::ConvertFromString('#4FD8A0')
    } elseif ($mode -eq 'error') {
        $fillEl.Background = Brush '#FF6B81'
        $nodeEl.Background = Brush '#FF6B81'
        $glowEl.Color = [Windows.Media.ColorConverter]::ConvertFromString('#FF6B81')
    }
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
        (Find-El 'StageHeadline').Text = if ($p -ge 100) { "KIT READY  $dot  LAUNCHING INSTALLER" } else { $heads[$stage] }
        (Find-El 'SpeedLine').Text = ('{0:N2} GB / 7.79 GB  {1}  46.8 MB/s  {1}  PREVIEW MODE' -f $doneGb, $dot)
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
    Set-StageChips $stage $isDone $isErr

    if ($st.PSObject.Properties['title'] -and $st.title) { (Find-El 'StageHeadline').Text = "$($st.title)" }
    if ($st.PSObject.Properties['detail'] -and $st.detail) { (Find-El 'DetailLine').Text = "$($st.detail)" }
    if ($isErr) {
        (Find-El 'StageHeadline').Foreground = Brush '#FF6B81'
        (Find-El 'PctLabel').Foreground = Brush '#FF6B81'
        (Find-El 'SpeedLine').Text = "$($st.error)"
        (Find-El 'SpeedLine').Foreground = Brush '#FF879E'
        Set-ProgressBar 100 'error'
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
            if ($remSec -ge 60) { $etaStr = "  $dot  ~$([int][Math]::Floor($remSec / 60))m $($remSec % 60)s left" }
            else { $etaStr = "  $dot  ~${remSec}s left" }
        }
        $spdPart = if ($mbps -ge 0.1) { ('  {0}  {1:N1} MB/s' -f $dot, $mbps) } else { '' }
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
    Set-ProgressBar $pct $(if ($isDone) { 'done' } else { 'running' })
    if ($isDone) {
        (Find-El 'StageHeadline').Foreground = Brush '#4FD8A0'
        (Find-El 'PctLabel').Foreground = Brush '#4FD8A0'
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
