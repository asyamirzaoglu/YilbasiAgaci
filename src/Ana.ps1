# Yılbaşı Ağacı
# Masaüstünde duran, özelleştirilebilir, animasyonlu yılbaşı ağacı ve cin.
# Çalıştırmak için ana klasördeki "Agaci Baslat.bat" dosyasına çift tıklayın.
# Sol tık + sürükle: taşı   |   Sağ tık: bütün seçenekler   |   Ctrl + fare tekerleği: boyut

Add-Type -AssemblyName PresentationFramework, PresentationCore, WindowsBase, System.Windows.Forms, Microsoft.VisualBasic
[System.Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture

# Aynı anda tek ağaç çalışsın
$created = $false
$mutex = New-Object System.Threading.Mutex($true, 'Local\YilbasiAgaciMasaustu', [ref]$created)
if (-not $created) {
    [System.Windows.MessageBox]::Show('Yılbaşı ağacı zaten açık. Ayarlar için ağaca sağ tıkla.', 'Yılbaşı Ağacı') | Out-Null
    return
}

try {

$srcDir     = $PSScriptRoot
$rootDir    = Split-Path $srcDir -Parent
$scriptPath = $PSCommandPath
$assets     = Join-Path $rootDir 'gorseller'
if ($scriptPath -like "$env:TEMP*") {
    [System.Windows.MessageBox]::Show("Ağaç zip'in içinden açıldı. Kalıcı olması için zip'e sağ tıklayıp 'Tümünü ayıkla' de ve oradaki 'Agaci Baslat' dosyasını aç.", 'Yılbaşı Ağacı') | Out-Null
}
if (-not (Test-Path (Join-Path $assets 'agac_yesil.png'))) {
    throw "'gorseller' klasörü bulunamadı. Zip'teki bütün dosyaları aynı klasöre çıkar."
}

# Modüller (sıra önemli: katmanlar eklendikleri sırayla üst üste dizilir)
foreach ($modul in 'Yerel', 'Ayarlar', 'Yardimcilar', 'Agac', 'Cin', 'Efektler', 'Uygulama', 'Yuz', 'Menu', 'Animasyon') {
    . (Join-Path $srcDir "$modul.ps1")
}

# Başlat
$wa = [System.Windows.SystemParameters]::WorkArea
$vl = [System.Windows.SystemParameters]::VirtualScreenLeft;  $vt = [System.Windows.SystemParameters]::VirtualScreenTop
$vw = [System.Windows.SystemParameters]::VirtualScreenWidth; $vh = [System.Windows.SystemParameters]::VirtualScreenHeight
$ok = ($null -ne $startLeft -and $null -ne $startTop -and
       [double]$startLeft -gt ($vl - 100) -and [double]$startLeft -lt ($vl + $vw - 100) -and
       [double]$startTop -gt ($vt - 100) -and [double]$startTop -lt ($vt + $vh - 100))
if ($ok) {
    $win.Left = [double]$startLeft; $win.Top = [double]$startTop
} else {
    $win.Left = $wa.Right - $(if ($script:S.Elf) { 420 } else { 320 }) * $script:S.Scale - 40
    $win.Top  = $wa.Bottom - 515 * $script:S.Scale - 10
}

Apply-State
$win.Add_SourceInitialized({
    $hwnd = (New-Object System.Windows.Interop.WindowInteropHelper($win)).Handle
    $script:keeper = New-Object DeskKeeper -ArgumentList $hwnd, ($script:S.Mode -ne 'ust')
})
$win.Add_Closed({ $timer.Stop(); Save-All })

$timer.Start()
[void]$win.ShowDialog()

} catch {
    [System.Windows.MessageBox]::Show("Yılbaşı ağacı açılamadı:`n`n$($_.Exception.Message)", 'Yılbaşı Ağacı') | Out-Null
} finally {
    if ($created -and $mutex) { try { $mutex.ReleaseMutex() } catch {}; $mutex.Dispose() }
}
