# Ayarların ekrana uygulanması, değişiklik geçmişi, başlangıçta çalıştırma ve
# özel boyut penceresi.
# Ana.ps1 tarafından yüklenir; tek başına çalıştırılmaz.

$script:overDesk = $false
function Set-Mode {
    $script:overDesk = $false
    if ($script:S.Mode -eq 'ust') {
        if ($script:keeper) { $script:keeper.KeepBottom = $false }
        $win.Topmost = $true
    } else {
        $win.Topmost = $false
        if ($script:keeper) { $script:keeper.KeepBottom = $true; $script:keeper.SendToBottom() }
    }
}
function Vis([bool]$on) { if ($on) { 'Visible' } else { 'Collapsed' } }

function Apply-State {
    $st = $script:S
    $Root.LayoutTransform = New-Object System.Windows.Media.ScaleTransform($st.Scale, $st.Scale)
    $imgTree.Source = Bmp "agac_$($st.Tree)"
    for ($i = 0; $i -lt 3; $i++) {
        $imgOrn[$i].Source = Bmp "susler_$($st.Theme)_$($i + 1)"
        $imgOrn[$i].Visibility = Vis ($i -lt $st.Density)
    }
    $imgStock.Visibility = Vis $st.Stockings
    $imgHearts.Visibility = Vis $st.Hearts
    $imgCanes.Visibility = Vis $st.Canes
    $imgGifts.Visibility = Vis $st.Gifts
    $lightLayer.Visibility = Vis ($st.Lights -ne 'kapali')
    for ($i = 0; $i -lt $bulbs.Count; $i++) {
        if ($st.Lights -eq 'renkli') {
            $bulbs[$i].Fill = $colBulb[$i % $colBulb.Count]; $glows[$i].Fill = $colGlow[$i % $colGlow.Count]
        } else {
            $bulbs[$i].Fill = $warmBulb; $glows[$i].Fill = $warmGlow
        }
    }
    $snowLayer.Visibility = Vis $st.Snow
    $flyLayer.Visibility = Vis $st.Fireflies
    $sparkLayer.Visibility = Vis $st.Sparkle
    $txt.Visibility = Vis $st.Countdown
    $elfLayer.Visibility = Vis $st.Elf
    $Root.Width = if ($st.Elf) { 420 } else { 320 }
    $variant = Elf-Variant
    $imgElfBody.Source = Bmp "$($variant)_govde"
    $imgLegL.Source = Bmp "$($variant)_bacaksol"
    $imgLegR.Source = Bmp "$($variant)_bacaksag"
    if ($st.ElfFace -eq 'foto' -and $script:faceVariant -ne $variant -and $script:Face.Box -and (Test-Path $srcPhoto)) {
        try { Render-Face } catch {}
    }
    if ($st.ElfFace -eq 'foto' -and (Test-Path $facePng)) {
        if (-not $script:faceBmp) { $script:faceBmp = Load-FileBmp $facePng }
        $imgElfFace.Source = $script:faceBmp
        $imgElfFace.Visibility = 'Visible'
    } else {
        $imgElfFace.Visibility = 'Collapsed'
    }
    Set-Mode
}

function Push-History {
    [void]$script:History.Add((Copy-State $script:S))
    while ($script:History.Count -gt 30) { $script:History.RemoveAt(0) }
}
function Change-Setting([string]$key, $value) {
    if ($script:S[$key] -eq $value) { return }
    Push-History
    $script:S[$key] = $value
    Apply-State; Save-All
}
function Undo-Setting {
    if ($script:History.Count -eq 0) { return }
    $last = $script:History[$script:History.Count - 1]
    $script:History.RemoveAt($script:History.Count - 1)
    $script:S = Copy-State $last
    Apply-State; Save-All
}
function Apply-Settings($h) {
    Push-History
    $script:S = Copy-State $h
    Apply-State; Save-All
}

function Set-Startup([bool]$on) {
    if ($on) {
        # Kısayol yalnızca "Agaci Baslat.bat" dosyasını açar; PowerShell'i doğrudan çağırmaz.
        # (Gizli PowerShell başlatan kısayollar antivirüsler tarafından zararlı sanılabiliyor.)
        $bat = Join-Path $rootDir 'Agaci Baslat.bat'
        $sh = New-Object -ComObject WScript.Shell
        $l = $sh.CreateShortcut($startupLnk)
        $l.TargetPath = $bat
        $l.Arguments = ''
        $l.WorkingDirectory = $rootDir
        $l.WindowStyle = 7
        $l.Description = 'Yılbaşı Ağacı'
        $l.Save()
    } else {
        Remove-Item $startupLnk -ErrorAction SilentlyContinue
    }
}

# Özel boyut penceresi
function Update-SizeLabel { $script:szLabel.Text = "Boyut: %$([int]($script:szSlider.Value * 100))   (Standart: %100)" }
function Show-SizeWindow {
    if ($script:szWin) { $script:szWin.Activate(); return }
    Push-History
    $w = New-Object System.Windows.Window
    $w.Title = 'Ağacın boyutu'; $w.WindowStyle = 'ToolWindow'; $w.ResizeMode = 'NoResize'
    $w.SizeToContent = 'WidthAndHeight'; $w.Topmost = $true; $w.WindowStartupLocation = 'CenterScreen'
    $sp = New-Object System.Windows.Controls.StackPanel
    $sp.Margin = New-Object System.Windows.Thickness(16)
    $script:szLabel = New-Object System.Windows.Controls.TextBlock
    $script:szLabel.FontSize = 14; $script:szLabel.Margin = New-Object System.Windows.Thickness(0, 0, 0, 8)
    $script:szSlider = New-Object System.Windows.Controls.Slider
    $script:szSlider.Minimum = 0.3; $script:szSlider.Maximum = 2.5; $script:szSlider.Width = 280
    $script:szSlider.TickFrequency = 0.05; $script:szSlider.IsSnapToTickEnabled = $true; $script:szSlider.TickPlacement = 'None'
    $script:szSlider.Value = $script:S.Scale
    Update-SizeLabel
    $script:szSlider.Add_ValueChanged({
        $script:S.Scale = [Math]::Round($script:szSlider.Value, 2)
        Update-SizeLabel
        $Root.LayoutTransform = New-Object System.Windows.Media.ScaleTransform($script:S.Scale, $script:S.Scale)
    })
    $bp = New-Object System.Windows.Controls.StackPanel
    $bp.Orientation = 'Horizontal'; $bp.HorizontalAlignment = 'Right'; $bp.Margin = New-Object System.Windows.Thickness(0, 12, 0, 0)
    $bStd = New-Object System.Windows.Controls.Button
    $bStd.Content = 'Standart'; $bStd.Padding = New-Object System.Windows.Thickness(12, 4, 12, 4); $bStd.Margin = New-Object System.Windows.Thickness(0, 0, 8, 0)
    $bStd.Add_Click({ $script:szSlider.Value = 1.0 })
    $bOk = New-Object System.Windows.Controls.Button
    $bOk.Content = 'Tamam'; $bOk.Padding = New-Object System.Windows.Thickness(16, 4, 16, 4); $bOk.IsDefault = $true
    $bOk.Add_Click({ $script:szWin.Close() })
    [void]$bp.Children.Add($bStd); [void]$bp.Children.Add($bOk)
    [void]$sp.Children.Add($script:szLabel); [void]$sp.Children.Add($script:szSlider); [void]$sp.Children.Add($bp)
    $w.Content = $sp
    $w.Add_Closed({ $script:szWin = $null; Save-All })
    $script:szWin = $w
    $w.Show()
}
$script:szWin = $null
