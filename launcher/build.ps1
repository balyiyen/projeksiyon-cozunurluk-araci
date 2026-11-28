# Tek dosyalik EXE derleyicisi (Windows'ta hazir gelen csc.exe kullanir; internet GEREKMEZ)
# Kullanim: powershell -ExecutionPolicy Bypass -File launcher\build.ps1

$ErrorActionPreference = "Stop"
$launcher = $PSScriptRoot
$repo = Split-Path -Parent $launcher
$csc = Join-Path $env:SystemRoot "Microsoft.NET\Framework64\v4.0.30319\csc.exe"
if (-not (Test-Path $csc)) { $csc = Join-Path $env:SystemRoot "Microsoft.NET\Framework\v4.0.30319\csc.exe" }
if (-not (Test-Path $csc)) { throw "csc.exe bulunamadi (.NET Framework gerekli)." }

$dist = Join-Path $repo "dist"
if (-not (Test-Path $dist)) { New-Item -ItemType Directory -Path $dist | Out-Null }
$ico = Join-Path $launcher "arac.ico"
$out = Join-Path $dist "ProjeksiyonAraci.exe"

# --- Simge olustur (mavi ekran + beyaz cerceve, 64x64) ---
Add-Type -AssemblyName System.Drawing
$bmp = New-Object System.Drawing.Bitmap(64, 64)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = "AntiAlias"
$g.Clear([System.Drawing.Color]::Transparent)
$govde = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(30, 80, 140))
$g.FillRectangle($govde, 4, 10, 56, 36)
$beyaz = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
$g.FillRectangle($beyaz, 10, 16, 44, 24)
$g.FillRectangle($govde, 26, 46, 12, 6)
$g.FillRectangle($govde, 16, 52, 32, 5)
$g.Dispose()
$hicon = $bmp.GetHicon()
$icon = [System.Drawing.Icon]::FromHandle($hicon)
$fs = [System.IO.File]::Create($ico)
$icon.Save($fs)
$fs.Close()
$icon.Dispose()
$bmp.Dispose()

# --- Derle ---
& $csc /nologo /target:winexe /platform:anycpu /optimize+ `
    "/out:$out" `
    "/win32icon:$ico" `
    "/reference:System.Windows.Forms.dll" `
    "/resource:$repo\projeksiyon-araci.ps1,proj.projeksiyon-araci.ps1" `
    "/resource:$repo\projeksiyon-otomatik.ps1,proj.projeksiyon-otomatik.ps1" `
    (Join-Path $launcher "Program.cs")

if (-not (Test-Path $out)) { throw "Derleme basarisiz." }

$hash = (Get-FileHash $out -Algorithm SHA256).Hash.ToLower()
"EXE: $out"
"Boyut: {0:N0} bayt" -f (Get-Item $out).Length
"SHA256: $hash"
