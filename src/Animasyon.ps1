# Animasyon döngüsü: cinin hareketleri (koşma, dans, zıplama), kar, ateş böcekleri,
# konfeti ve masaüstü görünürlüğü.
# Ana.ps1 tarafından yüklenir; tek başına çalıştırılmaz.

$script:jumpBurstDone = $false
function Update-Elf([double]$t) {
    $mode = $script:S.ElfAnim
    $sx = 1.0; $sy = 1.0; $ang = 0.0; $x = 0.0; $y = 0.0
    $lL = 0.0; $lR = 0.0; $uL = 0.0; $uR = 0.0      # bacak açısı ve kaldırma
    switch ($mode) {
        'dans' {
            $p = 3.2 * $t
            $ang = 7 * [Math]::Sin($p)
            $y = -7 * [Math]::Abs([Math]::Sin($p))
            $sy = 1 + 0.03 * [Math]::Sin(2 * $p)
            $x = 10 * [Math]::Sin($p / 2)
            $q = [Math]::Sin($p)
            $lL = 9 * [Math]::Max(0, $q);  $uL = -2.5 * [Math]::Max(0, $q)
            $lR = -9 * [Math]::Max(0, -$q); $uR = -2.5 * [Math]::Max(0, -$q)
        }
        'kosma' {
            $ph = ($t % 7.0) / 7.0
            if ($ph -lt 0.5) { $u = $ph * 2; $dir = -1 } else { $u = (1 - $ph) * 2; $dir = 1 }
            $x = -170 * (1 - [Math]::Cos([Math]::PI * $u)) / 2
            $step = 11 * $t
            $y = -9 * [Math]::Abs([Math]::Sin($step))
            $sx = if ($dir -lt 0) { -1 } else { 1 }
            $ang = 6 * $dir
            $q = [Math]::Sin($step)
            $lL = 12 * [Math]::Max(0, $q);  $uL = -5 * [Math]::Max(0, $q)
            $lR = -12 * [Math]::Max(0, -$q); $uR = -5 * [Math]::Max(0, -$q)
        }
        'zipla' {
            $c = $t % 5.0
            if ($c -lt 0.35) {
                $k = $c / 0.35
                $sy = 1 - 0.12 * [Math]::Sin($k * 1.5708); $sx = 1 + 0.05 * [Math]::Sin($k * 1.5708)
                $script:jumpBurstDone = $false
            } elseif ($c -lt 1.15) {
                $k = ($c - 0.35) / 0.8
                $y = -85 * 4 * $k * (1 - $k); $sy = 1.04
                $tuck = [Math]::Sin($k * [Math]::PI)
                $lL = 8 * $tuck; $lR = -8 * $tuck; $uL = -3 * $tuck; $uR = -3 * $tuck
                if ($k -ge 0.5 -and -not $script:jumpBurstDone) { $script:jumpBurstDone = $true; $script:pendingBurst = $true }
            } elseif ($c -lt 1.35) {
                $k = ($c - 1.15) / 0.2
                $sy = 1 - 0.1 * [Math]::Sin($k * [Math]::PI); $sx = 1 + 0.04 * [Math]::Sin($k * [Math]::PI)
            } else {
                $sy = 1 + 0.012 * [Math]::Sin(2.4 * $t)
            }
        }
        default {
            $sy = 1 + 0.012 * [Math]::Sin(2.4 * $t)
        }
    }
    $elfScale.ScaleX = $sx; $elfScale.ScaleY = $sy
    $elfRot.Angle = $ang
    $elfMove.X = $x; $elfMove.Y = $y
    $legL.R.Angle = $lL; $legL.T.Y = $uL
    $legR.R.Angle = $lR; $legR.T.Y = $uR
    if ($script:pendingBurst) { $script:pendingBurst = $false; Burst-FromHands }
}
$script:pendingBurst = $false

$script:tick = 0
$script:t = 0.0
$timer = New-Object System.Windows.Threading.DispatcherTimer
$timer.Interval = [TimeSpan]::FromMilliseconds(33)
$timer.Add_Tick({
    $script:tick++
    $script:t += 0.033
    $tt = $script:t
    if ($script:S.Snow) {
        foreach ($fl in $flakes) {
            $fl.y += $fl.v
            if ($fl.y -gt 515) { $fl.y = -6; $fl.bx = $rnd.NextDouble() * 320 }
            [System.Windows.Controls.Canvas]::SetTop($fl.el, $fl.y)
            [System.Windows.Controls.Canvas]::SetLeft($fl.el, $fl.bx + [Math]::Sin($fl.ph + $fl.y / 35) * $fl.amp)
        }
    }
    if ($script:S.Fireflies) {
        foreach ($f in $flies) {
            $x = $f.cx + [Math]::Sin($tt * $f.fx + $f.px) * $f.ax + [Math]::Sin($tt * $f.fx * 2.3 + $f.py) * $f.ax * 0.3
            $y = $f.cy + [Math]::Sin($tt * $f.fy + $f.py) * $f.ay + [Math]::Cos($tt * $f.fy * 1.7 + $f.px) * $f.ay * 0.3
            [System.Windows.Controls.Canvas]::SetLeft($f.el, $x - $f.sz / 2)
            [System.Windows.Controls.Canvas]::SetTop($f.el, $y - $f.sz / 2)
            $o = 0.5 + 0.5 * [Math]::Sin($tt * $f.ff + $f.pf)
            $f.el.Opacity = [Math]::Max(0, $o * $o * 1.1 - 0.05)
        }
    }
    if ($script:S.Elf) { Update-Elf $tt }
    if ($script:tick % 8 -eq 0 -and $script:keeper -and $script:S.Mode -ne 'ust') {
        $fs = [DeskKeeper]::ForegroundState()
        if ($fs -ne 2) {
            $want = ($fs -eq 1)
            if ($want -ne $script:overDesk) { $script:overDesk = $want; $script:keeper.ShowOverDesktop($want) }
        }
        # Arada bir yerini tazele: bilgisayar yeni açıldığında masaüstü ağaçtan sonra
        # oluşup ağacın üstüne geçebiliyor.
        if ($script:tick % 64 -eq 0 -and -not $script:overDesk) { $script:keeper.SendToBottom() }
    }
    if ($confetti.Count -gt 0) {
        for ($i = $confetti.Count - 1; $i -ge 0; $i--) {
            $c = $confetti[$i]
            $c.life++
            $c.vy += 0.26; $c.vx *= 0.985; $c.x += $c.vx; $c.y += $c.vy
            $c.rt.Angle += $c.vr
            [System.Windows.Controls.Canvas]::SetLeft($c.el, $c.x)
            [System.Windows.Controls.Canvas]::SetTop($c.el, $c.y)
            $left = $c.max - $c.life
            if ($left -lt 25) { $c.el.Opacity = [Math]::Max(0, $left / 25) }
            if ($left -le 0 -or $c.y -gt 530) { $confLayer.Children.Remove($c.el); $confetti.RemoveAt($i) }
        }
    }
    if ($script:tick % 1800 -eq 0) { $txt.Text = Get-CountdownText }
})
