# Kurulum: masaustu kisayolu + (istege bagli) otomatik baslatma
# Yonetici yetkisi GEREKMEZ. Internet GEREKMEZ.
param([switch]$OtomatikBaslatma)

$root = Split-Path -Parent $MyInvocation.MyCommand.Definition
$ws = New-Object -ComObject WScript.Shell

$masaustu = [Environment]::GetFolderPath('Desktop')
$k1 = Join-Path $masaustu "Projeksiyon Ayari.lnk"
$s = $ws.CreateShortcut($k1)
$s.TargetPath = "$env:SystemRoot\System32\wscript.exe"
$s.Arguments = '"' + (Join-Path $root "projeksiyon-araci.vbs") + '"'
$s.WorkingDirectory = $root
$s.IconLocation = "$env:SystemRoot\System32\imageres.dll,68"
$s.Description = "Projeksiyon (second display) resolution tool"
$s.Save()
Write-Host "Masaustu kisayolu olusturuldu: $k1"

if ($OtomatikBaslatma) {
    $baslangic = [Environment]::GetFolderPath('Startup')
    $k2 = Join-Path $baslangic "Projeksiyon Otomatik.lnk"
    $s = $ws.CreateShortcut($k2)
    $s.TargetPath = "$env:SystemRoot\System32\wscript.exe"
    $s.Arguments = '"' + (Join-Path $root "projeksiyon-otomatik.vbs") + '"'
    $s.WorkingDirectory = $root
    $s.IconLocation = "$env:SystemRoot\System32\imageres.dll,68"
    $s.Description = "Apply last used mode when projector connects"
    $s.Save()
    Write-Host "Otomatik baslatma kisayolu olusturuldu: $k2"
}

Write-Host "Bitti. Arac masaustunden 'Projeksiyon Ayari' ile acilir."
