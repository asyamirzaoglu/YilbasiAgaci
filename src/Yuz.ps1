# Fotoğraftaki yüzü cine yerleştirme: fotoğraf seçme, Windows yüz algılama,
# yuz.cs ile karıştırma ve yüz ayar penceresi.
# Ana.ps1 tarafından yüklenir; tek başına çalıştırılmaz.

function Load-FileBmp([string]$path) {
    $b = New-Object System.Windows.Media.Imaging.BitmapImage
    $b.BeginInit()
    $b.UriSource = New-Object System.Uri($path)
    $b.CacheOption = [System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad
    $b.CreateOptions = [System.Windows.Media.Imaging.BitmapCreateOptions]::IgnoreImageCache
    $b.EndInit()
    $b.Freeze()
    $b
}
function Show-Msg([string]$m) { [System.Windows.MessageBox]::Show($m, 'Yılbaşı Ağacı') | Out-Null }
function Load-FaceCode {
    if (-not ('CinYuz' -as [type])) {
        Add-Type -Path (Join-Path $srcDir 'yuz.cs') -ReferencedAssemblies System.Drawing
    }
}
function Get-FaceBox([string]$path) {
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $asTaskGeneric = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
        $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
    function Await($op, [Type]$t) {
        $task = $asTaskGeneric.MakeGenericMethod($t).Invoke($null, @($op))
        [void]$task.Wait(-1)
        $task.Result
    }
    $null = [Windows.Storage.StorageFile,Windows.Storage,ContentType=WindowsRuntime]
    $null = [Windows.Graphics.Imaging.BitmapDecoder,Windows.Graphics.Imaging,ContentType=WindowsRuntime]
    $null = [Windows.Media.FaceAnalysis.FaceDetector,Windows.Media.FaceAnalysis,ContentType=WindowsRuntime]
    $file = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($path)) ([Windows.Storage.StorageFile])
    $stream = Await ($file.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
    try {
        $dec = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
        $sb = Await ($dec.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
        $gray = [Windows.Graphics.Imaging.SoftwareBitmap]::Convert($sb, [Windows.Graphics.Imaging.BitmapPixelFormat]::Gray8)
        $det = Await ([Windows.Media.FaceAnalysis.FaceDetector]::CreateAsync()) ([Windows.Media.FaceAnalysis.FaceDetector])
        $faces = Await ($det.DetectFacesAsync($gray)) ([System.Collections.Generic.IList[Windows.Media.FaceAnalysis.DetectedFace]])
    } finally { $stream.Dispose() }
    $best = $null
    foreach ($f in $faces) {
        $b = $f.FaceBox
        if ($null -eq $best -or ($b.Width * $b.Height) -gt ($best.Width * $best.Height)) { $best = $b }
    }
    if ($null -eq $best) { return $null }
    ,@([double]$best.X, [double]$best.Y, [double]$best.Width, [double]$best.Height)
}
function Render-Face {
    Load-FaceCode
    $b = $script:Face.Box
    $variant = Elf-Variant
    [CinYuz]::Blend($srcPhoto, $b[0], $b[1], $b[2], $b[3], (Join-Path $assets "$($variant)_yuzbos.png"), $facePng,
                    [double]$script:Face.X, [double]$script:Face.Y, [double]$script:Face.Zoom,
                    [double]$script:Face.Yaw, [bool]$script:Face.Mirror,
                    [double]$elfInfo.tEye, [double]$elfInfo.tCx, [double]$elfInfo.tHalfW, [double]$elfInfo.tCy, [double]$elfInfo.tRy)
    $script:faceBmp = Load-FileBmp $facePng
    $script:faceVariant = $variant
    if ($script:S.ElfFace -eq 'foto') { $imgElfFace.Source = $script:faceBmp; $imgElfFace.Visibility = 'Visible' }
}
function Choose-Photo {
    $dlg = New-Object Microsoft.Win32.OpenFileDialog
    $dlg.Title = 'Yüzünün net ve önden göründüğü bir fotoğraf seç'
    $dlg.Filter = 'Fotoğraflar (*.jpg;*.jpeg;*.png;*.bmp)|*.jpg;*.jpeg;*.png;*.bmp'
    if (-not $dlg.ShowDialog()) { return }
    $win.Cursor = [System.Windows.Input.Cursors]::Wait
    try {
        Load-FaceCode
        if (-not (Test-Path $cfgDir)) { New-Item -ItemType Directory -Path $cfgDir | Out-Null }
        $tmp = Join-Path $cfgDir 'yuz_kaynak_yeni.png'
        [CinYuz]::NormalizePhoto($dlg.FileName, $tmp, 1600)
        $box = Get-FaceBox $tmp
        if ($null -eq $box) {
            Remove-Item $tmp -ErrorAction SilentlyContinue
            Show-Msg "Bu fotoğrafta yüz bulunamadı. Yüzün net, önden ve yeterince büyük göründüğü başka bir fotoğraf dene."
            return
        }
        Move-Item $tmp $srcPhoto -Force
        $script:Face = @{ Box = $box; X = 0.0; Y = 0.0; Zoom = 1.0; Yaw = 0.0; Mirror = $false }
        Render-Face
        Push-History
        $script:S.Elf = $true; $script:S.ElfFace = 'foto'
        Apply-State; Save-All
    } catch {
        Show-Msg "Fotoğraf işlenemedi:`n`n$($_.Exception.Message)"
    } finally {
        $win.Cursor = $null
    }
}

# Yüzün yerini ayarlama penceresi
$faceTimer = New-Object System.Windows.Threading.DispatcherTimer
$faceTimer.Interval = [TimeSpan]::FromMilliseconds(250)
$faceTimer.Add_Tick({
    $faceTimer.Stop()
    try { Render-Face } catch { Show-Msg "Yüz güncellenemedi:`n`n$($_.Exception.Message)" }
})
function New-AdjSlider([string]$label, [double]$min, [double]$max, [double]$val, [string]$key, $panel) {
    $t = New-Object System.Windows.Controls.TextBlock
    $t.Text = $label; $t.FontSize = 13; $t.Margin = New-Object System.Windows.Thickness(0, 8, 0, 2)
    [void]$panel.Children.Add($t)
    $sl = New-Object System.Windows.Controls.Slider
    $sl.Minimum = $min; $sl.Maximum = $max; $sl.Value = $val; $sl.Width = 300; $sl.Tag = $key
    $sl.Add_ValueChanged({ param($sender, $e) $script:Face[$sender.Tag] = [double]$sender.Value; $faceTimer.Stop(); $faceTimer.Start() })
    [void]$panel.Children.Add($sl)
    $sl
}
function Show-FaceAdjust {
    if (-not $script:Face.Box -or -not (Test-Path $srcPhoto)) { Show-Msg 'Önce "Fotoğraf seç..." ile bir fotoğraf seç.'; return }
    if ($script:adjWin) { $script:adjWin.Activate(); return }
    if ($script:S.ElfFace -ne 'foto') { Change-Setting 'ElfFace' 'foto' }
    $w = New-Object System.Windows.Window
    $w.Title = 'Cinin yüzünü ayarla'; $w.WindowStyle = 'ToolWindow'; $w.ResizeMode = 'NoResize'
    $w.SizeToContent = 'WidthAndHeight'; $w.Topmost = $true; $w.WindowStartupLocation = 'CenterScreen'
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.Margin = New-Object System.Windows.Thickness(16)
    $info = New-Object System.Windows.Controls.TextBlock
    $info.Text = 'Kaydırdıkça cinin yüzü güncellenir.'; $info.Foreground = [System.Windows.Media.Brushes]::Gray
    [void]$sp.Children.Add($info)
    $script:adjSliders = @(
        (New-AdjSlider 'Yukarı / aşağı' (-0.35) 0.35 $script:Face.Y 'Y' $sp),
        (New-AdjSlider 'Sola / sağa' (-0.35) 0.35 $script:Face.X 'X' $sp),
        (New-AdjSlider 'Yakınlık (küçük ↔ büyük)' 0.7 1.4 $script:Face.Zoom 'Zoom' $sp),
        (New-AdjSlider 'Yüz yönü (yan dönük yüzü önden göster)' (-0.5) 0.5 $script:Face.Yaw 'Yaw' $sp)
    )
    $cbM = New-Object System.Windows.Controls.CheckBox
    $cbM.Content = 'Yüzü aynala (sağ-sol çevir)'; $cbM.Margin = New-Object System.Windows.Thickness(0, 10, 0, 0)
    $cbM.IsChecked = [bool]$script:Face.Mirror
    $cbM.Add_Click({ param($sender, $e) $script:Face.Mirror = [bool]$sender.IsChecked; $faceTimer.Stop(); $faceTimer.Start() })
    [void]$sp.Children.Add($cbM)
    $bp = New-Object System.Windows.Controls.StackPanel
    $bp.Orientation = 'Horizontal'; $bp.HorizontalAlignment = 'Right'; $bp.Margin = New-Object System.Windows.Thickness(0, 14, 0, 0)
    $bReset = New-Object System.Windows.Controls.Button
    $bReset.Content = 'Sıfırla'; $bReset.Padding = New-Object System.Windows.Thickness(12, 4, 12, 4); $bReset.Margin = New-Object System.Windows.Thickness(0, 0, 8, 0)
    $bReset.Add_Click({ $script:adjSliders[0].Value = 0; $script:adjSliders[1].Value = 0; $script:adjSliders[2].Value = 1; $script:adjSliders[3].Value = 0 })
    $bOk = New-Object System.Windows.Controls.Button
    $bOk.Content = 'Tamam'; $bOk.Padding = New-Object System.Windows.Thickness(16, 4, 16, 4); $bOk.IsDefault = $true
    $bOk.Add_Click({ $script:adjWin.Close() })
    [void]$bp.Children.Add($bReset); [void]$bp.Children.Add($bOk)
    [void]$sp.Children.Add($bp)
    $w.Content = $sp
    $w.Add_Closed({ $script:adjWin = $null; Save-All })
    $script:adjWin = $w
    $w.Show()
}
$script:adjWin = $null
