' Projeksiyon otomatik izleyici - konsol penceresi ACMAZ
' Kendi klasorundeki ps1 dosyasini calistirir (kullanici yolu icermez)
Set fso = CreateObject("Scripting.FileSystemObject")
Set sh = CreateObject("WScript.Shell")
d = fso.GetParentFolderName(WScript.ScriptFullName)
sh.Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File """ & d & "\projeksiyon-otomatik.ps1""", 0, False
