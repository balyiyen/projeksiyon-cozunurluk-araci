param([switch]$TestNoApply)

# Projeksiyon otomatik mod uygulayici (arka plan, pencere YOK)
# Ikinci ekran (projeksiyon) baglandiginda en son dogru bulunan cozunurlugu uygular.
# Ayar dosyasi: %LOCALAPPDATA%\projeksiyon\otomatik.json

$ErrorActionPreference = "Continue"
Add-Type -AssemblyName System.Windows.Forms

# Tek kopya calissin
$mutex = New-Object System.Threading.Mutex($false, "Global\ProjeksiyonOtomatik")
if (-not $mutex.WaitOne(0)) { return }

Add-Type @"
using System;
using System.Runtime.InteropServices;
public class OtoDisp {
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
  [DllImport("user32.dll", CharSet=CharSet.Ansi)] public static extern bool EnumDisplaySettings(string dev, int num, ref DEVMODE dm);
  [DllImport("user32.dll", CharSet=CharSet.Ansi)] public static extern int ChangeDisplaySettingsEx(string dev, ref DEVMODE dm, IntPtr hwnd, int flags, IntPtr param);
}
"@

$script:sz = [System.Runtime.InteropServices.Marshal]::SizeOf([type][OtoDisp+DEVMODE])
$dir = Join-Path $env:LOCALAPPDATA "projeksiyon"
$cfgPath = Join-Path $dir "otomatik.json"
$logPath = Join-Path $dir "otomatik.log"

function Write-Log([string]$m) {
    try {
        if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
        if ((Test-Path $logPath) -and ((Get-Item $logPath).Length -gt 200000)) {
            Move-Item $logPath ($logPath + ".old") -Force -ErrorAction SilentlyContinue
        }
        Add-Content -Path $logPath -Value ("[{0}] {1}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $m) -Encoding UTF8
    } catch { }
}

function Get-Config {
    $res = @{ enabled = $true; mode = "" }
    try {
        if (Test-Path $cfgPath) {
            $j = Get-Content $cfgPath -Raw | ConvertFrom-Json
            if ($null -ne $j.enabled) { $res.enabled = [bool]$j.enabled }
            if ($j.mode) { $res.mode = [string]$j.mode }
        }
    } catch { }
    return $res
}

function Get-Projector {
    return ([System.Windows.Forms.Screen]::AllScreens | Where-Object { -not $_.Primary } | Select-Object -First 1)
}

function Get-Current([string]$dev) {
    $dm = New-Object OtoDisp+DEVMODE
    $dm.dmSize = $script:sz
    [void][OtoDisp]::EnumDisplaySettings($dev, -1, [ref]$dm)
    return $dm
}

function Apply-Mode([string]$dev, [int]$w, [int]$h, [int]$hz) {
    $dm = Get-Current $dev
    if ($dm.dmPelsWidth -eq $w -and $dm.dmPelsHeight -eq $h -and $dm.dmDisplayFrequency -eq $hz) {
        return "zaten bu modda ($w x $h @ $hz), degisiklik yok"
    }
    $dm.dmDeviceName = $dev
    $dm.dmPelsWidth = $w; $dm.dmPelsHeight = $h; $dm.dmDisplayFrequency = $hz; $dm.dmBitsPerPel = 32
    $dm.dmFields = [int](0x40000 -bor 0x80000 -bor 0x100000 -bor 0x400000)
    $t = [OtoDisp]::ChangeDisplaySettingsEx($dev, [ref]$dm, [IntPtr]::Zero, 0x00000002, [IntPtr]::Zero)
    if ($t -ne 0) { return "mod reddedildi (test $t)" }
    $r = [OtoDisp]::ChangeDisplaySettingsEx($dev, [ref]$dm, [IntPtr]::Zero, 0x00000001, [IntPtr]::Zero)
    if ($r -eq 0) { return "uygulandi: $w x $h @ $hz" }
    if ($r -eq 1) { return "uygulandi (yeniden baslatma istiyor): $w x $h @ $hz" }
    return "uygulanamadi (kod $r)"
}

function Handle-NewDisplay([string]$reason) {
    $cfg = Get-Config
    if (-not $cfg.enabled) { Write-Log "$reason -> otomatik KAPALI, atlandi"; return }
    if (-not $cfg.mode) { Write-Log "$reason -> kayitli mod yok, atlandi"; return }
    $m = [regex]::Match($cfg.mode, "(\d+)\s*[xX]\s*(\d+)\s*@\s*(\d+)")
    if (-not $m.Success) { Write-Log "$reason -> mod cozulemedi: '$($cfg.mode)'"; return }
    $w = [int]$m.Groups[1].Value; $h = [int]$m.Groups[2].Value; $hz = [int]$m.Groups[3].Value

    $sc = Get-Projector
    if (-not $sc) { Write-Log "$reason -> ikinci ekran yok, atlandi"; return }
    $dev = $sc.DeviceName

    if ($TestNoApply) {
        Write-Log "$reason -> TEST (uygulanmadi). Hedef=$dev, istenen=$w x $h @ $hz"
        return
    }
    # Ekran bazen baglanti aninda hazir olmayabilir: 3 kez dene
    $res = ""
    for ($i = 1; $i -le 3; $i++) {
        $res = Apply-Mode $dev $w $h $hz
        if ($res.StartsWith("uygulandi") -or $res.StartsWith("zaten")) { break }
        if ($i -lt 3) { Start-Sleep -Seconds 3 }
    }
    Write-Log "$reason -> $res"
}

Write-Log "izleyici basladi (TestNoApply=$TestNoApply), kayitli mod: $((Get-Config).mode), acik: $((Get-Config).enabled)"

# Acilista takili olan projeksiyon varsa bir kez uygula
$seen = @{}
$scrs = [System.Windows.Forms.Screen]::AllScreens
foreach ($s in $scrs) { $seen[$s.DeviceName] = $true }
if ($scrs.Count -gt 1) {
    Start-Sleep -Seconds 3
    Handle-NewDisplay "acilista takili"
}

# Yeni ekran geldiginde uygula
while ($true) {
    Start-Sleep -Seconds 2
    $now = @{}
    $list = [System.Windows.Forms.Screen]::AllScreens
    foreach ($s in $list) { $now[$s.DeviceName] = $true }

    $yeni = $null
    foreach ($k in $now.Keys) {
        if (-not $seen.ContainsKey($k)) {
            $sec = $list | Where-Object { $_.DeviceName -eq $k -and -not $_.Primary } | Select-Object -First 1
            if ($sec) { $yeni = $k }
        }
    }
    $seen = $now

    if ($yeni) {
        Write-Log "yeni ekran algilandi: $yeni"
        Start-Sleep -Seconds 3   # Windows'un kendi ayarini bitirmesini bekle
        Handle-NewDisplay "yeni ekran $yeni"
    }
}
