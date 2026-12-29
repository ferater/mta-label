# MTA-Label

Açık kaynak, çok platformlu (**Web, Windows, Linux, macOS, Android**) 2D etiket tasarım ve **sürücüsüz (driverless)** termal yazıcı yazdırma platformu.

## Öne Çıkan Özellikler

- **Sürücüsüz Termal Yazdırma (Raw TCP 9100 / 9200):** Yazıcı sürücüsü gerektirmeden yerel ağdaki termal yazıcılara doğrudan protokol komutları gönderir:
  - **TSPL / TSPL2** (Gainscha GA-2408T yerel protokolü)
  - **Novexx Easy Plug (Group H)** (Novexx / Avery Dennison ALX 924 yerel protokolü)
  - **ZPL II** (Zebra ve ZPL emülasyonlu yazıcılar)
  - **PDF** (tekli rulo veya çoklu A4 sayfa çıktısı)
- **Türkçe Karakter Desteği (Smart Hybrid):** Yazıcıda yerleşik Unicode TTF yoksa Türkçe karakterli (`Ç, Ğ, İ, Ö, Ş, Ü, ç, ğ, ı, ö, ş, ü`) veya serbest açılı metinleri otomatik olarak 1-bit monokrom bitmap'e dönüştürür.
- **Base Şablon → Ürün Varyasyonu Kalıtımı:**
  - Base şablonda yapılan yerleşim değişiklikleri bağlı tüm ürünlere otomatik yansır.
  - Ürün varyasyonları yalnızca kendi verilerini (`{{product_name}}`, `{{gtin}}`, `{{lot}}` vb.) ve isteğe bağlı yerleşim farklarını (override) saklar.
  - Bir üründe yapılan düzen değişikliği tek tıkla **"Base Şablona Kaydet"** ile Base şablona ve tüm kardeş ürünlere aktarılabilir.
- **2D Vektör Etiket Tasarımcısı:**
  - Metin, 1D/2D Barkod (GS1-128, Code128, EAN-13, QR, DataMatrix, Code39, ITF), Kutu/Çerçeve, Çizgi, Tablo, Logo/Görsel
  - Sürükle-bırak & akıllı boş alan yerleştirme, çoklu seçim, son seçilen ögeye göre hizalama, 0°–359° serbest döndürme, döndürülmüş boyutlandırma, Undo/Redo
  - Sürükle-bırak katman sıralama, kilitleme, gizleme ve **baskıdan hariç tutma (`printable`)**
  - Kaydetmeden deneme baskısı alma (taslak snapshot)
- **Değişkenler & Güvenli Seri Sayaçlar:**
  - Öge bazlı **"Yazdırma Ekranında İste"** seçeneği
  - Sayaç başlangıç değeri, artış adımı, hane sayısı, ön/son ek ayarları
  - **Commit-after-send koruması:** Yazıcıya gönderim başarısız olursa veritabanı sayacı boşa ilerlemez; yazdırma ekranında başlangıç numarası kurtarma için değiştirilebilir.
- **Merkezi LAN Print Server & Geçmiş:** SQLite WAL veritabanı, yazıcı bazlı FIFO kuyruk, canlı WebSocket olayları ve yeniden yazdırılabilir baskı geçmişi.

---

## Monorepo Yapısı

Tek Dart Pub Workspace (`pubspec.yaml`) altında modüler olarak ayrılmıştır:

| Paket / Uygulama | Görev |
|---|---|
| `packages/core_contracts` | SOLID arayüzler (`PrinterCompiler`, `PrinterTransport`, `DataSourceAdapter`, repository portları) |
| `packages/label_domain` | Etiket ögeleri, Base/Varyasyon kalıtım motoru, değişken/tarih/sayaç çözümleyici, GS1-128 doğrulama, 2D barkod boyutlandırma |
| `packages/label_raster` | Pure-Dart TTF metin ve görsel 1-bit monokrom rasterleştirici (dithering + serbest açı) |
| `packages/compiler_tspl` | TSPL / TSPL2 derleyici ve `<ESC>!?` durum çözümleyici |
| `packages/compiler_zpl` | ZPL II derleyici ve `~HS` durum çözümleyici |
| `packages/compiler_easyplug` | Novexx Easy Plug (Group H) derleyici ve `#!X0` durum çözümleyici |
| `packages/compiler_pdf` | Vektör PDF ve çoklu A4 sayfa derleyici |
| `packages/transport_tcp` | Raw TCP soket (9100/9200) taşıyıcı |
| `packages/data_sources` | CSV, Excel (`.xlsx`) ve JSON toplu veri bağlama adaptörleri |
| `packages/api_contracts` | Sunucu ve istemci arasında paylaşılan tipli REST/WebSocket DTO'ları |
| `packages/server_db` | Drift (SQLite WAL / PostgreSQL taşınabilir) veritabanı katmanı |
| `apps/print_server` | Pure-Dart merkezi LAN Print Server + Flutter Web statik sunucusu |
| `apps/studio_app` | Flutter istemci uygulaması (Web, Windows, Linux, Android) |

---

## Sistem Gereksinimleri

- **Git**
- **Flutter SDK** (stable, Dart SDK `>= 3.10.0` ile birlikte gelir)
  - Doğrulanan sürüm: Flutter `3.50.x` / Dart `3.14.x`
- **Türkçe Unicode TTF Fontu** (sunucu rasterleştirme için):
  - Windows: `C:\Windows\Fonts\arial.ttf` (varsayılan olarak otomatik bulunur)
  - Linux: `/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf` (`fonts-dejavu-core` paketi)
- *(İsteğe bağlı — yerel masaüstü build için)*
  - **Windows:** Visual Studio 2022 ("Desktop development with C++" iş yükü)
  - **Linux:** `clang`, `cmake`, `ninja-build`, `pkg-config`, `libgtk-3-dev`

---

## Windows Kurulum ve Çalıştırma (PowerShell)

### 1. Ortamın Hazırlanması

1. **Git** ve **Flutter SDK** (stable) kurun ve `flutter\bin` klasörünü sistem `PATH` değişkenine ekleyin.
   - Resmi kurulum: https://docs.flutter.dev/get-started/install/windows
2. Yeni bir PowerShell penceresinde kurulumu doğrulayın:
   ```powershell
   git --version
   flutter --version
   dart --version
   flutter doctor
   ```

### 2. Projeyi İndirme ve Bağımlılıkları Yükleme

```powershell
git clone <REPO_URL> mta-label
Set-Location mta-label
dart pub get
```

> Not: `packages/server_db` içinde Drift şemasında değişiklik yaparsanız kod üretimini şu komutla yenileyebilirsiniz (normal kurulumda üretilmiş dosyalar zaten depoda hazırdır):
> ```powershell
> Set-Location packages\server_db
> dart run build_runner build
> Set-Location ..\..
> ```

### 3. Web Arayüzünü Derleme (Çevrimdışı / Aynı Köken)

Print Server'ın doğrudan sunabilmesi için Flutter Web arayüzünü çevrimdışı CanvasKit paketiyle derleyin:

```powershell
Set-Location apps\studio_app
flutter build web --no-web-resources-cdn --pwa-strategy=none
Set-Location ..\..
```

> **Neden `--no-web-resources-cdn`?** İnternet erişimi olmayan fabrika/atölye yerel ağlarında (LAN) harici Google CDN bağımlılığı olmadan açılmasını ve bundled Roboto fontlarıyla Türkçe karakterlerin kusursuz görünmesini sağlar.

### 4. Print Server + Web Arayüzünü Başlatma

PowerShell'de aşağıdaki komutla merkezi sunucuyu başlatın (8080 portu başka bir uygulama tarafından kullanılıyorsa `PORT='8090'` gibi uygun bir port seçebilirsiniz):

```powershell
$env:HOST    = '0.0.0.0'
$env:PORT    = '8090'
$env:DB_PATH = "$PWD\data\mta_label.db"
$env:WEB_DIR = "$PWD\apps\studio_app\build\web"

Set-Location apps\print_server
dart run bin/server.dart
```

Sunucu açıldığında çıktıda benzer satırları göreceksiniz:
```text
MTA-Label Print Server listening on http://0.0.0.0:8090
SQLite WAL DB : C:\...\mta-label\data\mta_label.db
Flutter Web   : C:\...\mta-label\apps\studio_app\build\web
Compilers     : zpl, tspl, easyplug, pdf
Unicode TTF   : loaded (...)
```

Ardından tarayıcıdan açın:
- Bu bilgisayardan: `http://localhost:8090`
- Aynı yerel ağdaki diğer bilgisayar/tablet/telefonlardan: `http://<SUNUCU_IP>:8090`

> **Windows Güvenlik Duvarı (LAN erişimi için):** Ağdaki diğer cihazlardan erişmek isterseniz PowerShell'i Yönetici olarak açıp seçtiğiniz portu açın:
> ```powershell
> New-NetFirewallRule -DisplayName "MTA-Label Server" -Direction Inbound -Protocol TCP -LocalPort 8090 -Action Allow
> ```

### 5. İsteğe Bağlı: Windows Yerel Masaüstü Uygulaması

Web arayüzüne ek olarak yerel Windows uygulaması olarak da çalıştırabilir veya derleyebilirsiniz:

```powershell
Set-Location apps\studio_app
# Geliştirme modunda çalıştır
flutter run -d windows

# Release paket oluştur (apps/studio_app/build/windows/x64/runner/Release/)
flutter build windows
```

---

## Linux (Ubuntu / Debian) Kurulum ve Çalıştırma (Bash)

### 1. Sistem Bağımlılıkları ve Flutter Kurulumu

```bash
sudo apt update
sudo apt install -y curl git unzip xz-utils zip libglu1-mesa fonts-dejavu-core libsqlite3-0
```

*(İsteğe bağlı — yerel Linux masaüstü uygulaması derlemek isterseniz ekleyin:)*
```bash
sudo apt install -y clang cmake ninja-build pkg-config libgtk-3-dev
```

Flutter SDK (stable) kurulumu:
```bash
git clone https://github.com/flutter/flutter.git -b stable "$HOME/flutter"
echo 'export PATH="$HOME/flutter/bin:$PATH"' >> ~/.bashrc
source ~/.bashrc

flutter --version
dart --version
flutter doctor
```

### 2. Projeyi İndirme ve Bağımlılıkları Yükleme

```bash
git clone <REPO_URL> mta-label
cd mta-label
dart pub get
```

### 3. Web Arayüzünü Derleme (Çevrimdışı)

```bash
cd apps/studio_app
flutter build web --no-web-resources-cdn --pwa-strategy=none
cd ../..
```

### 4. Print Server + Web Arayüzünü Başlatma

```bash
export HOST=0.0.0.0
export PORT=8090
export DB_PATH="$(pwd)/data/mta_label.db"
export WEB_DIR="$(pwd)/apps/studio_app/build/web"
export FONT_PATH="/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"

cd apps/print_server
dart run bin/server.dart
```

Tarayıcıdan açın: `http://localhost:8090` (veya LAN üzerinden `http://<SUNUCU_IP>:8090`).

### 5. İsteğe Bağlı: Linux'ta Kalıcı `systemd` Servisi Olarak Çalıştırma

Önce sunucuyu tek başına çalışabilir native bundle olarak derleyin:

```bash
cd apps/print_server
dart build cli -t bin/server.dart -o /opt/mta-label/server_bundle
```

Web derlemesini kopyalayın ve veri klasörünü oluşturun:
```bash
sudo mkdir -p /opt/mta-label/data /opt/mta-label/web_dist
sudo cp -r apps/studio_app/build/web/* /opt/mta-label/web_dist/
```

`/etc/systemd/system/mta-label.service` dosyasını oluşturun:
```ini
[Unit]
Description=MTA-Label Print Server
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
WorkingDirectory=/opt/mta-label
Environment=HOST=0.0.0.0
Environment=PORT=8090
Environment=DB_PATH=/opt/mta-label/data/mta_label.db
Environment=WEB_DIR=/opt/mta-label/web_dist
Environment=FONT_PATH=/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf
ExecStart=/opt/mta-label/server_bundle/bin/server
Restart=on-failure
RestartSec=3

[Install]
WantedBy=multi-user.target
```

Servisi etkinleştirip başlatın:
```bash
sudo systemctl daemon-reload
sudo systemctl enable --now mta-label
sudo systemctl status mta-label
```

### 6. İsteğe Bağlı: Linux Masaüstü veya Android APK Derleme

```bash
cd apps/studio_app

# Linux masaüstü
flutter run -d linux
flutter build linux

# Android APK
flutter build apk --release
```

---

## Docker ile Çalıştırma (Opsiyonel)

Önce Flutter Web arayüzünü derleyin (`apps/studio_app/build/web`), ardından sunucu imajını oluşturup çalıştırın:

```bash
# İmajı oluştur
docker build -f docker/Dockerfile -t mta-label-server .

# Kalıcı veritabanı ve Web arayüzü ile başlat
docker run -d \
  --name mta-label \
  --restart unless-stopped \
  -p 8090:8080 \
  -v mta_label_data:/app/data \
  -v "$(pwd)/apps/studio_app/build/web:/app/web_dist:ro" \
  mta-label-server
```

---

## Sunucu Ortam Değişkenleri

`apps/print_server/bin/server.dart` tarafından okunan ortam değişkenleri:

| Değişken | Varsayılan | Açıklama |
|---|---|---|
| `HOST` | `0.0.0.0` | Dinlenecek ağ arayüzü (`0.0.0.0` tüm LAN arayüzlerini dinler) |
| `PORT` | `8080` | HTTP + WebSocket portu (örn. `8090`) |
| `DB_PATH` | `./data/mta_label.db` | SQLite WAL veritabanı dosya yolu (üst klasör otomatik oluşturulur) |
| `WEB_DIR` | `./web_dist` | Derlenmiş Flutter Web (`build/web`) klasör yolu |
| `FONT_PATH` | *(otomatik)* | Türkçe Unicode TTF font yolu. Boş bırakılırsa sırayla Windows `arial.ttf`, Linux `DejaVuSans.ttf`, macOS `Arial.ttf` aranır |

---

## Statik Analiz ve Testleri Çalıştırma

> **Önemli:** `packages/server_db` ve `apps/print_server` paketleri `sqlite3` Native Assets kullandığı için testleri kendi klasörlerinin içinden çalıştırılmalıdır.

### Windows (PowerShell)

```powershell
# 1. Pure-Dart paketler ve sunucu analizi + testleri
dart analyze packages apps/print_server
dart test packages/label_domain packages/compiler_tspl packages/compiler_zpl packages/compiler_easyplug packages/compiler_pdf

# 2. Veritabanı ve Print Server entegrasyon testleri (kendi klasörlerinden)
Push-Location packages\server_db; dart test; Pop-Location
Push-Location apps\print_server; dart test; Pop-Location

# 3. Flutter Studio uygulaması analiz + widget & geometri testleri
Push-Location apps\studio_app; flutter analyze; flutter test; Pop-Location
```

### Linux (Bash)

```bash
# 1. Pure-Dart paketler ve sunucu analizi + testleri
dart analyze packages apps/print_server
dart test packages/label_domain packages/compiler_tspl packages/compiler_zpl packages/compiler_easyplug packages/compiler_pdf

# 2. Veritabanı ve Print Server entegrasyon testleri
(cd packages/server_db && dart test)
(cd apps/print_server && dart test)

# 3. Flutter Studio uygulaması analiz + testler
(cd apps/studio_app && flutter analyze && flutter test)
```

---

## Sık Karşılaşılan Sorunlar

- **Port zaten kullanımda (`Address already in use`):** `PORT` ortam değişkenini boş bir porta (ör. `8090`) ayarlayın.
- **Türkçe karakterler termal yazıcıda bozuk çıkıyor:** Sunucu açılış logunda `Unicode TTF : loaded (...)` satırını doğrulayın. Linux'ta `fonts-dejavu-core` kurulu değilse kurun veya `FONT_PATH` ile geçerli bir `.ttf` dosya yolu verin.
- **Yazıcıya bağlanılamıyor:** Yazıcının statik IP adresini ve ham TCP portunu (genellikle `9100`, bazı Gainscha cihazlarda `9200`) **Yazıcılar** sekmesindeki **Bağlantıyı Test Et** butonuyla doğrulayın.
- **Web arayüzünde eski sürüm görünüyor:** `flutter build web --no-web-resources-cdn --pwa-strategy=none` sonrası tarayıcıda **`Ctrl + F5`** (sert yenileme) yapın.
