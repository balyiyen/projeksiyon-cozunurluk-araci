# Projeksiyon Çözünürlük Aracı

[![Türkçe](https://img.shields.io/badge/T%C3%BCrk%C3%A7e%20%F0%9F%87%B9%F0%9F%87%B7-README-green)](README.md) [![English](https://img.shields.io/badge/English%20%F0%9F%87%AC%F0%9F%87%A7-README.en-green)](README.en.md) [![Telegram](https://img.shields.io/badge/Telegram-%F0%9F%92%AC%20yeb__dbm-26A5E4?logo=telegram&logoColor=white)](https://t.me/yeb_dbm)

Windows laptopunu bir VGA projeksiyona bağlayıp sunum yaptığınızda oluşan **sağ/alt kırpma** sorununu çözmek için geliştirilmiş, tamamen yerel çalışan küçük bir araç setidir.

İnternet, yönetici yetkisi, sürücü kurulumu veya sınıf projeksiyonunun markasını bilme gerektirmez.

## Ekran görüntüleri

Kurulumdan önce arayüzün nasıl göründüğünü görmek için:

![Aracın laptop ve projeksiyon ekranlarındaki görünümü](docs/arac-iki-ekran.png)

Tek pencere görünümleri: [laptop ekranı](docs/arac-laptop.png) · [projeksiyon penceresi](docs/arac-projeksiyon.png)

> Görüntülerde örnek olarak 1920×1200 modu seçili görünüyor; bu bir örnektir. Cihazınız için doğru modu listeden veya hazır tuşlardan seçin.

## Sorun nedir?

VGA kablolarının çoğu DDC/EDID hatlarını (pin 12 / 15) taşımaz. Windows projeksiyonu tanıyamadığı için ona "Generic Non-PnP Monitor" olarak davranır ve genel bir mod (genelde 1024×768) gönderir. Projeksiyonun paneli bundan farklıysa görüntüyü "ekrana doldur" mantığıyla ölçekler ve kenarlardan piksel kırpar.

Kural:

| Gönderilen sinyal | Sonuç |
|---|---|
| Panelden **büyük** (ör. 1920×1080 → 1280×768) | Küçültülür, siyah bant olur; **kırpma yok** |
| Panel ile **aynı** (1280×768) | 1:1, en net görüntü |
| Panelden **küçük** (1024×768 → 1280×768) | Büyütülürken **sağ ve alttan kırpılır** |

Bu araç, doğru modu saniyeler içinde seçmenizi ve bir kez seçtiğiniz modu sonraki bağlantılarda otomatik uygulamanızı sağlar.

## ✨ Özellikler

- 📋 **Akıllı liste:** yalnızca 59–60 Hz modlar, 1920×1200'e kadar, büyükten küçüğe sıralı.
- ⌨️ **Hazır mod tuşları:** 1280×768, 1024×768, 1280×720, 1280×800, 1920×1080.
- ▲▼ **Yukarı/Aşağı tuşları:** listede adım adım ilerleyip modu anında uygular.
- 🖼️ **Kenar Testi:** projeksiyonda siyah ekran, beyaz çerçeve ve köşe işaretleri gösterir. Dört kenar görünüyorsa kırpma yoktur.
- 🔌 **Kablo teşhisi:** EDID okunabiliyorsa yeşil ("cihaz tanındı"), okunamıyorsa turuncu ("DDC yok, genel modlar") gösterir.
- ↩️ **Geri Al:** bozulan görüntüyü bir önceki moda döndürür.
- 🔄 **Otomatik mod:** projeksiyon takıldığında en son doğru bulunan mod kendiliğinden uygulanır.
- 🖥️ **İki ekran desteği:** ana pencere her zaman laptopun dahili ekranında açılır; 5 saniye işlem yapılmazsa aynı butonlu pencere projeksiyonda da görünür ve oradan da kontrol edilebilir.
- 📦 Konsol/cmd penceresi açmaz, yönetici yetkisi istemez.

## Kurulum

### Hızlı başlangıç: tek dosya (kurulum gerekmez)

Sadece kullanmak istiyorsanız kaynak koda ihtiyacınız yok. **[Releases](https://github.com/balyiyen/projeksiyon-cozunurluk-araci/releases/latest)** sayfasından `ProjeksiyonAraci.exe` dosyasını indirip çift tıklayın. İşlem bu kadar.

- Kurulum yok, yönetici yetkisi yok, internet yok.
- EXE, betikleri kendi içinde taşır; ilk açılışta `%LOCALAPPDATA%\projeksiyon\exe` klasörüne çıkarır ve aracı konsol penceresi açmadan başlatır.
- Dosyayı silmek yeterlidir; sistemde kalıcı bir değişiklik bırakmaz.

> **Windows uyarısı:** EXE dijital olarak imzalı olmadığı için ilk çalıştırmada "Windows korumalı bilgisayarınızı korudu" (SmartScreen) ekranı çıkabilir. **Ek bilgi → Yine de çalıştır** ile devam edebilirsiniz. Dosyanın özetini (SHA256) Releases notlarında bulabilir, isterseniz kendiniz doğrulayabilirsiniz. Kaynağından emin olmak isterseniz aşağıdaki betik tabanlı kurulumu tercih edebilirsiniz.

### Kaynak koddan kurulum (isteğe bağlı)

1. Depoyu istediğiniz bir klasöre indirin (ör. `C:\Tools\projeksiyon-cozunurluk-araci`).
2. PowerShell'de:

   ```powershell
   .\kurulum.ps1
   ```

   Bu komut masaüstüne **Projeksiyon Ayari** kısayolu oluşturur.

3. (İsteğe bağlı) Otomatik başlatmayı da kurmak için:

   ```powershell
   .\kurulum.ps1 -OtomatikBaslatma
   ```

   Bu durumda oturum açıldığında arka planda gizli bir izleyici çalışır ve projeksiyon takıldığında son kullanılan modu uygular.

Dosyaları silerek kaldırabilirsiniz; sistemde başka bir değişiklik yapmaz. Otomatik başlatma kisayolunu `shell:startup` klasöründen silebilirsiniz.

## Kullanım

1. VGA kablosunu takın, `Win + P` → **Genişlet** (Sunucu Görünümü) veya **Çoğalt**.
2. Masaüstündeki **Projeksiyon Ayari** kısayolunu açın.
3. "Mevcut" satırından şu anki çözünürlüğü görün.
4. Kırpma varsa:
   - Yüksek modlardan başlayın (liste zaten yüksekten aşağı sıralı).
   - `▲ Yukarı` / `▼ Aşağı` ile adım adım deneyin veya hazır tuşlara basın.
   - `Kenar Testi` ile dört kenarın tam göründüğünü doğrulayın.
5. Sunumu `F5` ile başlatın.

Görüntü hiç gelmiyorsa (çok eski 800×600 cihazlar) `1024 x 768` tuşuna basın veya `Geri Al`'ı kullanın.

## Ayar dosyaları

Kişisel ayarlar kullanıcı klasöründe tutulur ve depoya dahil edilmez:

- `%LOCALAPPDATA%\projeksiyon\otomatik.json` — otomatik uygulama açık/kapalı ve kayıtlı mod.
- `%LOCALAPPDATA%\projeksiyon\otomatik.log` — izleyici kayıtları.
- `%LOCALAPPDATA%\projeksiyon\son-mod.txt` — son kullanılan mod.

İzleyiciyi ekranı değiştirmeden test etmek için:

```powershell
powershell -File projeksiyon-otomatik.ps1 -TestNoApply
```

## Gereksinimler

- Windows 10 / 11
- PowerShell 5.1 (Windows ile birlikte gelir)
- wscript.exe (Windows ile birlikte gelir)

## Güvenlik ve sorumluluk

- Betikler `ChangeDisplaySettingsEx` ile **ikinci ekranın** çözünürlüğünü değiştirir; birincil ekranınıza dokunmaz.
- Başlatıcılar `-ExecutionPolicy Bypass` kullanır; böylece imzasız yerel betik çalıştırılabilir. Kaynak kodu okuyup doğrulayabilirsiniz.
- Otomatik başlatma varsayılan olarak kurulmaz; `-OtomatikBaslatma` ile açıkça etkinleştirilir.
- Yazılım "olduğu gibi" ("AS IS") sunulur; projeksiyon donanımına özel davranışlardan sorumluluk kabul edilmez.

## 📄 Lisans

MIT — bkz. [LICENSE](LICENSE).

---

[![💬 Telegram'dan yazın](https://img.shields.io/badge/Telegram%27den%20yaz%C4%B1n-%F0%9F%92%AC%20%40yeb__dbm-26A5E4?logo=telegram&logoColor=white)](https://t.me/yeb_dbm)
