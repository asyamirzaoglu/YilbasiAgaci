# Efektler: parıltılar, geri sayım yazısı, konfeti, kar ve ateş böcekleri.
# Ana.ps1 tarafından yüklenir; tek başına çalıştırılmaz.

# Parıltılar
$sparkLayer = New-Layer
$treeTop = 59; $treeBot = 385; $treeHW = 131
for ($k = 0; $k -lt 12; $k++) {
    $yy = $treeTop + 25 + ($treeBot - $treeTop - 35) * $rnd.NextDouble()
    $w = $treeHW * ($yy - $treeTop) / ($treeBot - $treeTop) * 0.8
    $xx = 160 + ($rnd.NextDouble() * 2 - 1) * $w
    $sp = New-Object System.Windows.Shapes.Path
    $sp.Data = [System.Windows.Media.Geometry]::Parse('M0,-7 L1.4,-1.4 7,0 1.4,1.4 0,7 -1.4,1.4 -7,0 -1.4,-1.4 Z')
    $sp.Fill = Radial @('#FFFFFFFF', '#FFFFF3C4') @(0, 1)
    $sp.RenderTransform = New-Object System.Windows.Media.TranslateTransform($xx, $yy)
    $sp.Opacity = 0
    [void]$sparkLayer.Children.Add($sp)
    Pulse $sp $OpacityProp 0 1 (0.5 + $rnd.NextDouble() * 0.8) ($rnd.NextDouble() * 5000)
}

# Geri sayım yazısı
$txt = New-Object System.Windows.Controls.TextBlock
$txt.Width = 320; $txt.TextAlignment = 'Center'; $txt.IsHitTestVisible = $false
$txt.FontFamily = New-Object System.Windows.Media.FontFamily('Georgia')
$txt.FontSize = 22; $txt.FontStyle = [System.Windows.FontStyles]::Italic
$txt.FontWeight = [System.Windows.FontWeights]::SemiBold
$txt.Foreground = Linear @('#FFFFF8E1', '#FFFFD54F', '#FFFFB300') @(0, 0.5, 1)
$tfx = New-Object System.Windows.Media.Effects.DropShadowEffect
$tfx.Color = Col '#FF000000'; $tfx.BlurRadius = 8; $tfx.ShadowDepth = 1; $tfx.Opacity = 0.95
$txt.Effect = $tfx
Put $txt 0 478 $Root
function Get-CountdownText {
    $today = (Get-Date).Date
    if ($today.Month -eq 1 -and $today.Day -le 6) { return "Mutlu Yıllar $($today.Year)!" }
    $ny = New-Object DateTime(($today.Year + 1), 1, 1)
    $d = ($ny - $today).Days
    if ($d -le 1) { return 'Bu gece yılbaşı!' }
    "Yılbaşına $d gün"
}
$txt.Text = Get-CountdownText

# Konfeti
$confLayer = New-Layer
$confColors = @('#FFFF3B5C', '#FFFFD54A', '#FF4FC3FF', '#FF7CFF6B', '#FFFF6FD8', '#FFFFFFFF', '#FFFF9A3C') | ForEach-Object { $b = Solid $_; $b.Freeze(); $b }
$confetti = New-Object System.Collections.ArrayList
function Burst-Confetti([double]$x, [double]$y, [double]$dir, [int]$n = 55) {
    for ($k = 0; $k -lt $n; $k++) {
        $r = New-Object System.Windows.Shapes.Rectangle
        $r.Width = 3 + $rnd.NextDouble() * 4; $r.Height = 5 + $rnd.NextDouble() * 6
        $r.Fill = $confColors[$rnd.Next(0, $confColors.Count)]
        $rt = New-Object System.Windows.Media.RotateTransform($rnd.NextDouble() * 360)
        $r.RenderTransform = $rt
        [void]$confLayer.Children.Add($r)
        [void]$confetti.Add(@{ el = $r; rt = $rt; x = $x; y = $y
            vx = $dir * (0.6 + $rnd.NextDouble() * 3.6) + ($rnd.NextDouble() - 0.5) * 3
            vy = -(3.5 + $rnd.NextDouble() * 5.5); vr = ($rnd.NextDouble() - 0.5) * 30; life = 0; max = 70 + $rnd.Next(0, 40) })
    }
}
function Burst-FromHands {
    try {
        $pl = $imgElfBody.TransformToVisual($Root).Transform((New-Object System.Windows.Point(($elfInfo.handL[0] / $EK), ($elfInfo.handL[1] / $EK))))
        $pr = $imgElfBody.TransformToVisual($Root).Transform((New-Object System.Windows.Point(($elfInfo.handR[0] / $EK), ($elfInfo.handR[1] / $EK))))
        $sgn = if ($elfScale.ScaleX -lt 0) { -1 } else { 1 }
        Burst-Confetti $pl.X $pl.Y (-1 * $sgn)
        Burst-Confetti $pr.X $pr.Y (1 * $sgn)
    } catch {}
}

# Kar
$snowLayer = New-Layer
$flakes = @()
for ($k = 0; $k -lt 34; $k++) {
    $sz = 2 + $rnd.NextDouble() * 3
    $f = New-Object System.Windows.Shapes.Ellipse
    $f.Width = $sz; $f.Height = $sz
    $f.Fill = Radial @('#FFFFFFFF', '#00FFFFFF') @(0.4, 1)
    $f.Opacity = 0.55 + $rnd.NextDouble() * 0.45
    [void]$snowLayer.Children.Add($f)
    $flakes += @{ el = $f; bx = $rnd.NextDouble() * 320; y = $rnd.NextDouble() * 515; v = 0.35 + $sz * 0.22; ph = $rnd.NextDouble() * 6.28; amp = 4 + $rnd.NextDouble() * 10 }
}

# Ateş böcekleri
$flyLayer = New-Layer
$flies = @()
$flyGlow = Radial @('#FFFFFFE0', '#E6E8FF6A', '#66C8FF3C', '#00A0FF20') @(0, 0.15, 0.45, 1)
for ($k = 0; $k -lt 14; $k++) {
    $f = New-Object System.Windows.Shapes.Ellipse
    $sz = 9 + $rnd.NextDouble() * 7
    $f.Width = $sz; $f.Height = $sz; $f.Fill = $flyGlow
    [void]$flyLayer.Children.Add($f)
    $flies += @{
        el = $f; sz = $sz
        cx = 40 + $rnd.NextDouble() * 240; cy = 70 + $rnd.NextDouble() * 330
        ax = 25 + $rnd.NextDouble() * 45; ay = 20 + $rnd.NextDouble() * 40
        fx = 0.15 + $rnd.NextDouble() * 0.35; fy = 0.12 + $rnd.NextDouble() * 0.3
        px = $rnd.NextDouble() * 6.28; py = $rnd.NextDouble() * 6.28
        ff = 0.8 + $rnd.NextDouble() * 2.2; pf = $rnd.NextDouble() * 6.28
    }
}
