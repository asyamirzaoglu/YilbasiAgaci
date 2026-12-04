# Yılbaşı cini: gövde, bacaklar ve fotoğraf yüzü katmanları ile cinin dönüşümleri.
# Ana.ps1 tarafından yüklenir; tek başına çalıştırılmaz.

$elfInfo = Get-Content (Join-Path $assets 'cin_yuz.json') -Raw | ConvertFrom-Json
$EK = 4.0                                   # cin görseli piksel / ekran birimi
$elfHomeX = 262; $elfHomeY = 232
$elfLayer = New-Object System.Windows.Controls.Canvas
$elfLayer.Width = 150; $elfLayer.Height = 225
Put $elfLayer $elfHomeX $elfHomeY $Root
function New-ElfImage([string]$name) {
    $i = New-Object System.Windows.Controls.Image
    $i.Width = 150; $i.Height = 225; $i.Stretch = 'Fill'
    if ($name) { $i.Source = Bmp $name }
    [System.Windows.Media.RenderOptions]::SetBitmapScalingMode($i, 'HighQuality')
    Put $i 0 0 $elfLayer
    $i
}
$imgLegL = New-ElfImage $null
$imgLegR = New-ElfImage $null
function New-LegTransform($img, $piv) {
    $rt = New-Object System.Windows.Media.RotateTransform(0, ($piv[0] / $EK), ($piv[1] / $EK))
    $tt = New-Object System.Windows.Media.TranslateTransform(0, 0)
    $g = New-Object System.Windows.Media.TransformGroup
    $g.Children.Add($rt); $g.Children.Add($tt)
    $img.RenderTransform = $g
    @{ R = $rt; T = $tt }
}
$legL = New-LegTransform $imgLegL $elfInfo.pivotLegL
$legR = New-LegTransform $imgLegR $elfInfo.pivotLegR
$imgElfBody  = New-ElfImage $null
$imgElfFace  = New-ElfImage $null
$elfScale = New-Object System.Windows.Media.ScaleTransform(1, 1, 75, 225)
$elfRot   = New-Object System.Windows.Media.RotateTransform(0, 75, 225)
$elfMove  = New-Object System.Windows.Media.TranslateTransform(0, 0)
$elfTG = New-Object System.Windows.Media.TransformGroup
$elfTG.Children.Add($elfScale); $elfTG.Children.Add($elfRot); $elfTG.Children.Add($elfMove)
$elfLayer.RenderTransform = $elfTG
$script:faceBmp = $null
$script:faceVariant = ''
function Elf-Variant { "cin_$($script:S.ElfHair)_$($script:S.ElfHairColor)" }
