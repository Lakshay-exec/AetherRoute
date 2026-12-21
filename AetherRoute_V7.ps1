<#
.SYNOPSIS
    AetherRoute V7 - Windows split routing and link benchmarking.
#>

$ErrorActionPreference = "SilentlyContinue";

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, System.Drawing;

# The standalone launcher compiles this type into the executable.
if (-not ("AetherGlass" -as [type])) {
    Add-Type -Path (Join-Path $PSScriptRoot "AetherGlass.cs");
}
if (-not ("AetherTransparentRelay" -as [type])) {
    Add-Type -Path (Join-Path $PSScriptRoot "AetherTransparentRelay.cs");
}

[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="AetherRoute" Height="472" Width="700" Foreground="#FFFFFF"
        WindowStyle="None" ResizeMode="CanMinimize" AllowsTransparency="True"
        Background="Transparent" WindowStartupLocation="CenterScreen">

    <Window.Resources>
        <DrawingImage x:Key="AetherMark">
            <DrawingImage.Drawing>
                <DrawingGroup>
                    <GeometryDrawing Geometry="M 54,164 C 37,128 44,82 77,57 C 110,32 154,35 185,55 C 210,71 222,101 218,128">
                        <GeometryDrawing.Pen><Pen Brush="#294B61" Thickness="16" StartLineCap="Round" EndLineCap="Round" LineJoin="Round"/></GeometryDrawing.Pen>
                    </GeometryDrawing>
                    <GeometryDrawing Geometry="M 218,128 C 221,160 204,191 174,207 C 145,223 111,219 86,203 C 69,192 58,177 54,164">
                        <GeometryDrawing.Pen><Pen Brush="#64DEEE" Thickness="16" StartLineCap="Round" EndLineCap="Round" LineJoin="Round"/></GeometryDrawing.Pen>
                    </GeometryDrawing>
                    <GeometryDrawing Geometry="M 76,88 C 95,61 127,54 153,67 C 179,80 191,106 181,132 C 172,159 144,177 118,167 C 99,160 91,142 99,126">
                        <GeometryDrawing.Pen><Pen Brush="#38BDF8" Thickness="13" StartLineCap="Round" EndLineCap="Round" LineJoin="Round"/></GeometryDrawing.Pen>
                    </GeometryDrawing>
                    <GeometryDrawing Brush="#64DEEE"><GeometryDrawing.Geometry><EllipseGeometry Center="54,164" RadiusX="9" RadiusY="9"/></GeometryDrawing.Geometry></GeometryDrawing>
                    <GeometryDrawing Brush="#294B61"><GeometryDrawing.Geometry><EllipseGeometry Center="218,128" RadiusX="8" RadiusY="8"/></GeometryDrawing.Geometry></GeometryDrawing>
                    <GeometryDrawing Brush="#294B61" Geometry="M 128,111 L 145,128 L 128,145 L 111,128 Z"/>
                </DrawingGroup>
            </DrawingImage.Drawing>
        </DrawingImage>
        <CubicEase x:Key="SmoothEase" EasingMode="EaseOut"/>

        <DropShadowEffect x:Key="TextLegibilityShadow" ShadowDepth="1" BlurRadius="3" Opacity="0.16" Color="#7A9AAC"/>
        <DropShadowEffect x:Key="GlassShellShadow" ShadowDepth="0" BlurRadius="28" Opacity="0.20" Color="#D4F5FF"/>
        <LinearGradientBrush x:Key="GlassShellBrush" StartPoint="0,0" EndPoint="1,1">
            <GradientStop Color="#1AFFFFFF" Offset="0"/>
            <GradientStop Color="#14FFFFFF" Offset="0.52"/>
            <GradientStop Color="#10FFFFFF" Offset="1"/>
        </LinearGradientBrush>
        <LinearGradientBrush x:Key="GlassPanelBrush" StartPoint="0,0" EndPoint="0,1">
            <GradientStop Color="#18FFFFFF" Offset="0"/>
            <GradientStop Color="#12FFFFFF" Offset="1"/>
        </LinearGradientBrush>

        <Style TargetType="{x:Type ScrollBar}">
            <Setter Property="Width" Value="7"/>
            <Setter Property="MinWidth" Value="7"/>
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="BorderThickness" Value="0"/>
            <Setter Property="Focusable" Value="False"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="{x:Type ScrollBar}">
                        <Grid Background="Transparent">
                            <Track x:Name="PART_Track" Orientation="{TemplateBinding Orientation}" IsDirectionReversed="True">
                                <Track.DecreaseRepeatButton>
                                    <RepeatButton Command="ScrollBar.PageUpCommand" Opacity="0" Focusable="False"/>
                                </Track.DecreaseRepeatButton>
                                <Track.Thumb>
                                    <Thumb>
                                        <Thumb.Template>
                                            <ControlTemplate TargetType="Thumb">
                                                <Border x:Name="ThumbSurface" Background="#607C8B9B" CornerRadius="4" Margin="1,2"/>
                                                <ControlTemplate.Triggers>
                                                    <Trigger Property="IsMouseOver" Value="True">
                                                        <Setter TargetName="ThumbSurface" Property="Background" Value="#A6C5D2E0"/>
                                                    </Trigger>
                                                    <Trigger Property="IsDragging" Value="True">
                                                        <Setter TargetName="ThumbSurface" Property="Background" Value="#D9E2E8F0"/>
                                                    </Trigger>
                                                </ControlTemplate.Triggers>
                                            </ControlTemplate>
                                        </Thumb.Template>
                                    </Thumb>
                                </Track.Thumb>
                                <Track.IncreaseRepeatButton>
                                    <RepeatButton Command="ScrollBar.PageDownCommand" Opacity="0" Focusable="False"/>
                                </Track.IncreaseRepeatButton>
                            </Track>
                        </Grid>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style TargetType="TextBox" x:Key="GlassTextBox">
            <Setter Property="Background" Value="#FFF0F5F8"/>
            <Setter Property="Foreground" Value="#243746"/>
            <Setter Property="BorderBrush" Value="#FFB8C9D6"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Padding" Value="11,8"/>
            <Setter Property="CaretBrush" Value="#176B85"/>
            <Setter Property="SelectionBrush" Value="#8038BDF8"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="TextBox">
                                <Border x:Name="GlassTextSurface" Background="{TemplateBinding Background}"
                                BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}"
                                CornerRadius="14">
                            <ScrollViewer x:Name="PART_ContentHost" Margin="1"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsKeyboardFocused" Value="True">
                                <Setter TargetName="GlassTextSurface" Property="BorderBrush" Value="#FF3D91B2"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style TargetType="Button" x:Key="GlassRectBtn">
            <Setter Property="Background" Value="#FFE8F1F6"/>
            <Setter Property="Foreground" Value="#243746"/>
            <Setter Property="FontFamily" Value="Segoe UI"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="FontSize" Value="11"/>
            <Setter Property="BorderBrush" Value="#FFB8CAD8"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="13" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#FFDCEAF2"/>
                                <Setter TargetName="Bd" Property="BorderBrush" Value="#FF84B8CF"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="Bd" Property="Opacity" Value="0.78"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style TargetType="Button" x:Key="SegmentBtn">
            <Setter Property="Background" Value="Transparent"/>
            <Setter Property="Foreground" Value="#475569"/>
            <Setter Property="FontFamily" Value="Segoe UI"/>
            <Setter Property="FontWeight" Value="Medium"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="BorderBrush" Value="Transparent"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="13" Padding="6,7">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#FFE4EDF3"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style TargetType="Button" x:Key="PrimaryGlassBtn">
            <Setter Property="Foreground" Value="#17384D"/>
            <Setter Property="FontFamily" Value="Segoe UI"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="FontSize" Value="14"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" CornerRadius="18" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" Background="{TemplateBinding Background}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Opacity" Value="0.90"/>
                            </Trigger>
                            <Trigger Property="IsPressed" Value="True">
                                <Setter TargetName="Bd" Property="Opacity" Value="0.76"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style TargetType="Button" x:Key="FooterGlassBtn">
            <Setter Property="Background" Value="#FFEAF1F6"/>
            <Setter Property="Foreground" Value="#334155"/>
            <Setter Property="FontFamily" Value="Segoe UI"/>
            <Setter Property="FontWeight" Value="Medium"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="BorderBrush" Value="#FFB8CAD8"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="18">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#FFFFE7E7"/>
                                <Setter TargetName="Bd" Property="BorderBrush" Value="#FFFFA8A8"/>
                                <Setter Property="Foreground" Value="#9F1D32"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style TargetType="Button" x:Key="TrafficDotBtn">
            <Setter Property="Width" Value="13"/>
            <Setter Property="Height" Value="13"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="RenderTransformOrigin" Value="0.5,0.5"/>
            <Setter Property="RenderTransform">
                <Setter.Value><ScaleTransform ScaleX="1" ScaleY="1"/></Setter.Value>
            </Setter>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Grid>
                            <Ellipse x:Name="Dot" Fill="{TemplateBinding Background}" Stroke="#44000000" StrokeThickness="0.6"/>
                            <TextBlock x:Name="Glyph" Text="{TemplateBinding Tag}" FontFamily="Segoe UI" FontWeight="Bold" FontSize="9" Foreground="#B0000000" HorizontalAlignment="Center" VerticalAlignment="Center" Margin="0,-1,0,0" Opacity="0"/>
                        </Grid>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Glyph" Property="Opacity" Value="1"/>
                            </Trigger>
                            <EventTrigger RoutedEvent="MouseEnter">
                                <BeginStoryboard>
                                    <Storyboard>
                                        <DoubleAnimation Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleX)" To="1.18" Duration="0:0:0.12" EasingFunction="{StaticResource SmoothEase}"/>
                                        <DoubleAnimation Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleY)" To="1.18" Duration="0:0:0.12" EasingFunction="{StaticResource SmoothEase}"/>
                                    </Storyboard>
                                </BeginStoryboard>
                            </EventTrigger>
                            <EventTrigger RoutedEvent="MouseLeave">
                                <BeginStoryboard>
                                    <Storyboard>
                                        <DoubleAnimation Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleX)" To="1.0" Duration="0:0:0.12" EasingFunction="{StaticResource SmoothEase}"/>
                                        <DoubleAnimation Storyboard.TargetProperty="(UIElement.RenderTransform).(ScaleTransform.ScaleY)" To="1.0" Duration="0:0:0.12" EasingFunction="{StaticResource SmoothEase}"/>
                                    </Storyboard>
                                </BeginStoryboard>
                            </EventTrigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

    </Window.Resources>

    <Border x:Name="RootShell" CornerRadius="30" Background="{StaticResource GlassShellBrush}" BorderBrush="#55FFFFFF" BorderThickness="1.2" Padding="24,20,24,22" Effect="{StaticResource GlassShellShadow}">

        <Grid>
            <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
            </Grid.RowDefinitions>

            <!-- macOS Title Bar (Traffic Lights + Centered Title, No FX Button) -->
            <Grid x:Name="TitleBar" Grid.Row="0" Margin="0,0,0,16" Background="Transparent">
                <StackPanel Orientation="Horizontal" HorizontalAlignment="Left" VerticalAlignment="Center">
                    <Button x:Name="BtnDotClose" Background="#FF5F57" Tag="×" Style="{StaticResource TrafficDotBtn}" Margin="0,0,8,0" ToolTip="Restore Network &amp; Close"/>
                    <Button x:Name="BtnDotMin" Background="#FEBC2E" Tag="–" Style="{StaticResource TrafficDotBtn}" Margin="0,0,8,0" ToolTip="Minimize to Tray"/>
                    <Button x:Name="BtnDotBench" Background="#28C840" Tag="+" Style="{StaticResource TrafficDotBtn}" ToolTip="Re-test Links"/>
                </StackPanel>

                <StackPanel Orientation="Horizontal" HorizontalAlignment="Center" VerticalAlignment="Center">
                    <Image Source="{StaticResource AetherMark}" Width="23" Height="23" Margin="0,0,7,0"/>
                    <TextBlock Text="AetherRoute" Foreground="#FFFFFF" FontFamily="Segoe UI" FontWeight="SemiBold" FontSize="15" VerticalAlignment="Center" Effect="{StaticResource TextLegibilityShadow}"/>
                    <Border Background="#2C38BDF8" BorderBrush="#6638BDF8" BorderThickness="1" CornerRadius="8" Padding="7,2" Margin="8,0,0,0" VerticalAlignment="Center">
                        <TextBlock Text="V7" Foreground="#E0F2FE" FontFamily="Consolas" FontWeight="Bold" FontSize="10" Effect="{StaticResource TextLegibilityShadow}"/>
                    </Border>
                </StackPanel>
                <Button x:Name="BtnHelpPrompt" Content="Help" Style="{StaticResource GlassRectBtn}"
                        MinWidth="58" Height="27" Padding="10,4" HorizontalAlignment="Right"
                        ToolTip="Copy a complete AetherRoute support prompt for your AI assistant"/>
            </Grid>

            <!-- Broad 2-Column Content Area -->
        <Grid x:Name="RoutingPanel" Grid.Row="1">
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="340"/>
                    <ColumnDefinition Width="16"/>
                    <ColumnDefinition Width="*"/>
                </Grid.ColumnDefinitions>

                <!-- Left Column: Mode, Link Benchmark, Recommendation, Controls -->
                <StackPanel Grid.Column="0">
                    <!-- Segmented Mode Selector (Rounded Rect) -->
                    <Border Background="#16FFFFFF" BorderBrush="#62FFFFFF" BorderThickness="1" CornerRadius="16" Padding="4" Margin="0,0,0,14">
                        <Grid>
                            <Grid.ColumnDefinitions>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="*"/>
                                <ColumnDefinition Width="*"/>
                            </Grid.ColumnDefinitions>
                            <Button x:Name="BtnModeSplit" Grid.Column="0" Content="Split Route" Style="{StaticResource SegmentBtn}" Background="#30FFFFFF" BorderBrush="#55FFFFFF" Foreground="#FFFFFF" FontWeight="SemiBold"/>
                            <Button x:Name="BtnModeWifi" Grid.Column="1" Content="Wi-Fi Only" Style="{StaticResource SegmentBtn}" Margin="4,0"/>
                            <Button x:Name="BtnModeEth" Grid.Column="2" Content="Ethernet Only" Style="{StaticResource SegmentBtn}"/>
                        </Grid>
                    </Border>

                    <Button x:Name="BtnTetherless" Content="Tetherless relay · Off" Visibility="Collapsed"
                            Style="{StaticResource GlassRectBtn}" Margin="0,0,0,8" Padding="10,4"
                            HorizontalAlignment="Left" ToolTip="Open relay settings. Activate routing on the main screen to start; voice UDP stays on Wi-Fi."/>

                    <!-- Link Benchmark Header -->
                    <Grid Margin="0,0,0,8">
                        <TextBlock Text="LINK BENCHMARK" Foreground="#F8FAFC" FontFamily="Segoe UI" FontWeight="SemiBold" FontSize="11" VerticalAlignment="Center" Effect="{StaticResource TextLegibilityShadow}"/>
                        <Button x:Name="BtnTestLinks" Content="Test Links" Style="{StaticResource GlassRectBtn}" Foreground="#E0F2FE" Background="#2C38BDF8" BorderBrush="#6638BDF8" Padding="11,4" HorizontalAlignment="Right"/>
                    </Grid>

                    <!-- Side-by-Side Adapter Cards -->
                    <Grid Margin="0,0,0,10">
                        <Grid.ColumnDefinitions>
                            <ColumnDefinition Width="*"/>
                            <ColumnDefinition Width="10"/>
                            <ColumnDefinition Width="*"/>
                        </Grid.ColumnDefinitions>

                        <!-- Wi-Fi Card -->
                        <Border Grid.Column="0" Background="{StaticResource GlassPanelBrush}" BorderBrush="#62FFFFFF" BorderThickness="1" CornerRadius="19" Padding="12,11">
                            <StackPanel>
                                <StackPanel Orientation="Horizontal" Margin="0,0,0,4">
                                    <Ellipse x:Name="WifiDot" Width="8" Height="8" Fill="#CBD5E1" VerticalAlignment="Center" Margin="0,0,6,0"/>
                                    <TextBlock Text="Wi-Fi" Foreground="#FFFFFF" FontFamily="Segoe UI" FontWeight="SemiBold" FontSize="13" Effect="{StaticResource TextLegibilityShadow}"/>
                                </StackPanel>
                                <TextBlock x:Name="WifiSubText" Text="Scanning..." Foreground="#E2E8F0" FontFamily="Segoe UI" FontSize="11" TextTrimming="CharacterEllipsis" Margin="0,0,0,8" Effect="{StaticResource TextLegibilityShadow}"/>
                                <Grid>
                                    <TextBlock x:Name="WifiPingText" Text="— ms" Foreground="#7DD3FC" FontFamily="Consolas" FontWeight="Bold" FontSize="15" HorizontalAlignment="Left" Effect="{StaticResource TextLegibilityShadow}"/>
                                    <TextBlock x:Name="WifiLossText" Text="—% loss" Foreground="#F8FAFC" FontFamily="Consolas" FontSize="11" HorizontalAlignment="Right" VerticalAlignment="Center" Effect="{StaticResource TextLegibilityShadow}"/>
                                </Grid>
                            </StackPanel>
                        </Border>

                        <!-- Ethernet / USB Card -->
                        <Border Grid.Column="2" Background="{StaticResource GlassPanelBrush}" BorderBrush="#62FFFFFF" BorderThickness="1" CornerRadius="19" Padding="12,11">
                            <StackPanel>
                                <StackPanel Orientation="Horizontal" Margin="0,0,0,4">
                                    <Ellipse x:Name="EthDot" Width="8" Height="8" Fill="#CBD5E1" VerticalAlignment="Center" Margin="0,0,6,0"/>
                                    <TextBlock Text="Ethernet / USB" Foreground="#FFFFFF" FontFamily="Segoe UI" FontWeight="SemiBold" FontSize="13" Effect="{StaticResource TextLegibilityShadow}"/>
                                </StackPanel>
                                <TextBlock x:Name="EthSubText" Text="Scanning..." Foreground="#E2E8F0" FontFamily="Segoe UI" FontSize="11" TextTrimming="CharacterEllipsis" Margin="0,0,0,8" Effect="{StaticResource TextLegibilityShadow}"/>
                                <Grid>
                                    <TextBlock x:Name="EthPingText" Text="— ms" Foreground="#7DD3FC" FontFamily="Consolas" FontWeight="Bold" FontSize="15" HorizontalAlignment="Left" Effect="{StaticResource TextLegibilityShadow}"/>
                                    <TextBlock x:Name="EthLossText" Text="—% loss" Foreground="#F8FAFC" FontFamily="Consolas" FontSize="11" HorizontalAlignment="Right" VerticalAlignment="Center" Effect="{StaticResource TextLegibilityShadow}"/>
                                </Grid>
                            </StackPanel>
                        </Border>
                    </Grid>

                    <!-- Smart Recommendation Banner (Rounded Rect) -->
                    <Border x:Name="RecBanner" Background="#2830D158" BorderBrush="#6630D158" BorderThickness="1" CornerRadius="15" Padding="12,8" Margin="0,0,0,14">
                        <Grid>
                            <TextBlock x:Name="RecText" Text="Run Test Links to compare Wi-Fi vs Ethernet/USB" Foreground="#ECFDF5" FontFamily="Segoe UI" FontWeight="SemiBold" FontSize="11" VerticalAlignment="Center" TextTrimming="CharacterEllipsis" Margin="0,0,60,0" Effect="{StaticResource TextLegibilityShadow}"/>
                            <Button x:Name="BtnApplyBest" Content="Apply" Style="{StaticResource GlassRectBtn}" Background="#4530D158" BorderBrush="#6630D158" Foreground="#ECFDF5" Padding="10,3" HorizontalAlignment="Right" Visibility="Collapsed"/>
                        </Grid>
                    </Border>

                    <!-- Primary Action & Footer (Rounded Rect) -->
                    <Button x:Name="BtnActivate" Content="ACTIVATE ROUTING" Style="{StaticResource PrimaryGlassBtn}" Height="46" Margin="0,0,0,10" BorderBrush="#6638BDF8">
                        <Button.Background>
                            <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                                <GradientStop Color="#FF0EA5E9" Offset="0"/>
                                <GradientStop Color="#FF14B8A6" Offset="1"/>
                            </LinearGradientBrush>
                        </Button.Background>
                    </Button>

                    <Button x:Name="BtnClose" Content="Restore Network &amp; Exit" Style="{StaticResource FooterGlassBtn}" Height="36"/>
                </StackPanel>

                <!-- Right Column: Transparent Glass Engine Status & Live Console (Zero Black Fill) -->
                <Border Grid.Column="2" Background="{StaticResource GlassPanelBrush}" BorderBrush="#62FFFFFF" BorderThickness="1" CornerRadius="23" Padding="15,13">
                    <Grid>
                        <Grid.RowDefinitions>
                            <RowDefinition Height="Auto"/>
                            <RowDefinition Height="Auto"/>
                            <RowDefinition Height="*"/>
                        </Grid.RowDefinitions>

                        <StackPanel Grid.Row="0" Orientation="Horizontal" Margin="0,0,0,8">
                            <Ellipse x:Name="StatusDot" Width="8" Height="8" Fill="#FF453A" VerticalAlignment="Center" Margin="0,0,8,0"/>
                            <TextBlock x:Name="LockStatus" Text="IDLE • Ready" Foreground="#FFFFFF" FontFamily="Consolas" FontWeight="Bold" FontSize="12" Effect="{StaticResource TextLegibilityShadow}"/>
                        </StackPanel>

                        <Border Grid.Row="1" Background="#26FFFFFF" BorderBrush="#55FFFFFF" BorderThickness="1" CornerRadius="13" Padding="9,6" Margin="0,0,0,10">
                            <TextBlock x:Name="RouteSummaryText" Text="Split: Game /32 → Wi-Fi (6) | Default → USB (25)" Foreground="#F8FAFC" FontFamily="Consolas" FontSize="10" TextTrimming="CharacterEllipsis" Effect="{StaticResource TextLegibilityShadow}"/>
                        </Border>

                        <ScrollViewer Grid.Row="2" VerticalScrollBarVisibility="Auto">
                            <TextBlock x:Name="ConsoleLog" Text="Running link test..." Foreground="#F8FAFC" FontFamily="Consolas" FontSize="11" TextWrapping="Wrap" LineHeight="17"/>
                        </ScrollViewer>
                    </Grid>
                </Border>
            </Grid>
            <Border x:Name="RelayPanel" Grid.Row="1" Visibility="Collapsed" Focusable="True"
                    Background="{StaticResource GlassPanelBrush}" BorderBrush="#62FFFFFF" BorderThickness="1" CornerRadius="23"
                    Padding="16,12" Width="480" HorizontalAlignment="Center" VerticalAlignment="Stretch">
                <Grid TextBlock.Foreground="#F8FAFC" TextBlock.FontFamily="Segoe UI">
                    <Grid.RowDefinitions>
                        <RowDefinition Height="Auto"/>
                        <RowDefinition Height="*"/>
                        <RowDefinition Height="Auto"/>
                    </Grid.RowDefinitions>
                    <StackPanel Grid.Row="0">
                        <TextBlock Text="Tetherless relay" FontSize="18" FontWeight="SemiBold" Margin="0,0,0,6"/>
                        <CheckBox x:Name="RelayEnabled" Foreground="#F8FAFC" Content="Use Tetherless relay in Wi-Fi Only" Margin="0,0,0,6" Cursor="Hand">
                        <CheckBox.Template>
                            <ControlTemplate TargetType="CheckBox">
                                <StackPanel Orientation="Horizontal" Background="Transparent">
                                    <Border x:Name="MarkBox" Height="16" Width="16" CornerRadius="8" Margin="0,0,8,0"
                                            BorderBrush="#FF9FB8C8" BorderThickness="1" Background="#20FFFFFF">
                                        <Path x:Name="Check" Data="M 2,5 L 5,8 L 10,2" Stroke="#176B85"
                                              StrokeThickness="1.6" HorizontalAlignment="Center" VerticalAlignment="Center" Visibility="Hidden"/>
                                    </Border>
                                    <ContentPresenter VerticalAlignment="Center"/>
                                </StackPanel>
                                <ControlTemplate.Triggers>
                                    <Trigger Property="IsChecked" Value="True">
                                        <Setter TargetName="MarkBox" Property="Background" Value="#FF86C9E2"/>
                                        <Setter TargetName="Check" Property="Visibility" Value="Visible"/>
                                    </Trigger>
                                    <Trigger Property="IsKeyboardFocused" Value="True">
                                        <Setter TargetName="MarkBox" Property="BorderBrush" Value="#FFFFFF"/>
                                    </Trigger>
                                </ControlTemplate.Triggers>
                            </ControlTemplate>
                        </CheckBox.Template>
                        </CheckBox>
                    </StackPanel>
                    <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                        <StackPanel TextBlock.Foreground="#F8FAFC" TextBlock.FontFamily="Segoe UI">
                            <TextBlock Text="Fallback relay HTTPS address" Margin="0,0,0,4"/>
                            <Border Background="#1AFFFFFF" BorderBrush="#55FFFFFF" BorderThickness="1" CornerRadius="14">
                                <TextBox x:Name="RelayAddress" Background="Transparent" BorderThickness="0" Foreground="#FFFFFF"
                                         Padding="9,6" CaretBrush="White" ToolTip="Your Render relay HTTPS URL"/>
                            </Border>
                            <TextBlock Text="Primary Cloudflare Worker URL (optional)" Margin="0,7,0,4"/>
                            <Border Background="#1AFFFFFF" BorderBrush="#55FFFFFF" BorderThickness="1" CornerRadius="14">
                                <TextBox x:Name="WorkerAddress" Background="Transparent" BorderThickness="0" Foreground="#FFFFFF"
                                         Padding="9,6" CaretBrush="White" ToolTip="Deployed Worker HTTPS URL; Render is used automatically if it fails"/>
                            </Border>
                            <TextBlock Text="TUNNEL_KEY" Margin="0,7,0,4"/>
                            <Border Background="#1AFFFFFF" BorderBrush="#55FFFFFF" BorderThickness="1" CornerRadius="14">
                                <PasswordBox x:Name="RelaySecret" Background="Transparent" BorderThickness="0" Foreground="#FFFFFF"
                                             CaretBrush="White" Padding="9,6"/>
                            </Border>
                            <TextBlock Text="No Windows HTTP proxy is set. The relay temporarily redirects Wi-Fi DNS for listed hostnames and carries matching TCP connections over Render or Cloudflare. Your previous DNS settings are restored when routing stops."
                                       TextWrapping="Wrap" Foreground="#E2E8F0" Margin="0,8,0,6"/>
                            <Border Background="#FFFFF3D3" BorderBrush="#FFF0CA69" BorderThickness="1" CornerRadius="13" Padding="9,7" Margin="0,0,0,7">
                                <StackPanel>
                                    <TextBlock Text="Voice chat limitation" Foreground="#FDE68A" FontWeight="SemiBold" Margin="0,0,0,3"/>
                                    <TextBlock Text="Tetherless relay carries TCP only. Valorant voice uses UDP, so Wi-Fi Only relay does not tunnel voice or fix UDP blocked by Wi-Fi. Voice stays on the normal Wi-Fi path. Split Route handles detected game UDP separately, but voice is not guaranteed."
                                               TextWrapping="Wrap" Foreground="#7A4C11"/>
                                </StackPanel>
                            </Border>
                            <TextBlock Text="Custom game hostnames and direct CDN bypasses can be set below. Apps use normal DNS/TLS; no app proxy setting is required. Browser Secure DNS can bypass local DNS routing."
                                       TextWrapping="Wrap" Foreground="#FDE68A"/>
                            <Button x:Name="BtnCustomDomains" Content="Custom game domains…" Style="{StaticResource GlassRectBtn}"
                                    HorizontalAlignment="Left" Padding="12,5" Margin="0,8,0,0"/>
                            <TextBlock x:Name="RelayIssue" TextWrapping="Wrap" Foreground="#FDA4AF" Margin="0,5,0,0"/>
                        </StackPanel>
                    </ScrollViewer>
                    <DockPanel Grid.Row="2" Margin="0,8,0,0" LastChildFill="False">
                        <Button x:Name="BtnRenderSetup" Content="Setup help" Style="{StaticResource GlassRectBtn}"
                                DockPanel.Dock="Left" Padding="9,6"/>
                        <StackPanel Orientation="Horizontal" DockPanel.Dock="Right">
                        <Button x:Name="BtnRelayTest" Content="Test key" Style="{StaticResource GlassRectBtn}"
                                Padding="9,6" Margin="0,0,6,0"/>
                        <Button x:Name="BtnRelayCancel" Content="Cancel" Style="{StaticResource GlassRectBtn}"
                                Padding="10,6" Margin="0,0,6,0"/>
                        <Button x:Name="BtnRelaySave" Content="Save" Style="{StaticResource PrimaryGlassBtn}" MinWidth="68" Height="32"/>
                        </StackPanel>
                    </DockPanel>
                </Grid>
            </Border>
        </Grid>
    </Border>
</Window>
"@;

$reader = (New-Object System.Xml.XmlNodeReader $xaml);
$window = [System.Windows.Markup.XamlReader]::Load($reader);



function Update-GlassGeometry($glassWindow) {
    $state = $glassWindow.Tag;
    if (-not $state.Geometry) { return; }
    $state.Glass.Sync();
    $dpi = [System.Windows.Media.VisualTreeHelper]::GetDpi($glassWindow);
    $surface = $glassWindow.FindName("RootShell");
    if (-not $surface) { $surface = $glassWindow.FindName("CustomRoot"); }
    if (-not $surface) { $surface = $glassWindow.Content; }
    if (-not $surface -or -not ($surface -is [System.Windows.Controls.Border])) { return; }
    $radius = $surface.CornerRadius.TopLeft;
    $size = [System.Numerics.Vector2]::new($state.Glass.Width, $state.Glass.Height);
    $state.Visual.Size = $size;
    $state.Geometry.Size = $size;
    $state.Geometry.CornerRadius = [System.Numerics.Vector2]::new($radius * $dpi.DpiScaleX, $radius * $dpi.DpiScaleY);
}

function Close-GlassBackdrop($glassWindow) {
    $state = $glassWindow.Tag;
    $glassWindow.Tag = $null;
    if ($state.Target) {
        $state.Target.Root = $null;
        $state.Target.Dispose();
    }
    if ($state.Compositor) { $state.Compositor.Dispose(); }
    if ($state.Glass) { $state.Glass.Dispose(); }
}

function Add-GlassBackdrop($glassWindow) {
    $glassWindow.Add_SourceInitialized({
        param($sender, $eventArgs)
        $ErrorActionPreference = "Stop";
        $state = @{};
        $sender.Tag = $state;
        try {
            Add-Type -AssemblyName System.Numerics;
            [AetherGlass]::InitializeDispatcher();
            $handle = [System.Windows.Interop.WindowInteropHelper]::new($sender).Handle;
            $state.Glass = [AetherGlass]::new($handle);
            $state.Compositor = [Windows.UI.Composition.Compositor, Windows.UI, ContentType=WindowsRuntime]::new();
            $state.Target = $state.Glass.CreateTarget($state.Compositor) -as [Windows.UI.Composition.Desktop.DesktopWindowTarget, Windows.UI, ContentType=WindowsRuntime];
            if (-not $state.Target) { throw "Could not create the compositor target."; }

            $container = $state.Compositor.CreateContainerVisual();
            $state.Visual = $state.Compositor.CreateSpriteVisual();
            $state.Geometry = $state.Compositor.CreateRoundedRectangleGeometry();
            $state.Visual.Clip = $state.Compositor.CreateGeometricClip($state.Geometry);
            $state.Visual.Brush = $state.Compositor.CreateHostBackdropBrush();
            $container.Children.InsertAtBottom($state.Visual);
            Update-GlassGeometry $sender;
            $state.Target.Root = $container;
            $state.Glass.TrackWindow();
        } catch {
            Write-Verbose "Glass backdrop unavailable: $($_.Exception.Message)";
            Close-GlassBackdrop $sender;
            $surface = $sender.FindName("RootShell");
            if (-not $surface) { $surface = $sender.FindName("CustomRoot"); }
            if (-not $surface) { $surface = $sender.Content; }
            if ($surface -is [System.Windows.Controls.Border]) {
                $converter = [System.Windows.Media.BrushConverter]::new();
                $surface.Background = $converter.ConvertFromString("#26FFFFFF");
                $surface.BorderBrush = $converter.ConvertFromString("#FFB8CAD8");
            }
        }
    });
    $glassWindow.Add_Loaded({ param($sender, $eventArgs) Update-GlassGeometry $sender; });
    $glassWindow.Add_SizeChanged({ param($sender, $eventArgs) Update-GlassGeometry $sender; });
    $glassWindow.Add_DpiChanged({ param($sender, $eventArgs) Update-GlassGeometry $sender; });
    $glassWindow.Add_Closed({ param($sender, $eventArgs) Close-GlassBackdrop $sender; });
}



Add-GlassBackdrop $window;

# --- Bind Elements ---
$TitleBar         = $window.FindName("TitleBar");
$BtnDotClose      = $window.FindName("BtnDotClose");
$BtnDotMin        = $window.FindName("BtnDotMin");
$BtnDotBench      = $window.FindName("BtnDotBench");
$BtnHelpPrompt    = $window.FindName("BtnHelpPrompt");
$BtnModeSplit     = $window.FindName("BtnModeSplit");
$BtnModeWifi      = $window.FindName("BtnModeWifi");
$BtnTetherless    = $window.FindName("BtnTetherless");
$RoutingPanel     = $window.FindName("RoutingPanel");
$RelayPanel       = $window.FindName("RelayPanel");
$RelayEnabled     = $window.FindName("RelayEnabled");
$RelayAddress     = $window.FindName("RelayAddress");
$WorkerAddress    = $window.FindName("WorkerAddress");
$RelaySecret      = $window.FindName("RelaySecret");
$RelayIssue       = $window.FindName("RelayIssue");
$BtnRelayTest     = $window.FindName("BtnRelayTest");
$BtnRelaySave     = $window.FindName("BtnRelaySave");
$BtnRelayCancel   = $window.FindName("BtnRelayCancel");
$BtnCustomDomains = $window.FindName("BtnCustomDomains");
$BtnModeEth       = $window.FindName("BtnModeEth");
$BtnTestLinks     = $window.FindName("BtnTestLinks");
$WifiDot          = $window.FindName("WifiDot");
$WifiSubText      = $window.FindName("WifiSubText");
$WifiPingText     = $window.FindName("WifiPingText");
$WifiLossText     = $window.FindName("WifiLossText");
$EthDot           = $window.FindName("EthDot");
$EthSubText       = $window.FindName("EthSubText");
$EthPingText      = $window.FindName("EthPingText");
$EthLossText      = $window.FindName("EthLossText");
$RecBanner        = $window.FindName("RecBanner");
$RecText          = $window.FindName("RecText");
$BtnApplyBest     = $window.FindName("BtnApplyBest");
$StatusDot        = $window.FindName("StatusDot");
$LockStatus       = $window.FindName("LockStatus");
$RouteSummaryText = $window.FindName("RouteSummaryText");
$ConsoleLog       = $window.FindName("ConsoleLog");
$BtnActivate      = $window.FindName("BtnActivate");
$window.FindName("BtnRelaySave").Background = $BtnActivate.Background;
$window.FindName("BtnRelaySave").BorderBrush = $BtnActivate.BorderBrush;
$BtnClose         = $window.FindName("BtnClose");

$script:isActive = $false;
$script:selectedMode = "Split";
$script:recommendedMode = $null;
$script:wifiIndex = $null;
$script:wifiName = $null;
$script:wifiGateway = $null;
$script:usbIndex = $null;
$script:usbName = $null;
$script:usbIp = $null;
$script:routesFile = "$env:TEMP\AetherRoute_ActiveRoutes.txt";

$script:sync = [hashtable]::Synchronized(@{
    Active        = $false
    UsbIp         = $null
    WifiIndex     = $null
    WifiGateway   = $null
    RoutesFile    = $script:routesFile
    RoutedIps     = [System.Collections.ArrayList]::Synchronized((New-Object System.Collections.ArrayList))
    RoutedCidrs   = [System.Collections.ArrayList]::Synchronized((New-Object System.Collections.ArrayList))
    UnlatchedIps  = [System.Collections.ArrayList]::Synchronized((New-Object System.Collections.ArrayList))
    LatestMatchIp = $null
    LogQueue      = [System.Collections.Queue]::Synchronized((New-Object System.Collections.Queue))
    BenchResult   = $null
});
$script:snifferPs = $null;
$script:snifferRunspace = $null;
$script:benchPs = $null;

$script:benchRunning = $false;
$script:activation = $null;
$script:relayOptions = $null;
$script:transparentRelay = $null;
$script:relayCheck = $null;
$script:relayProfilePath = Join-Path ([Environment]::GetFolderPath("LocalApplicationData")) "AetherRoute\relay-personal.json";
$script:relayDnsSnapshot = $null;
$script:relayDnsStatePath = $null;
$script:customDomainsPath = Join-Path ([Environment]::GetFolderPath("LocalApplicationData")) "AetherRoute\custom-domains.txt";
$script:directDomainsPath = Join-Path ([Environment]::GetFolderPath("LocalApplicationData")) "AetherRoute\direct-domains.txt";
$script:domainsDirectory = $PSScriptRoot;
if (-not $script:domainsDirectory) { $script:domainsDirectory = Split-Path ([Diagnostics.Process]::GetCurrentProcess().MainModule.FileName); }
$script:defaultDomainsPath = Join-Path $script:domainsDirectory "domains.txt";
$script:defaultDirectDomainsPath = Join-Path $script:domainsDirectory "direct-domains.txt";
$script:renderOnlyDomainsPath = Join-Path $script:domainsDirectory "render-only-domains.txt";
$script:cloudflareOnlyDomainsPath = Join-Path $script:domainsDirectory "cloudflare-only-domains.txt";
$script:customDomainsDialog = $null;
$script:closeRequested = $false;
$script:watchdog = $null;
$script:watchdogPath = $null;
$script:logVersion = 0;
$script:displayedLogVersion = 0;
$script:logLines = [System.Collections.Generic.Queue[string]]::new();

# --- System Tray Integration ---
$notifyIcon = New-Object System.Windows.Forms.NotifyIcon;
try {
    $exePath = [System.Diagnostics.Process]::GetCurrentProcess().MainModule.FileName;
    $notifyIcon.Icon = [System.Drawing.Icon]::ExtractAssociatedIcon($exePath);
} catch {
    $notifyIcon.Icon = [System.Drawing.SystemIcons]::Shield;
}
$notifyIcon.Text = "AetherRoute V7";
$notifyIcon.Visible = $false;

$contextMenu = New-Object System.Windows.Forms.ContextMenu;
$menuShow = New-Object System.Windows.Forms.MenuItem("Show AetherRoute");
$menuRestore = New-Object System.Windows.Forms.MenuItem("Restore Network");
$menuExit = New-Object System.Windows.Forms.MenuItem("Exit Completely");
$contextMenu.MenuItems.Add($menuShow) | Out-Null;
$contextMenu.MenuItems.Add($menuRestore) | Out-Null;
$contextMenu.MenuItems.Add("-") | Out-Null;
$contextMenu.MenuItems.Add($menuExit) | Out-Null;
$notifyIcon.ContextMenu = $contextMenu;

function Log($msg) {
    $time = (Get-Date).ToString("HH:mm:ss");
    $script:logVersion++;
    $script:logLines.Enqueue("[$time] $msg");
    if ($script:logLines.Count -gt 100) { [void]$script:logLines.Dequeue(); }
}

function Set-Brush($colorHex) {
    return (New-Object System.Windows.Media.BrushConverter).ConvertFromString($colorHex);
}

function Select-RoutingMode([string]$mode) {
    if ($script:isActive -or $script:activation) {
        Log "Restore network first before changing routing mode.";
        return;
    }
    $script:selectedMode = $mode;
    $BtnTetherless.Visibility = if ($mode -eq "WiFi") { "Visible" } else { "Collapsed" };
    $activeBg = Set-Brush "#30FFFFFF";
    $activeBd = Set-Brush "#55FFFFFF";
    $activeFg = Set-Brush "#1D4B62";
    $idleBg   = [System.Windows.Media.Brushes]::Transparent;
    $idleFg   = Set-Brush "#E2E8F0";

    foreach ($pair in @(
        @{ Btn = $BtnModeSplit; Key = "Split" },
        @{ Btn = $BtnModeWifi;  Key = "WiFi" },
        @{ Btn = $BtnModeEth;   Key = "Ethernet" }
    )) {
        if ($pair.Key -eq $mode) {
            $pair.Btn.Background = $activeBg;
            $pair.Btn.BorderBrush = $activeBd;
            $pair.Btn.Foreground = $activeFg;
            $pair.Btn.FontWeight = "SemiBold";
        } else {
            $pair.Btn.Background = $idleBg;
            $pair.Btn.BorderBrush = $idleBg;
            $pair.Btn.Foreground = $idleFg;
            $pair.Btn.FontWeight = "Medium";
        }
    }

    if ($mode -eq "Split") {
        $RouteSummaryText.Text = "Split: Game /32 → Wi-Fi (6) | Default → USB (25)";
    } elseif ($mode -eq "WiFi") {
        $RouteSummaryText.Text = "Wi-Fi Only: All traffic → Wi-Fi (10), WLAN tuned";
    } else {
        $RouteSummaryText.Text = "Ethernet Only: All traffic → Eth/USB (10)";
    }
}

function Get-ActiveNetworkLinks {
    $adapters = Get-NetAdapter | Where-Object { $_.Status -eq "Up" };
    $wifi = $adapters | Where-Object { $_.InterfaceType -eq 71 } | Select-Object -First 1;
    $wifiConfig = if ($wifi) { Get-NetIPConfiguration -InterfaceIndex $wifi.ifIndex -ErrorAction SilentlyContinue };

    $usb = $null;
    $usbConfig = $null;
    $excludePattern = "vEthernet|Bluetooth|VMware|VirtualBox|Loopback|TAP|TUN|VPN|WireGuard|Tailscale|ZeroTier|HotspotShield";
    foreach ($adapter in $adapters) {
        if ($adapter.ifIndex -eq $wifi.ifIndex -or
            $adapter.Name -match $excludePattern -or $adapter.InterfaceDescription -match $excludePattern) {
            continue;
        }
        $config = Get-NetIPConfiguration -InterfaceIndex $adapter.ifIndex -ErrorAction SilentlyContinue;
        if ($config.IPv4Address -and $config.IPv4DefaultGateway) {
            $usb = $adapter;
            $usbConfig = $config;
            break;
        }
    }

    return @{ Wifi = $wifi; WifiConfig = $wifiConfig; Usb = $usb; UsbConfig = $usbConfig };
}

function Stop-UdpSniffer {
    $script:sync.Active = $false;
    if ($script:snifferPs) {
        try { $script:snifferPs.Stop(); } catch {}
        try { $script:snifferPs.Dispose(); } catch {}
        $script:snifferPs = $null;
    }
    if ($script:snifferRunspace) {
        try { $script:snifferRunspace.Close(); } catch {}
        try { $script:snifferRunspace.Dispose(); } catch {}
        $script:snifferRunspace = $null;
    }
}

function Start-UdpSniffer {
    Stop-UdpSniffer;

    $script:sync.Active = $true;
    $script:sync.UsbIp = $script:usbIp;
    $script:sync.WifiIndex = $script:wifiIndex;
    $script:sync.WifiGateway = $script:wifiGateway;
    $script:sync.LatestMatchIp = $null;
    $script:displayedMatchIp = $null;
    $script:sync.RoutedIps.Clear();
    $script:sync.UnlatchedIps.Clear();

    $rs = [runspacefactory]::CreateRunspace();
    $rs.Open();
    $rs.SessionStateProxy.SetVariable("sync", $script:sync);

    $ps = [PowerShell]::Create();
    $ps.Runspace = $rs;
    [void]$ps.AddScript({
        $ErrorActionPreference = "SilentlyContinue";
        $targetProcs = @("VALORANT-Win64-Shipping", "VALORANT", "cs2", "eFootball");
        $ignoredPorts = @{ 53 = $true; 123 = $true; 443 = $true; 1900 = $true; 5353 = $true };
        $privateRegex = "^(127\.|0\.|192\.168\.|10\.|172\.(1[6-9]|2[0-9]|3[0-1])\.|169\.254\.|(22[4-9]|23[0-9]|24[0-9]|25[0-5])\.)";

        $sock = $null;
        $buf = New-Object byte[] 65535;
        $counts = @{};
        $leakCounts = @{};
        $gamePorts = @{};
        $portSw = [System.Diagnostics.Stopwatch]::StartNew();
        $lastPortRefresh = -1000;
        $sync.LogQueue.Enqueue("Sniffer armed on $($sync.UsbIp) (continuous, zero-stop).");

        try {
            while ($sync.Active) {
                $elapsed = $portSw.ElapsedMilliseconds;
                if (($elapsed - $lastPortRefresh) -ge 400) {
                    $lastPortRefresh = $elapsed;
                    $pids = Get-Process -Name $targetProcs -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Id;
                    $newPorts = @{};
                    if ($pids) {
                        $endpoints = Get-NetUDPEndpoint -OwningProcess $pids -ErrorAction SilentlyContinue;
                        foreach ($ep in $endpoints) {
                            if ($ep.LocalPort -gt 0) {
                                $newPorts[[int]$ep.LocalPort] = $true;
                            }
                        }
                    }
                    $gamePorts = $newPorts;
                }

                if ($gamePorts.Count -eq 0) {
                    if ($sock) { try { $sock.Close(); $sock.Dispose(); } catch {} $sock = $null; }
                    Start-Sleep -Milliseconds 350;
                    continue;
                }

                if (-not $sock) {
                    try {
                        $sock = New-Object System.Net.Sockets.Socket(
                            [System.Net.Sockets.AddressFamily]::InterNetwork,
                            [System.Net.Sockets.SocketType]::Raw,
                            [System.Net.Sockets.ProtocolType]::IP
                        );
                        $sock.Bind((New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Parse($sync.UsbIp), 0)));
                        $sock.SetSocketOption([System.Net.Sockets.SocketOptionLevel]::IP, [System.Net.Sockets.SocketOptionName]::HeaderIncluded, $true);
                        $inBytes = [byte[]](1, 0, 0, 0);
                        $outBytes = [byte[]](0, 0, 0, 0);
                        [void]$sock.IOControl([System.Net.Sockets.IOControlCode]::ReceiveAll, $inBytes, $outBytes);
                        $sock.ReceiveTimeout = 50;
                    } catch {
                        $sync.LogQueue.Enqueue("ERROR: Raw sniffer failed ($($_.Exception.Message)).");
                        if ($sock) { try { $sock.Dispose(); } catch {} $sock = $null; }
                        Start-Sleep -Milliseconds 1500;
                        continue;
                    }
                }

                try {
                    $len = $sock.Receive($buf, 0, $buf.Length, [System.Net.Sockets.SocketFlags]::None);
                    if ($len -lt 28) { continue; }
                    if (($buf[0] -shr 4) -ne 4) { continue; }
                    $ihl = ($buf[0] -band 0x0F) * 4;
                    if ($ihl -lt 20 -or $len -lt ($ihl + 8)) { continue; }
                    if ($buf[9] -ne 17) { continue; }

                    $srcIp = "$($buf[12]).$($buf[13]).$($buf[14]).$($buf[15])";
                    $dstIp = "$($buf[16]).$($buf[17]).$($buf[18]).$($buf[19])";
                    $srcPort = ([int]$buf[$ihl] -shl 8) -bor [int]$buf[$ihl + 1];
                    $dstPort = ([int]$buf[$ihl + 2] -shl 8) -bor [int]$buf[$ihl + 3];

                    $remoteIp = $null;
                    $remotePort = 0;
                    if ($srcIp -eq $sync.UsbIp -and $gamePorts.ContainsKey($srcPort)) {
                        $remoteIp = $dstIp; $remotePort = $dstPort;
                    } elseif ($dstIp -eq $sync.UsbIp -and $gamePorts.ContainsKey($dstPort)) {
                        $remoteIp = $srcIp; $remotePort = $srcPort;
                    } else {
                        continue;
                    }

                    if ($ignoredPorts.ContainsKey($remotePort) -or ($remoteIp -match $privateRegex)) { continue; }

                    if (-not $sync.RoutedIps.Contains($remoteIp)) {
                        $c = if ($counts.ContainsKey($remoteIp)) { $counts[$remoteIp] + 1 } else { 1 };
                        $counts[$remoteIp] = $c;
                        if ($c -ge 2) {
                            try {
                                New-NetRoute -DestinationPrefix "$remoteIp/32" -InterfaceIndex $sync.WifiIndex -NextHop $sync.WifiGateway -RouteMetric 1 -PolicyStore ActiveStore -ErrorAction Stop | Out-Null;
                                [void]$sync.RoutedIps.Add($remoteIp);
                                Add-Content -Path $sync.RoutesFile -Value $remoteIp -ErrorAction SilentlyContinue;
                                $sync.LatestMatchIp = $remoteIp;
                                $sync.LogQueue.Enqueue("Match Server: $remoteIp ($c pkts) -> Wi-Fi (metric 6).");
                            } catch {
                                if ($_.Exception.Message -match "exists|already") {
                                    [void]$sync.RoutedIps.Add($remoteIp);
                                } else {
                                    $sync.LogQueue.Enqueue("ERROR adding route for ${remoteIp}: $($_.Exception.Message)");
                                }
                            }
                        }
                    } elseif (-not $sync.UnlatchedIps.Contains($remoteIp)) {
                        $lc = if ($leakCounts.ContainsKey($remoteIp)) { $leakCounts[$remoteIp] + 1 } else { 1 };
                        $leakCounts[$remoteIp] = $lc;
                        if ($lc -eq 8) {
                            try {
                                netsh.exe advfirewall firewall add rule name="AetherRoute_Unlatch_$remoteIp" dir=out action=block protocol=UDP localip=$($sync.UsbIp) remoteip=$remoteIp | Out-Null;
                                [void]$sync.UnlatchedIps.Add($remoteIp);
                                Add-Content -Path $sync.RoutesFile -Value "FW:$remoteIp" -ErrorAction SilentlyContinue;
                                $sync.LogQueue.Enqueue("Unlatched Mobile UDP flow for $remoteIp -> forcing Wi-Fi.");
                            } catch {}
                        }
                    }
                } catch [System.Net.Sockets.SocketException] {}
            }
        } finally {
            if ($sock) { try { $sock.Close(); $sock.Dispose(); } catch {} }
        }
    });

    $script:snifferRunspace = $rs;
    $script:snifferPs = $ps;
    [void]$ps.BeginInvoke();
}

function Start-LinkBenchmark {
    if ($script:benchRunning) { return; }
    $script:benchRunning = $true;
    $BtnTestLinks.Content = "Testing...";
    $RecText.Text = "Testing Wi-Fi & Ethernet/USB ping + packet loss...";
    $BtnApplyBest.Visibility = "Collapsed";

    $ps = [PowerShell]::Create();
    [void]$ps.AddScript({
        param($sync, $linkDiscovery)
        $links = & ([scriptblock]::Create($linkDiscovery));
        $w = $links.Wifi;
        $u = $links.Usb;
        $wIp = if ($w) { $links.WifiConfig.IPv4Address | Select-Object -First 1 -ExpandProperty IPAddress } else { $null };
        $uIp = if ($u) { $links.UsbConfig.IPv4Address | Select-Object -First 1 -ExpandProperty IPAddress } else { $null };
        $wLabel = if ($w) { $w.Name } else { "Disconnected" };
        $uLabel = if ($u) { $u.Name } else { "Disconnected" };

        function Start-SourcePing($srcIp) {
            if (-not $srcIp) { return $null; }
            $psi = New-Object System.Diagnostics.ProcessStartInfo;
            $psi.FileName = "ping.exe";
            $psi.Arguments = "-S $srcIp -n 8 -w 900 1.1.1.1";
            $psi.RedirectStandardOutput = $true;
            $psi.UseShellExecute = $false;
            $psi.CreateNoWindow = $true;
            return [System.Diagnostics.Process]::Start($psi);
        }
        function Parse-PingResult($proc, $hadIp) {
            if (-not $hadIp -or -not $proc) { return @{ Up = $false; Avg = 9999; Jitter = 9999; Loss = 100 }; }
            $out = $proc.StandardOutput.ReadToEnd();
            $proc.WaitForExit();
            $proc.Dispose();
            $times = @();
            foreach ($m in [regex]::Matches($out, "time[=<](\d+)ms")) {
                $times += [int]$m.Groups[1].Value;
            }
            $lossMatch = [regex]::Match($out, "\((\d+)%\s+loss\)");
            $loss = if ($lossMatch.Success) { [int]$lossMatch.Groups[1].Value } else { 100 };
            if ($times.Count -eq 0) {
                return @{ Up = $true; Avg = 9999; Jitter = 9999; Loss = 100 };
            }
            $avg = [int][Math]::Round(($times | Measure-Object -Average).Average);
            $min = ($times | Measure-Object -Minimum).Minimum;
            $max = ($times | Measure-Object -Maximum).Maximum;
            return @{ Up = $true; Avg = $avg; Jitter = ($max - $min); Loss = $loss };
        }

        $wProc = Start-SourcePing $wIp;
        $uProc = Start-SourcePing $uIp;
        $wRes = Parse-PingResult $wProc ([bool]$wIp);
        $uRes = Parse-PingResult $uProc ([bool]$uIp);

        $sync.BenchResult = @{
            WifiLabel = $wLabel; Wifi = $wRes;
            EthLabel  = $uLabel; Eth  = $uRes
        };
    }).AddArgument($script:sync).AddArgument(${function:Get-ActiveNetworkLinks}.ToString());

    try {
        $script:benchHandle = $ps.BeginInvoke();
        $script:benchPs = $ps;
    } catch {
        $ps.Dispose();
        $script:benchRunning = $false;
        $BtnTestLinks.Content = "Test Links";
        $RecText.Text = "Link test failed. Try again.";
        Log "ERROR starting link test: $($_.Exception.Message)";
    }
}

function Restore-Network {
    if ($script:activation) { return; }

    $dnsRestored = $true;
    try { $dnsRestored = [bool](Restore-AetherDns); }
    catch {
        $dnsRestored = $false;
        Log "Could not restore the previous Wi-Fi DNS setting: $($_.Exception.GetBaseException().Message)";
    }

    if ($dnsRestored -and $script:transparentRelay) {
        try { $script:transparentRelay.Dispose(); } catch {}
        $script:transparentRelay = $null;
    }
    if (-not $script:isActive -and -not $script:watchdog -and -not (Test-Path -LiteralPath $script:routesFile) -and -not $script:relayDnsSnapshot) { return; }
    Log "Restoring original network state...";
    Stop-UdpSniffer;

    if (-not $script:wifiIndex -or -not $script:usbIndex) {
        $links = Get-ActiveNetworkLinks;
        if (-not $script:wifiIndex -and $links.Wifi) {
            $script:wifiIndex = $links.Wifi.ifIndex;
            $script:wifiName = $links.Wifi.Name;
        }
        if (-not $script:usbIndex -and $links.Usb) {
            $script:usbIndex = $links.Usb.ifIndex;
            $script:usbName = $links.Usb.Name;
        }
    }

    $ipsToRemove = @();
    $unlatchedToRemove = @();
    foreach ($ip in $script:sync.RoutedIps) { if ($ip) { $ipsToRemove += $ip; } }
    foreach ($cidr in $script:sync.RoutedCidrs) { if ($cidr) { $ipsToRemove += $cidr; } }
    foreach ($uip in $script:sync.UnlatchedIps) { if ($uip) { $unlatchedToRemove += $uip; } }
    if (Test-Path -LiteralPath $script:routesFile) {
        $fileIps = Get-Content -LiteralPath $script:routesFile -ErrorAction SilentlyContinue;
        foreach ($entry in $fileIps) {
            if (-not $entry) { continue; }
            if ($entry -match '^FW:(.+)$') {
                if ($unlatchedToRemove -notcontains $Matches[1]) { $unlatchedToRemove += $Matches[1]; }
            } elseif ($ipsToRemove -notcontains $entry) {
                $ipsToRemove += $entry;
            }
        }
        Remove-Item -LiteralPath $script:routesFile -Force -ErrorAction SilentlyContinue;
    }

    foreach ($uip in $unlatchedToRemove) {
        netsh.exe advfirewall firewall delete rule name="AetherRoute_Unlatch_$uip" | Out-Null;
    }

    if ($script:wifiIndex) {
        foreach ($entry in $ipsToRemove) {
            $prefix = if ($entry -match '/') { $entry } else { "$entry/32" };
            Remove-NetRoute -DestinationPrefix $prefix -InterfaceIndex $script:wifiIndex -Confirm:$false -ErrorAction SilentlyContinue | Out-Null;
        }
        Set-NetRoute -InterfaceIndex $script:wifiIndex -DestinationPrefix "0.0.0.0/0" -RouteMetric 0 -ErrorAction SilentlyContinue | Out-Null;
        Set-NetIPInterface -InterfaceIndex $script:wifiIndex -AutomaticMetric Enabled -ErrorAction SilentlyContinue | Out-Null;
    }
    if ($script:usbIndex) {
        Set-NetRoute -InterfaceIndex $script:usbIndex -DestinationPrefix "0.0.0.0/0" -RouteMetric 0 -ErrorAction SilentlyContinue | Out-Null;
        Set-NetIPInterface -InterfaceIndex $script:usbIndex -AutomaticMetric Enabled -ErrorAction SilentlyContinue | Out-Null;
    }
    $script:sync.RoutedIps.Clear();
    $script:sync.RoutedCidrs.Clear();
    $script:sync.UnlatchedIps.Clear();
    $script:sync.LatestMatchIp = $null;
    $script:displayedMatchIp = $null;

    Remove-NetQosPolicy -Name "AetherRoute_Valorant_VIP" -Confirm:$false -ErrorAction SilentlyContinue | Out-Null;

    if ($script:wifiName) {
        netsh wlan set autoconfig enabled=yes interface="$($script:wifiName)" | Out-Null;
        Enable-NetAdapterLso -Name $script:wifiName -IPv4 -ErrorAction SilentlyContinue | Out-Null;
    }
    if ($script:usbName) {
        Enable-NetAdapterLso -Name $script:usbName -IPv4 -ErrorAction SilentlyContinue | Out-Null;
    }

    Unregister-ScheduledTask -TaskName "AetherRoute_Failsafe" -Confirm:$false -ErrorAction SilentlyContinue | Out-Null;

    if ($dnsRestored -and $script:watchdog) {
        try { $script:watchdog.Kill(); [void]$script:watchdog.WaitForExit(500); } catch {}
        try { $script:watchdog.Dispose(); } catch {}
        $script:watchdog = $null;
        Remove-Item -LiteralPath $script:watchdogPath -Force -ErrorAction SilentlyContinue;
        $script:watchdogPath = $null;
    }

    if ($dnsRestored) {
        $script:isActive = $false;
        $BtnActivate.IsEnabled = $true;
        $BtnActivate.Content = "ACTIVATE ROUTING";
        $BtnActivate.BorderBrush = Set-Brush "#8838BDF8";
        $LockStatus.Text = "IDLE • Ready";
        $LockStatus.Foreground = Set-Brush "#FFFFFF";
        $StatusDot.Fill = Set-Brush "#FF453A";
        Log "Network restored cleanly.";
    } else {
        # Keep the loopback DNS relay and watchdog alive until DNS is restored, so routing stays usable.
        $script:isActive = $true;
        $BtnActivate.IsEnabled = $true;
        $BtnActivate.Content = "RETRY DNS RESTORE";
        $LockStatus.Text = "ACTIVE • Wi-Fi DNS restore failed; retry";
        $LockStatus.Foreground = Set-Brush "#8A5A11";
        $StatusDot.Fill = Set-Brush "#FF453A";
        Log "Warning: routes, QoS, WLAN tuning, and UDP sniffing were cleaned up, but local DNS and its watchdog remain active until DNS restoration succeeds.";
    }
}

# --- Event Handlers (Smooth drag with clear blur-behind, zero black flash) ---
$TitleBar.Add_MouseLeftButtonDown({ $window.DragMove(); });

$restoreAction = {
    $window.ShowInTaskbar = $true;
    $window.WindowState = 'Normal';
    [void]$window.Activate();
    $notifyIcon.Visible = $false;
    Update-GlassGeometry $window;
};
$menuShow.Add_Click($restoreAction);
$notifyIcon.Add_DoubleClick($restoreAction);

$menuRestore.Add_Click({ Restore-Network; });
$exitClean = { $window.Close(); };
$window.Add_Closing({
    param($sender, $eventArgs)
    if ($script:activation) {
        $eventArgs.Cancel = $true;
        $script:closeRequested = $true;
        $LockStatus.Text = "Finishing activation before exit...";
        return;
    }
    if ($script:isActive -or $script:watchdog) { Restore-Network; }
    $notifyIcon.Visible = $false;
    $notifyIcon.Dispose();
});
$menuExit.Add_Click($exitClean);
$BtnDotClose.Add_Click($exitClean);
$BtnClose.Add_Click($exitClean);

$BtnDotMin.Add_Click({
    $window.ShowInTaskbar = $true;
    $notifyIcon.Visible = $true;
    $window.WindowState = 'Minimized';
});
$window.Add_StateChanged({
    if ($window.WindowState -eq 'Minimized') {
        $notifyIcon.Visible = $true;
        $state = $window.Tag;
        if ($state -and $state.Glass) { $state.Glass.Sync(); }
    } elseif ($window.WindowState -eq 'Normal') {
        $notifyIcon.Visible = $false;
        Update-GlassGeometry $window;
    }
});
$BtnDotBench.Add_Click({ Start-LinkBenchmark; });
$BtnHelpPrompt.Add_Click({ Show-AppHelpDialog; });

$BtnModeSplit.Add_Click({ Select-RoutingMode "Split"; });
$BtnModeWifi.Add_Click({ Select-RoutingMode "WiFi"; });

function Update-RelayLabel {
    $BtnTetherless.Content = if ($script:relayOptions.Enabled) { "Tetherless relay · On" } else { "Tetherless relay · Off" };
}

function Restore-AetherDns {
    if (-not $script:relayDnsSnapshot) { return $true; }
    try {
        $index = [int]$script:relayDnsSnapshot.InterfaceIndex;
        $current4 = Get-DnsClientServerAddress -InterfaceIndex $index -AddressFamily IPv4 -ErrorAction Stop;
        $servers4 = @($current4.ServerAddresses);
        if ($servers4.Count -eq 1 -and [string]::Equals([string]$servers4[0], "127.0.0.1", [StringComparison]::OrdinalIgnoreCase)) {
            if ([bool]$script:relayDnsSnapshot.IPv4Dhcp) {
                & netsh.exe interface ipv4 set dnsservers "name=$($script:relayDnsSnapshot.InterfaceAlias)" source=dhcp | Out-Null;
                if ($LASTEXITCODE -ne 0) { throw "IPv4 DHCP DNS restore failed."; }
            }
            else {
                $previous4 = @($script:relayDnsSnapshot.IPv4ServerAddresses | Where-Object { $_ });
                if ($previous4.Count -gt 0) { Set-DnsClientServerAddress -InterfaceIndex $index -ServerAddresses $previous4 -ErrorAction Stop; }
                else {
                    & netsh.exe interface ipv4 set dnsservers "name=$($script:relayDnsSnapshot.InterfaceAlias)" source=dhcp | Out-Null;
                    if ($LASTEXITCODE -ne 0) { throw "IPv4 DNS restore failed."; }
                }
            }
        } else { Log "Wi-Fi IPv4 DNS changed during the session; kept the newer setting."; }

        if ($script:relayDnsSnapshot.IPv6Changed) {
            $current6 = Get-DnsClientServerAddress -InterfaceIndex $index -AddressFamily IPv6 -ErrorAction Stop;
            $servers6 = @($current6.ServerAddresses);
            if ($servers6.Count -eq 1 -and [string]::Equals([string]$servers6[0], "::1", [StringComparison]::OrdinalIgnoreCase)) {
                if ([bool]$script:relayDnsSnapshot.IPv6Dhcp) {
                    & netsh.exe interface ipv6 set dnsservers "name=$($script:relayDnsSnapshot.InterfaceAlias)" source=dhcp | Out-Null;
                    if ($LASTEXITCODE -ne 0) { throw "IPv6 DHCP DNS restore failed."; }
                }
                else {
                    $previous6 = @($script:relayDnsSnapshot.IPv6ServerAddresses | Where-Object { $_ });
                    if ($previous6.Count -gt 0) { Set-DnsClientServerAddress -InterfaceIndex $index -ServerAddresses $previous6 -ErrorAction Stop; }
                    else {
                        & netsh.exe interface ipv6 set dnsservers "name=$($script:relayDnsSnapshot.InterfaceAlias)" source=dhcp | Out-Null;
                        if ($LASTEXITCODE -ne 0) { throw "IPv6 DNS restore failed."; }
                    }
                }
            } else { Log "Wi-Fi IPv6 DNS changed during the session; kept the newer setting."; }
        }
        ipconfig /flushdns | Out-Null;
        Log "Restored the previous Wi-Fi DNS configuration where AetherRoute still owned it.";
    } catch {
        Log "Could not restore the previous Wi-Fi DNS setting: $($_.Exception.GetBaseException().Message)";
        return $false;
    }
    if ($script:relayDnsStatePath) { Remove-Item -LiteralPath $script:relayDnsStatePath -Force -ErrorAction SilentlyContinue; }
    $script:relayDnsSnapshot = $null;
    $script:relayDnsStatePath = $null;
    return $true;
}

function Read-RelayProfile {
    if (-not [IO.File]::Exists($script:relayProfilePath)) { return; }
    try {
        $profileData = [IO.File]::ReadAllText($script:relayProfilePath) | ConvertFrom-Json -ErrorAction Stop;
        if ($profileData.Version -ne 1 -or $null -eq $profileData.Enabled) { throw "Invalid relay settings."; }
        $script:relayOptions = $profileData;
        Update-RelayLabel;
    } catch {
        Log "Could not load the saved relay setup. Open Tetherless relay to configure it again.";
    }
}

function Save-RelayProfile($profileData) {
    $folder = [IO.Path]::GetDirectoryName($script:relayProfilePath);
    [void][IO.Directory]::CreateDirectory($folder);
    $temporary = Join-Path $folder ([Guid]::NewGuid().ToString("N") + ".tmp");
    try {
        [IO.File]::WriteAllText($temporary, ($profileData | ConvertTo-Json -Compress), [Text.UTF8Encoding]::new($false));
        if ([IO.File]::Exists($script:relayProfilePath)) {
            [IO.File]::Replace($temporary, $script:relayProfilePath, [NullString]::Value);
        } else {
            [IO.File]::Move($temporary, $script:relayProfilePath);
        }
    } finally {
        if ([IO.File]::Exists($temporary)) { [IO.File]::Delete($temporary); }
    }
}

function Get-RelaySecret($encrypted) {
    $secure = ConvertTo-SecureString -String $encrypted -ErrorAction Stop;
    return [System.Management.Automation.PSCredential]::new("relay", $secure).GetNetworkCredential().Password;
}

function Get-CustomDomainList([string]$text) {
    $result = New-Object 'System.Collections.Generic.List[string]';
    foreach ($raw in ($text -split "[\r\n,;]+")) {
        $domain = $raw.Trim();
        if (-not $domain -or $domain.StartsWith("#")) { continue; }
        if ($domain -match '^(RELAY|DIRECT|DOMAINS?)\s*:?\s*$') { continue; }
        $domain = $domain -replace '^\s*(?:[-*•]\s*|\d+[.)]\s*)', '';
        $domain = $domain.Trim().Trim('`').Trim('"').Trim("'").TrimEnd('.').ToLowerInvariant();
        if ($domain -notmatch '^(?=.{1,253}$)(?:[a-z0-9](?:[a-z0-9-]{0,61}[a-z0-9])?\.)+[a-z]{2,63}$') {
            throw "Invalid hostname '$domain'. Paste hostnames only, one per line (no URLs, ports, or IP addresses).";
        }
        if (-not $result.Contains($domain)) { $result.Add($domain); }
        if ($result.Count -gt 500) { throw "Use no more than 500 hostnames in each list."; }
    }
    return ,$result.ToArray();
}

function Set-CustomGamePrompt {
    if (-not $script:customDomainsDialog) { return; }
    $name = $script:customDomainsDialog.FindName("CustomGameName").Text.Trim();
    if (-not $name) { $name = "the game"; }
    $prompt = @"
Find official DNS hostnames for $name used for login, matchmaking, lobby, and other small TCP services. Use publisher documentation or trustworthy network documentation. Return only exact hostnames, one per line, with no headings, markdown, URLs, ports, IP addresses, wildcards, CDN/patch/download hosts, or guesses. Only include hosts likely to use TCP ports 80, 443, or 5223. Do not include real-time UDP gameplay or voice media; those stay direct. Verify every hostname before listing it.
"@;
    return $prompt.Trim();
}

function Show-AppHelpDialog {
    $prompt = @"
You are my AetherRoute V7 support assistant. Explain things in simple, clear steps and help me understand or troubleshoot the app. Ask one short question at a time when you need more information. Never ask me to paste a relay key, password, or other secret. If I share logs, remind me to redact keys and personal information.

WHAT THE MODES DO
- Split Route (tethered): requires both Wi-Fi and Ethernet/USB tethering. Ethernet/USB is the default route. AetherRoute watches UDP endpoints used by VALORANT, CS2, and eFootball, then adds a route for detected game server IPs through Wi-Fi. It is not a full VPN. Other traffic uses the selected default route. Voice uses UDP and is not separately guaranteed; it may follow a detected game-server route if it shares that IP.
- Wi-Fi Only: uses Wi-Fi as the normal internet connection. If Tetherless relay is enabled, selected hostnames are redirected by temporary local DNS/TCP listeners and carried over Render or Cloudflare. Windows HTTP proxy settings are not changed. The relay carries TCP ports 80, 443, and 5223 only. UDP gameplay and voice stay on the Wi-Fi path.
- Ethernet Only: uses Ethernet/USB as the normal internet route.

CURRENT ROUTING DEFAULTS
- Riot/Valorant TCP hostnames: Render first, then Cloudflare if Render is unavailable.
- Steam web/service hostnames: Cloudflare only, to conserve Render bandwidth.
- Chess.com: direct over Wi-Fi because these relay endpoints reject its destination.
- Custom game hostnames: Render first. Direct/CDN hostnames take priority and stay on the normal connection.
- DNS-over-HTTPS/Secure DNS can bypass the local DNS routing. Voice chat is UDP, so adding voice hostnames to the relay lists does not tunnel voice.

FIRST STEPS
1. Run AetherRoute as administrator.
2. Use Test Links to check the available network adapters.
3. Choose the mode that matches my setup. Split Route needs Wi-Fi plus Ethernet/USB; Wi-Fi Only does not need tethering.
4. For Wi-Fi Only relay, open Tetherless relay, enable it, enter my Render URL, optional Cloudflare Worker URL, and the same TUNNEL_KEY configured on both services. Use Test key, then Save.
5. Return to the main screen and Activate Routing. Deactivate Routing or Restore Network & Exit to restore the previous route/DNS settings.

TROUBLESHOOTING
- A successful key check only proves the service accepted the key. It does not prove that every destination host can be reached.
- If a game or site fails, ask which mode I selected, whether the relay is enabled, and what the latest relevant log lines say. Explain the log and give the next check.
- For a new game, tell me to open Custom game domains, enter the game name, copy its research prompt to an AI agent, verify the returned hostnames, then save exact hostnames only. Keep downloads/CDNs and UDP voice/gameplay direct.
- Be honest about limitations. Do not claim a game, matchmaking, or voice works unless the relevant connection was actually tested.

MY QUESTION OR ISSUE:
[Write your question here.]
"@;

    $helpWindow = [Windows.Markup.XamlReader]::Parse(@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="AetherRoute help" Width="700" Height="650" MinWidth="620" MinHeight="560"
        WindowStartupLocation="CenterOwner" WindowStyle="None" ResizeMode="CanResize"
        AllowsTransparency="True" Background="Transparent" Foreground="#F8FAFC"
        FontFamily="Segoe UI" ShowInTaskbar="False">
    <Border x:Name="HelpRoot" CornerRadius="28" Background="#24FFFFFF" BorderBrush="#FFABC7D8" BorderThickness="1.2"
            Padding="18">
        <Grid>
            <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
                <RowDefinition Height="Auto"/>
            </Grid.RowDefinitions>
            <DockPanel x:Name="HelpHeader" Grid.Row="0" Margin="0,0,0,10">
                <Button x:Name="HelpCloseTop" Content="×" Width="28" Height="28" DockPanel.Dock="Right"
                        Background="#FF5F57" Foreground="#3B1111" BorderThickness="0"/>
                <TextBlock Text="AetherRoute V7 help" FontSize="19" FontWeight="SemiBold"
                           VerticalAlignment="Center"/>
            </DockPanel>
            <ScrollViewer Grid.Row="1" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                <StackPanel>
                    <TextBlock Text="Quick guide" FontSize="14" FontWeight="SemiBold" Margin="0,0,0,6"/>
                    <Border Background="#FFEEF4F8" BorderBrush="#FFCDDCE6" BorderThickness="1"
                            CornerRadius="16" Padding="12" Margin="0,0,0,10">
                        <StackPanel>
                            <TextBlock Text="Split Route · tethered" FontWeight="SemiBold" Foreground="#7DD3FC"/>
                            <TextBlock Text="Needs Wi-Fi and Ethernet/USB. USB is the default route; detected UDP game-server IPs for Valorant, CS2, and eFootball are routed through Wi-Fi." TextWrapping="Wrap" Margin="0,2,0,8"/>
                            <TextBlock Text="Wi-Fi Only · tetherless" FontWeight="SemiBold" Foreground="#7DD3FC"/>
                            <TextBlock Text="Wi-Fi stays the normal connection. Optional relay sends selected TCP hostnames through Render or Cloudflare. It does not set a Windows proxy and does not tunnel UDP." TextWrapping="Wrap" Margin="0,2,0,8"/>
                            <TextBlock Text="Ethernet Only" FontWeight="SemiBold" Foreground="#7DD3FC"/>
                            <TextBlock Text="Uses Ethernet/USB as the normal internet route." TextWrapping="Wrap" Margin="0,2,0,8"/>
                            <Border Background="#FFFFF3D3" BorderBrush="#FFF0CA69" BorderThickness="1" CornerRadius="12" Padding="9">
                                <TextBlock Text="Voice warning: Tetherless relay only carries TCP. Valorant voice uses UDP and remains on Wi-Fi in Wi-Fi Only mode; this relay cannot fix blocked Wi-Fi voice. Split Route may carry game UDP over Wi-Fi, but voice is not guaranteed." TextWrapping="Wrap" Foreground="#7A4C11"/>
                            </Border>
                        </StackPanel>
                    </Border>
                    <TextBlock Text="Copy this prompt into your AI chat, then ask your question" FontSize="14"
                               FontWeight="SemiBold" Margin="0,2,0,6"/>
                    <TextBox x:Name="HelpPromptText" Height="280" IsReadOnly="True" AcceptsReturn="True"
                             TextWrapping="Wrap" VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled"
                             Background="#26FFFFFF" Foreground="#F8FAFC" BorderBrush="#55FFFFFF"
                             Padding="10" FontFamily="Consolas" FontSize="11"/>
                </StackPanel>
            </ScrollViewer>
            <Grid Grid.Row="2" Margin="0,10,0,0">
                <Grid.ColumnDefinitions>
                    <ColumnDefinition Width="*"/>
                    <ColumnDefinition Width="Auto"/>
                </Grid.ColumnDefinitions>
                <TextBlock x:Name="HelpCopyStatus" Grid.Column="0" Text="" Foreground="#A7F3D0"
                           VerticalAlignment="Center" TextWrapping="Wrap" Margin="0,0,8,0"/>
                <StackPanel Grid.Column="1" Orientation="Horizontal">
                    <Button x:Name="HelpCopyButton" Content="Copy full prompt" Padding="12,6" Margin="0,0,7,0"
                            Background="#2C38BDF8" Foreground="#E0F2FE" BorderBrush="#6638BDF8"/>
                    <Button x:Name="HelpCloseButton" Content="Close" Padding="12,6"
                            Background="#16FFFFFF" Foreground="#F8FAFC" BorderBrush="#55FFFFFF"/>
                </StackPanel>
            </Grid>
        </Grid>
    </Border>
</Window>
'@);
    $helpWindow.Owner = $window;
    $script:appHelpDialog = $helpWindow;
    $script:appHelpPrompt = $prompt.Trim();
    $helpWindow.FindName("HelpPromptText").Text = $script:appHelpPrompt;
    $helpWindow.FindName("HelpPromptText").Style = $window.Resources["GlassTextBox"];
    $helpWindow.FindName("HelpCopyButton").Style = $window.Resources["PrimaryGlassBtn"];
    $helpWindow.FindName("HelpCloseButton").Style = $window.Resources["GlassRectBtn"];
    $helpWindow.FindName("HelpCloseTop").Style = $window.Resources["GlassRectBtn"];
    Add-GlassBackdrop $helpWindow;
    
    $helpWindow.FindName("HelpCopyButton").Add_Click({
        try {
            [System.Windows.Clipboard]::SetText($script:appHelpPrompt);
            $script:appHelpDialog.FindName("HelpCopyStatus").Text = "Copied. Paste it into your AI chat, then ask your question.";
        } catch {
            $script:appHelpDialog.FindName("HelpCopyStatus").Text = "Clipboard is busy. Select the prompt above and copy it manually.";
        }
    });
    $closeHelp = { $script:appHelpDialog.Close(); };
    $helpWindow.FindName("HelpCloseButton").Add_Click($closeHelp);
    $helpWindow.FindName("HelpCloseTop").Add_Click($closeHelp);
    $helpWindow.Add_PreviewKeyDown({ if ($_.Key -eq [System.Windows.Input.Key]::Escape) { $_.Handled = $true; $script:appHelpDialog.Close(); } });
    $helpWindow.FindName("HelpHeader").Add_MouseLeftButtonDown({ if ($_.OriginalSource -isnot [System.Windows.Controls.Button]) { $script:appHelpDialog.DragMove(); } });
    [void]$helpWindow.ShowDialog();
    $script:appHelpDialog = $null;
    $script:appHelpPrompt = $null;
}

function Show-CustomDomainsDialog {
    $script:customDomainsDialog = [Windows.Markup.XamlReader]::Parse(@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Add game domains" Width="570" Height="550" WindowStartupLocation="CenterOwner"
        WindowStyle="None" ResizeMode="CanMinimize" AllowsTransparency="True" Background="Transparent"
        Foreground="#F8FAFC" FontFamily="Segoe UI" ShowInTaskbar="False">
    <Border x:Name="CustomRoot" CornerRadius="28" Background="#24FFFFFF" BorderBrush="#FFABC7D8"
            BorderThickness="1.2" Padding="16">
        <Grid>
            <Grid.RowDefinitions>
                <RowDefinition Height="36"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="Auto"/>
            </Grid.RowDefinitions>
            <Grid x:Name="CustomTitleBar" Grid.Row="0" Background="Transparent">
                <Button x:Name="CustomDialogClose" Content="×" Width="22" Height="22" HorizontalAlignment="Left"
                        Background="#FF5F57" Foreground="#3B1111" BorderThickness="0"/>
                <StackPanel Orientation="Horizontal" HorizontalAlignment="Center" VerticalAlignment="Center">
                    <Image x:Name="CustomDialogMark" Width="26" Height="26" Margin="0,0,7,0"/>
                    <TextBlock x:Name="CustomDialogTitle" Text="Add game domains" FontSize="15" FontWeight="SemiBold" VerticalAlignment="Center"/>
                </StackPanel>
            </Grid>
            <TextBlock Grid.Row="1" Text="Enter a game name, copy the prompt to your AI agent, then paste its hostname list below."
                       TextWrapping="Wrap" Foreground="#E2E8F0" Margin="0,3,0,10"/>
            <StackPanel Grid.Row="2" Margin="0,0,0,8">
                <TextBlock Text="Game name" Margin="0,0,0,3"/>
                <TextBox x:Name="CustomGameName" Padding="10,8" Background="#26FFFFFF" Foreground="#FFFFFF"
                         BorderBrush="#55FFFFFF"/>
            </StackPanel>
            <Grid Grid.Row="3">
                <Grid.RowDefinitions>
                    <RowDefinition Height="Auto"/>
                    <RowDefinition Height="*"/>
                </Grid.RowDefinitions>
                <Grid Grid.Row="0" Margin="0,0,0,5">
                    <Grid.ColumnDefinitions>
                        <ColumnDefinition Width="*"/>
                        <ColumnDefinition Width="Auto"/>
                    </Grid.ColumnDefinitions>
                    <TextBlock Text="Game TCP hostnames" FontWeight="SemiBold" VerticalAlignment="Center"/>
                    <Button x:Name="CustomCopyPrompt" Grid.Column="1" Content="Copy AI prompt" Padding="10,4"/>
                </Grid>
                <TextBox x:Name="CustomRelayDomains" Grid.Row="1" AcceptsReturn="True" TextWrapping="NoWrap"
                         VerticalScrollBarVisibility="Auto" Padding="10,8" Background="#26FFFFFF"
                         Foreground="#FFFFFF" BorderBrush="#55FFFFFF" FontFamily="Consolas"/>
            </Grid>
            <StackPanel Grid.Row="4" Margin="0,8,0,6">
                <TextBlock Text="One hostname per line. Small TCP services use Render first; patch/CDN hosts stay direct. UDP voice stays direct."
                           Foreground="#FDE68A" TextWrapping="Wrap"/>
                <TextBlock x:Name="CustomDomainsIssue" Foreground="#A7F3D0" TextWrapping="Wrap" Margin="0,4,0,0"/>
            </StackPanel>
            <DockPanel Grid.Row="5" LastChildFill="False">
                <Button x:Name="CustomDomainsCancel" Content="Cancel" DockPanel.Dock="Right" Padding="14,6" Margin="6,0,0,0"/>
                <Button x:Name="CustomDomainsSave" Content="Save" DockPanel.Dock="Right" Padding="14,6"/>
            </DockPanel>
        </Grid>
    </Border>
</Window>
'@);
    $dialog = $script:customDomainsDialog;
    $dialog.Owner = $window;
    $script:customDomainsDialog.FindName("CustomGameName").Text = "";
    $script:customDomainsDialog.FindName("CustomRelayDomains").Text = if ([IO.File]::Exists($script:customDomainsPath)) { [IO.File]::ReadAllText($script:customDomainsPath) } else { "" };
    $script:customDomainsDialog.FindName("CustomGameName").Style = $window.Resources["GlassTextBox"];
    $script:customDomainsDialog.FindName("CustomRelayDomains").Style = $window.Resources["GlassTextBox"];
    foreach ($name in @("CustomCopyPrompt", "CustomDomainsCancel")) {
        $script:customDomainsDialog.FindName($name).Style = $window.Resources["GlassRectBtn"];
    }
    $script:customDomainsDialog.FindName("CustomDomainsSave").Style = $window.Resources["PrimaryGlassBtn"];
    Add-GlassBackdrop $dialog;
    $script:customDomainsDialog.FindName("CustomDomainsSave").Background = $BtnActivate.Background;
    $script:customDomainsDialog.FindName("CustomDomainsSave").BorderBrush = $BtnActivate.BorderBrush;
    $script:customDomainsDialog.FindName("CustomDialogMark").Source = $window.Resources["AetherMark"];
    $customClose = $script:customDomainsDialog.FindName("CustomDialogClose");
    $customClose.Style = $window.Resources["TrafficDotBtn"];
    $customClose.Tag = "×";
    $customClose.Background = Set-Brush "#FF5F57";
    $customClose.Add_Click({ $script:customDomainsDialog.Close(); });
    $script:customDomainsDialog.FindName("CustomDialogTitle").Add_MouseLeftButtonDown({ $script:customDomainsDialog.DragMove(); });
    $script:customDomainsDialog.FindName("CustomCopyPrompt").Add_Click({
        try {
            [Windows.Clipboard]::SetText((Set-CustomGamePrompt));
            $script:customDomainsDialog.FindName("CustomDomainsIssue").Text = "Prompt copied. Paste it into your AI agent, then paste its hostname list here.";
        } catch {
            $script:customDomainsDialog.FindName("CustomDomainsIssue").Text = "Could not copy the prompt to the clipboard.";
        }
    });
    $script:customDomainsDialog.FindName("CustomDomainsCancel").Add_Click({ $script:customDomainsDialog.Close(); });
    $script:customDomainsDialog.FindName("CustomDomainsSave").Add_Click({
        $issue = $script:customDomainsDialog.FindName("CustomDomainsIssue");
        try {
            $relay = Get-CustomDomainList $script:customDomainsDialog.FindName("CustomRelayDomains").Text;
            $directory = [IO.Path]::GetDirectoryName($script:customDomainsPath);
            [void][IO.Directory]::CreateDirectory($directory);
            [IO.File]::WriteAllLines($script:customDomainsPath, [string[]]$relay, [Text.UTF8Encoding]::new($false));
            $script:sync.LogQueue.Enqueue("Saved $($relay.Count) custom game domains. Reactivate routing to apply them.");
            $script:customDomainsDialog.Close();
        } catch {
            $issue.Text = $_.Exception.GetBaseException().Message;
        }
    });

    [void]$dialog.ShowDialog();
    $script:customDomainsDialog = $null;
}

$BtnCustomDomains.Add_Click({
    if ($script:isActive -or $script:activation) {
        Log "Deactivate routing before editing custom game domains.";
        return;
    }
    Show-CustomDomainsDialog;
});

function Close-RelayPanel {
    if ($script:relayCheck) { return; }
    $RelaySecret.Clear();
    $RelayPanel.Visibility = "Collapsed";
    $RoutingPanel.Visibility = "Visible";
    [void]$BtnTetherless.Focus();
}

$BtnTetherless.Add_Click({
    if ($script:isActive -or $script:activation) {
        Log "Restore network before changing Tetherless settings.";
        return;
    }
    $RelayIssue.Text = "";
    $RelayEnabled.IsChecked = [bool]$script:relayOptions.Enabled;
    $RelayAddress.Text = if ($script:relayOptions.Address) { [string]$script:relayOptions.Address } else { "" };
    $WorkerAddress.Text = [string]$script:relayOptions.WorkerAddress;
    $RelaySecret.Clear();
    if ($script:relayOptions.ProtectedSecret) {
        try {
            $RelaySecret.Password = Get-RelaySecret $script:relayOptions.ProtectedSecret;
        } catch {
            $RelayIssue.Text = "Your saved key could not be unlocked. Enter your Render TUNNEL_KEY again.";
        }
    }
    $RoutingPanel.Visibility = "Collapsed";
    $RelayPanel.Visibility = "Visible";
    [void]$RelayAddress.Focus();
});

$BtnRelayCancel.Add_Click({ Close-RelayPanel; });
$RelayPanel.Add_PreviewKeyDown({
    if ($_.Key -eq [System.Windows.Input.Key]::Escape) {
        $_.Handled = $true;
        Close-RelayPanel;
    }
});

function Complete-RelaySave($profileData) {
    try { Save-RelayProfile $profileData; }
    catch {
        $RelayIssue.Text = "Could not save the relay setup for this Windows account.";
        return;
    }
    $script:relayOptions = $profileData;
    Update-RelayLabel;
    Close-RelayPanel;
}

function Set-RelayCheckPending([bool]$pending) {
    $enabled = -not $pending;
    foreach ($name in @("RelayEnabled", "RelayAddress", "WorkerAddress", "RelaySecret", "BtnRelayTest", "BtnRelaySave", "BtnRelayCancel")) {
        $control = $window.FindName($name);
        if ($null -eq $control -or $control -isnot [System.Windows.Controls.Control]) {
            Log "Relay control '$name' was unavailable while updating the key-check state.";
            continue;
        }
        $control.SetCurrentValue([System.Windows.UIElement]::IsEnabledProperty, [bool]$enabled);
    }
}

function Start-RelayKeyCheck($profileToSave) {
    if ($script:relayCheck) { return; }
    $address = $RelayAddress.Text.Trim();
    $workerAddress = $WorkerAddress.Text.Trim();
    $key = $RelaySecret.Password;
    try {
        [void][AetherTransparentRelay]::Validate($address, $key);
        [void][AetherTransparentRelay]::ValidateWorker($workerAddress, $key);
    }
    catch {
        $message = $_.Exception.GetBaseException().Message;
        $RelayIssue.Text = if ($profileToSave) { "Settings saved, but relay details need fixing: $message" } else { $message };
        return;
    }
    $check = $null;
    try {
        $check = [AetherRelayCredentialCheck]::new($address, $workerAddress, $key);
        $script:relayCheck = @{ Check = $check; Profile = $profileToSave; Secret = $key };
        Set-RelayCheckPending $true;
        $RelayIssue.Text = "Checking key. A sleeping Render service may take a minute to start...";
    } catch {
        $message = $_.Exception.GetBaseException().Message;
        if ($key) { $message = $message.Replace($key, "[hidden]"); }
        $RelayIssue.Text = if ($profileToSave) { "Settings saved, but the key check could not start: $message" } else { "Could not start the key check: $message" };
    }
}

function Complete-RelayKeyCheck {
    $job = $script:relayCheck;
    if (-not $job -or -not $job.Check.IsCompleted) { return; }
    $check = $job.Check;
    $failure = "";
    try { $check.Complete(); }
    catch {
        $message = $_.Exception.GetBaseException().Message;
        if ($job.Secret) { $message = $message.Replace($job.Secret, "[hidden]"); }
        $failure = "Key check could not complete: $message";
    }
    finally {
        $script:relayCheck = $null;
        Set-RelayCheckPending $false;
    }
    if ($failure) {
        if ($job.Profile) {
            $RelayIssue.Text = "Settings saved, but the relay check failed: $failure";
        } else {
            $RelayIssue.Text = $failure;
        }
    } elseif ($check.RenderFailure) {
        $failure = [string]$check.RenderFailure;
        if ($check.WorkerFailure) { $failure += " Cloudflare Worker check: $($check.WorkerFailure)"; }
        if ($job.Profile) { $RelayIssue.Text = "Settings saved, but the Render relay check failed: $failure"; }
        else { $RelayIssue.Text = "Render relay check failed: $failure"; }
    } else {
        if ($check.WorkerFailure) {
            Log "Render accepted the relay key; Cloudflare check failed, so Render fallback remains available: $($check.WorkerFailure)";
        }
        if ($job.Profile) { Complete-RelaySave $job.Profile; }
        else { $RelayIssue.Text = if ($check.WorkerFailure) { "Render accepted the key. Cloudflare Worker check failed; Render fallback remains available." } else { "Render accepted the relay key." }; }
    }
}

$BtnRelayTest.Add_Click({ Start-RelayKeyCheck $null; });
$BtnRelaySave.Add_Click({
    $RelayIssue.Text = "";
    $profileData = @{
        Version = 1;
        Enabled = [bool]$RelayEnabled.IsChecked;
        Address = $RelayAddress.Text.Trim();
        WorkerAddress = $WorkerAddress.Text.Trim();
        ProtectedSecret = "";
    };
    try {
        if ($RelaySecret.SecurePassword.Length -gt 0) {
            $profileData.ProtectedSecret = ConvertFrom-SecureString -SecureString $RelaySecret.SecurePassword -ErrorAction Stop;
        }
    } catch {
        $RelayIssue.Text = "Could not encrypt the key for this Windows account.";
        return;
    }
    if ($profileData.Enabled) {
        try {
            Save-RelayProfile $profileData;
            $script:relayOptions = $profileData;
            Update-RelayLabel;
        } catch {
            $RelayIssue.Text = "Could not save the relay setup for this Windows account.";
            return;
        }
        Start-RelayKeyCheck $profileData;
    } else {
        Complete-RelaySave $profileData;
    }
});

$renderRepoUrl = "https://github.com/Lakshay-exec/AetherRoute";
$renderGuideSteps = @(
    @{
        Title = "Connect the public repo"
        Body = "Sign in to Render or create a free account. Choose New → Web Service → Public Git Repository. Paste $renderRepoUrl and click Connect. Select branch main."
    },
    @{
        Title = "Set the build and start commands"
        Body = "Choose Node as the runtime. Set Root Directory to relay. Use npm install as the Build Command and npm start as the Start Command."
        Image = "render-service.png"
        Crop = @(38, 630, 920, 169)
    },
    @{
        Title = "Set your relay secret"
        Body = "Under Environment Variables, enter TUNNEL_KEY in the Key column. In Value, enter your own random 32–128 character secret with letters, numbers, hyphens, or underscores. Enter that same secret in AetherRoute."
        Image = "render-env.png"
    },
    @{
        Title = "Set the health check"
        Body = "Open Advanced and enter /health in Health Check Path. Render uses this to check that the service is up."
        Image = "render-health.png"
        Crop = @(132, 250, 940, 82)
    },
    @{
        Title = "Deploy and check the service"
        Body = 'Under Compute, select Free at $0/month (0.1 CPU, 512 MB RAM), then click Deploy web service. Free instances can sleep. Once deployed, add /health to your service URL and check that it returns ok.'
        Image = "render-compute.png"
    },
    @{
        Title = "Connect AetherRoute"
        Body = "In Tetherless relay, enter the Render URL and TUNNEL_KEY. Add the Cloudflare Worker URL if deployed. Click Test key, enable the relay, then Save. No app or Windows proxy setting is needed. When activated, Wi-Fi DNS routes selected hostnames through local DNS/TLS listeners. Riot uses Render first, Steam uses Cloudflare only, and Chess.com stays direct on Wi-Fi because both relay providers reject its destinations."
    },
    @{
        Title = "Route apps through AetherRoute"
        Body = "When Wi-Fi-only relay routing is active, AetherRoute points the Wi-Fi adapter's DNS to its local resolver and restores the previous DNS setup when routing stops. No Windows HTTP proxy is changed. Edge or Chrome Secure DNS can bypass system DNS; turn that browser option off if those sites still connect directly. Valorant UDP gameplay and voice remain direct."
    },
    @{
        Title = "Sign in to Cloudflare from the project folder"
        Body = "Open PowerShell in the AetherRoute project folder (the folder containing wrangler.jsonc). Run npx wrangler login and complete the browser sign-in. Then run npx wrangler whoami to confirm the account."
    },
    @{
        Title = "Set the same secret and deploy the Worker"
        Body = "Use the exact same random TUNNEL_KEY already set in Render. Run npx wrangler secret put TUNNEL_KEY, paste the secret when prompted, then run npx wrangler deploy. The project config deploys worker/worker.js as aether-cf-relay."
    },
    @{
        Title = "Add the Worker URL and choose domains"
        Body = "Copy the https://…workers.dev URL printed after deployment. Open Wi-Fi Only → Tetherless relay and paste it into Primary Cloudflare Worker URL. Riot and custom game hostnames use Render first, Steam hostnames in cloudflare-only-domains.txt use Cloudflare only, Chess.com stays direct on Wi-Fi, and direct patch/CDN bypasses stay on Wi-Fi."
    },
    @{
        Title = "Know the relay limits"
        Body = "Render's Hobby workspace includes 5 GB monthly outbound bandwidth shared across its services, so use Render-first only for the small game TCP domains you need. Cloudflare Workers Free currently allows 100,000 requests per day and 10 ms CPU per request. The Worker cannot open outbound TCP connections to Cloudflare IP ranges; game domains use Render first for that reason. UDP game and voice media remain direct."
    }
);

function Get-RenderGuideImage($entry) {
    if (-not $entry.Image) { return; }
    $stream = [Reflection.Assembly]::GetEntryAssembly().GetManifestResourceStream($entry.Image);
    if (-not $stream) {
        $stream = [IO.File]::OpenRead((Join-Path $PSScriptRoot ("assets\render\" + $entry.Image)));
    }
    try {
        $image = [Windows.Media.Imaging.BitmapImage]::new();
        $image.BeginInit();
        $image.CacheOption = "OnLoad";
        $image.StreamSource = $stream;
        $image.EndInit();
        $crop = $entry.Crop;
        if ($crop) { return [Windows.Media.Imaging.CroppedBitmap]::new($image, [Windows.Int32Rect]::new($crop[0],$crop[1],$crop[2],$crop[3])); }
        return $image;
    } finally { $stream.Dispose(); }
}

function New-RenderGuideWindow {
    $guide = [Windows.Markup.XamlReader]::Parse(@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Relay setup" Width="700" Height="472" WindowStartupLocation="CenterOwner"
        WindowStyle="None" ResizeMode="CanMinimize" AllowsTransparency="True" Background="Transparent" ShowInTaskbar="False">
    <Border x:Name="RootShell" CornerRadius="30" Background="Transparent" BorderBrush="#55FFFFFF" BorderThickness="1.2" Padding="24,20,24,22">
        <Grid>
            <Grid.RowDefinitions>
                <RowDefinition Height="Auto"/>
                <RowDefinition Height="*"/>
                <RowDefinition Height="Auto"/>
            </Grid.RowDefinitions>
            <Grid x:Name="GuideHeader" Background="Transparent" Margin="0,0,0,16">
                <Button x:Name="GuideClose" Background="#FF5F57" Tag="×"
                        HorizontalAlignment="Left" VerticalAlignment="Center" ToolTip="Close Render setup"
                        AutomationProperties.Name="Close Render setup"/>
                <StackPanel Orientation="Horizontal" HorizontalAlignment="Center" VerticalAlignment="Center">
                    <Image x:Name="GuideMark" Width="26" Height="26" Margin="0,0,7,0"/>
                    <TextBlock Text="Cloudflare + Render setup" Foreground="#FFFFFF" FontFamily="Segoe UI" FontSize="15"
                               FontWeight="SemiBold" VerticalAlignment="Center"/>
                </StackPanel>
            </Grid>
            <Border Grid.Row="1" Background="#14FFFFFF" BorderBrush="#62FFFFFF" BorderThickness="1" CornerRadius="23" Padding="20,17">
                <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                <StackPanel TextBlock.FontFamily="Segoe UI">
                    <TextBlock Text="Render-first for Riot · Cloudflare-only host list for Steam" Foreground="#A7F3D0" FontSize="12" Margin="0,0,0,5"/>
                    <TextBlock x:Name="GuideProgress" Foreground="#7DD3FC" FontSize="12" Margin="0,0,0,9"/>
                    <TextBlock x:Name="GuideTitle" Foreground="#FFFFFF" FontSize="20" FontWeight="SemiBold" TextWrapping="Wrap" Margin="0,0,0,9"/>
                    <TextBlock x:Name="GuideBody" Foreground="#F8FAFC" FontSize="14" TextWrapping="Wrap" LineHeight="21"/>
                    <Border x:Name="GuideImageFrame" Visibility="Collapsed" Background="#20FFFFFF"
                            BorderBrush="#62FFFFFF" BorderThickness="1" CornerRadius="14" Padding="8" Margin="0,12,0,0">
                        <Image x:Name="GuideImage" Stretch="Uniform" AutomationProperties.Name="Render setup fields"/>
                    </Border>
                    <StackPanel x:Name="GuideRepoActions" Orientation="Horizontal" Margin="0,12,0,0">
                        <Button x:Name="GuideCopyRepo" Content="Copy repo URL" Padding="12,5" Margin="0,0,8,0"/>
                        <Button x:Name="GuideLink" Content="Open Render" Padding="12,5"/>
                    </StackPanel>
                    <TextBlock x:Name="GuideFeedback" Foreground="#A7F3D0" FontSize="12" TextWrapping="Wrap" Margin="0,7,0,0"/>
                </StackPanel>
                </ScrollViewer>
            </Border>
            <DockPanel Grid.Row="2" Margin="0,12,0,0" LastChildFill="False">
                <Button x:Name="GuideBack" Content="Back" DockPanel.Dock="Left" MinWidth="80" Padding="12,5"/>
                <Button x:Name="GuideNext" Content="Next" DockPanel.Dock="Right" MinWidth="92" Height="34" IsDefault="True"/>
            </DockPanel>
        </Grid>
    </Border>
</Window>
'@);
    $guide.Owner = $window;
    Add-GlassBackdrop $guide;
    $guide.FindName("GuideMark").Source = $window.Resources["AetherMark"];
    $guide.FindName("GuideClose").Style = $window.Resources["TrafficDotBtn"];
    foreach ($name in @("GuideCopyRepo", "GuideLink", "GuideBack")) {
        $guide.FindName($name).Style = $window.Resources["GlassRectBtn"];
    }
    $next = $guide.FindName("GuideNext");
    $next.Style = $window.Resources["PrimaryGlassBtn"];
    $next.Background = $BtnActivate.Background;
    $next.BorderBrush = $BtnActivate.BorderBrush;
    
    return $guide;
}

function Show-RenderGuideStep($guide, [int]$step) {
    $entry = $renderGuideSteps[$step];
    $guide.FindName("GuideProgress").Text = "Step $($step + 1) of $($renderGuideSteps.Count)";
    $guide.FindName("GuideTitle").Text = $entry.Title;
    $guide.FindName("GuideBody").Text = $entry.Body;
    $illustration = $guide.FindName("GuideImage");
    $illustration.Source = Get-RenderGuideImage $entry;
    $guide.FindName("GuideImageFrame").Visibility = if ($illustration.Source) { "Visible" } else { "Collapsed" };
    $guide.FindName("GuideBack").IsEnabled = $step -gt 0;
    $guide.FindName("GuideNext").Content = if ($step -eq $renderGuideSteps.Count - 1) { "Done" } else { "Next" };
    $guide.FindName("GuideRepoActions").Visibility = if ($step -eq 0) { "Visible" } else { "Collapsed" };
    $guide.FindName("GuideFeedback").Text = "";
}

$window.FindName("BtnRenderSetup").Add_Click({
    $script:renderGuide = New-RenderGuideWindow;
    $script:renderGuideStep = 0;
    Show-RenderGuideStep $script:renderGuide $script:renderGuideStep;
    $script:renderGuide.FindName("GuideNext").Add_Click({
        if ($script:renderGuideStep -eq $renderGuideSteps.Count - 1) {
            $script:renderGuide.Close();
            return;
        }
        $script:renderGuideStep++;
        Show-RenderGuideStep $script:renderGuide $script:renderGuideStep;
    });
    $script:renderGuide.FindName("GuideBack").Add_Click({
        if ($script:renderGuideStep -gt 0) {
            $script:renderGuideStep--;
            Show-RenderGuideStep $script:renderGuide $script:renderGuideStep;
        }
    });
    $script:renderGuide.FindName("GuideClose").Add_Click({ $script:renderGuide.Close(); });
    $script:renderGuide.FindName("GuideLink").Add_Click({ Start-Process "https://dashboard.render.com/"; });
    $script:renderGuide.FindName("GuideCopyRepo").Add_Click({
        try {
            [System.Windows.Clipboard]::SetText($renderRepoUrl);
            $script:renderGuide.FindName("GuideFeedback").Text = "Repo URL copied.";
        } catch {
            $script:renderGuide.FindName("GuideFeedback").Text = "Clipboard is busy. Try copying again.";
        }
    });
    $script:renderGuide.FindName("GuideHeader").Add_MouseLeftButtonDown({ $script:renderGuide.DragMove(); });
    $script:renderGuide.Add_PreviewKeyDown({
        if ($_.Key -eq [System.Windows.Input.Key]::Escape) {
            $_.Handled = $true;
            $script:renderGuide.Close();
        }
    });
    try { [void]$script:renderGuide.ShowDialog(); }
    finally { $script:renderGuide = $null; }
});

$BtnModeEth.Add_Click({ Select-RoutingMode "Ethernet"; });
$BtnTestLinks.Add_Click({ Start-LinkBenchmark; });
$BtnApplyBest.Add_Click({
    if ($script:recommendedMode -and -not $script:activation -and -not $script:isActive) {
        Select-RoutingMode $script:recommendedMode;
        Log "Applied recommended mode: $($script:recommendedMode).";
    }
});

$activateRouting = {
    param($mode, $routesFile, $sync, $result, $linkDiscovery, $relayAddress, $relayWorker, $relayKey)
    $ErrorActionPreference = "Stop";
    try {
        if ($mode -eq "WiFi" -and $relayAddress) {
            [AetherTransparentRelay]::VerifyCredentials($relayAddress, $relayKey);
            $result.WorkerAddress = $null;
            if ($relayWorker) {
                try {
                    [AetherTransparentRelay]::VerifyWorker($relayWorker, $relayKey);
                    $result.WorkerAddress = $relayWorker;
                } catch { $sync.LogQueue.Enqueue("Cloudflare Worker key check failed; Cloudflare-only hostnames will stay on Wi-Fi."); }
            } else { $sync.LogQueue.Enqueue("No Cloudflare Worker is configured; only Render-routed hostnames will use the relay."); }
        }
        $links = & ([scriptblock]::Create($linkDiscovery));
        $wifi = $links.Wifi;
        $usb = $links.Usb;

        if ($mode -eq "Split" -and (-not $wifi -or -not $usb)) {
            throw "Split mode requires both Wi-Fi and Ethernet/USB active.";
        }
        if ($mode -eq "WiFi" -and -not $wifi) {
            throw "Wi-Fi is disconnected.";
        }
        if ($mode -eq "Ethernet" -and -not $usb) {
            throw "Ethernet / USB link is disconnected.";
        }

        $script:wifiIndex = if ($wifi) { $wifi.ifIndex } else { $null };
        $script:wifiName  = if ($wifi) { $wifi.Name } else { $null };
        $script:usbIndex  = if ($usb) { $usb.ifIndex } else { $null };
        $script:usbName   = if ($usb) { $usb.Name } else { $null };
        $script:wifiGateway = $links.WifiConfig.IPv4DefaultGateway | Select-Object -First 1 -ExpandProperty NextHop;
        $script:usbIp = $links.UsbConfig.IPv4Address | Select-Object -First 1 -ExpandProperty IPAddress;

        if ($mode -eq "Split" -and (-not $script:wifiGateway -or -not $script:usbIp)) {
            throw "Missing IPv4 gateway on Wi-Fi or IP on secondary link.";
        }

        $result.WifiIndex = $script:wifiIndex;
        $result.WifiName = $script:wifiName;
        $result.WifiGateway = $script:wifiGateway;
        $result.UsbIndex = $script:usbIndex;
        $result.UsbName = $script:usbName;
        $result.UsbIp = $script:usbIp;
        $dnsStatePath = $null;
        if ($mode -eq "WiFi" -and $relayAddress) {
            $dnsSettings4 = Get-DnsClientServerAddress -InterfaceIndex $script:wifiIndex -AddressFamily IPv4 -ErrorAction Stop | Select-Object -First 1;
            $dnsSettings6 = $null;
            $ipv6DnsStateCaptured = $false;
            try {
                $dnsSettings6 = Get-DnsClientServerAddress -InterfaceIndex $script:wifiIndex -AddressFamily IPv6 -ErrorAction Stop | Select-Object -First 1;
                $ipv6DnsStateCaptured = $true;
            } catch {}
            $dnsStatus4 = (& netsh.exe interface ipv4 show dnsservers "name=$($script:wifiName)" 2>&1 | Out-String);
            if ($dnsStatus4 -match "DNS servers configured through DHCP:") { $dns4UsesDhcp = $true; }
            elseif ($dnsStatus4 -match "Statically Configured DNS Servers:") { $dns4UsesDhcp = $false; }
            else { throw "Could not determine whether Wi-Fi IPv4 DNS is static or DHCP; no DNS changes were made."; }
            $dns6UsesDhcp = $false;
            if ($ipv6DnsStateCaptured) {
                $dnsStatus6 = (& netsh.exe interface ipv6 show dnsservers "name=$($script:wifiName)" 2>&1 | Out-String);
                if ($dnsStatus6 -match "DNS servers configured through DHCP:") { $dns6UsesDhcp = $true; }
                elseif ($dnsStatus6 -match "Statically Configured DNS Servers:") { $dns6UsesDhcp = $false; }
                else { $ipv6DnsStateCaptured = $false; }
            }
            $dnsSnapshot = [pscustomobject]@{
                InterfaceIndex = [int]$script:wifiIndex;
                InterfaceAlias = [string]$script:wifiName;
                IPv4Dhcp = [bool]$dns4UsesDhcp;
                IPv4ServerAddresses = @($dnsSettings4.ServerAddresses);
                IPv6Dhcp = [bool]$dns6UsesDhcp;
                IPv6ServerAddresses = @($dnsSettings6.ServerAddresses);
                IPv6StateCaptured = $ipv6DnsStateCaptured;
                IPv6Changed = $false;
            };
            $dnsStatePath = Join-Path ([IO.Path]::GetTempPath()) ("AetherRoute-DNS-" + $PID + ".json");
            [IO.File]::WriteAllText($dnsStatePath, ($dnsSnapshot | ConvertTo-Json -Compress -Depth 3), [Text.UTF8Encoding]::new($false));
            $result.DnsSnapshot = $dnsSnapshot;
            $result.DnsStatePath = $dnsStatePath;
        }
        $watchdogPath = (Join-Path $env:TEMP "AetherWatchdog-$PID.ps1");
        $wIdxArg = if ($script:wifiIndex) { $script:wifiIndex } else { 0 };
        $uIdxArg = if ($script:usbIndex) { $script:usbIndex } else { 0 };
        $watchdogCode = @"
param(`$ParentPID, `$WifiName, `$UsbName, `$WifiIndex, `$UsbIndex, `$RoutesFile, `$DnsStateFile)
`$parent = Get-Process -Id `$ParentPID -ErrorAction SilentlyContinue
if (`$parent) { `$parent.WaitForExit(); `$parent.Dispose() }
if (`$DnsStateFile -and (Test-Path `$DnsStateFile)) {
    try {
        `$dnsState = Get-Content -LiteralPath `$DnsStateFile -Raw | ConvertFrom-Json -ErrorAction Stop
        `$dnsNow4 = Get-DnsClientServerAddress -InterfaceIndex [int]`$dnsState.InterfaceIndex -AddressFamily IPv4 -ErrorAction Stop
        `$dnsNowServers4 = @(`$dnsNow4.ServerAddresses)
        if (`$dnsNowServers4.Count -eq 1 -and [string]::Equals([string]`$dnsNowServers4[0], '127.0.0.1', [StringComparison]::OrdinalIgnoreCase)) {
            if ([bool]`$dnsState.IPv4Dhcp) {
                netsh.exe interface ipv4 set dnsservers "name=`$(`$dnsState.InterfaceAlias)" source=dhcp | Out-Null
                if (`$LASTEXITCODE -ne 0) { throw 'IPv4 DNS restore failed.' }
            }
            elseif (@(`$dnsState.IPv4ServerAddresses).Count -gt 0) { Set-DnsClientServerAddress -InterfaceIndex [int]`$dnsState.InterfaceIndex -ServerAddresses @(`$dnsState.IPv4ServerAddresses) -ErrorAction Stop }
            else {
                netsh.exe interface ipv4 set dnsservers "name=`$(`$dnsState.InterfaceAlias)" source=dhcp | Out-Null
                if (`$LASTEXITCODE -ne 0) { throw 'IPv4 DNS restore failed.' }
            }
        }
        if (`$dnsState.IPv6Changed) {
            `$dnsNow6 = Get-DnsClientServerAddress -InterfaceIndex [int]`$dnsState.InterfaceIndex -AddressFamily IPv6 -ErrorAction Stop
            `$dnsNowServers6 = @(`$dnsNow6.ServerAddresses)
            if (`$dnsNowServers6.Count -eq 1 -and [string]::Equals([string]`$dnsNowServers6[0], '::1', [StringComparison]::OrdinalIgnoreCase)) {
                if ([bool]`$dnsState.IPv6Dhcp) {
                    netsh.exe interface ipv6 set dnsservers "name=`$(`$dnsState.InterfaceAlias)" source=dhcp | Out-Null
                    if (`$LASTEXITCODE -ne 0) { throw 'IPv6 DNS restore failed.' }
                }
                elseif (@(`$dnsState.IPv6ServerAddresses).Count -gt 0) { Set-DnsClientServerAddress -InterfaceIndex [int]`$dnsState.InterfaceIndex -ServerAddresses @(`$dnsState.IPv6ServerAddresses) -ErrorAction Stop }
                else {
                    netsh.exe interface ipv6 set dnsservers "name=`$(`$dnsState.InterfaceAlias)" source=dhcp | Out-Null
                    if (`$LASTEXITCODE -ne 0) { throw 'IPv6 DNS restore failed.' }
                }
            }
        }
        ipconfig /flushdns | Out-Null
        Remove-Item -LiteralPath `$DnsStateFile -Force -ErrorAction SilentlyContinue
    } catch {}
}
if (`$RoutesFile -and (Test-Path `$RoutesFile)) {
    `$entries = Get-Content -Path `$RoutesFile -ErrorAction SilentlyContinue
    foreach (`$entry in `$entries) {
        if (-not `$entry) { continue }
        if (`$entry -match '^FW:(.+)$') {
            netsh.exe advfirewall firewall delete rule name="AetherRoute_Unlatch_`$(`$Matches[1])" | Out-Null
        } elseif (`$WifiIndex -gt 0) {
            `$prefix = if (`$entry -match '/') { `$entry } else { "`$entry/32" }
            Remove-NetRoute -DestinationPrefix `$prefix -InterfaceIndex `$WifiIndex -Confirm:`$false -ErrorAction SilentlyContinue | Out-Null
        }
    }
    Remove-Item -Path `$RoutesFile -Force -ErrorAction SilentlyContinue
}
if (`$WifiIndex -gt 0) {
    Set-NetRoute -InterfaceIndex `$WifiIndex -DestinationPrefix "0.0.0.0/0" -RouteMetric 0 -ErrorAction SilentlyContinue | Out-Null
    Set-NetIPInterface -InterfaceIndex `$WifiIndex -AutomaticMetric Enabled -ErrorAction SilentlyContinue | Out-Null
}
if (`$UsbIndex -gt 0) {
    Set-NetRoute -InterfaceIndex `$UsbIndex -DestinationPrefix "0.0.0.0/0" -RouteMetric 0 -ErrorAction SilentlyContinue | Out-Null
    Set-NetIPInterface -InterfaceIndex `$UsbIndex -AutomaticMetric Enabled -ErrorAction SilentlyContinue | Out-Null
}
if (`$WifiName) {
    netsh wlan set autoconfig enabled=yes interface="`$WifiName" | Out-Null
    Enable-NetAdapterLso -Name "`$WifiName" -IPv4 -ErrorAction SilentlyContinue | Out-Null
}
if (`$UsbName) {
    Enable-NetAdapterLso -Name "`$UsbName" -IPv4 -ErrorAction SilentlyContinue | Out-Null
}
Remove-NetQosPolicy -Name "AetherRoute_Valorant_VIP" -Confirm:`$false -ErrorAction SilentlyContinue | Out-Null
Remove-Item `$MyInvocation.MyCommand.Path -Force -ErrorAction SilentlyContinue
"@
        Set-Content -LiteralPath $watchdogPath -Value $watchdogCode -ErrorAction Stop;
        $result.WatchdogPath = $watchdogPath;
        $dnsStateArg = if ($dnsStatePath) { "-DnsStateFile `"$dnsStatePath`"" } else { "" };
        $result.Watchdog = Start-Process powershell.exe -WindowStyle Hidden -PassThru -ErrorAction Stop -ArgumentList "-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$watchdogPath`" -ParentPID $PID -WifiName `"$($script:wifiName)`" -UsbName `"$($script:usbName)`" -WifiIndex $wIdxArg -UsbIndex $uIdxArg -RoutesFile `"$routesFile`" $dnsStateArg";

        $result.NeedsRestore = $true;
        Remove-Item -LiteralPath $routesFile -Force -ErrorAction SilentlyContinue;
        $sync.RoutedCidrs.Clear();
        if ($mode -eq "Split") {
            $sync.LogQueue.Enqueue("Split Route: USB Default=25, Wi-Fi Default=505, Game /32=6...");
            Set-NetIPInterface -InterfaceIndex $script:wifiIndex -InterfaceMetric 5 -ErrorAction Stop | Out-Null;
            Set-NetRoute -InterfaceIndex $script:wifiIndex -DestinationPrefix "0.0.0.0/0" -RouteMetric 500 -ErrorAction Stop | Out-Null;
            Set-NetIPInterface -InterfaceIndex $script:usbIndex -InterfaceMetric 20 -ErrorAction Stop | Out-Null;
            Set-NetRoute -InterfaceIndex $script:usbIndex -DestinationPrefix "0.0.0.0/0" -RouteMetric 5 -ErrorAction Stop | Out-Null;

            $riotDirectCidrs = @(
                "162.249.72.0/21", "104.160.131.0/24", "104.160.136.0/24",
                "104.160.141.0/24", "104.160.142.0/24", "104.160.143.0/24",
                "192.207.0.0/24", "43.229.64.0/22", "45.7.36.0/22",
                "103.240.226.0/23", "151.106.248.0/22", "185.40.64.0/22"
            );
            $preOk = 0;
            foreach ($cidr in $riotDirectCidrs) {
                try {
                    New-NetRoute -DestinationPrefix $cidr -InterfaceIndex $script:wifiIndex -NextHop $script:wifiGateway -RouteMetric 1 -PolicyStore ActiveStore -ErrorAction Stop | Out-Null;
                    [void]$sync.RoutedCidrs.Add($cidr);
                    Add-Content -Path $routesFile -Value $cidr -ErrorAction SilentlyContinue;
                    $preOk++;
                } catch {}
            }
            $sync.LogQueue.Enqueue("Pre-routed $preOk/$($riotDirectCidrs.Count) Riot Direct game CIDRs -> Wi-Fi.");
        } elseif ($mode -eq "WiFi") {
            $sync.LogQueue.Enqueue("Wi-Fi Only: Prioritizing Wi-Fi (metric 10)...");
            Set-NetIPInterface -InterfaceIndex $script:wifiIndex -InterfaceMetric 5 -ErrorAction Stop | Out-Null;
            Set-NetRoute -InterfaceIndex $script:wifiIndex -DestinationPrefix "0.0.0.0/0" -RouteMetric 5 -ErrorAction Stop | Out-Null;
            if ($script:usbIndex) {
                Set-NetIPInterface -InterfaceIndex $script:usbIndex -InterfaceMetric 500 -ErrorAction Stop | Out-Null;
                Set-NetRoute -InterfaceIndex $script:usbIndex -DestinationPrefix "0.0.0.0/0" -RouteMetric 500 -ErrorAction Stop | Out-Null;
            }
        } else {
            $sync.LogQueue.Enqueue("Ethernet Only: Prioritizing $($script:usbName) (metric 10)...");
            Set-NetIPInterface -InterfaceIndex $script:usbIndex -InterfaceMetric 5 -ErrorAction Stop | Out-Null;
            Set-NetRoute -InterfaceIndex $script:usbIndex -DestinationPrefix "0.0.0.0/0" -RouteMetric 5 -ErrorAction Stop | Out-Null;
            if ($script:wifiIndex) {
                Set-NetIPInterface -InterfaceIndex $script:wifiIndex -InterfaceMetric 500 -ErrorAction Stop | Out-Null;
                if ($script:wifiGateway) {
                    Set-NetRoute -InterfaceIndex $script:wifiIndex -DestinationPrefix "0.0.0.0/0" -RouteMetric 500 -ErrorAction Stop | Out-Null;
                }
            }
        }

        New-NetQosPolicy -Name "AetherRoute_Valorant_VIP" -AppPathNameMatchCondition "VALORANT-Win64-Shipping.exe" -IPProtocolMatchCondition UDP -DSCPAction 46 -ErrorAction SilentlyContinue | Out-Null;

        if ($mode -ne "Ethernet" -and $script:wifiName) {
            netsh wlan set autoconfig enabled=no interface="$($script:wifiName)" | Out-Null;
            Disable-NetAdapterLso -Name $script:wifiName -IPv4 -ErrorAction SilentlyContinue | Out-Null;
        }
        if ($mode -eq "Ethernet" -and $script:usbName) {
            Disable-NetAdapterLso -Name $script:usbName -IPv4 -ErrorAction SilentlyContinue | Out-Null;
        }

    } catch {
        $result.Error = $_.Exception.Message;
    }
};

$BtnActivate.Add_Click({
    if ($script:activation) { return; }
    if ($script:isActive) {
        Restore-Network;
        return;
    }

    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator);
    if (-not $isAdmin) {
        Log "ERROR: Run AetherRoute as Administrator!";
        return;
    }

    $ps = [PowerShell]::Create();
    try {
        $address = $null;
        $workerAddress = $null;
        $key = $null;
        if ($script:selectedMode -eq "WiFi" -and $script:relayOptions.Enabled) {
            $address = $script:relayOptions.Address;
            $workerAddress = $script:relayOptions.WorkerAddress;
            $key = Get-RelaySecret $script:relayOptions.ProtectedSecret;
        }
        $result = @{};
        [void]$ps.AddScript($activateRouting.ToString()).AddArgument($script:selectedMode).AddArgument($script:routesFile).AddArgument($script:sync).AddArgument($result).AddArgument(${function:Get-ActiveNetworkLinks}.ToString()).AddArgument($address).AddArgument($workerAddress).AddArgument($key);
        $script:activation = @{ PowerShell = $ps; Handle = $ps.BeginInvoke(); Result = $result };
        $BtnActivate.IsEnabled = $false;
        $BtnActivate.Content = "ACTIVATING...";
        $LockStatus.Text = if ($address) { "Checking relays before routing..." } else { "Applying routing settings..." };
    } catch {
        $ps.Dispose();
        Log "ERROR starting activation: $($_.Exception.Message)";
    }
});

function Complete-RoutingActivation {
    $job = $script:activation;
    if (-not $job -or -not $job.Handle.IsCompleted) { return; }

    $result = $job.Result;
    try {
        [void]$job.PowerShell.EndInvoke($job.Handle);
    } catch {
        $result.Error = $_.Exception.Message;
    } finally {
        $job.PowerShell.Dispose();
        $script:activation = $null;
    }

    $script:watchdog = $result.Watchdog;
    $script:watchdogPath = $result.WatchdogPath;
    if ($result.NeedsRestore) {
        $script:wifiIndex = $result.WifiIndex;
        $script:wifiName = $result.WifiName;
        $script:wifiGateway = $result.WifiGateway;
        $script:usbIndex = $result.UsbIndex;
        $script:usbName = $result.UsbName;
        $script:usbIp = $result.UsbIp;
    }
    if ($result.DnsSnapshot) {
        $script:relayDnsSnapshot = $result.DnsSnapshot;
        $script:relayDnsStatePath = $result.DnsStatePath;
    }
    if ($result.Error) {
        if ($result.NeedsRestore) { Restore-Network; }
        else {
            if ($script:watchdog) {
                try { $script:watchdog.Kill(); [void]$script:watchdog.WaitForExit(500); } catch {}
                $script:watchdog.Dispose();
                $script:watchdog = $null;
            }
            if ($script:watchdogPath) {
                Remove-Item -LiteralPath $script:watchdogPath -Force -ErrorAction SilentlyContinue;
                $script:watchdogPath = $null;
            }
            if ($script:relayDnsStatePath) { Remove-Item -LiteralPath $script:relayDnsStatePath -Force -ErrorAction SilentlyContinue; }
            $script:relayDnsStatePath = $null;
            $script:relayDnsSnapshot = $null;
        }
        $BtnActivate.IsEnabled = $true;
        $BtnActivate.Content = "ACTIVATE ROUTING";
        $LockStatus.Text = "IDLE • Activation failed";
        Log "ERROR: $($result.Error)";
        return;
    }

    $mode = $script:selectedMode;
    $script:isActive = $true;
    if ($mode -eq "WiFi" -and $script:relayOptions.Enabled) {
        try {
            $key = Get-RelaySecret $script:relayOptions.ProtectedSecret;
            $upstreamDns = @($script:relayDnsSnapshot.IPv4ServerAddresses);
            $workerAddress = [string]$result.WorkerAddress;
            $script:transparentRelay = [AetherTransparentRelay]::new($script:relayOptions.Address, $workerAddress, $key, $script:defaultDomainsPath, $script:customDomainsPath, $script:defaultDirectDomainsPath, $script:directDomainsPath, $script:renderOnlyDomainsPath, $script:cloudflareOnlyDomainsPath, $upstreamDns, $script:sync.LogQueue);
            if ($script:transparentRelay.Ipv6DnsAvailable -and $script:relayDnsSnapshot.IPv6StateCaptured) {
                $script:relayDnsSnapshot.IPv6Changed = $true;
                [IO.File]::WriteAllText($script:relayDnsStatePath, ($script:relayDnsSnapshot | ConvertTo-Json -Compress -Depth 3), [Text.UTF8Encoding]::new($false));
                Set-DnsClientServerAddress -InterfaceIndex $script:wifiIndex -ServerAddresses @("::1") -ErrorAction Stop;
            } else {
                Log "IPv6 DNS could not be redirected; IPv6 traffic may bypass the relay.";
            }
            Set-DnsClientServerAddress -InterfaceIndex $script:wifiIndex -ServerAddresses @("127.0.0.1") -ErrorAction Stop;
            ipconfig /flushdns | Out-Null;
            Log "Wi-Fi DNS now sends routed TCP hostnames to the transparent relay; direct bypasses and UDP stay direct.";
        } catch {
            Restore-Network;
            $LockStatus.Text = "IDLE • Relay startup failed";
            Log "ERROR: Could not start the DNS/TLS relay or set Wi-Fi DNS. Check ports 53, 80, 443, 5223 and run as Administrator.";
            return;
        }
    }
    $BtnActivate.IsEnabled = $true;
    $BtnActivate.Content = "DEACTIVATE ROUTING";
    $BtnActivate.BorderBrush = Set-Brush "#8830D158";
    $StatusDot.Fill = Set-Brush "#30D158";

    if ($mode -eq "Split") {
        Start-UdpSniffer;
        $LockStatus.Text = "ACTIVE • Sniffing Game UDP...";
        $LockStatus.Foreground = Set-Brush "#8A5A11";
    } elseif ($mode -eq "WiFi") {
        $LockStatus.Text = if ($script:transparentRelay) { "ACTIVE • Transparent relay ready" } else { "ACTIVE • Wi-Fi Only Mode" };
        $LockStatus.Foreground = Set-Brush "#176B52";
    } else {
        $LockStatus.Text = "ACTIVE • Ethernet/USB Only Mode";
        $LockStatus.Foreground = Set-Brush "#176B52";
    }
}

$timer = New-Object System.Windows.Threading.DispatcherTimer;
$timer.Interval = [TimeSpan]::FromMilliseconds(350);
$timer.Add_Tick({
    Complete-RelayKeyCheck;
    Complete-RoutingActivation;
    if ($script:closeRequested -and -not $script:activation) {
        $window.Close();
        return;
    }
    while ($script:sync.LogQueue.Count -gt 0) {
        $msg = $script:sync.LogQueue.Dequeue();
        if ($msg) { Log $msg; }
    }
    if ($script:isActive -and $script:selectedMode -eq "Split" -and $script:sync.LatestMatchIp -and $script:sync.LatestMatchIp -ne $script:displayedMatchIp) {
        $script:displayedMatchIp = $script:sync.LatestMatchIp;
        $LockStatus.Text = "BOUND • $($script:sync.LatestMatchIp) (Wi-Fi metric 6)";
        $LockStatus.Foreground = Set-Brush "#176B52";
    }
    if ($script:benchHandle -and $script:benchHandle.IsCompleted) {
        try { [void]$script:benchPs.EndInvoke($script:benchHandle); } catch {}
        $script:benchPs.Dispose();

        $script:benchPs = $null;

        $script:benchHandle = $null;
        $script:benchRunning = $false;
        $BtnTestLinks.Content = "Test Links";
        if (-not $script:sync.BenchResult) {
            $RecText.Text = "Link test failed. Try again.";
        }
    }
    if (-not $script:benchHandle -and $script:sync.BenchResult) {
        $r = $script:sync.BenchResult;
        $script:sync.BenchResult = $null;
        $w = $r.Wifi; $e = $r.Eth;

        $WifiSubText.Text = $r.WifiLabel;
        if (-not $w.Up -or $w.Avg -ge 9999) {
            $WifiPingText.Text = if ($w.Up) { "Timeout" } else { "Offline" };
            $WifiLossText.Text = "100% loss";
            $WifiDot.Fill = Set-Brush "#FF453A";
        } else {
            $WifiPingText.Text = "$($w.Avg) ms";
            $WifiLossText.Text = "$($w.Loss)% loss";
            $WifiDot.Fill = Set-Brush $(if ($w.Loss -eq 0 -and $w.Avg -le 60) { "#30D158" } elseif ($w.Loss -le 5) { "#FBBF24" } else { "#FF453A" });
        }

        $EthSubText.Text = $r.EthLabel;
        if (-not $e.Up -or $e.Avg -ge 9999) {
            $EthPingText.Text = if ($e.Up) { "Timeout" } else { "Offline" };
            $EthLossText.Text = "100% loss";
            $EthDot.Fill = Set-Brush "#FF453A";
        } else {
            $EthPingText.Text = "$($e.Avg) ms";
            $EthLossText.Text = "$($e.Loss)% loss";
            $EthDot.Fill = Set-Brush $(if ($e.Loss -eq 0 -and $e.Avg -le 60) { "#30D158" } elseif ($e.Loss -le 5) { "#FBBF24" } else { "#FF453A" });
        }

        $wOk = $w.Up -and $w.Avg -lt 9999;
        $eOk = $e.Up -and $e.Avg -lt 9999;
        $wScore = ($w.Loss * 25) + $w.Avg + ($w.Jitter * 0.5);
        $eScore = ($e.Loss * 25) + $e.Avg + ($e.Jitter * 0.5);

        if ($eOk -and (-not $wOk -or $eScore -lt $wScore)) {
            $script:recommendedMode = "Ethernet";
            $RecText.Text = "Best: Ethernet/USB ($($e.Avg) ms, $($e.Loss)% loss) — Use Ethernet Only";
            $BtnApplyBest.Visibility = "Visible";
        } elseif ($wOk) {
            $script:recommendedMode = if ($eOk) { "Split" } else { "WiFi" };
            $modeLabel = if ($eOk) { "Split / Wi-Fi" } else { "Wi-Fi Only" };
            $RecText.Text = "Best: $modeLabel ($($w.Avg) ms, $($w.Loss)% loss)";
            $BtnApplyBest.Visibility = "Visible";
        } else {
            $script:recommendedMode = $null;
            $RecText.Text = "No active internet link passed benchmark.";
            $BtnApplyBest.Visibility = "Collapsed";
        }
        Log "Benchmark: Wi-Fi $($WifiPingText.Text) ($($WifiLossText.Text)) | Eth/USB $($EthPingText.Text) ($($EthLossText.Text)).";
    }
    if ($script:displayedLogVersion -ne $script:logVersion) {
        $lines = $script:logLines.ToArray();
        [array]::Reverse($lines);
        $ConsoleLog.Text = $lines -join "`n";
        $script:displayedLogVersion = $script:logVersion;
    }
});
$timer.Start();

$window.Add_ContentRendered({
    if ($script:startupBenchmarkStarted) { return; }
    $script:startupBenchmarkStarted = $true;
    Read-RelayProfile;
    Start-LinkBenchmark;
});

[void]$window.ShowDialog();
