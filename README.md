<p align="center">
  <img src="docs/kapak.jpg" alt="Gece sarayı" width="100%">
</p>

<h1 align="center">Projeksiyon Çözünürlük Aracı</h1>

<p align="center"><i>VGA'da kırpılan sağ/alt kenar sorunu — yerel, kurulumsuz.</i></p>

<p align="center">
  <img alt="" src="https://img.shields.io/badge/Windows-10%20%2F%2011-0078D4?logo=windows&logoColor=white&style=flat-square">
  <img alt="" src="https://img.shields.io/badge/yonetici%20yetkisi-yok-c9a24a?style=flat-square">
  <img alt="" src="https://img.shields.io/badge/internet-gerekmez-2b2620?style=flat-square">
</p>

<p align="center"><img src="docs/ayrac.svg" alt="" width="360"></p>

<p align="center">🇹🇷 <a href="#-türkçe">Türkçe</a> · 🇬🇧 <a href="#-english">English</a></p>

Windows laptopunuzu VGA projeksiyona bağlayıp sunum yaptığınızda oluşan **sağ/alt kırpma** sorununu çözen, tamamen yerel çalışan küçük bir araç. İnternet, yönetici yetkisi, sürücü kurulumu veya projeksiyon markasını bilme gerektirmez.

---

## 🇹🇷 Türkçe

### Hızlı başlangıç — tek dosya 📦

**[Releases → En son sürüm](https://github.com/balyiyen/projeksiyon-cozunurluk-araci/releases/latest)** sayfasından `ProjeksiyonAraci.exe` dosyasını indirin ve **çift tıklayın**. Kurulum yok, komut yok, internet yok.

> EXE dijital imzalı olmadığı için Windows ilk açılışta SmartScreen uyarısı gösterebilir: **Ek bilgi → Yine de çalıştır**. Dosya özeti (SHA256) Releases notlarındadır.

### Ekran görüntüleri

Arayüzün Türkçe ve İngilizce halleri (üstte dil seçici, altta Telegram butonu):

![Dil seçicili arayüz](docs/arac-iki-ekran.png)

Tek pencere: [Türkçe](docs/arac-laptop.png) · [English](docs/arac-projeksiyon.png)

### Sorun nedir?

VGA kablolarının çoğu DDC/EDID hatlarını (pin 12 / 15) taşımaz. Windows projeksiyonu tanıyamadığı için genel bir mod (genelde 1024×768) gönderir. Projeksiyonun paneli bundan farklıysa görüntüyü ekrana dolduracak şekilde ölçekler ve kenarlardan piksel kırpar.

| Gönderilen sinyal | Sonuç |
|---|---|
| Panelden **büyük** (ör. 1920×1080 → 1280×768) | Küçültülür, siyah bant olur; **kırpma yok** |
| Panel ile **aynı** (1280×768) | 1:1, en net görüntü |
| Panelden **küçük** (1024×768 → 1280×768) | Büyütülürken **sağ ve alttan kırpılır** |

### Özellikler

- **Dil seçici:** üstteki 🇹🇷 / 🇬🇧 butonlarıyla tüm arayüz anında değişir; tercihiniz hatırlanır.
- **Akıllı liste:** yalnızca 60 Hz modlar, 1920×1200'e kadar, büyükten küçüğe sıralı.
- **Hazır mod tuşları:** 1280×768, 1024×768, 1280×720, 1280×800, 1920×1080.
- **Yukarı (^) / Asagi (v):** listede adım adım ilerleyip modu anında uygular.
- **Kenar Testi 🧪:** dört kenar görünüyorsa kırpma yoktur.
- **Kablo teşhisi:** EDID okunabiliyorsa yeşil, okunamıyorsa turuncu bilgi.
- **Geri Al:** bozulan görüntüyü önceki moda döndürür.
- **Otomatik mod:** projeksiyon takıldığında son doğru mod uygulanır.
- **İki ekran:** ana pencere laptop ekranında açılır; 5 sn işlem yoksa projeksiyonda da aynı arayüz görünür.
- Konsol penceresi açmaz, yönetici yetkisi istemez.

### Kullanım

1. VGA kablosunu takın, `Win + P` → **Genişlet** veya **Çoğalt**.
2. `ProjeksiyonAraci.exe` dosyasını çalıştırın (veya masaüstündeki kısayolu açın).
3. İsterseniz üstten **English** düğmesine basın.
4. Kırpma varsa yüksek modlardan başlayıp deneyin; **Kenar Testi** ile doğrulayın.
5. Sunumu `F5` ile başlatın.

Görüntü hiç gelmiyorsa `1024 x 768` tuşuna basın veya **Geri Al**'ı kullanın.

### Kaynak koddan (isteğe bağlı)

```powershell
.\kurulum.ps1              # masaüstü kısayolu
.\kurulum.ps1 -OtomatikBaslatma   # + otomatik başlatma
```

EXE'yi kendiniz derlemek için `launcher\build.ps1` (internet gerekmez).

### Ayar dosyaları

Kişisel ayarlar `%LOCALAPPDATA%\projeksiyon` altında tutulur, depoya dahil edilmez: `son-mod.txt`, `otomatik.json`, `otomatik.log`, `lang.txt`.

### Gereksinimler ve güvenlik

Windows 10/11 · PowerShell 5.1 · Yönetici yetkisi yok · İnternet yok. Betikler yalnızca **ikinci ekranın** çözünürlüğünü değiştirir. Yazılım "olduğu gibi" sunulur.

**Lisans:** MIT — [LICENSE](LICENSE).

---

## 🇬🇧 English

### Quick start — single file 📦

Download `ProjeksiyonAraci.exe` from **[Releases → Latest](https://github.com/balyiyen/projeksiyon-cozunurluk-araci/releases/latest)** and **double-click** it. No installation, no commands, no internet.

> The EXE is not digitally signed, so Windows may show a SmartScreen warning on first launch: **More info → Run anyway**. The SHA256 checksum is in the release notes.

### Screenshots

The interface in Turkish and English (language switcher at the top, Telegram button at the bottom):

![Interface with language switcher](docs/arac-iki-ekran.png)

Single window: [Türkçe](docs/arac-laptop.png) · [English](docs/arac-projeksiyon.png)

### The problem

Most VGA cables do not carry DDC/EDID lines (pins 12 / 15). Windows cannot identify the projector and sends a generic mode (usually 1024×768). If the projector panel differs, the image is scaled to fill the screen and pixels are cropped from the edges.

| Signal sent | Result |
|---|---|
| **Larger** than panel (e.g. 1920×1080 → 1280×768) | Scaled down, black bars; **no cropping** |
| **Same** as panel (1280×768) | 1:1, sharpest image |
| **Smaller** than panel (1024×768 → 1280×768) | Scaled up, cropped at **right and bottom** |

### Features

- **Language switcher:** 🇹🇷 / 🇬🇧 buttons at the top change the whole interface instantly; your choice is remembered.
- **Smart list:** 60 Hz only, up to 1920×1200, sorted largest first.
- **Preset buttons:** 1280×768, 1024×768, 1280×720, 1280×800, 1920×1080.
- **Up (^) / Down (v):** step through the list and apply modes instantly.
- **Edge Test 🧪:** if all four edges are visible, there is no cropping.
- **Cable diagnosis:** green when EDID is readable, orange when it is not.
- **Undo:** return to the previous mode.
- **Auto mode:** applies the last working mode when the projector is connected.
- **Two screens:** the main window opens on the laptop; after 5 seconds of inactivity the same interface appears on the projector.
- No console window, no administrator rights.

### Usage

1. Connect the VGA cable, press `Win + P` → **Extend** or **Duplicate**.
2. Run `ProjeksiyonAraci.exe` (or the desktop shortcut).
3. Click **English** at the top if needed.
4. If cropped, start with the highest modes and verify with **Edge Test**.
5. Start your presentation with `F5`.

If no image appears, use `1024 x 768` or **Undo**.

### From source (optional)

```powershell
.\kurulum.ps1                       # desktop shortcut
.\kurulum.ps1 -OtomatikBaslatma     # + start with Windows
```

To build the EXE yourself: `launcher\build.ps1` (no internet required).

### Settings files

Personal settings live in `%LOCALAPPDATA%\projeksiyon` and are never committed: `son-mod.txt`, `otomatik.json`, `otomatik.log`, `lang.txt`.

### Requirements and safety

Windows 10/11 · PowerShell 5.1 · No admin rights · No internet. Scripts only change the **second display** resolution. Software is provided "as is".

**License:** MIT — [LICENSE](LICENSE).

<p align="center"><img src="docs/ayrac.svg" alt="" width="360"></p>

<p align="center">
  <b>balyiyen</b> · <a href="https://t.me/yeb_dbm">Telegram</a> · <a href="https://github.com/balyiyen?tab=repositories">Diğer araçlar</a>
</p>

<p align="center"><sub>Vibecoding ile geliştirildi.</sub></p>

<p align="center"><sub>Kapak fotoğrafı: Topkapı Sarayı Harem — <a href="https://commons.wikimedia.org/wiki/File:Topkapi_Palace_Harem_Interior_Rococo_Room.jpg">Emirrnk1</a>, <a href="https://creativecommons.org/licenses/by-sa/4.0/">CC BY-SA 4.0</a></sub></p>
