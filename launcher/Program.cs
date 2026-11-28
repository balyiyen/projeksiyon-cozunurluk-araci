using System;
using System.Diagnostics;
using System.IO;
using System.Reflection;
using System.Text.RegularExpressions;

[assembly: AssemblyTitle("Projeksiyon Cozunurluk Araci")]
[assembly: AssemblyProduct("Projeksiyon Cozunurluk Araci")]
[assembly: AssemblyDescription("VGA projeksiyon cozunurluk araci - tek dosya baslatici")]
[assembly: AssemblyVersion("1.0.0.0")]
[assembly: AssemblyFileVersion("1.0.0.0")]

static class Program
{
    // Script'ler ilk calistirmada bu klasore cikarilir; EXE tek dosya olarak dagitilir.
    static string AppDir
    {
        get
        {
            return Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "projeksiyon", "exe");
        }
    }

    [STAThread]
    static void Main()
    {
        try
        {
            Directory.CreateDirectory(AppDir);

            string toolPath = ExtractResource("projeksiyon-araci.ps1", AppDir);
            string watcherPath = ExtractResource("projeksiyon-otomatik.ps1", AppDir);

            // Otomatik mod acik ve kayitli mod varsa arka plan izleyicisini de baslat.
            // Izleyici kendi mutex'i ile tek kopya calisir; her acilista baslatmak guvenlidir.
            if (AutoModeEnabled())
            {
                StartPowerShell(watcherPath);
            }

            StartPowerShell(toolPath);
        }
        catch
        {
            // Sessiz basarisizlik yerine kisa bir uyari goster.
            System.Windows.Forms.MessageBox.Show(
                "Arac baslatilamadi. Dosyayi tekrar indirip deneyin.",
                "Projeksiyon Cozunurluk Araci",
                System.Windows.Forms.MessageBoxButtons.OK,
                System.Windows.Forms.MessageBoxIcon.Warning);
        }
    }

    // Gomulu kaynagi hedef klasore cikarir; icerik ayni ise yeniden yazmaz.
    static string ExtractResource(string name, string dir)
    {
        string path = Path.Combine(dir, name);
        using (Stream s = Assembly.GetExecutingAssembly().GetManifestResourceStream("proj." + name))
        {
            if (s == null) { throw new InvalidOperationException("Kaynak bulunamadi: " + name); }
            byte[] data = new byte[s.Length];
            int read = 0;
            while (read < data.Length)
            {
                int n = s.Read(data, read, data.Length - read);
                if (n <= 0) { break; }
                read += n;
            }

            if (read == data.Length && File.Exists(path))
            {
                byte[] mevcut = File.ReadAllBytes(path);
                if (mevcut.Length == data.Length && BytesEqual(mevcut, data))
                {
                    return path;
                }
            }

            File.WriteAllBytes(path, data);
        }
        return path;
    }

    static bool BytesEqual(byte[] a, byte[] b)
    {
        if (a.Length != b.Length) { return false; }
        for (int i = 0; i < a.Length; i++)
        {
            if (a[i] != b[i]) { return false; }
        }
        return true;
    }

    // %LOCALAPPDATA%\projeksiyon\otomatik.json icinde enabled=true ve dolu mode var mi?
    static bool AutoModeEnabled()
    {
        try
        {
            string cfg = Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "projeksiyon", "otomatik.json");
            if (!File.Exists(cfg)) { return false; }

            string text = File.ReadAllText(cfg);
            bool enabled = Regex.IsMatch(text, "\"enabled\"\\s*:\\s*true", RegexOptions.IgnoreCase);
            bool hasMode = Regex.IsMatch(text, "\"mode\"\\s*:\\s*\"[^\"]+\"", RegexOptions.IgnoreCase);
            return enabled && hasMode;
        }
        catch
        {
            return false;
        }
    }

    // PowerShell'i konsol penceresi acmadan calistirir.
    static void StartPowerShell(string scriptPath)
    {
        ProcessStartInfo psi = new ProcessStartInfo("powershell.exe");
        psi.Arguments = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File \"" + scriptPath + "\"";
        psi.UseShellExecute = false;
        psi.CreateNoWindow = true;
        psi.WindowStyle = ProcessWindowStyle.Hidden;
        psi.WorkingDirectory = Path.GetDirectoryName(scriptPath);
        Process.Start(psi);
    }
}
