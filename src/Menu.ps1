# Sağ tık menüsü ile fare etkileşimleri (sürükleyerek taşıma, Ctrl + tekerlek ile boyut).
# Ana.ps1 tarafından yüklenir; tek başına çalıştırılmaz.

$menu = New-Object System.Windows.Controls.ContextMenu
$Root.ContextMenu = $menu

$onChoice = { param($sender, $e) Change-Setting $sender.Tag[0] $sender.Tag[1] }
$onToggle = { param($sender, $e) Change-Setting $sender.Tag (-not $script:S[$sender.Tag]) }

function New-MenuItem([string]$header, $tag = $null, $handler = $null, [bool]$checked = $false) {
    $m = New-Object System.Windows.Controls.MenuItem
    $m.Header = $header
    if ($null -ne $tag) { $m.Tag = $tag }
    if ($handler) { $m.Add_Click($handler) }
    if ($checked) { $m.IsChecked = $true }
    $m
}
function Add-Choices($parent, [string]$key, $pairs) {
    foreach ($p in $pairs) {
        [void]$parent.Items.Add((New-MenuItem $p[0] @($key, $p[1]) $onChoice ($script:S[$key] -eq $p[1])))
    }
}
function Sep { New-Object System.Windows.Controls.Separator }

$onPreset = {
    param($sender, $e)
    $act = $sender.Tag[0]; $idx = [int]$sender.Tag[1]
    $p = $script:Presets[$idx]
    switch ($act) {
        'apply'  { Apply-Settings $p.Settings }
        'update' { $p.Settings = Copy-State $script:S; Save-All
                   [System.Windows.MessageBox]::Show("'$($p.Name)' şu anki görünümle güncellendi.", 'Yılbaşı Ağacı') | Out-Null }
        'rename' { $n = [Microsoft.VisualBasic.Interaction]::InputBox('Yeni isim:', 'Adını değiştir', $p.Name)
                   if ($n.Trim()) { $p.Name = $n.Trim(); Save-All } }
        'delete' { $r = [System.Windows.MessageBox]::Show("'$($p.Name)' silinsin mi?", 'Yılbaşı Ağacı', 'YesNo')
                   if ($r -eq 'Yes') { $script:Presets.RemoveAt($idx); Save-All } }
    }
}

function Build-Menu {
    $menu.Items.Clear()
    $st = $script:S

    $m = New-MenuItem 'Boyut'
    foreach ($p in @(@('Küçük', 0.6), @('Standart', 1.0), @('Büyük', 1.4), @('Çok büyük', 1.8))) {
        [void]$m.Items.Add((New-MenuItem $p[0] @('Scale', $p[1]) $onChoice ([Math]::Abs($st.Scale - $p[1]) -lt 0.01)))
    }
    [void]$m.Items.Add((Sep))
    [void]$m.Items.Add((New-MenuItem "Özel boyut... (şu an %$([int]($st.Scale * 100)))" $null { Show-SizeWindow }))
    [void]$menu.Items.Add($m)

    $m = New-MenuItem 'Ağacın rengi'
    Add-Choices $m 'Tree' @(@('Klasik yeşil', 'yesil'), @('Mavi ladin', 'ladin'), @('Karlı çam', 'karli'), @('Beyaz', 'beyaz'), @('Pembe', 'pembe'))
    [void]$menu.Items.Add($m)

    $m = New-MenuItem 'Süsler'
    $h = New-MenuItem 'Renkler'; $h.IsEnabled = $false; [void]$m.Items.Add($h)
    Add-Choices $m 'Theme' @(@('Kırmızı - altın', 'klasik'), @('Gümüş - mavi', 'gumus'), @('Rengârenk', 'renkli'), @('Aşk (kırmızı - pembe)', 'ask'))
    [void]$m.Items.Add((Sep))
    $h = New-MenuItem 'Yoğunluk'; $h.IsEnabled = $false; [void]$m.Items.Add($h)
    Add-Choices $m 'Density' @(@('Süs yok', 0), @('Az', 1), @('Orta', 2), @('Çok', 3))
    [void]$menu.Items.Add($m)

    $m = New-MenuItem 'Işıklar'
    Add-Choices $m 'Lights' @(@('Sıcak beyaz', 'sicak'), @('Rengârenk', 'renkli'), @('Kapalı', 'kapali'))
    [void]$menu.Items.Add($m)

    $m = New-MenuItem 'Efektler'
    [void]$m.Items.Add((New-MenuItem 'Kar yağışı' 'Snow' $onToggle $st.Snow))
    [void]$m.Items.Add((New-MenuItem 'Ateş böcekleri' 'Fireflies' $onToggle $st.Fireflies))
    [void]$m.Items.Add((New-MenuItem 'Parıltılar' 'Sparkle' $onToggle $st.Sparkle))
    [void]$menu.Items.Add($m)

    $m = New-MenuItem 'Ekstralar'
    [void]$m.Items.Add((New-MenuItem 'Çoraplar' 'Stockings' $onToggle $st.Stockings))
    [void]$m.Items.Add((New-MenuItem 'Baston şekerler' 'Canes' $onToggle $st.Canes))
    [void]$m.Items.Add((New-MenuItem 'Hediye paketleri' 'Gifts' $onToggle $st.Gifts))
    [void]$m.Items.Add((New-MenuItem 'Kalpli süsler' 'Hearts' $onToggle $st.Hearts))
    [void]$menu.Items.Add($m)

    $m = New-MenuItem 'Yılbaşı cini'
    [void]$m.Items.Add((New-MenuItem 'Cini göster' 'Elf' $onToggle $st.Elf))
    $hm = New-MenuItem 'Hareket'
    Add-Choices $hm 'ElfAnim' @(@('Durgun', 'yok'), @('Koşma', 'kosma'), @('Dans', 'dans'), @('Zıplama ve konfeti', 'zipla'))
    [void]$hm.Items.Add((Sep))
    [void]$hm.Items.Add((New-MenuItem 'Şimdi konfeti patlat' $null { Burst-FromHands }))
    [void]$m.Items.Add($hm)
    $sm = New-MenuItem 'Saç modeli'
    Add-Choices $sm 'ElfHair' @(@('Uzun düz', 'uzun_duz'), @('Uzun dalgalı', 'uzun_dalgali'), @('Afro', 'afro'), @('Kısa düz', 'kisa_duz'), @('Kısa dalgalı', 'kisa_dalgali'))
    [void]$m.Items.Add($sm)
    $cm = New-MenuItem 'Saç rengi'
    Add-Choices $cm 'ElfHairColor' @(@('Siyah', 'siyah'), @('Kahverengi', 'kahve'), @('Sarı', 'sari'), @('Turuncu', 'turuncu'), @('Pembe', 'pembe'), @('Beyaz', 'beyaz'))
    [void]$m.Items.Add($cm)
    [void]$m.Items.Add((Sep))
    [void]$m.Items.Add((New-MenuItem 'Cinin kendi yüzü' @('ElfFace', 'varsayilan') $onChoice ($st.ElfFace -eq 'varsayilan')))
    $hasPhoto = ($script:Face.Box -and (Test-Path $facePng))
    $fm = New-MenuItem 'Fotoğraftaki yüz' @('ElfFace', 'foto') $onChoice ($st.ElfFace -eq 'foto')
    $fm.IsEnabled = [bool]$hasPhoto
    [void]$m.Items.Add($fm)
    [void]$m.Items.Add((Sep))
    [void]$m.Items.Add((New-MenuItem 'Fotoğraf seç (yüzünü cine koy)...' $null { Choose-Photo }))
    $am = New-MenuItem 'Yüzün yerini ayarla...' $null { Show-FaceAdjust }
    $am.IsEnabled = [bool]$hasPhoto
    [void]$m.Items.Add($am)
    [void]$menu.Items.Add($m)


    [void]$menu.Items.Add((New-MenuItem 'Yılbaşı geri sayımı' 'Countdown' $onToggle $st.Countdown))
    [void]$menu.Items.Add((Sep))

    [void]$menu.Items.Add((New-MenuItem 'Masaüstüne sabitle (pencerelerin arkasında)' @('Mode', 'masaustu') $onChoice ($st.Mode -eq 'masaustu')))
    [void]$menu.Items.Add((New-MenuItem 'Öne çıkar (her şeyin üstünde)' @('Mode', 'ust') $onChoice ($st.Mode -eq 'ust')))
    [void]$menu.Items.Add((Sep))

    [void]$menu.Items.Add((New-MenuItem 'Bu görünümü kaydet...' $null {
        $n = [Microsoft.VisualBasic.Interaction]::InputBox('Bu görünüme bir isim ver:', 'Görünümü kaydet', "Görünüm $($script:Presets.Count + 1)")
        if ($n.Trim()) { [void]$script:Presets.Add(@{ Name = $n.Trim(); Settings = (Copy-State $script:S) }); Save-All }
    }))
    $m = New-MenuItem 'Kayıtlı görünümlerim'
    if ($script:Presets.Count -eq 0) {
        $e = New-MenuItem '(Henüz kayıtlı görünüm yok)'; $e.IsEnabled = $false; [void]$m.Items.Add($e)
    } else {
        for ($i = 0; $i -lt $script:Presets.Count; $i++) {
            $p = $script:Presets[$i]
            $pm = New-MenuItem $p.Name
            [void]$pm.Items.Add((New-MenuItem 'Uygula' @('apply', $i) $onPreset))
            [void]$pm.Items.Add((New-MenuItem 'Şu anki görünümle güncelle' @('update', $i) $onPreset))
            [void]$pm.Items.Add((New-MenuItem 'Adını değiştir...' @('rename', $i) $onPreset))
            [void]$pm.Items.Add((New-MenuItem 'Sil' @('delete', $i) $onPreset))
            [void]$m.Items.Add($pm)
        }
    }
    [void]$menu.Items.Add($m)
    $u = New-MenuItem 'Önceki seçime dön' $null { Undo-Setting }
    $u.IsEnabled = ($script:History.Count -gt 0)
    [void]$menu.Items.Add($u)
    [void]$menu.Items.Add((New-MenuItem 'Varsayılan görünüme dön' $null { Apply-Settings $Defaults }))
    [void]$menu.Items.Add((Sep))

    [void]$menu.Items.Add((New-MenuItem 'Bilgisayar açılınca başlat' $null { Set-Startup (-not (Test-Path $startupLnk)) } (Test-Path $startupLnk)))
    [void]$menu.Items.Add((New-MenuItem 'Ağacı kapat' $null { $win.Close() }))
}
$Root.Add_ContextMenuOpening({ Build-Menu })
Build-Menu

# Sürükleyerek taşı
$Root.Add_MouseLeftButtonDown({
    try { $win.DragMove() } catch {}
    Save-All
})
# Ctrl + tekerlek ile boyut
$Root.Add_MouseWheel({
    param($sender, $e)
    if ([System.Windows.Input.Keyboard]::Modifiers -band [System.Windows.Input.ModifierKeys]::Control) {
        $step = if ($e.Delta -gt 0) { 0.1 } else { -0.1 }
        $script:S.Scale = [Math]::Round([Math]::Min(2.5, [Math]::Max(0.3, $script:S.Scale + $step)), 2)
        $Root.LayoutTransform = New-Object System.Windows.Media.ScaleTransform($script:S.Scale, $script:S.Scale)
        Save-All
    }
})
