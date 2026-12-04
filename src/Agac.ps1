# Ağaç: şeffaf pencere ve ağacın katmanları (dallar, süsler, ışıklar, yıldız, hediyeler).
# Ana.ps1 tarafından yüklenir; tek başına çalıştırılmaz.

$win = New-Object System.Windows.Window
$win.Title = 'Yılbaşı Ağacı'
$win.WindowStyle = 'None'
$win.AllowsTransparency = $true
$win.Background = [System.Windows.Media.Brushes]::Transparent
$win.ShowInTaskbar = $false
$win.ResizeMode = 'NoResize'
$win.SizeToContent = 'WidthAndHeight'
$win.WindowStartupLocation = 'Manual'

$Root = New-Object System.Windows.Controls.Canvas
$Root.Width = 320; $Root.Height = 515
$win.Content = $Root

# ======================= Katmanlar =======================
$imgBase  = New-ImageLayer 'saksi'
$imgTree  = New-ImageLayer $null
$imgOrn   = @((New-ImageLayer $null), (New-ImageLayer $null), (New-ImageLayer $null))
$imgCanes = New-ImageLayer 'bastonlar'
$imgStock = New-ImageLayer 'coraplar'
$imgHearts = New-ImageLayer 'kalpler'

# Işıklar
$lightPos = Get-Content (Join-Path $assets 'isiklar.json') -Raw | ConvertFrom-Json
$lightLayer = New-Layer
$bulbs = @(); $glows = @()
foreach ($lp in $lightPos) {
    $g = New-Object System.Windows.Shapes.Ellipse
    $sz = 10 + $rnd.NextDouble() * 6
    $g.Width = $sz; $g.Height = $sz
    Put $g ($lp[0] - $sz / 2) ($lp[1] - $sz / 2) $lightLayer
    $g.Opacity = 0.3
    Pulse $g $OpacityProp 0.15 (0.7 + $rnd.NextDouble() * 0.3) (0.7 + $rnd.NextDouble() * 1.6) ($rnd.NextDouble() * 3000)
    $glows += $g
    $b = New-Object System.Windows.Shapes.Ellipse
    $b.Width = 4; $b.Height = 4
    Put $b ($lp[0] - 2) ($lp[1] - 2) $lightLayer
    $bulbs += $b
}
$warmBulb = Radial @('#FFFFFFF8', '#FFFFE7B0') @(0, 1)
$warmGlow = Radial @('#FFFFF8E0', '#CCFFD98A', '#55FFB347', '#00FFB347') @(0, 0.2, 0.5, 1)
$colorHex = @('FF3B3B', '4FC3FF', '7CFF6B', 'FFD54A', 'FF6FD8')
$colBulb = @(); $colGlow = @()
foreach ($h in $colorHex) {
    $colBulb += Radial @('#FFFFFFFF', "#FF$h") @(0, 1)
    $colGlow += Radial @('#FFFFFFFF', "#CC$h", "#55$h", "#00$h") @(0, 0.2, 0.5, 1)
}

# Yıldız ve parlaması
$starHalo = New-Object System.Windows.Shapes.Ellipse
$starHalo.Width = 120; $starHalo.Height = 120; $starHalo.IsHitTestVisible = $false
$starHalo.Fill = Radial @('#B0FFE9A8', '#40FFC94D', '#00FFC107') @(0, 0.4, 1)
Put $starHalo 100 -17 $Root
Pulse $starHalo $OpacityProp 0.35 1 1.8
$imgStar  = New-ImageLayer 'yildiz'
$imgGifts = New-ImageLayer 'hediyeler'
