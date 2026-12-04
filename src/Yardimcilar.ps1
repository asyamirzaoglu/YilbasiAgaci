# Yardımcılar: renk ve fırça oluşturma, tuvale yerleştirme, animasyon ve
# görsel yükleme fonksiyonları.
# Ana.ps1 tarafından yüklenir; tek başına çalıştırılmaz.

$rnd = New-Object System.Random
function Col([string]$hex) { [System.Windows.Media.ColorConverter]::ConvertFromString($hex) }
function Solid([string]$hex) { New-Object System.Windows.Media.SolidColorBrush (Col $hex) }
function Radial([string[]]$hexes, [double[]]$offs) {
    $b = New-Object System.Windows.Media.RadialGradientBrush
    for ($i = 0; $i -lt $hexes.Count; $i++) { $b.GradientStops.Add((New-Object System.Windows.Media.GradientStop((Col $hexes[$i]), $offs[$i]))) }
    $b.Freeze()
    $b
}
function Linear([string[]]$hexes, [double[]]$offs) {
    $b = New-Object System.Windows.Media.LinearGradientBrush
    $b.StartPoint = New-Object System.Windows.Point(0, 0)
    $b.EndPoint   = New-Object System.Windows.Point(0, 1)
    for ($i = 0; $i -lt $hexes.Count; $i++) { $b.GradientStops.Add((New-Object System.Windows.Media.GradientStop((Col $hexes[$i]), $offs[$i]))) }
    $b
}
function Put($el, [double]$x, [double]$y, $parent) {
    [System.Windows.Controls.Canvas]::SetLeft($el, $x)
    [System.Windows.Controls.Canvas]::SetTop($el, $y)
    [void]$parent.Children.Add($el)
}
function New-Layer {
    $c = New-Object System.Windows.Controls.Canvas
    $c.Width = 320; $c.Height = 515; $c.IsHitTestVisible = $false
    Put $c 0 0 $Root
    $c
}
function Pulse($target, $prop, [double]$from, [double]$to, [double]$sec, [double]$delayMs = 0) {
    $a = New-Object System.Windows.Media.Animation.DoubleAnimation($from, $to, (New-Object System.Windows.Duration([TimeSpan]::FromSeconds($sec))))
    $a.AutoReverse = $true
    $a.RepeatBehavior = [System.Windows.Media.Animation.RepeatBehavior]::Forever
    $a.BeginTime = [TimeSpan]::FromMilliseconds($delayMs)
    $a.EasingFunction = New-Object System.Windows.Media.Animation.SineEase
    $target.BeginAnimation($prop, $a)
}
$OpacityProp = [System.Windows.UIElement]::OpacityProperty

$bmpCache = @{}
function Bmp([string]$name) {
    if (-not $bmpCache.ContainsKey($name)) {
        $b = New-Object System.Windows.Media.Imaging.BitmapImage
        $b.BeginInit()
        $b.UriSource = New-Object System.Uri((Join-Path $assets "$name.png"))
        $b.CacheOption = [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad
        $b.EndInit()
        $b.Freeze()
        $bmpCache[$name] = $b
    }
    $bmpCache[$name]
}
function New-ImageLayer([string]$name) {
    $i = New-Object System.Windows.Controls.Image
    $i.Width = 320; $i.Height = 480
    if ($name) { $i.Source = Bmp $name }
    [System.Windows.Media.RenderOptions]::SetBitmapScalingMode($i, 'HighQuality')
    Put $i 0 0 $Root
    $i
}
