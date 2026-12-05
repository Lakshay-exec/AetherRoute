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
if (-not ("AetherRelayProxy" -as [type])) {
    Add-Type -Path (Join-Path $PSScriptRoot "AetherRelayProxy.cs");
}

[xml]$xaml = @"
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="AetherRoute" Height="472" Width="700"
        WindowStyle="None" ResizeMode="NoResize" AllowsTransparency="True"
        Background="Transparent" WindowStartupLocation="CenterScreen">

    <Window.Resources>
        <DrawingImage x:Key="AetherMark">
            <DrawingImage.Drawing>
                <DrawingGroup>
                    <GeometryDrawing Brush="Transparent">
                        <GeometryDrawing.Geometry><RectangleGeometry Rect="48,48,160,160"/></GeometryDrawing.Geometry>
                    </GeometryDrawing>
                    <GeometryDrawing Geometry="M 72,124 L 122,72 Q 128,66 134,72 L 170,109">
                        <GeometryDrawing.Pen><Pen Brush="#F2F7FC" Thickness="18" StartLineCap="Round" EndLineCap="Round" LineJoin="Round"/></GeometryDrawing.Pen>
                    </GeometryDrawing>
                    <GeometryDrawing Geometry="M 184,132 L 134,184 Q 128,190 122,184 L 86,147">
                        <GeometryDrawing.Pen><Pen Brush="#64DEEE" Thickness="18" StartLineCap="Round" EndLineCap="Round" LineJoin="Round"/></GeometryDrawing.Pen>
                    </GeometryDrawing>
                    <GeometryDrawing Brush="#F2F7FC" Geometry="M 128,112 L 144,128 L 128,144 L 112,128 Z"/>
                </DrawingGroup>
            </DrawingImage.Drawing>
        </DrawingImage>
        <CubicEase x:Key="SmoothEase" EasingMode="EaseOut"/>

        <DropShadowEffect x:Key="TextLegibilityShadow" ShadowDepth="1" BlurRadius="4" Opacity="0.65" Color="#000000"/>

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

        <Style TargetType="Button" x:Key="GlassRectBtn">
            <Setter Property="Background" Value="#24FFFFFF"/>
            <Setter Property="Foreground" Value="#FFFFFF"/>
            <Setter Property="FontFamily" Value="Segoe UI"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="FontSize" Value="11"/>
            <Setter Property="BorderBrush" Value="#48FFFFFF"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="8" Padding="{TemplateBinding Padding}">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#3CFFFFFF"/>
                                <Setter TargetName="Bd" Property="BorderBrush" Value="#70FFFFFF"/>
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
            <Setter Property="Foreground" Value="#E2E8F0"/>
            <Setter Property="FontFamily" Value="Segoe UI"/>
            <Setter Property="FontWeight" Value="Medium"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="BorderBrush" Value="Transparent"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="8" Padding="6,7">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#1CFFFFFF"/>
                            </Trigger>
                        </ControlTemplate.Triggers>
                    </ControlTemplate>
                </Setter.Value>
            </Setter>
        </Style>

        <Style TargetType="Button" x:Key="PrimaryGlassBtn">
            <Setter Property="Foreground" Value="#FFFFFF"/>
            <Setter Property="FontFamily" Value="Segoe UI"/>
            <Setter Property="FontWeight" Value="SemiBold"/>
            <Setter Property="FontSize" Value="14"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" CornerRadius="12" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="1" Background="{TemplateBinding Background}">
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
            <Setter Property="Background" Value="#16FFFFFF"/>
            <Setter Property="Foreground" Value="#F1F5F9"/>
            <Setter Property="FontFamily" Value="Segoe UI"/>
            <Setter Property="FontWeight" Value="Medium"/>
            <Setter Property="FontSize" Value="12"/>
            <Setter Property="BorderBrush" Value="#38FFFFFF"/>
            <Setter Property="BorderThickness" Value="1"/>
            <Setter Property="Cursor" Value="Hand"/>
            <Setter Property="Template">
                <Setter.Value>
                    <ControlTemplate TargetType="Button">
                        <Border x:Name="Bd" Background="{TemplateBinding Background}" BorderBrush="{TemplateBinding BorderBrush}" BorderThickness="{TemplateBinding BorderThickness}" CornerRadius="12">
                            <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center"/>
                        </Border>
                        <ControlTemplate.Triggers>
                            <Trigger Property="IsMouseOver" Value="True">
                                <Setter TargetName="Bd" Property="Background" Value="#30FF453A"/>
                                <Setter TargetName="Bd" Property="BorderBrush" Value="#70FF453A"/>
                                <Setter Property="Foreground" Value="#FECACA"/>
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

    <Border x:Name="RootShell" CornerRadius="22" Background="#0DFFFFFF" BorderBrush="#4EFFFFFF" BorderThickness="1.2" Padding="22,18,22,20">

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
                    <Image Source="{StaticResource AetherMark}" Width="20" Height="20" Margin="0,0,7,0"/>
                    <TextBlock Text="AetherRoute" Foreground="#FFFFFF" FontFamily="Segoe UI" FontWeight="SemiBold" FontSize="15" VerticalAlignment="Center" Effect="{StaticResource TextLegibilityShadow}"/>
                    <Border Background="#2C38BDF8" BorderBrush="#6638BDF8" BorderThickness="1" CornerRadius="6" Padding="7,2" Margin="8,0,0,0" VerticalAlignment="Center">
                        <TextBlock Text="V7" Foreground="#E0F2FE" FontFamily="Consolas" FontWeight="Bold" FontSize="10" Effect="{StaticResource TextLegibilityShadow}"/>
                    </Border>
                </StackPanel>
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
                    <Border Background="#16FFFFFF" BorderBrush="#3CFFFFFF" BorderThickness="1" CornerRadius="11" Padding="4" Margin="0,0,0,14">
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
                            HorizontalAlignment="Left" ToolTip="TCP relay only. UDP voice remains direct."/>

                    <!-- Link Benchmark Header -->
                    <Grid Margin="0,0,0,8">
                        <TextBlock Text="LINK BENCHMARK" Foreground="#F1F5F9" FontFamily="Segoe UI" FontWeight="SemiBold" FontSize="11" VerticalAlignment="Center" Effect="{StaticResource TextLegibilityShadow}"/>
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
                        <Border Grid.Column="0" Background="#18FFFFFF" BorderBrush="#3EFFFFFF" BorderThickness="1" CornerRadius="14" Padding="12,11">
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
                        <Border Grid.Column="2" Background="#18FFFFFF" BorderBrush="#3EFFFFFF" BorderThickness="1" CornerRadius="14" Padding="12,11">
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
                    <Border x:Name="RecBanner" Background="#2830D158" BorderBrush="#6630D158" BorderThickness="1" CornerRadius="10" Padding="12,8" Margin="0,0,0,14">
                        <Grid>
                            <TextBlock x:Name="RecText" Text="Run Test Links to compare Wi-Fi vs Ethernet/USB" Foreground="#ECFDF5" FontFamily="Segoe UI" FontWeight="SemiBold" FontSize="11" VerticalAlignment="Center" TextTrimming="CharacterEllipsis" Margin="0,0,60,0" Effect="{StaticResource TextLegibilityShadow}"/>
                            <Button x:Name="BtnApplyBest" Content="Apply" Style="{StaticResource GlassRectBtn}" Background="#4530D158" BorderBrush="#8030D158" Foreground="#FFFFFF" Padding="10,3" HorizontalAlignment="Right" Visibility="Collapsed"/>
                        </Grid>
                    </Border>

                    <!-- Primary Action & Footer (Rounded Rect) -->
                    <Button x:Name="BtnActivate" Content="ACTIVATE ROUTING" Style="{StaticResource PrimaryGlassBtn}" Height="46" Margin="0,0,0,10" BorderBrush="#8838BDF8">
                        <Button.Background>
                            <LinearGradientBrush StartPoint="0,0" EndPoint="1,0">
                                <GradientStop Color="#7A0EA5E9" Offset="0"/>
                                <GradientStop Color="#7214B8A6" Offset="1"/>
                            </LinearGradientBrush>
                        </Button.Background>
                    </Button>

                    <Button x:Name="BtnClose" Content="Restore Network &amp; Exit" Style="{StaticResource FooterGlassBtn}" Height="36"/>
                </StackPanel>

                <!-- Right Column: Transparent Glass Engine Status & Live Console (Zero Black Fill) -->
                <Border Grid.Column="2" Background="#14FFFFFF" BorderBrush="#3EFFFFFF" BorderThickness="1" CornerRadius="16" Padding="15,13">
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

                        <Border Grid.Row="1" Background="#1AFFFFFF" BorderBrush="#33FFFFFF" BorderThickness="1" CornerRadius="8" Padding="9,6" Margin="0,0,0,10">
                            <TextBlock x:Name="RouteSummaryText" Text="Split: Game /32 → Wi-Fi (6) | Default → USB (25)" Foreground="#F8FAFC" FontFamily="Consolas" FontSize="10" TextTrimming="CharacterEllipsis" Effect="{StaticResource TextLegibilityShadow}"/>
                        </Border>

                        <ScrollViewer Grid.Row="2" VerticalScrollBarVisibility="Auto">
                            <TextBlock x:Name="ConsoleLog" Text="Running link test..." Foreground="#F8FAFC" FontFamily="Consolas" FontSize="11" TextWrapping="Wrap" LineHeight="17"/>
                        </ScrollViewer>
                    </Grid>
                </Border>
            </Grid>
            <Border x:Name="RelayPanel" Grid.Row="1" Visibility="Collapsed" Focusable="True"
                    Background="#14FFFFFF" BorderBrush="#3EFFFFFF" BorderThickness="1" CornerRadius="16"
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
                                    <Border x:Name="MarkBox" Height="16" Width="16" CornerRadius="4" Margin="0,0,8,0"
                                            BorderBrush="#66FFFFFF" BorderThickness="1" Background="#26FFFFFF">
                                        <Path x:Name="Check" Data="M 2,5 L 5,8 L 10,2" Stroke="#FFFFFF"
                                              StrokeThickness="1.6" HorizontalAlignment="Center" VerticalAlignment="Center" Visibility="Hidden"/>
                                    </Border>
                                    <ContentPresenter VerticalAlignment="Center"/>
                                </StackPanel>
                                <ControlTemplate.Triggers>
                                    <Trigger Property="IsChecked" Value="True">
                                        <Setter TargetName="MarkBox" Property="Background" Value="#8838BDF8"/>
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
                            <Border Background="#1AFFFFFF" BorderBrush="#55FFFFFF" BorderThickness="1" CornerRadius="8">
                                <TextBox x:Name="RelayAddress" Background="Transparent" BorderThickness="0" Foreground="White"
                                         Padding="9,6" CaretBrush="White" ToolTip="Your Render relay HTTPS URL"/>
                            </Border>
                            <TextBlock Text="Primary Cloudflare Worker URL (optional)" Margin="0,7,0,4"/>
                            <Border Background="#1AFFFFFF" BorderBrush="#55FFFFFF" BorderThickness="1" CornerRadius="8">
                                <TextBox x:Name="WorkerAddress" Background="Transparent" BorderThickness="0" Foreground="White"
                                         Padding="9,6" CaretBrush="White" ToolTip="Deployed Worker HTTPS URL; Render is used automatically if it fails"/>
                            </Border>
                            <TextBlock Text="TUNNEL_KEY" Margin="0,7,0,4"/>
                            <Border Background="#1AFFFFFF" BorderBrush="#55FFFFFF" BorderThickness="1" CornerRadius="8">
                                <PasswordBox x:Name="RelaySecret" Background="Transparent" BorderThickness="0" Foreground="White"
                                             CaretBrush="White" Padding="9,6"/>
                            </Border>
                            <TextBlock Text="When Wi-Fi relay routing starts, AetherRoute turns on the Windows HTTP proxy at 127.0.0.1:18775 and restores your previous proxy setting when routing stops. This works for apps that honor the Windows HTTP proxy; it does not carry Valorant gameplay or voice UDP. Save keeps your relay details even if a key check fails."
                                       TextWrapping="Wrap" Foreground="#E2E8F0" Margin="0,8,0,4"/>
                            <TextBlock Text="Custom game domains and direct CDN bypasses can be set below. Apps must support HTTP CONNECT."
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
    $radius = $glassWindow.FindName("RootShell").CornerRadius.TopLeft;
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
            $sender.FindName("RootShell").Background = [System.Windows.Media.BrushConverter]::new().ConvertFromString("#DB182C46");
        }
    });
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
$script:relayProxy = $null;
$script:relayCheck = $null;
$script:relayProfilePath = Join-Path ([Environment]::GetFolderPath("LocalApplicationData")) "AetherRoute\relay-personal.json";
$script:proxyRegistryPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings";
$script:proxyStatePath = Join-Path ([IO.Path]::GetTempPath()) ("AetherRoute-Proxy-" + [PID] + ".json");
$script:systemProxySnapshot = $null;
$script:systemProxyManaged = $false;
$script:customDomainsPath = Join-Path ([Environment]::GetFolderPath("LocalApplicationData")) "AetherRoute\custom-domains.txt";
$script:directDomainsPath = Join-Path ([Environment]::GetFolderPath("LocalApplicationData")) "AetherRoute\direct-domains.txt";
$script:domainsDirectory = $PSScriptRoot;
if (-not $script:domainsDirectory) { $script:domainsDirectory = Split-Path ([Diagnostics.Process]::GetCurrentProcess().MainModule.FileName); }
$script:defaultDomainsPath = Join-Path $script:domainsDirectory "domains.txt";
$script:defaultDirectDomainsPath = Join-Path $script:domainsDirectory "direct-domains.txt";
$script:renderOnlyDomainsPath = Join-Path $script:domainsDirectory "render-only-domains.txt";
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
    $activeFg = Set-Brush "#FFFFFF";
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

    $rs = [runspacefactory]::CreateRunspace();
    $rs.Open();
    $rs.SessionStateProxy.SetVariable("sync", $script:sync);

    $ps = [PowerShell]::Create();
    $ps.Runspace = $rs;
    [void]$ps.AddScript({
        $ErrorActionPreference = "SilentlyContinue";
        $targetProcs = @("VALORANT-Win64-Shipping", "cs2", "eFootball");
        $ignoredPorts = @{ 53 = $true; 123 = $true; 443 = $true; 1900 = $true; 5353 = $true };
        $privateRegex = "^(127\.|0\.|192\.168\.|10\.|172\.(1[6-9]|2[0-9]|3[0-1])\.|169\.254\.|(22[4-9]|23[0-9]|24[0-9]|25[0-5])\.)";

        $sock = $null;
        $buf = New-Object byte[] 65535;
        $knownPorts = @{};
        $sync.LogQueue.Enqueue("Sniffer armed on $($sync.UsbIp) (zero-idle-overhead).");

        try {
            while ($sync.Active) {
                $pids = Get-Process -Name $targetProcs -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Id;
                if (-not $pids) {
                    $knownPorts.Clear();
                    Start-Sleep -Milliseconds 1500;
                    continue;
                }

                $gamePorts = @{};
                $hasNewPort = $false;
                $endpoints = Get-NetUDPEndpoint -OwningProcess $pids -ErrorAction SilentlyContinue;
                foreach ($ep in $endpoints) {
                    if ($ep.LocalPort -gt 0) {
                        $p = [int]$ep.LocalPort;
                        $gamePorts[$p] = $true;
                        if (-not $knownPorts.ContainsKey($p)) { $hasNewPort = $true; }
                    }
                }

                if ($gamePorts.Count -eq 0) {
                    Start-Sleep -Milliseconds 1000;
                    continue;
                }

                if ($sync.RoutedIps.Count -gt 0 -and -not $hasNewPort) {
                    Start-Sleep -Milliseconds 2500;
                    continue;
                }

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
                    Start-Sleep -Milliseconds 2000;
                    continue;
                }

                $counts = @{};
                $sw = [System.Diagnostics.Stopwatch]::StartNew();
                while ($sync.Active -and $sw.ElapsedMilliseconds -lt 450) {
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
                        $counts[$remoteIp] = if ($counts.ContainsKey($remoteIp)) { $counts[$remoteIp] + 1 } else { 1 };
                    } catch [System.Net.Sockets.SocketException] {}
                }

                if ($sock) { try { $sock.Close(); $sock.Dispose(); } catch {} $sock = $null; }

                $boundThisPass = $false;
                foreach ($kv in $counts.GetEnumerator()) {
                    $ip = $kv.Key;
                    if ($kv.Value -ge 10 -and -not $sync.RoutedIps.Contains($ip)) {
                        try {
                            New-NetRoute -DestinationPrefix "$ip/32" -InterfaceIndex $sync.WifiIndex -NextHop $sync.WifiGateway -RouteMetric 1 -PolicyStore ActiveStore -ErrorAction Stop | Out-Null;
                            [void]$sync.RoutedIps.Add($ip);
                            Add-Content -Path $sync.RoutesFile -Value $ip -ErrorAction SilentlyContinue;
                            $sync.LatestMatchIp = $ip;
                            $boundThisPass = $true;
                            $sync.LogQueue.Enqueue("Match Server: $ip ($($kv.Value) pkts) -> Wi-Fi (metric 6).");
                        } catch {
                            $sync.LogQueue.Enqueue("ERROR adding route for ${ip}: $($_.Exception.Message)");
                        }
                    }
                }

                if ($boundThisPass) {
                    foreach ($p in $gamePorts.Keys) { $knownPorts[$p] = $true; }
                }

                Start-Sleep -Milliseconds 350;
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
    if (-not (Restore-AetherSystemProxy)) {
        $LockStatus.Text = "ACTIVE • Windows proxy restore failed; retry deactivation";
        return;
    }
    if ($script:relayProxy) {
        $script:relayProxy.Dispose();
        $script:relayProxy = $null;
    }
    if (-not $script:isActive -and -not $script:watchdog -and -not (Test-Path -LiteralPath $script:routesFile)) { return; }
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
    foreach ($ip in $script:sync.RoutedIps) { $ipsToRemove += $ip; }
    if (Test-Path $script:routesFile) {
        $fileIps = Get-Content -Path $script:routesFile -ErrorAction SilentlyContinue;
        foreach ($ip in $fileIps) {
            if ($ip -and ($ipsToRemove -notcontains $ip)) { $ipsToRemove += $ip; }
        }
        Remove-Item -Path $script:routesFile -Force -ErrorAction SilentlyContinue;
    }

    if ($script:wifiIndex) {
        foreach ($ip in $ipsToRemove) {
            Remove-NetRoute -DestinationPrefix "$ip/32" -InterfaceIndex $script:wifiIndex -Confirm:$false -ErrorAction SilentlyContinue | Out-Null;
        }
        Set-NetRoute -InterfaceIndex $script:wifiIndex -DestinationPrefix "0.0.0.0/0" -RouteMetric 0 -ErrorAction SilentlyContinue | Out-Null;
        Set-NetIPInterface -InterfaceIndex $script:wifiIndex -AutomaticMetric Enabled -ErrorAction SilentlyContinue | Out-Null;
    }
    if ($script:usbIndex) {
        Set-NetRoute -InterfaceIndex $script:usbIndex -DestinationPrefix "0.0.0.0/0" -RouteMetric 0 -ErrorAction SilentlyContinue | Out-Null;
        Set-NetIPInterface -InterfaceIndex $script:usbIndex -AutomaticMetric Enabled -ErrorAction SilentlyContinue | Out-Null;
    }
    $script:sync.RoutedIps.Clear();
    $script:sync.LatestMatchIp = $null;
    $script:displayedMatchIp = $null;

    Remove-NetQosPolicy -Name "AetherRoute_Valorant_VIP" -Confirm:$false -ErrorAction SilentlyContinue | Out-Null;

    if ($script:wifiName) {
        netsh wlan set autoconfig enabled=yes interface="$($script:wifiName)" | Out-Null;
        Enable-NetAdapterChecksumOffload -Name $script:wifiName -UdpIPv4 -ErrorAction SilentlyContinue | Out-Null;
        Enable-NetAdapterLso -Name $script:wifiName -IPv4 -ErrorAction SilentlyContinue | Out-Null;
    }
    if ($script:usbName) {
        Enable-NetAdapterLso -Name $script:usbName -IPv4 -ErrorAction SilentlyContinue | Out-Null;
    }

    Unregister-ScheduledTask -TaskName "AetherRoute_Failsafe" -Confirm:$false -ErrorAction SilentlyContinue | Out-Null;

    if ($script:watchdog) {
        try { $script:watchdog.Kill(); [void]$script:watchdog.WaitForExit(500); } catch {}
        $script:watchdog.Dispose();
        $script:watchdog = $null;
        Remove-Item -LiteralPath $script:watchdogPath -Force -ErrorAction SilentlyContinue;
        $script:watchdogPath = $null;
    }

    $script:isActive = $false;
    $BtnActivate.IsEnabled = $true;
    $BtnActivate.Content = "ACTIVATE ROUTING";
    $BtnActivate.BorderBrush = Set-Brush "#8838BDF8";
    $LockStatus.Text = "IDLE • Ready";
    $LockStatus.Foreground = Set-Brush "#FFFFFF";
    $StatusDot.Fill = Set-Brush "#FF453A";

    Log "Network restored cleanly.";
}

# --- Event Handlers (Smooth drag with clear blur-behind, zero black flash) ---
$TitleBar.Add_MouseLeftButtonDown({ $window.DragMove(); });

$restoreAction = {
    $window.ShowInTaskbar = $true;
    $window.WindowState = 'Normal';
    $notifyIcon.Visible = $false;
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
    $window.ShowInTaskbar = $false;
    $window.WindowState = 'Minimized';
    $notifyIcon.Visible = $true;
});
$BtnDotBench.Add_Click({ Start-LinkBenchmark; });

$BtnModeSplit.Add_Click({ Select-RoutingMode "Split"; });
$BtnModeWifi.Add_Click({ Select-RoutingMode "WiFi"; });

function Update-RelayLabel {
    $BtnTetherless.Content = if ($script:relayOptions.Enabled) { "Tetherless relay · On" } else { "Tetherless relay · Off" };
}

function Get-SystemProxySnapshot {
    $key = Get-Item -LiteralPath $script:proxyRegistryPath -ErrorAction Stop;
    $names = @($key.GetValueNames());
    return [pscustomobject]@{
        ProxyEnableExists = ($names -contains "ProxyEnable");
        ProxyEnable = [int]$key.GetValue("ProxyEnable", 0);
        ProxyServerExists = ($names -contains "ProxyServer");
        ProxyServer = [string]$key.GetValue("ProxyServer", "");
    };
}

function Restore-SystemProxySnapshot($snapshot) {
    if ($snapshot.ProxyServerExists) {
        Set-ItemProperty -LiteralPath $script:proxyRegistryPath -Name "ProxyServer" -Value ([string]$snapshot.ProxyServer) -ErrorAction Stop | Out-Null;
    } else {
        Remove-ItemProperty -LiteralPath $script:proxyRegistryPath -Name "ProxyServer" -ErrorAction SilentlyContinue;
    }
    if ($snapshot.ProxyEnableExists) {
        Set-ItemProperty -LiteralPath $script:proxyRegistryPath -Name "ProxyEnable" -Value ([int]$snapshot.ProxyEnable) -ErrorAction Stop | Out-Null;
    } else {
        Remove-ItemProperty -LiteralPath $script:proxyRegistryPath -Name "ProxyEnable" -ErrorAction SilentlyContinue;
    }
    [AetherRelayProxy]::RefreshSystemProxySettings();
}

function Enable-AetherSystemProxy {
    $snapshot = Get-SystemProxySnapshot;
    $localEndpoint = "127.0.0.1:18775";
    if ($snapshot.ProxyEnable -eq 1 -and -not [string]::Equals($snapshot.ProxyServer.Trim(), $localEndpoint, [StringComparison]::OrdinalIgnoreCase)) {
        Log "Windows already has another active proxy; AetherRoute left that setting unchanged.";
        return $false;
    }

    # Do not restore a dead AetherRoute endpoint as enabled when this session ends.
    if ($snapshot.ProxyEnable -eq 1 -and [string]::Equals($snapshot.ProxyServer.Trim(), $localEndpoint, [StringComparison]::OrdinalIgnoreCase)) {
        $snapshot.ProxyEnable = 0;
        $snapshot.ProxyEnableExists = $true;
    }
    $script:systemProxySnapshot = $snapshot;
    $script:systemProxyManaged = $true;
    try {
        [IO.File]::WriteAllText($script:proxyStatePath, ($snapshot | ConvertTo-Json -Compress), [Text.UTF8Encoding]::new($false));
        Set-ItemProperty -LiteralPath $script:proxyRegistryPath -Name "ProxyServer" -Value $localEndpoint -ErrorAction Stop | Out-Null;
        Set-ItemProperty -LiteralPath $script:proxyRegistryPath -Name "ProxyEnable" -Value 1 -ErrorAction Stop | Out-Null;
        [AetherRelayProxy]::RefreshSystemProxySettings();
        Log "Windows HTTP proxy enabled automatically at $localEndpoint.";
        return $true;
    } catch {
        $restored = $false;
        try { Restore-SystemProxySnapshot $snapshot; $restored = $true; } catch {}
        if ($restored) {
            $script:systemProxySnapshot = $null;
            $script:systemProxyManaged = $false;
            Remove-Item -LiteralPath $script:proxyStatePath -Force -ErrorAction SilentlyContinue;
        }
        throw;
    }
}

function Restore-AetherSystemProxy {
    if (-not $script:systemProxyManaged -or -not $script:systemProxySnapshot) { return $true; }
    try {
        $current = Get-SystemProxySnapshot;
        if ([string]::Equals($current.ProxyServer.Trim(), "127.0.0.1:18775", [StringComparison]::OrdinalIgnoreCase)) {
            Restore-SystemProxySnapshot $script:systemProxySnapshot;
            Log "Windows proxy returned to its previous setting.";
        } else {
            Log "Windows proxy changed during the session; the newer setting was left alone.";
        }
    } catch {
        Log "Could not restore the previous Windows proxy setting. Windows proxy is still pointed at the AetherRoute endpoint only if its value remains unchanged.";
        return $false;
    }
    Remove-Item -LiteralPath $script:proxyStatePath -Force -ErrorAction SilentlyContinue;
    $script:systemProxySnapshot = $null;
    $script:systemProxyManaged = $false;
    return $true;
}

function Repair-StaleAetherProxy {
    try {
        $current = Get-SystemProxySnapshot;
        if ($current.ProxyEnable -ne 1 -or -not [string]::Equals($current.ProxyServer.Trim(), "127.0.0.1:18775", [StringComparison]::OrdinalIgnoreCase)) { return; }
        $client = [System.Net.Sockets.TcpClient]::new();
        $connected = $false;
        try {
            $pending = $client.BeginConnect([System.Net.IPAddress]::Loopback, 18775, $null, $null);
            if ($pending.AsyncWaitHandle.WaitOne(350)) {
                try { $client.EndConnect($pending); $connected = $client.Connected; } catch {}
            }
        } finally {
            $client.Close();
        }
        if (-not $connected) {
            Set-ItemProperty -LiteralPath $script:proxyRegistryPath -Name "ProxyEnable" -Value 0 -ErrorAction Stop;
            [AetherRelayProxy]::RefreshSystemProxySettings();
            Log "Disabled a stale AetherRoute proxy setting; direct Wi-Fi browsing is restored.";
        }
    } catch {
        Log "Could not check for a stale AetherRoute proxy setting.";
    }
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

function Show-CustomDomainsDialog {
    $script:customDomainsDialog = [Windows.Markup.XamlReader]::Parse(@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Add game domains" Width="570" Height="550" WindowStartupLocation="CenterOwner"
        WindowStyle="None" ResizeMode="NoResize" AllowsTransparency="True" Background="Transparent"
        Foreground="#F8FAFC" FontFamily="Segoe UI" ShowInTaskbar="False">
    <Border x:Name="CustomRoot" CornerRadius="20" Background="#101827" BorderBrush="#4EFFFFFF"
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
                    <Image x:Name="CustomDialogMark" Width="18" Height="18" Margin="0,0,7,0"/>
                    <TextBlock x:Name="CustomDialogTitle" Text="Add game domains" FontSize="15" FontWeight="SemiBold" VerticalAlignment="Center"/>
                </StackPanel>
            </Grid>
            <TextBlock Grid.Row="1" Text="Enter a game name, copy the prompt to your AI agent, then paste its hostname list below."
                       TextWrapping="Wrap" Foreground="#CBD5E1" Margin="0,3,0,10"/>
            <StackPanel Grid.Row="2" Margin="0,0,0,8">
                <TextBlock Text="Game name" Margin="0,0,0,3"/>
                <TextBox x:Name="CustomGameName" Padding="8,6" Background="#1C2637" Foreground="White"
                         BorderBrush="#55657A"/>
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
                         VerticalScrollBarVisibility="Auto" Padding="8,6" Background="#1C2637"
                         Foreground="White" BorderBrush="#55657A" FontFamily="Consolas"/>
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
    foreach ($name in @("CustomCopyPrompt", "CustomDomainsCancel")) {
        $script:customDomainsDialog.FindName($name).Style = $window.Resources["GlassRectBtn"];
    }
    $script:customDomainsDialog.FindName("CustomDomainsSave").Style = $window.Resources["PrimaryGlassBtn"];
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
    Add-GlassBackdrop $dialog;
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
    $RelayAddress.Text = if ($script:relayOptions.Address) { [string]$script:relayOptions.Address } else { "https://aether-relay-4edk.onrender.com" };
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
    foreach ($control in @($RelayEnabled, $RelayAddress, $WorkerAddress, $RelaySecret, $BtnRelayTest, $BtnRelaySave, $BtnRelayCancel)) {
        $control.IsEnabled = -not $pending;
    }
}

function Start-RelayKeyCheck($profileToSave) {
    if ($script:relayCheck) { return; }
    $address = $RelayAddress.Text.Trim();
    $workerAddress = $WorkerAddress.Text.Trim();
    $key = $RelaySecret.Password;
    try {
        [void][AetherRelayProxy]::Validate($address, $key);
        [void][AetherRelayProxy]::ValidateWorker($workerAddress, $key);
    }
    catch {
        $message = $_.Exception.GetBaseException().Message;
        $RelayIssue.Text = if ($profileToSave) { "Settings saved, but relay details need fixing: $message" } else { $message };
        return;
    }
    $runspace = $null;
    $ps = $null;
    try {
        $runspace = [System.Management.Automation.Runspaces.RunspaceFactory]::CreateRunspace();
        $runspace.ApartmentState = [System.Threading.ApartmentState]::MTA;
        $runspace.ThreadOptions = [System.Management.Automation.Runspaces.PSThreadOptions]::ReuseThread;
        $runspace.Open();
        $ps = [PowerShell]::Create();
        $ps.Runspace = $runspace;
        [void]$ps.AddScript({
            param($address, $workerAddress, $key)
            $workerFailure = "";
            $renderFailure = "";
            if ($workerAddress) {
                try { [AetherRelayProxy]::VerifyWorker($workerAddress, $key); }
                catch { $workerFailure = $_.Exception.GetBaseException().Message; }
            }
            try { [AetherRelayProxy]::VerifyCredentials($address, $key); }
            catch { $renderFailure = $_.Exception.GetBaseException().Message; }
            [pscustomobject]@{ RenderFailure = $renderFailure; WorkerFailure = $workerFailure }
        }).AddArgument($address).AddArgument($workerAddress).AddArgument($key);
        $handle = $ps.BeginInvoke();
        $script:relayCheck = @{ PowerShell = $ps; Runspace = $runspace; Handle = $handle; Profile = $profileToSave; Secret = $key };
        Set-RelayCheckPending $true;
        $RelayIssue.Text = "Checking key. A sleeping Render service may take a minute to start...";
    } catch {
        if ($ps) { $ps.Dispose(); }
        if ($runspace) { try { $runspace.Close(); } catch {}; $runspace.Dispose(); }
        $message = $_.Exception.GetBaseException().Message;
        if ($key) { $message = $message.Replace($key, "[hidden]"); }
        $RelayIssue.Text = if ($profileToSave) { "Settings saved, but the key check could not start: $message" } else { "Could not start the key check: $message" };
    }
}

function Complete-RelayKeyCheck {
    $job = $script:relayCheck;
    if (-not $job -or -not $job.Handle.IsCompleted) { return; }
    $check = $null;
    $failure = "";
    try {
        $outputs = @($job.PowerShell.EndInvoke($job.Handle));
        $check = $outputs | Where-Object { $null -ne $_.PSObject.Properties["RenderFailure"] } | Select-Object -Last 1;
        if (-not $check) { throw "The background key check returned no result."; }
    }
    catch {
        $message = $_.Exception.GetBaseException().Message;
        if ($job.Secret) { $message = $message.Replace($job.Secret, "[hidden]"); }
        $failure = "Key check could not complete: $message";
    }
    finally {
        $job.PowerShell.Dispose();
        if ($job.Runspace) { try { $job.Runspace.Close(); } catch {}; $job.Runspace.Dispose(); }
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
        Body = "Sign in to Render or create a free account. Choose New → Web Service → Public Git Repository. Paste $renderRepoUrl and click Connect. Select branch V7."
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
        Image = "render-guide.png"
        Crop = @(48, 694, 1440, 103)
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
        Image = "render-guide.png"
        Crop = @(48, 819, 1440, 136)
    },
    @{
        Title = "Connect AetherRoute"
        Body = "In Tetherless relay, enter the Render fallback URL and TUNNEL_KEY. Add the Cloudflare Worker URL if deployed. Click Test key, then enable the relay and Save. Configure supported apps to use 127.0.0.1:18775. Listed game domains use Render first; Chess.com uses Render only; other proxy traffic uses Cloudflare."
    },
    @{
        Title = "Route your browser through AetherRoute"
        Body = "When Wi-Fi-only relay routing is active, AetherRoute automatically sets the Windows HTTP proxy to 127.0.0.1:18775 and restores the previous setting when routing stops. Edge and Chrome follow this setting. It does not tunnel Valorant's UDP gameplay or voice traffic."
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
        Body = "Copy the https://…workers.dev URL printed after deployment. Open Wi-Fi Only → Tetherless relay and paste it into Primary Cloudflare Worker URL. Game hostnames in domains.txt and your custom list use Render first; Chess.com uses Render only; other proxy CONNECT hosts use Cloudflare only. The custom-game prompt excludes patch/CDN hosts, which stay direct."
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
        return [Windows.Media.Imaging.CroppedBitmap]::new($image, [Windows.Int32Rect]::new($crop[0],$crop[1],$crop[2],$crop[3]));
    } finally { $stream.Dispose(); }
}

function New-RenderGuideWindow {
    $guide = [Windows.Markup.XamlReader]::Parse(@'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Relay setup" Width="700" Height="472" WindowStartupLocation="CenterOwner"
        WindowStyle="None" ResizeMode="NoResize" AllowsTransparency="True" Background="Transparent" ShowInTaskbar="False">
    <Border x:Name="RootShell" CornerRadius="22" Background="#0DFFFFFF" BorderBrush="#4EFFFFFF" BorderThickness="1.2" Padding="22,18,22,20">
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
                    <Image x:Name="GuideMark" Width="20" Height="20" Margin="0,0,7,0"/>
                    <TextBlock Text="Cloudflare + Render setup" Foreground="#FFFFFF" FontFamily="Segoe UI" FontSize="15"
                               FontWeight="SemiBold" VerticalAlignment="Center"/>
                </StackPanel>
            </Grid>
            <Border Grid.Row="1" Background="#14FFFFFF" BorderBrush="#3EFFFFFF" BorderThickness="1" CornerRadius="16" Padding="18,15">
                <ScrollViewer VerticalScrollBarVisibility="Auto" HorizontalScrollBarVisibility="Disabled">
                <StackPanel TextBlock.FontFamily="Segoe UI">
                    <TextBlock Text="Render-first for game hosts · Cloudflare for other proxied TCP" Foreground="#A7F3D0" FontSize="12" Margin="0,0,0,5"/>
                    <TextBlock x:Name="GuideProgress" Foreground="#7DD3FC" FontSize="12" Margin="0,0,0,9"/>
                    <TextBlock x:Name="GuideTitle" Foreground="#FFFFFF" FontSize="20" FontWeight="SemiBold" TextWrapping="Wrap" Margin="0,0,0,9"/>
                    <TextBlock x:Name="GuideBody" Foreground="#F8FAFC" FontSize="14" TextWrapping="Wrap" LineHeight="21"/>
                    <Border x:Name="GuideImageFrame" Visibility="Collapsed" Background="#14FFFFFF"
                            BorderBrush="#3EFFFFFF" BorderThickness="1" CornerRadius="8" Padding="6" Margin="0,12,0,0">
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
    $guide.FindName("GuideMark").Source = $window.Resources["AetherMark"];
    $guide.FindName("GuideClose").Style = $window.Resources["TrafficDotBtn"];
    foreach ($name in @("GuideCopyRepo", "GuideLink", "GuideBack")) {
        $guide.FindName($name).Style = $window.Resources["GlassRectBtn"];
    }
    $next = $guide.FindName("GuideNext");
    $next.Style = $window.Resources["PrimaryGlassBtn"];
    $next.Background = $BtnActivate.Background;
    $next.BorderBrush = $BtnActivate.BorderBrush;
    Add-GlassBackdrop $guide;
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
            [AetherRelayProxy]::VerifyCredentials($relayAddress, $relayKey);
            if ($relayWorker) {
                try { [AetherRelayProxy]::VerifyWorker($relayWorker, $relayKey); }
                catch { $sync.LogQueue.Enqueue("Cloudflare Worker is unavailable; the Render relay will be used."); }
            }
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
        $proxyStatePath = Join-Path ([IO.Path]::GetTempPath()) ("AetherRoute-Proxy-" + [PID] + ".json");
        $watchdogPath = (Join-Path $env:TEMP "AetherWatchdog-$PID.ps1");
        $wIdxArg = if ($script:wifiIndex) { $script:wifiIndex } else { 0 };
        $uIdxArg = if ($script:usbIndex) { $script:usbIndex } else { 0 };
        $watchdogCode = @"
param(`$ParentPID, `$WifiName, `$UsbName, `$WifiIndex, `$UsbIndex, `$RoutesFile, `$ProxyStateFile)
`$parent = Get-Process -Id `$ParentPID -ErrorAction SilentlyContinue
if (`$parent) { `$parent.WaitForExit(); `$parent.Dispose() }
if (`$RoutesFile -and (Test-Path `$RoutesFile)) {
    `$ips = Get-Content -Path `$RoutesFile -ErrorAction SilentlyContinue
    foreach (`$ip in `$ips) {
        if (`$ip -and `$WifiIndex -gt 0) {
            Remove-NetRoute -DestinationPrefix "`$ip/32" -InterfaceIndex `$WifiIndex -Confirm:`$false -ErrorAction SilentlyContinue | Out-Null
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
    Enable-NetAdapterChecksumOffload -Name "`$WifiName" -UdpIPv4 -ErrorAction SilentlyContinue | Out-Null
    Enable-NetAdapterLso -Name "`$WifiName" -IPv4 -ErrorAction SilentlyContinue | Out-Null
}
if (`$UsbName) {
    Enable-NetAdapterLso -Name "`$UsbName" -IPv4 -ErrorAction SilentlyContinue | Out-Null
}
Remove-NetQosPolicy -Name "AetherRoute_Valorant_VIP" -Confirm:`$false -ErrorAction SilentlyContinue | Out-Null
if (`$ProxyStateFile -and (Test-Path `$ProxyStateFile)) {
    try {
        `$proxyState = Get-Content -LiteralPath `$ProxyStateFile -Raw | ConvertFrom-Json -ErrorAction Stop
        `$proxySettings = Get-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -ErrorAction Stop
        if ([string]::Equals([string]`$proxySettings.ProxyServer, '127.0.0.1:18775', [StringComparison]::OrdinalIgnoreCase)) {
            if (`$proxyState.ProxyServerExists) {
                Set-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -Name ProxyServer -Value ([string]`$proxyState.ProxyServer) -ErrorAction Stop
            } else {
                Remove-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -Name ProxyServer -ErrorAction SilentlyContinue
            }
            if (`$proxyState.ProxyEnableExists) {
                Set-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -Name ProxyEnable -Value ([int]`$proxyState.ProxyEnable) -ErrorAction Stop
            } else {
                Remove-ItemProperty -LiteralPath 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Internet Settings' -Name ProxyEnable -ErrorAction SilentlyContinue
            }
            Add-Type -TypeDefinition 'using System; using System.Runtime.InteropServices; public static class AetherWatchdogProxy { [DllImport("wininet.dll")] private static extern bool InternetSetOption(IntPtr h, int o, IntPtr b, int n); public static void Refresh() { InternetSetOption(IntPtr.Zero, 39, IntPtr.Zero, 0); InternetSetOption(IntPtr.Zero, 37, IntPtr.Zero, 0); } }' -ErrorAction SilentlyContinue
            [AetherWatchdogProxy]::Refresh()
        }
    } catch {}
    Remove-Item -LiteralPath `$ProxyStateFile -Force -ErrorAction SilentlyContinue
}
Remove-Item `$MyInvocation.MyCommand.Path -Force -ErrorAction SilentlyContinue
"@
        Set-Content -LiteralPath $watchdogPath -Value $watchdogCode -ErrorAction Stop;
        $result.WatchdogPath = $watchdogPath;
        $result.Watchdog = Start-Process powershell.exe -WindowStyle Hidden -PassThru -ErrorAction Stop -ArgumentList "-NoLogo -NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$watchdogPath`" -ParentPID $PID -WifiName `"$($script:wifiName)`" -UsbName `"$($script:usbName)`" -WifiIndex $wIdxArg -UsbIndex $uIdxArg -RoutesFile `"$routesFile`" -ProxyStateFile `"$proxyStatePath`"";

        $result.NeedsRestore = $true;
        Remove-Item -LiteralPath $routesFile -Force -ErrorAction SilentlyContinue;
        if ($mode -eq "Split") {
            $sync.LogQueue.Enqueue("Split Route: USB Default=25, Wi-Fi Default=505, Game /32=6...");
            Set-NetIPInterface -InterfaceIndex $script:wifiIndex -InterfaceMetric 5 -ErrorAction Stop | Out-Null;
            Set-NetRoute -InterfaceIndex $script:wifiIndex -DestinationPrefix "0.0.0.0/0" -RouteMetric 500 -ErrorAction Stop | Out-Null;
            Set-NetIPInterface -InterfaceIndex $script:usbIndex -InterfaceMetric 20 -ErrorAction Stop | Out-Null;
            Set-NetRoute -InterfaceIndex $script:usbIndex -DestinationPrefix "0.0.0.0/0" -RouteMetric 5 -ErrorAction Stop | Out-Null;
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
    if ($result.Error) {
        if ($result.NeedsRestore) { Restore-Network; }
        elseif ($script:watchdogPath) {
            Remove-Item -LiteralPath $script:watchdogPath -Force -ErrorAction SilentlyContinue;
            $script:watchdogPath = $null;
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
            $script:relayProxy = [AetherRelayProxy]::new($script:relayOptions.Address, $script:relayOptions.WorkerAddress, $key, $script:defaultDomainsPath, $script:customDomainsPath, $script:defaultDirectDomainsPath, $script:directDomainsPath, $script:renderOnlyDomainsPath, $script:sync.LogQueue);
            try { [void](Enable-AetherSystemProxy); }
            catch { Log "Relay is listening, but Windows could not enable the automatic HTTP proxy: $($_.Exception.GetBaseException().Message)"; }
            Log "Listed game domains use Render first; Chess.com uses Render only. Other proxied TCP domains use Cloudflare; direct bypasses and UDP stay direct.";
        } catch {
            Restore-Network;
            $LockStatus.Text = "IDLE • Relay startup failed";
            Log "ERROR: Could not start the relay. Check your saved key and whether port 18775 is in use.";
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
        $LockStatus.Foreground = Set-Brush "#FDE68A";
    } elseif ($mode -eq "WiFi") {
        $LockStatus.Text = if ($script:relayProxy -and $script:systemProxyManaged) { "LOCAL TCP PROXY READY • Windows proxy on" } elseif ($script:relayProxy) { "LOCAL TCP PROXY READY • Windows proxy unchanged" } else { "ACTIVE • Wi-Fi Only Mode" };
        $LockStatus.Foreground = Set-Brush "#A7F3D0";
    } else {
        $LockStatus.Text = "ACTIVE • Ethernet/USB Only Mode";
        $LockStatus.Foreground = Set-Brush "#A7F3D0";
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
        $LockStatus.Foreground = Set-Brush "#A7F3D0";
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
    Repair-StaleAetherProxy;
    Read-RelayProfile;
    Start-LinkBenchmark;
});

[void]$window.ShowDialog();
