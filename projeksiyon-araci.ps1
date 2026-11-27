# Projeksiyon cozunurluk araci (GUI, iki ekran destekli)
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
$script:windows = @()

$script:ayarDir = Join-Path $env:LOCALAPPDATA "projeksiyon"
$script:ayarDosya = Join-Path $script:ayarDir "son-mod.txt"
$script:otoDosya = Join-Path $script:ayarDir "otomatik.json"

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

function Set-Mode([string]$dev, [int]$w, [int]$h, [int]$hz) {
    $dm = Get-CurrentMode $dev
    $dm.dmDeviceName = $dev
    $dm.dmPelsWidth = $w
    $dm.dmPelsHeight = $h
    $dm.dmDisplayFrequency = $hz
    $dm.dmBitsPerPel = 32
    $dm.dmFields = [int](0x40000 -bor 0x80000 -bor 0x100000 -bor 0x400000)
    $test = [ProjDisp]::ChangeDisplaySettingsEx($dev, [ref]$dm, [IntPtr]::Zero, 0x00000002, [IntPtr]::Zero)
    if ($test -ne 0) { return "Bu mod reddedildi (test kodu $test). Baska bir mod deneyin." }
    $res = [ProjDisp]::ChangeDisplaySettingsEx($dev, [ref]$dm, [IntPtr]::Zero, 0x00000001, [IntPtr]::Zero)
    if ($res -eq 0) { return "TAMAM: ${w} x ${h} @ ${hz} Hz uygulandi." }
    if ($res -eq 1) { return "Uygulandi ama yeniden baslatma isteniyor." }
    return "Uygulanamadi (kod $res)."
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
    $res = Set-Mode $dev $w $h $hz
    if ($res.StartsWith("TAMAM") -or $res.StartsWith("Uygulandi")) {
        $script:lastMode = @{ W = $prev.dmPelsWidth; H = $prev.dmPelsHeight; Hz = $prev.dmDisplayFrequency }
        Save-LastMode $w $h $hz
        $c = Get-OtoConfig
        Save-OtoConfig $c.enabled ("$w x $h @ $hz")
    }
    return $res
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
    foreach ($k in @(@("SOL UST",20,18), @("SAG UST",($w-260),18), @("SOL ALT",20,($h-90)), @("SAG ALT",($w-260),($h-90)))) {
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
    $mid.Text = "Kenar cizgilerinin 4 tarafi da gorunuyorsa kirpma YOK.`r`nBiri eksikse baska mod secin.  (Cikis: ESC veya tikla)"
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

function Set-Message([string]$m) {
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
            $x.LblInfo.Text = "Ikinci ekran (projeksiyon) bulunamadi."
            $x.LblDurum.Text = "-> Kabloyu takin, Win+P ile Genislet secin, sonra Yenile."
            $x.LblDurum.ForeColor = [System.Drawing.Color]::DarkOrange
            foreach ($c in $x.Buttons) { $c.Enabled = $false }
            $x.Cmb.Enabled = $false
            continue
        }
        foreach ($c in $x.Buttons) { $c.Enabled = $true }
        $x.Cmb.Enabled = $true
        $x.LblInfo.Text = "Hedef: $($script:target)`r`nMevcut: $($cur.dmPelsWidth) x $($cur.dmPelsHeight) @ $($cur.dmDisplayFrequency) Hz"
        if ($edid -eq "ok") {
            $x.LblDurum.Text = "Kablo iyi: cihaz tanindi (EDID okundu)."
            $x.LblDurum.ForeColor = [System.Drawing.Color]::DarkGreen
        } elseif ($edid -eq "none") {
            $x.LblDurum.Text = "Kablo DDC tasimiyor: model taninmiyor, liste genel modlar."
            $x.LblDurum.ForeColor = [System.Drawing.Color]::DarkOrange
        } else {
            $x.LblDurum.Text = "Kablo durumu okunamadi; listeden secin."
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
    if (-not $script:target) { Set-Message "Once projeksiyonu baglayin (Win+P)."; return }
    Set-Message (Apply-Mode $script:target $w $h $hz)
    foreach ($x in $script:windows) { $x.BtnUndo.Enabled = ($null -ne $script:lastMode) }
    Update-All
}

function Undo-Mode {
    if (-not $script:target -or -not $script:lastMode) { return }
    $m = $script:lastMode
    Set-Message (Apply-Mode $script:target $m.W $m.H $m.Hz)
    Update-All
}

function Update-Window($x) {
    if (-not $x.Form -or $x.Form.IsDisposed) { return }
    $hayir = -not $script:target
    $x.Cmb.Items.Clear()
    if ($hayir) {
        $x.LblInfo.Text = "Ikinci ekran (projeksiyon) bulunamadi."
        $x.LblDurum.Text = "-> Kabloyu takin, Win+P ile Genislet secin, sonra Yenile."
        $x.LblDurum.ForeColor = [System.Drawing.Color]::DarkOrange
        foreach ($c in $x.Buttons) { $c.Enabled = $false }
        $x.Cmb.Enabled = $false
        return
    }
    foreach ($c in $x.Buttons) { $c.Enabled = $true }
    $x.Cmb.Enabled = $true
    $cur = Get-CurrentMode $script:target
    $x.LblInfo.Text = "Hedef: $($script:target)`r`nMevcut: $($cur.dmPelsWidth) x $($cur.dmPelsHeight) @ $($cur.dmDisplayFrequency) Hz"
    $e = Get-EdidState $script:target
    if ($e -eq "ok") { $x.LblDurum.Text = "Kablo iyi: cihaz tanindi (EDID okundu)."; $x.LblDurum.ForeColor = [System.Drawing.Color]::DarkGreen }
    elseif ($e -eq "none") { $x.LblDurum.Text = "Kablo DDC tasimiyor: model taninmiyor, liste genel modlar."; $x.LblDurum.ForeColor = [System.Drawing.Color]::DarkOrange }
    else { $x.LblDurum.Text = "Kablo durumu okunamadi; listeden secin."; $x.LblDurum.ForeColor = [System.Drawing.Color]::DimGray }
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

# ---------------- Pencere olusturucu ----------------
function New-ToolWindow([bool]$isMirror) {
    $x = @{ Buttons = @() }
    $form = New-Object System.Windows.Forms.Form
    if ($isMirror) { $form.Text = "Projeksiyon Ayari" } else { $form.Text = "Projeksiyon Ayari" }
    $form.Size = New-Object System.Drawing.Size(520, 366)
    $form.StartPosition = "Manual"
    $form.FormBorderStyle = "FixedSingle"
    $form.MaximizeBox = $false
    $form.TopMost = $true
    $form.KeyPreview = $true
    $x.Form = $form

    $lblInfo = New-Object System.Windows.Forms.Label
    $lblInfo.Location = New-Object System.Drawing.Point(15, 10)
    $lblInfo.Size = New-Object System.Drawing.Size(490, 40)
    $lblInfo.Font = New-Object System.Drawing.Font("Segoe UI", 9)
    $form.Controls.Add($lblInfo)
    $x.LblInfo = $lblInfo

    $lblDurum = New-Object System.Windows.Forms.Label
    $lblDurum.Location = New-Object System.Drawing.Point(15, 52)
    $lblDurum.Size = New-Object System.Drawing.Size(490, 20)
    $lblDurum.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
    $form.Controls.Add($lblDurum)
    $x.LblDurum = $lblDurum

    $lblPick = New-Object System.Windows.Forms.Label
    $lblPick.Location = New-Object System.Drawing.Point(15, 80)
    $lblPick.Size = New-Object System.Drawing.Size(230, 18)
    $lblPick.Text = "Cozunurluk (60 Hz, buyukten kucuge):"
    $form.Controls.Add($lblPick)

    $cmb = New-Object System.Windows.Forms.ComboBox
    $cmb.Location = New-Object System.Drawing.Point(15, 100)
    $cmb.Size = New-Object System.Drawing.Size(345, 24)
    $cmb.DropDownStyle = "DropDownList"
    $form.Controls.Add($cmb)
    $x.Cmb = $cmb

    $btnApply = New-Object System.Windows.Forms.Button
    $btnApply.Location = New-Object System.Drawing.Point(370, 99)
    $btnApply.Size = New-Object System.Drawing.Size(130, 26)
    $btnApply.Text = "Uygula"
    $form.Controls.Add($btnApply)
    $x.Buttons += $btnApply

    $chkAuto = New-Object System.Windows.Forms.CheckBox
    $chkAuto.Location = New-Object System.Drawing.Point(250, 76)
    $chkAuto.Size = New-Object System.Drawing.Size(200, 22)
    $chkAuto.Text = "Baglaninca otomatik uygula"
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

    $x.Btn1280x768 = Add-Btn "1280 x 768" 15 140 150 30 { Apply-Preset 1280 768 60 }
    $x.Btn1024x768 = Add-Btn "1024 x 768" 175 140 150 30 { Apply-Preset 1024 768 60 }
    $x.Btn1280x720 = Add-Btn "1280 x 720" 335 140 150 30 { Apply-Preset 1280 720 60 }
    $x.Btn1280x800 = Add-Btn "1280 x 800" 15 176 150 30 { Apply-Preset 1280 800 60 }
    $x.Btn1920x1080 = Add-Btn "1920 x 1080" 175 176 150 30 { Apply-Preset 1920 1080 60 }
    $x.BtnEdge = Add-Btn "Kenar Testi" 335 176 150 30 { if ($script:target) { Show-EdgeTest $script:target } }
    $x.BtnUp = Add-Btn "Yukari (^)" 15 212 95 30 { Step-Mode -1 }
    $x.BtnDown = Add-Btn "Asagi (v)" 115 212 95 30 { Step-Mode 1 }
    $x.BtnUndo = Add-Btn "Geri Al" 215 212 130 30 { Undo-Mode }
    $x.BtnRefresh = Add-Btn "Yenile" 350 212 70 30 { Update-All }
    $x.BtnClose = Add-Btn "Kapat" 425 212 70 30 { $script:cikis = $true; $form.Close() }

    foreach ($b in @($x.Btn1280x768,$x.Btn1024x768,$x.Btn1280x720,$x.Btn1280x800,$x.Btn1920x1080,$x.BtnEdge,$x.BtnUp,$x.BtnDown,$x.BtnUndo,$x.BtnRefresh)) { $x.Buttons += $b }
    $x.BtnUndo.Enabled = $false

    $lblStatus = New-Object System.Windows.Forms.Label
    $lblStatus.Location = New-Object System.Drawing.Point(15, 250)
    $lblStatus.Size = New-Object System.Drawing.Size(490, 70)
    $lblStatus.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
    $lblStatus.ForeColor = [System.Drawing.Color]::DarkGreen
    $form.Controls.Add($lblStatus)
    $x.LblStatus = $lblStatus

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
        if ($x.ChkAuto.Checked) { Set-Message "Otomatik acik: projeksiyon baglaninca $($c.mode) uygulanir." }
        else { Set-Message "Otomatik kapali." }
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
    if ($son) { $main.LblStatus.Text = "Son kullanilan mod: $son`r`nKirpma varsa once 'Kenar Testi'ne bakin." }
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
