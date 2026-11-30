# Projeksiyon cozunurluk araci (GUI, iki ekran destekli, TR / EN)
# Ana pencere: laptop (birincil) ekrani. 5 sn islem yapilmazsa projeksiyona AYNI arayuz acilir.
# Her iki pencere de ayni durumu kontrol eder. Yonetici yetkisi GEREKMEZ.

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class ProjDisp {
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Ansi)]
  public struct DEVMODE {
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string dmDeviceName;
    public short dmSpecVersion, dmDriverVersion, dmSize, dmDriverExtra;
    public int dmFields;
    public int dmPositionX, dmPositionY, dmDisplayOrientation, dmDisplayFixedOutput;
    public short dmColor, dmDuplex, dmYResolution, dmTTOption, dmCollate;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string dmFormName;
    public short dmLogPixels;
    public int dmBitsPerPel, dmPelsWidth, dmPelsHeight, dmDisplayFlags, dmDisplayFrequency;
    public int dmICMMethod, dmICMIntent, dmMediaType, dmDitherType, dmReserved1, dmReserved2, dmPanningWidth, dmPanningHeight;
  }
  [StructLayout(LayoutKind.Sequential, CharSet=CharSet.Ansi)]
  public struct DISPLAY_DEVICE {
    public int cb;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst=32)] public string DeviceName;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst=128)] public string DeviceString;
    public int StateFlags;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst=128)] public string DeviceID;
    [MarshalAs(UnmanagedType.ByValTStr, SizeConst=128)] public string DeviceKey;
  }
  [DllImport("user32.dll", CharSet=CharSet.Ansi)] public static extern bool EnumDisplaySettings(string dev, int num, ref DEVMODE dm);
  [DllImport("user32.dll", CharSet=CharSet.Ansi)] public static extern int ChangeDisplaySettingsEx(string dev, ref DEVMODE dm, IntPtr hwnd, int flags, IntPtr param);
  [DllImport("user32.dll", CharSet=CharSet.Ansi)] public static extern bool EnumDisplayDevices(string dev, uint num, ref DISPLAY_DEVICE dd, uint flags);
  [DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int cmd);
  [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
}
"@

$script:sz = [System.Runtime.InteropServices.Marshal]::SizeOf([type][ProjDisp+DEVMODE])
$script:target = $null
$script:modeMap = @{}
$script:lastMode = $null
$script:sonMesaj = ""
$script:sonMesajKey = $null
$script:sonMesajArgs = $null
$script:windows = @()

$script:ayarDir = Join-Path $env:LOCALAPPDATA "projeksiyon"
$script:ayarDosya = Join-Path $script:ayarDir "son-mod.txt"
$script:otoDosya = Join-Path $script:ayarDir "otomatik.json"
$script:langDosya = Join-Path $script:ayarDir "lang.txt"

# ---------------- Dil / Language ----------------
# Butun gorunen metinler (statik + dinamik) bu sozlukten gelir.
$script:STR = @{
  tr = @{
    title       = "Projeksiyon Ayari"
    modePick    = "Cozunurluk (60 Hz, buyukten kucuge):"
    langLabel   = "Dil / Language:"
    auto        = "Baglaninca otomatik uygula"
    apply       = "Uygula"
    preset1     = "1280 x 768"
    preset2     = "1024 x 768"
    preset3     = "1280 x 720"
    preset4     = "1280 x 800"
    preset5     = "1920 x 1080"
    edge        = "Kenar Testi"
    up          = "Yukari (^)"
    down        = "Asagi (v)"
    undo        = "Geri Al"
    refresh     = "Yenile"
    close       = "Kapat"
    telegram    = "Telegram: @yeb_dbm"
    noScreen    = "Ikinci ekran (projeksiyon) bulunamadi."
    noScreenHint= "-> Kabloyu takin, Win+P ile Genislet secin, sonra Yenile."
    edidOk      = "Kablo iyi: cihaz tanindi (EDID okundu)."
    edidNone    = "Kablo DDC tasimiyor: model taninmiyor, liste genel modlar."
    edidUnknown = "Kablo durumu okunamadi; listeden secin."
    targetInfo  = "Hedef: {0}`r`nMevcut: {1}"
    statusLast  = "Son kullanilan mod: {0}`r`nKirpma varsa once 'Kenar Testi'ne bakin."
    autoOn      = "Otomatik acik: projeksiyon baglaninca {0} uygulanir."
    autoOff     = "Otomatik kapali."
    needProj    = "Once projeksiyonu baglayin (Win+P)."
    modeApplied = "TAMAM: {0} x {1} @ {2} Hz uygulandi."
    modeRestart = "Uygulandi ama yeniden baslatma isteniyor."
    modeReject  = "Bu mod reddedildi (test kodu {0}). Baska bir mod deneyin."
    modeFail    = "Uygulanamadi (kod {0})."
    edgeTL      = "SOL UST"
    edgeTR      = "SAG UST"
    edgeBL      = "SOL ALT"
    edgeBR      = "SAG ALT"
    edgeMsg     = "Kenar cizgilerinin 4 tarafi da gorunuyorsa kirpma YOK.`r`nBiri eksikse baska mod secin.  (Cikis: ESC veya tikla)"
  }
  en = @{
    title       = "Projection Settings"
    modePick    = "Resolution (60 Hz, largest first):"
    langLabel   = "Dil / Language:"
    auto        = "Apply automatically when connected"
    apply       = "Apply"
    preset1     = "1280 x 768"
    preset2     = "1024 x 768"
    preset3     = "1280 x 720"
    preset4     = "1280 x 800"
    preset5     = "1920 x 1080"
    edge        = "Edge Test"
    up          = "Up (^)"
    down        = "Down (v)"
    undo        = "Undo"
    refresh     = "Refresh"
    close       = "Close"
    telegram    = "Telegram: @yeb_dbm"
    noScreen    = "Second screen (projector) not found."
    noScreenHint= "-> Connect the cable, choose Win+P Extend, then Refresh."
    edidOk      = "Cable OK: monitor identified (EDID read)."
    edidNone    = "No DDC on cable: model unknown, using generic modes."
    edidUnknown = "Cable status unknown; pick a mode from the list."
    targetInfo  = "Target: {0}`r`nCurrent: {1}"
    statusLast  = "Last used mode: {0}`r`nIf cropped, try 'Edge Test' first."
    autoOn      = "Auto ON: {0} will be applied when projector connects."
    autoOff     = "Auto OFF."
    needProj    = "Connect the projector first (Win+P)."
    modeApplied = "OK: {0} x {1} @ {2} Hz applied."
    modeRestart = "Applied, but a restart is requested."
    modeReject  = "Mode rejected (test code {0}). Try another mode."
    modeFail    = "Could not apply (code {0})."
    edgeTL      = "TOP LEFT"
    edgeTR      = "TOP RIGHT"
    edgeBL      = "BOTTOM LEFT"
    edgeBR      = "BOTTOM RIGHT"
    edgeMsg     = "If all 4 edges are visible, there is NO cropping.`r`nIf one is missing, pick another mode.  (Exit: ESC or click)"
  }
}

function L([string]$key, [object[]]$par) {
    $s = $script:STR[$script:lang][$key]
    if ($null -eq $s) { return $key }
    if ($par -and $par.Count -gt 0) { return ($s -f $par) }
    return $s
}

$script:lang = "tr"
try {
    if (Test-Path $script:langDosya) {
        $kayitli = (Get-Content $script:langDosya -Raw).Trim()
        if ($kayitli -eq "en") { $script:lang = "en" }
    }
} catch { }

function Get-TargetDevice {
    $sec = [System.Windows.Forms.Screen]::AllScreens | Where-Object { -not $_.Primary } | Select-Object -First 1
    if ($sec) { return $sec.DeviceName }
    return $null
}

function Get-EdidState([string]$dev) {
    $dd = New-Object ProjDisp+DISPLAY_DEVICE
    $dd.cb = [System.Runtime.InteropServices.Marshal]::SizeOf([type][ProjDisp+DISPLAY_DEVICE])
    $ok = [ProjDisp]::EnumDisplayDevices($dev, 0, [ref]$dd, 0)
    if (-not $ok) { return "unknown" }
    $id = $dd.DeviceID
    if ([string]::IsNullOrWhiteSpace($id)) { return "unknown" }
    if ($id.IndexOf("Default_Monitor", [System.StringComparison]::OrdinalIgnoreCase) -ge 0) { return "none" }
    return "ok"
}

function Get-CurrentMode([string]$dev) {
    $dm = New-Object ProjDisp+DEVMODE
    $dm.dmSize = $script:sz
    [void][ProjDisp]::EnumDisplaySettings($dev, -1, [ref]$dm)
    return $dm
}

function Get-Modes([string]$dev) {
    $list = New-Object System.Collections.Generic.List[object]
    $seen = @{}
    $i = 0
    while ($true) {
        $dm = New-Object ProjDisp+DEVMODE
        $dm.dmSize = $script:sz
        if (-not [ProjDisp]::EnumDisplaySettings($dev, $i, [ref]$dm)) { break }
        if ($dm.dmPelsWidth -ge 640 -and $dm.dmBitsPerPel -eq 32 -and $dm.dmDisplayFrequency -ge 59 -and $dm.dmDisplayFrequency -le 60 -and $dm.dmPelsWidth -le 1920 -and $dm.dmPelsHeight -le 1200) {
            $key = "{0}x{1}@{2}" -f $dm.dmPelsWidth, $dm.dmPelsHeight, $dm.dmDisplayFrequency
            if (-not $seen.ContainsKey($key)) {
                $seen[$key] = $true
                $list.Add([PSCustomObject]@{ W = $dm.dmPelsWidth; H = $dm.dmPelsHeight; Hz = $dm.dmDisplayFrequency })
            }
        }
        $i++
        if ($i -gt 2000) { break }
    }
    return $list | Sort-Object @{ Expression = { $_.W * $_.H }; Descending = $true }, @{ Expression = { $_.W }; Descending = $true }
}

# Dahili sonuc kodu dondurur; ceviri Apply-Mode icinde yapilir (dil degisince metin degismesi icin).
function Set-Mode([string]$dev, [int]$w, [int]$h, [int]$hz) {
    $dm = Get-CurrentMode $dev
    $dm.dmDeviceName = $dev
    $dm.dmPelsWidth = $w
    $dm.dmPelsHeight = $h
    $dm.dmDisplayFrequency = $hz
    $dm.dmBitsPerPel = 32
    $dm.dmFields = [int](0x40000 -bor 0x80000 -bor 0x100000 -bor 0x400000)
    $test = [ProjDisp]::ChangeDisplaySettingsEx($dev, [ref]$dm, [IntPtr]::Zero, 0x00000002, [IntPtr]::Zero)
    if ($test -ne 0) { return "REJECT|$test" }
    $res = [ProjDisp]::ChangeDisplaySettingsEx($dev, [ref]$dm, [IntPtr]::Zero, 0x00000001, [IntPtr]::Zero)
    if ($res -eq 0) { return "OK|$w|$h|$hz" }
    if ($res -eq 1) { return "RESTART" }
    return "FAIL|$res"
}

function Save-LastMode([int]$w, [int]$h, [int]$hz) {
    try {
        if (-not (Test-Path $script:ayarDir)) { New-Item -ItemType Directory -Path $script:ayarDir -Force | Out-Null }
        Set-Content -Path $script:ayarDosya -Value "$w x $h @ $hz" -Encoding ASCII
    } catch { }
}

function Get-LastModeText {
    try {
        if (Test-Path $script:ayarDosya) {
            $t = (Get-Content $script:ayarDosya -Raw).Trim()
            if ($t) { return $t }
        }
    } catch { }
    return ""
}

function Get-OtoConfig {
    $res = @{ enabled = $true; mode = "" }
    try {
        if (Test-Path $script:otoDosya) {
            $j = Get-Content $script:otoDosya -Raw | ConvertFrom-Json
            if ($null -ne $j.enabled) { $res.enabled = [bool]$j.enabled }
            if ($j.mode) { $res.mode = [string]$j.mode }
        }
    } catch { }
    return $res
}

function Save-OtoConfig([bool]$enabled, [string]$mode) {
    try {
        if (-not (Test-Path $script:ayarDir)) { New-Item -ItemType Directory -Path $script:ayarDir -Force | Out-Null }
        (@{ enabled = $enabled; mode = $mode } | ConvertTo-Json -Compress) | Set-Content -Path $script:otoDosya -Encoding ASCII
    } catch { }
}

function Apply-Mode([string]$dev, [int]$w, [int]$h, [int]$hz) {
    $prev = Get-CurrentMode $dev
    $parca = @(((Set-Mode $dev $w $h $hz)).ToString() -split '\|')
    $kod = $parca[0]
    if ($kod -eq "OK" -or $kod -eq "RESTART") {
        $script:lastMode = @{ W = $prev.dmPelsWidth; H = $prev.dmPelsHeight; Hz = $prev.dmDisplayFrequency }
        Save-LastMode $w $h $hz
        $c = Get-OtoConfig
        Save-OtoConfig $c.enabled ("$w x $h @ $hz")
    }
    if ($kod -eq "OK")      { $key = "modeApplied"; $args2 = @($w, $h, $hz) }
    elseif ($kod -eq "RESTART") { $key = "modeRestart"; $args2 = @() }
    elseif ($kod -eq "REJECT")  { $key = "modeReject";  $args2 = @($parca[1]) }
    else                        { $key = "modeFail";    $args2 = @($parca[1]) }
    return @{ Text = (L $key $args2); Key = $key; Args = $args2 }
}

# ---------------- Kenar / kirpma testi ----------------
function Show-EdgeTest([string]$dev) {
    $sc = [System.Windows.Forms.Screen]::AllScreens | Where-Object { $_.DeviceName -eq $dev } | Select-Object -First 1
    if (-not $sc) { return }
    $b = $sc.Bounds
    $tf = New-Object System.Windows.Forms.Form
    $tf.FormBorderStyle = "None"
    $tf.StartPosition = "Manual"
    $tf.Bounds = $b
    $tf.BackColor = [System.Drawing.Color]::Black
    $tf.TopMost = $true
    $tf.ShowInTaskbar = $false

    $w = $b.Width; $h = $b.Height; $t = 6
    foreach ($p in @(@(0,0,$w,$t), @(0,($h-$t),$w,$t), @(0,0,$t,$h), @(($w-$t),0,$t,$h))) {
        $ln = New-Object System.Windows.Forms.Panel
        $ln.Location = New-Object System.Drawing.Point($p[0], $p[1])
        $ln.Size = New-Object System.Drawing.Size($p[2], $p[3])
        $ln.BackColor = [System.Drawing.Color]::White
        $tf.Controls.Add($ln)
    }
    $font = New-Object System.Drawing.Font("Segoe UI", [math]::Max(14, [math]::Round($h/28)), [System.Drawing.FontStyle]::Bold)
    foreach ($k in @(@((L 'edgeTL'),20,18), @((L 'edgeTR'),($w-260),18), @((L 'edgeBL'),20,($h-90)), @((L 'edgeBR'),($w-260),($h-90)))) {
        $l = New-Object System.Windows.Forms.Label
        $l.Text = $k[0]
        $l.Size = New-Object System.Drawing.Size(240, 60)
        $l.Location = New-Object System.Drawing.Point($k[1], $k[2])
        $l.ForeColor = [System.Drawing.Color]::Lime
        $l.Font = $font
        $l.TextAlign = "MiddleCenter"
        $tf.Controls.Add($l)
    }
    $mid = New-Object System.Windows.Forms.Label
    $mid.Text = L 'edgeMsg'
    $mid.Size = New-Object System.Drawing.Size($w, 120)
    $mid.Location = New-Object System.Drawing.Point(0, [int](($h-120)/2))
    $mid.ForeColor = [System.Drawing.Color]::White
    $mid.Font = New-Object System.Drawing.Font("Segoe UI", [math]::Max(11, [math]::Round($h/40)))
    $mid.TextAlign = "MiddleCenter"
    $tf.Controls.Add($mid)
    $tf.KeyPreview = $true

    $gizlenen = @()
    try { $timer.Stop() } catch { }
    foreach ($wx in $script:windows) {
        if ($wx.Form -and -not $wx.Form.IsDisposed -and $wx.Form.Visible) {
            $wx.Form.Hide()
            $gizlenen += $wx
        }
    }
    $tf.Add_Shown({
        $th = $tf.Handle
        [void][ProjDisp]::ShowWindow($th, 5)
        [void][ProjDisp]::SetForegroundWindow($th)
    })
    $tf.Add_KeyDown({ if ($_.KeyCode -eq "Escape") { $tf.Close() } })
    $tf.Add_Click({ $tf.Close() })
    try { [void]$tf.ShowDialog() } finally {
        $tf.Dispose()
        foreach ($wx in $gizlenen) {
            if (-not $wx.Form.IsDisposed) { $wx.Form.Show() }
        }
        $script:sonEtkilesim = Get-Date
        try { $timer.Start() } catch { }
    }
}

# ---------------- Islemler (iki pencere de bunlari kullanir) ----------------
$script:sonEtkilesim = Get-Date
$script:mirror = $null

function Set-Message([string]$m, [string]$key, [object[]]$par) {
    $script:sonMesaj = $m
    $script:sonMesajKey = $key
    $script:sonMesajArgs = $par
    foreach ($x in $script:windows) {
        if ($x.Form -and -not $x.Form.IsDisposed) { $x.LblStatus.Text = $m }
    }
}

function Refresh-Message {
    if (-not $script:sonMesajKey) { return }
    $m = L $script:sonMesajKey $script:sonMesajArgs
    $script:sonMesaj = $m
    foreach ($x in $script:windows) {
        if ($x.Form -and -not $x.Form.IsDisposed) { $x.LblStatus.Text = $m }
    }
}

function Update-All {
    $script:target = Get-TargetDevice
    $script:modeMap = @{}
    $hayir = -not $script:target
    $mods = @()
    $cur = $null
    $edid = "unknown"
    if (-not $hayir) {
        $mods = @(Get-Modes $script:target)
        $cur = Get-CurrentMode $script:target
        $edid = Get-EdidState $script:target
    }
    foreach ($x in $script:windows) {
        if (-not $x.Form -or $x.Form.IsDisposed) { continue }
        $x.Cmb.Items.Clear()
        if ($hayir) {
            $x.LblInfo.Text = L 'noScreen'
            $x.LblDurum.Text = L 'noScreenHint'
            $x.LblDurum.ForeColor = [System.Drawing.Color]::DarkOrange
            foreach ($c in $x.Buttons) { $c.Enabled = $false }
            $x.Cmb.Enabled = $false
            continue
        }
        foreach ($c in $x.Buttons) { $c.Enabled = $true }
        $x.Cmb.Enabled = $true
        $x.LblInfo.Text = L 'targetInfo' @($script:target, ("$($cur.dmPelsWidth) x $($cur.dmPelsHeight) @ $($cur.dmDisplayFrequency) Hz"))
        if ($edid -eq "ok") {
            $x.LblDurum.Text = L 'edidOk'
            $x.LblDurum.ForeColor = [System.Drawing.Color]::DarkGreen
        } elseif ($edid -eq "none") {
            $x.LblDurum.Text = L 'edidNone'
            $x.LblDurum.ForeColor = [System.Drawing.Color]::DarkOrange
        } else {
            $x.LblDurum.Text = L 'edidUnknown'
            $x.LblDurum.ForeColor = [System.Drawing.Color]::DimGray
        }
        $sel = $null
        foreach ($m in $mods) {
            $disp = "{0} x {1}  @ {2} Hz" -f $m.W, $m.H, $m.Hz
            $script:modeMap[$disp] = $m
            [void]$x.Cmb.Items.Add($disp)
            if ($m.W -eq $cur.dmPelsWidth -and $m.H -eq $cur.dmPelsHeight -and $m.Hz -eq $cur.dmDisplayFrequency) { $sel = $disp }
        }
        if ($sel) { $x.Cmb.SelectedItem = $sel }
        elseif ($x.Cmb.Items.Count -gt 0) { $x.Cmb.SelectedIndex = 0 }
    }
}

function Apply-Preset([int]$w, [int]$h, [int]$hz) {
    if (-not $script:target) { Set-Message (L 'needProj') 'needProj' @(); return }
    $r = Apply-Mode $script:target $w $h $hz
    Set-Message $r.Text $r.Key $r.Args
    foreach ($x in $script:windows) { $x.BtnUndo.Enabled = ($null -ne $script:lastMode) }
    Update-All
}

function Undo-Mode {
    if (-not $script:target -or -not $script:lastMode) { return }
    $m = $script:lastMode
    $r = Apply-Mode $script:target $m.W $m.H $m.Hz
    Set-Message $r.Text $r.Key $r.Args
    Update-All
}

function Update-Window($x) {
    if (-not $x.Form -or $x.Form.IsDisposed) { return }
    $hayir = -not $script:target
    $x.Cmb.Items.Clear()
    if ($hayir) {
        $x.LblInfo.Text = L 'noScreen'
        $x.LblDurum.Text = L 'noScreenHint'
        $x.LblDurum.ForeColor = [System.Drawing.Color]::DarkOrange
        foreach ($c in $x.Buttons) { $c.Enabled = $false }
        $x.Cmb.Enabled = $false
        return
    }
    foreach ($c in $x.Buttons) { $c.Enabled = $true }
    $x.Cmb.Enabled = $true
    $cur = Get-CurrentMode $script:target
    $x.LblInfo.Text = L 'targetInfo' @($script:target, ("$($cur.dmPelsWidth) x $($cur.dmPelsHeight) @ $($cur.dmDisplayFrequency) Hz"))
    $e = Get-EdidState $script:target
    if ($e -eq "ok") { $x.LblDurum.Text = L 'edidOk'; $x.LblDurum.ForeColor = [System.Drawing.Color]::DarkGreen }
    elseif ($e -eq "none") { $x.LblDurum.Text = L 'edidNone'; $x.LblDurum.ForeColor = [System.Drawing.Color]::DarkOrange }
    else { $x.LblDurum.Text = L 'edidUnknown'; $x.LblDurum.ForeColor = [System.Drawing.Color]::DimGray }
    $sel = $null
    foreach ($m in (Get-Modes $script:target)) {
        $disp = "{0} x {1}  @ {2} Hz" -f $m.W, $m.H, $m.Hz
        $script:modeMap[$disp] = $m
        [void]$x.Cmb.Items.Add($disp)
        if ($m.W -eq $cur.dmPelsWidth -and $m.H -eq $cur.dmPelsHeight -and $m.Hz -eq $cur.dmDisplayFrequency) { $sel = $disp }
    }
    if ($sel) { $x.Cmb.SelectedItem = $sel }
    elseif ($x.Cmb.Items.Count -gt 0) { $x.Cmb.SelectedIndex = 0 }
}

function Step-Mode([int]$delta) {
    if (-not $script:target -or -not $script:windows -or $script:windows.Count -eq 0) { return }
    $x = $script:windows[0]
    if ($x.Cmb.Items.Count -eq 0) { return }
    $i = $x.Cmb.SelectedIndex
    if ($i -lt 0) { $i = 0 }
    $j = $i + $delta
    if ($j -lt 0) { $j = 0 }
    if ($j -gt ($x.Cmb.Items.Count - 1)) { $j = $x.Cmb.Items.Count - 1 }
    $m = $script:modeMap[$x.Cmb.Items[$j]]
    if ($m) { Apply-Preset $m.W $m.H $m.Hz }
}

# ---------------- Bayrak ikonlari (Windows'ta emoji bayrak harf cifti olarak gorunuyor) ----------------
function New-FlagImage([string]$ulke) {
    $bmp = New-Object System.Drawing.Bitmap(18, 12)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    if ($ulke -eq "tr") {
        $g.Clear([System.Drawing.Color]::FromArgb(227, 10, 23))
        $beyaz = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
        $kirmizi = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(227, 10, 23))
        $g.FillEllipse($beyaz, 3, 1, 9, 10)
        $g.FillEllipse($kirmizi, 6, 0, 9, 10)
        $pts = @()
        for ($i = 0; $i -lt 10; $i++) {
            $ang = [math]::PI/2 + $i * [math]::PI/5
            $r = if ($i % 2 -eq 0) { 2.2 } else { 0.9 }
            $pts += (New-Object System.Drawing.PointF([float](12.5 + $r*[math]::Cos($ang)), [float](6 + $r*[math]::Sin($ang))))
        }
        $g.FillPolygon($beyaz, $pts)
    } else {
        $g.Clear([System.Drawing.Color]::FromArgb(0, 36, 125))
        $beyaz = New-Object System.Drawing.Pen([System.Drawing.Color]::White, 4)
        $kirmizi = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(200, 16, 46), 2)
        $g.DrawLine($beyaz, 0, 0, 18, 12); $g.DrawLine($beyaz, 18, 0, 0, 12)
        $g.DrawLine($kirmizi, 0, 0, 18, 12); $g.DrawLine($kirmizi, 18, 0, 0, 12)
        $g.DrawLine($beyaz, 9, 0, 9, 12); $g.DrawLine($beyaz, 0, 6, 18, 6)
        $g.DrawLine($kirmizi, 9, 0, 9, 12); $g.DrawLine($kirmizi, 0, 6, 18, 6)
    }
    $g.Dispose()
    return $bmp
}

function Apply-Language([string]$yeni) {
    $script:lang = $yeni
    try {
        if (-not (Test-Path $script:ayarDir)) { New-Item -ItemType Directory -Path $script:ayarDir -Force | Out-Null }
        Set-Content -Path $script:langDosya -Value $yeni -Encoding ASCII
    } catch { }
    foreach ($x in $script:windows) {
        if (-not $x.Form -or $x.Form.IsDisposed) { continue }
        $x.Form.Text = L 'title'
        $x.LblPick.Text = L 'modePick'
        $x.LblLang.Text = L 'langLabel'
        $x.ChkAuto.Text = L 'auto'
        $x.BtnApply.Text = L 'apply'
        $x.Btn1280x768.Text = L 'preset1'
        $x.Btn1024x768.Text = L 'preset2'
        $x.Btn1280x720.Text = L 'preset3'
        $x.Btn1280x800.Text = L 'preset4'
        $x.Btn1920x1080.Text = L 'preset5'
        $x.BtnEdge.Text = L 'edge'
        $x.BtnUp.Text = L 'up'
        $x.BtnDown.Text = L 'down'
        $x.BtnUndo.Text = L 'undo'
        $x.BtnRefresh.Text = L 'refresh'
        $x.BtnClose.Text = L 'close'
        $x.BtnTelegram.Text = L 'telegram'
        $x.BtnTr.Text = "Türkçe"
        $x.BtnEn.Text = "English"
    }
    Update-All
    Refresh-Message
}

# ---------------- Pencere olusturucu ----------------
function New-ToolWindow([bool]$isMirror) {
    $x = @{ Buttons = @() }
    $form = New-Object System.Windows.Forms.Form
    $form.Text = L 'title'
    $form.Size = New-Object System.Drawing.Size(520, 440)
    $form.StartPosition = "Manual"
    $form.FormBorderStyle = "FixedSingle"
    $form.MaximizeBox = $false
    $form.TopMost = $true
    $form.KeyPreview = $true
    $x.Form = $form

    # Ust: dil secici (buton tabanli, bayrak ikonlu)
    $lblLang = New-Object System.Windows.Forms.Label
    $lblLang.Location = New-Object System.Drawing.Point(240, 16)
    $lblLang.Size = New-Object System.Drawing.Size(120, 20)
    $lblLang.Text = L 'langLabel'
    $form.Controls.Add($lblLang)
    $x.LblLang = $lblLang

    $btnTr = New-Object System.Windows.Forms.Button
    $btnTr.Location = New-Object System.Drawing.Point(15, 8)
    $btnTr.Size = New-Object System.Drawing.Size(100, 30)
    $btnTr.Text = "Türkçe"
    $btnTr.Image = New-FlagImage "tr"
    $btnTr.TextImageRelation = "ImageBeforeText"
    $btnTr.Add_Click({ Apply-Language "tr" })
    $form.Controls.Add($btnTr)
    $x.BtnTr = $btnTr

    $btnEn = New-Object System.Windows.Forms.Button
    $btnEn.Location = New-Object System.Drawing.Point(125, 8)
    $btnEn.Size = New-Object System.Drawing.Size(100, 30)
    $btnEn.Text = "English"
    $btnEn.Image = New-FlagImage "gb"
    $btnEn.TextImageRelation = "ImageBeforeText"
    $btnEn.Add_Click({ Apply-Language "en" })
    $form.Controls.Add($btnEn)
    $x.BtnEn = $btnEn

    $lblInfo = New-Object System.Windows.Forms.Label
    $lblInfo.Location = New-Object System.Drawing.Point(15, 44)
    $lblInfo.Size = New-Object System.Drawing.Size(490, 40)
    $lblInfo.Font = New-Object System.Drawing.Font("Segoe UI", 9)
    $form.Controls.Add($lblInfo)
    $x.LblInfo = $lblInfo

    $lblDurum = New-Object System.Windows.Forms.Label
    $lblDurum.Location = New-Object System.Drawing.Point(15, 86)
    $lblDurum.Size = New-Object System.Drawing.Size(490, 20)
    $lblDurum.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
    $form.Controls.Add($lblDurum)
    $x.LblDurum = $lblDurum

    $lblPick = New-Object System.Windows.Forms.Label
    $lblPick.Location = New-Object System.Drawing.Point(15, 114)
    $lblPick.Size = New-Object System.Drawing.Size(230, 18)
    $lblPick.Text = L 'modePick'
    $form.Controls.Add($lblPick)
    $x.LblPick = $lblPick

    $cmb = New-Object System.Windows.Forms.ComboBox
    $cmb.Location = New-Object System.Drawing.Point(15, 134)
    $cmb.Size = New-Object System.Drawing.Size(345, 24)
    $cmb.DropDownStyle = "DropDownList"
    $form.Controls.Add($cmb)
    $x.Cmb = $cmb

    $btnApply = New-Object System.Windows.Forms.Button
    $btnApply.Location = New-Object System.Drawing.Point(370, 133)
    $btnApply.Size = New-Object System.Drawing.Size(130, 26)
    $btnApply.Text = L 'apply'
    $form.Controls.Add($btnApply)
    $x.Buttons += $btnApply

    $chkAuto = New-Object System.Windows.Forms.CheckBox
    $chkAuto.Location = New-Object System.Drawing.Point(250, 110)
    $chkAuto.Size = New-Object System.Drawing.Size(260, 22)
    $chkAuto.Text = L 'auto'
    $chkAuto.Font = New-Object System.Drawing.Font("Segoe UI", 8)
    $form.Controls.Add($chkAuto)
    $x.ChkAuto = $chkAuto

    function Add-Btn([string]$text, [int]$px, [int]$py, [int]$wd, [int]$ht, [scriptblock]$onClick) {
        $b = New-Object System.Windows.Forms.Button
        $b.Location = New-Object System.Drawing.Point($px, $py)
        $b.Size = New-Object System.Drawing.Size($wd, $ht)
        $b.Text = $text
        $b.Add_Click($onClick)
        $form.Controls.Add($b)
        return $b
    }

    $x.Btn1280x768 = Add-Btn (L 'preset1') 15 174 150 30 { Apply-Preset 1280 768 60 }
    $x.Btn1024x768 = Add-Btn (L 'preset2') 175 174 150 30 { Apply-Preset 1024 768 60 }
    $x.Btn1280x720 = Add-Btn (L 'preset3') 335 174 150 30 { Apply-Preset 1280 720 60 }
    $x.Btn1280x800 = Add-Btn (L 'preset4') 15 210 150 30 { Apply-Preset 1280 800 60 }
    $x.Btn1920x1080 = Add-Btn (L 'preset5') 175 210 150 30 { Apply-Preset 1920 1080 60 }
    $x.BtnEdge = Add-Btn (L 'edge') 335 210 150 30 { if ($script:target) { Show-EdgeTest $script:target } }
    $x.BtnUp = Add-Btn (L 'up') 15 246 95 30 { Step-Mode -1 }
    $x.BtnDown = Add-Btn (L 'down') 115 246 95 30 { Step-Mode 1 }
    $x.BtnUndo = Add-Btn (L 'undo') 215 246 130 30 { Undo-Mode }
    $x.BtnRefresh = Add-Btn (L 'refresh') 350 246 70 30 { Update-All }
    $x.BtnClose = Add-Btn (L 'close') 425 246 70 30 { $script:cikis = $true; $form.Close() }

    foreach ($b in @($x.Btn1280x768,$x.Btn1024x768,$x.Btn1280x720,$x.Btn1280x800,$x.Btn1920x1080,$x.BtnEdge,$x.BtnUp,$x.BtnDown,$x.BtnUndo,$x.BtnRefresh)) { $x.Buttons += $b }
    $x.BtnUndo.Enabled = $false

    $lblStatus = New-Object System.Windows.Forms.Label
    $lblStatus.Location = New-Object System.Drawing.Point(15, 284)
    $lblStatus.Size = New-Object System.Drawing.Size(490, 66)
    $lblStatus.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
    $lblStatus.ForeColor = [System.Drawing.Color]::DarkGreen
    $form.Controls.Add($lblStatus)
    $x.LblStatus = $lblStatus

    # Altta Telegram butonu
    $btnTg = New-Object System.Windows.Forms.Button
    $btnTg.Location = New-Object System.Drawing.Point(15, 362)
    $btnTg.Size = New-Object System.Drawing.Size(490, 30)
    $btnTg.Text = L 'telegram'
    $btnTg.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
    $btnTg.Add_Click({ Start-Process "https://t.me/yeb_dbm" })
    $form.Controls.Add($btnTg)
    $x.BtnTelegram = $btnTg

    # olaylar
    $btnApply.Add_Click({
        if (-not $script:target) { return }
        $sel = $x.Cmb.SelectedItem
        if (-not $sel) { return }
        $m = $script:modeMap[$sel]
        if (-not $m) { return }
        Apply-Preset $m.W $m.H $m.Hz
    })

    $script:cfgYukleniyor = $true
    $chkAuto.Checked = (Get-OtoConfig).enabled
    $script:cfgYukleniyor = $false
    $chkAuto.Add_CheckedChanged({
        if ($script:cfgYukleniyor) { return }
        $c = Get-OtoConfig
        Save-OtoConfig ([bool]$x.ChkAuto.Checked) $c.mode
        if ($x.ChkAuto.Checked) { Set-Message (L 'autoOn' @($c.mode)) 'autoOn' @($c.mode) }
        else { Set-Message (L 'autoOff') 'autoOff' @() }
    })

    foreach ($c in $form.Controls) {
        try { $c.Add_MouseDown({ $script:sonEtkilesim = Get-Date }) } catch { }
    }
    $form.Add_KeyDown({ $script:sonEtkilesim = Get-Date })

    return $x
}

function Place-Window($x, [bool]$usePrimary) {
    $sc = $null
    if ($usePrimary) { $sc = [System.Windows.Forms.Screen]::PrimaryScreen }
    else { $sc = [System.Windows.Forms.Screen]::AllScreens | Where-Object { -not $_.Primary } | Select-Object -First 1 }
    if (-not $sc) { return }
    $b = $sc.Bounds
    $fx = $b.X + [int](($b.Width - $x.Form.Width) / 2)
    $fy = $b.Y + [int](($b.Height - $x.Form.Height) / 2)
    if ($fx -lt $b.X) { $fx = $b.X }
    if ($fy -lt $b.Y) { $fy = $b.Y }
    $x.Form.Location = New-Object System.Drawing.Point($fx, $fy)
}

function Show-Mirror {
    if ($script:mirror) { return }
    if (-not (Get-TargetDevice)) { return }
    $x = New-ToolWindow $true
    Place-Window $x $false
    $x.Form.ShowInTaskbar = $false
    $x.Form.Show()
    $script:mirror = $x
    $script:windows += $x
    Update-Window $x
    $x.LblStatus.Text = $script:sonMesaj
}

# ---------------- Ana pencere ----------------
$main = New-ToolWindow $false
$script:windows += $main

$main.Form.Add_Shown({
    $h = $main.Form.Handle
    [void][ProjDisp]::ShowWindow($h, 9)
    [void][ProjDisp]::ShowWindow($h, 5)
    $main.Form.WindowState = [System.Windows.Forms.FormWindowState]::Normal
    Place-Window $main $true
    [void][ProjDisp]::SetForegroundWindow($h)
    $son = Get-LastModeText
    if ($son) { Set-Message (L 'statusLast' @($son)) 'statusLast' @($son) }
    Update-All
    $script:sonEtkilesim = Get-Date
    $timer.Start()
})

$main.Form.Add_FormClosed({
    $script:cikis = $true
    if ($script:mirror) { try { $script:mirror.Form.Close() } catch { }; $script:mirror = $null }
})

$script:cikis = $false
$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 500
$timer.Add_Tick({
    try {
        if ($script:cikis) { return }
        if (-not $script:mirror) {
            if (((Get-Date) - $script:sonEtkilesim).TotalSeconds -ge 5) { Show-Mirror }
        } else {
            if ($script:mirror.Form.IsDisposed) { $script:mirror = $null }
        }
    } catch { }
})

[void]$main.Form.ShowDialog()
