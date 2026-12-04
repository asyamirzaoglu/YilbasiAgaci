# Ayarlar: varsayılanlar, izin verilen değerler, kayıt dosyası, kayıtlı görünümler
# ve geri alma geçmişinin yüklenip kaydedilmesi.
# Ana.ps1 tarafından yüklenir; tek başına çalıştırılmaz.

$cfgDir  = Join-Path $env:APPDATA 'YilbasiAgaci'
$cfgFile = Join-Path $cfgDir 'ayarlar2.json'
$startupLnk = Join-Path ([Environment]::GetFolderPath('Startup')) 'Yilbasi Agaci.lnk'

$Defaults = @{
    Scale = 1.0; Tree = 'yesil'; Theme = 'klasik'; Density = 2
    Stockings = $false; Canes = $false; Gifts = $true; Hearts = $false
    Lights = 'sicak'; Snow = $true; Fireflies = $false; Sparkle = $true
    Countdown = $true; Mode = 'masaustu'
    Elf = $true; ElfFace = 'varsayilan'
    ElfHair = 'uzun_dalgali'; ElfHairColor = 'kahve'; ElfAnim = 'yok'
}
$Allowed = @{
    Tree   = @('yesil', 'ladin', 'karli', 'beyaz', 'pembe')
    Theme  = @('klasik', 'gumus', 'renkli', 'ask')
    Lights = @('sicak', 'renkli', 'kapali')
    Mode   = @('masaustu', 'ust')
    ElfFace = @('varsayilan', 'foto')
    ElfHair = @('uzun_duz', 'uzun_dalgali', 'afro', 'kisa_duz', 'kisa_dalgali')
    ElfHairColor = @('siyah', 'kahve', 'sari', 'turuncu', 'pembe', 'beyaz')
    ElfAnim = @('yok', 'kosma', 'dans', 'zipla')
}

function Copy-State($h) { $n = @{}; foreach ($k in $h.Keys) { $n[$k] = $h[$k] }; $n }
function ConvertTo-Hash($o) {
    $h = @{}
    if ($null -ne $o) { foreach ($p in $o.PSObject.Properties) { $h[$p.Name] = $p.Value } }
    $h
}
function Normalize-State($h) {
    $n = Copy-State $Defaults
    if ($null -eq $h) { return $n }
    foreach ($k in $Defaults.Keys) {
        if (-not $h.ContainsKey($k) -or $null -eq $h[$k]) { continue }
        $d = $Defaults[$k]
        try {
            if ($d -is [bool]) { $n[$k] = [bool]$h[$k] }
            elseif ($d -is [double]) { $n[$k] = [Math]::Min(2.5, [Math]::Max(0.3, [double]$h[$k])) }
            elseif ($d -is [int]) { $n[$k] = [Math]::Min(3, [Math]::Max(0, [int]$h[$k])) }
            else {
                $v = [string]$h[$k]
                if (-not $Allowed.ContainsKey($k) -or $Allowed[$k] -contains $v) { $n[$k] = $v }
            }
        } catch {}
    }
    $n
}

$script:S = Copy-State $Defaults
$script:History = New-Object System.Collections.ArrayList
$script:Presets = New-Object System.Collections.ArrayList
$script:Face = @{ Box = $null; X = 0.0; Y = 0.0; Zoom = 1.0; Yaw = 0.0; Mirror = $false }
$srcPhoto = Join-Path $cfgDir 'yuz_kaynak.png'
$facePng  = Join-Path $cfgDir 'cin_yuz_ozel.png'
$startLeft = $null; $startTop = $null
if (Test-Path $cfgFile) {
    try {
        $c = Get-Content $cfgFile -Raw -Encoding UTF8 | ConvertFrom-Json
        $script:S = Normalize-State (ConvertTo-Hash $c.Current)
        $startLeft = $c.Left; $startTop = $c.Top
        foreach ($p in @($c.Presets)) {
            if ($null -ne $p -and $p.Name) { [void]$script:Presets.Add(@{ Name = [string]$p.Name; Settings = (Normalize-State (ConvertTo-Hash $p.Settings)) }) }
        }
        if ($c.Face -and $c.Face.Box) {
            $script:Face = @{ Box = @($c.Face.Box | ForEach-Object { [double]$_ }); X = [double]$c.Face.X; Y = [double]$c.Face.Y; Zoom = [double]$c.Face.Zoom
                              Yaw = [double]$c.Face.Yaw; Mirror = [bool]$c.Face.Mirror }
            if ($script:Face.Zoom -le 0) { $script:Face.Zoom = 1.0 }
        }
        foreach ($hh in @($c.History)) {
            if ($null -ne $hh) { [void]$script:History.Add((Normalize-State (ConvertTo-Hash $hh))) }
        }
    } catch {}
}

function Save-All {
    try {
        if (-not (Test-Path $cfgDir)) { New-Item -ItemType Directory -Path $cfgDir | Out-Null }
        $o = [ordered]@{
            Current = $script:S
            Left = $win.Left; Top = $win.Top
            Presets = @($script:Presets | ForEach-Object { [ordered]@{ Name = $_.Name; Settings = $_.Settings } })
            History = @($script:History)
            Face = $script:Face
        }
        ($o | ConvertTo-Json -Depth 6) | Set-Content -Path $cfgFile -Encoding UTF8
    } catch {}
}
