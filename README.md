# ŞuBilet – Çevrim İçi Otobüs Bileti Satış Mobil Uygulaması

BLM4587 iOS ile Mobil Uygulama Geliştirme I (Flutter) dersi dönem projesi (2026–2027 Güz).

ŞuBilet Mobil, Türkiye genelindeki otobüs firmalarının seferlerini tek bir çatı altında toplayarak kullanıcıların şehirlerarası sefer arayıp karşılaştırabildiği, interaktif koltuk planı üzerinden seçim yapıp bilet alabildiği bir mobil pazar yeri uygulamasıdır. Proje; Flutter mobil istemcisi ile C# ASP.NET Core Web API arka uç servisinin entegrasyonu üzerine kuruludur.

Arka uç, ŞuBilet web projesiyle **ortaktır** ve [semihtakilan/SuBilet](https://github.com/semihtakilan/SuBilet) deposunda geliştirilir. Web sitesi ve mobil uygulama aynı API'yi ve aynı PostgreSQL veritabanını kullanır; mobilin ihtiyaç duyduğu uç noktalar o depoya eklenir. Bu depoda yalnızca Flutter uygulaması bulunur.

## Özellikler

| Kim | Ne yapabilir |
|---|---|
| Ziyaretçi | 81 il arasında sefer arama (Bugün, Yarın ya da takvimden tarih); sonuçlarda fiyata ve saate göre sıralama, firma filtresi; koltuk haritası (2+1 / 2+2), koltuk ve yolcu bilgileri; PNR + soyadla bilet sorgulama; açık / koyu tema. Ödeme adımında giriş istenir. |
| Yolcu | Yukarıdakiler + kayıt ve giriş (oturum telefonda saklanır), yan koltuk cinsiyet kuralı, T.C. kimlik no doğrulaması, simüle kart ödemesi (Luhn), PNR'lı onay; Biletlerim (aktif, geçmiş, iptal), kaydırarak bilet iptali (kalkışa 1 saat kalana kadar), QR kodlu bilet detayı, profil |
| Yönetici (Admin) | Yan menüden Yönetici Paneli: şehir, firma, sefer ve bilet sayıları; sefer ekleme, düzenleme, iptal ve silme (firma ve otobüs listeden seçilir) |

Firma Yetkilisi rolü ve satış raporları yalnızca web sitesindedir.

## Ekip

| Ad Soyad | Öğrenci No | GitHub | Lider olduğu haftalar |
|---|---|---|---|
| Furkan ERDEM | 21290636 | [@furkerdm](https://github.com/furkerdm) | 1, 2, 3, 4, 5 |
| Semih TAKILAN | 23291251 | [@semihtakilan](https://github.com/semihtakilan) | 6, 7, 8, 9 |

## Teknolojiler

- **Mobil İstemci:** Flutter 3.x, Dart 3.x, Material 3
- **Mobil Paketler:** `http`, `shared_preferences`, `flutter_secure_storage`, `provider`, `qr_flutter`
- **Arka Uç (web projesiyle ortak):** C# / ASP.NET Core 10 Web API, Swagger / OpenAPI – [semihtakilan/SuBilet](https://github.com/semihtakilan/SuBilet)
- **Veritabanı & ORM (Arka Uç):** PostgreSQL, Entity Framework Core (Code-First migration)
- **Kimlik & Yetkilendirme:** JWT (JSON Web Token), Rol Yönetimi (Admin, Yolcu, Ziyaretçi). Firma Yetkilisi rolü yalnızca web sitesinde kullanılır.

## Kurulum ve Çalıştırma

Uygulama tüm verisini ortak arka uçtan alır: önce arka ucu, sonra uygulamayı çalıştırın.

### 1. Gereksinimleri kurun

- **Flutter SDK:** Flutter 3.47.9 veya üstü (stable, Dart 3.13.7+). Kontrol: `flutter --version`; eskiyse `flutter upgrade`
- **Android:** Android Studio, Android SDK Build-Tools ve Android Emulator
- **iOS (yalnızca Mac):** Xcode ve CocoaPods (`brew install cocoapods`)
- **Arka uç için:** .NET 10 SDK, PostgreSQL ve EF Core aracı (`dotnet tool install --global dotnet-ef`); ayrıntılar web deposunda
- **Ortam kontrolü:** `flutter doctor` komutunun sorunsuz olduğunu doğrulayın.

### 2. Ortak arka ucu çalıştırın

Arka uç [semihtakilan/SuBilet](https://github.com/semihtakilan/SuBilet) deposundadır. [README'sindeki kurulum adımlarını](https://github.com/semihtakilan/SuBilet#kurulum-sıfırdan) izleyin; kısaca:

```bash
git clone https://github.com/semihtakilan/SuBilet.git
cd SuBilet/SuBilet
# Mac (Homebrew): Username=Mac kullanıcı adınız; Windows: Username=postgres;Password=SIFRENIZ
dotnet user-secrets set "ConnectionStrings:SuBiletDb" "Host=localhost;Port=5432;Database=subilet;Username=KULLANICI_ADINIZ"
dotnet user-secrets set "VarsayilanYonetici:Sifre" "SuBilet.2026"
dotnet user-secrets set "Jwt:Anahtar" "$(openssl rand -base64 48)"
dotnet ef database update
dotnet run --launch-profile https
```

API **https://localhost:7107** adresinde açılır; uç noktalar **https://localhost:7107/swagger** sayfasında denenebilir. Development ortamında boş veritabanına örnek seferler, biletler ve aşağıdaki [test hesapları](#test-hesapları) kendiliğinden eklenir. `Jwt:Anahtar` verilmezse arka uç her yeniden başladığında mobildeki oturum düşer.

### 3. Projeyi indirin

```bash
git clone https://github.com/furkerdm/SuBilet-Flutter.git
cd SuBilet-Flutter/mobile
```

### 4. Paketleri yükleyin

```bash
flutter pub get
```

### 5. Uygulamayı başlatın

Bir Android emülatör, iOS simülatörü veya fiziksel cihaz bağlıyken:

```bash
flutter devices    # bağlı cihazları ve kimliklerini listeler
flutter run        # birden fazla cihaz varsa: flutter run -d <cihaz kimliği>
```

### API adresi

Adres `lib/services/api_servisi.dart` içindeki `ApiServisi.varsayilanBaseUrl`'den gelir; emülatör ve simülatörde bir ayar gerekmez.

| Nerede çalışıyor | API adresi | Yapılacak |
|---|---|---|
| iOS simülatörü | `https://localhost:7107` | – |
| Android emülatör | `https://10.0.2.2:7107` (emülatörün bilgisayara ulaştığı adres) | – |
| Gerçek telefon (Android) | `https://<bilgisayarın IP'si>:7107` | Telefon ve bilgisayar aynı ağda olmalı. Arka ucu `dotnet run --launch-profile https --urls https://0.0.0.0:7107` ile başlatın; `api_servisi.dart` içinde `gercekCihazKullan = true` ve `yerelIp` = bilgisayarın yerel IP adresi (`ipconfig getifaddr en0` / `ipconfig`) |

Gerçek iPhone'da adres `localhost` kaldığı için yerel sunucuya ulaşılamaz; iOS'ta simülatör kullanın. Arka ucun geliştirme sertifikası yalnızca **debug** derlemede ve yalnızca bu yerel adresler için kabul edilir; `flutter run --release` ile yerel sunucuya bağlanılamaz.

## Test hesapları

Arka uç Development ortamında boş bir veritabanıyla ilk kez çalışınca eklenir (web README'si: [Örnek veri ve hesaplar](https://github.com/semihtakilan/SuBilet#örnek-veri-ve-hesaplar)).

| E-posta | Şifre | Rol | Mobilde |
|---|---|---|---|
| `yolcu@subilet.com` | `Ornek.2026` | Yolcu (Elif Yıldız) | Biletlerim'de 2 aktif, 1 geçmiş, 1 iptal edilmiş bilet |
| `admin@subilet.com` | Arka uçta `VarsayilanYonetici:Sifre` olarak verdiğiniz şifre (örnekte `SuBilet.2026`) | Admin | Yan menüde **Yönetici Paneli** |
| `firma@subilet.com` | `Ornek.2026` | Firma Yetkilisi | Mobilde yolcu gibi görünür; firma paneli web'dedir |

Yeni bir yolcu hesabı uygulamadaki **Kayıt Ol** ekranından da açılabilir.

**Deneme kartı:** `4111 1111 1111 1111`, son kullanma tarihi bu ay ya da sonrası, CVV herhangi 3 hane. Ödeme simülasyondur; arka uca yalnızca kartın son 4 hanesi gider.

**Kısa deneme:** Ankara → İstanbul, **Yarın** ile ara (örnek veride günde 3 sefer) → sefer ve koltuk seç → yolcu bilgileri (T.C. kimlik no algoritmaya uygun olmalı, ör. `10000000146`) → ödeme, `yolcu@subilet.com` ile giriş → onaydaki PNR → Biletlerim'de bilet, dokununca QR kod → **PNR ile Bilet Sorgula**'da PNR + soyad. Yönetici panelini denemek için çıkış yapıp `admin@subilet.com` ile girin.

## Çalıştırma ve test komutları

`mobile/` klasöründe:

```bash
flutter pub get                    # paketleri yükler
flutter run                        # uygulamayı bağlı cihazda debug modda çalıştırır
flutter run -d <cihaz kimliği>     # belirli bir cihazda (flutter devices)
flutter test                       # widget ve birim testleri (arka uç gerekmez, sahte sunucu kullanılır)
flutter test test/biletlerim_test.dart   # tek bir test dosyası
dart analyze                       # statik analiz (yolda Türkçe karakter varsa flutter analyze yerine)
flutter clean && flutter pub get   # derleme önbelleğini temizler
flutter build apk --debug          # Android için APK (build/app/outputs/flutter-apk/)
```

Arka ucun kendi uçtan uca testleri web deposundadır (`dotnet test`).

## Kullanılan API uç noktaları

| Uç nokta | Ekran |
|---|---|
| `POST /api/hesap/kayit`, `POST /api/hesap/giris`, `GET /api/hesap/ben` | Kayıt, giriş, açılışta oturumun doğrulanması |
| `GET /api/sehirler` | Şehir kimlikleri (arama, yönetici sefer formu) |
| `GET /api/seferler?kalkisSehirId=&varisSehirId=&tarih=` | Sefer sonuçları (yalnızca aktif ve kalkmamış seferler) |
| `GET /api/seferler/{id}/koltuklar` | Koltuk haritası (dolu koltuklar ve cinsiyetleri) |
| `POST /api/biletler` | Ödeme ve bilet satın alma (koltuk bu arada satıldıysa 409) |
| `GET /api/biletler`, `POST /api/biletler/{id}/iptal` | Biletlerim ve iptal |
| `GET /api/biletler/sorgula?pnr=&soyad=` | PNR ile bilet sorgulama (giriş gerekmez) |
| `GET /api/panel/ozet`, `GET /api/panel/firmalar`, `GET /api/panel/otobusler?firmaId=` | Yönetici paneli (yalnızca Admin) |
| `GET`, `POST /api/seferler`, `PUT`, `DELETE /api/seferler/{id}` | Yönetici panelinde sefer listesi, ekleme, düzenleme, silme |

Korumalı uçlara `Authorization: Bearer <token>` başlığı eklenir; 401 gelirse (token süresi dolmuş ya da geçersiz) oturum kapatılır ve kullanıcı yeniden giriş yapar.

## Proje Yapısı

Bu depoda yalnızca Flutter uygulaması bulunur. Arka uç (Web API ve veritabanı migration'ları) web projesiyle ortaktır ve [semihtakilan/SuBilet](https://github.com/semihtakilan/SuBilet) deposundadır.

```text
SuBilet-Flutter/
└── mobile/                          # Flutter mobil uygulaması (paket adı: mobile)
    ├── lib/
    │   ├── main.dart                # Başlangıç, tema, alt menü (Sefer Ara, Biletlerim, Hesabım), yan menü, Sefer Arama ve Biletlerim ekranları
    │   ├── sefer_listesi_sayfasi.dart, koltuk_secimi_sayfasi.dart, yolcu_bilgileri_sayfasi.dart, odeme_sayfasi.dart
    │   │                            # Satın alma akışı: sonuçlar → koltuk → yolcu → ödeme
    │   ├── giris_sayfasi.dart, kayit_sayfasi.dart, profil_sayfasi.dart
    │   ├── bilet_detay_sayfasi.dart, bilet_iptali.dart, pnr_sorgulama_sayfasi.dart
    │   ├── yonetici_paneli_sayfasi.dart   # Yönetici paneli ve sefer formu
    │   ├── models/                  # Sefer, Bilet, Sehir, Otobus, enum'lar; koltuk planı, kart ve iletişim doğrulama
    │   ├── services/                # ApiServisi (http + JWT), OturumSaglayici (provider), TemaSaglayici
    │   └── widgets/                 # Sefer kartı, bilet kartı, koltuk düğmesi, tema seçimi, sözleşme onayı
    ├── test/                        # Widget ve birim testleri; yardimcilar/sahte_sunucu.dart sahte API
    ├── android/, ios/               # Platform projeleri (Android internet izni, iOS CocoaPods ve PrivacyInfo)
    └── pubspec.yaml                 # Paket bağımlılıkları
```

## Sık Karşılaşılan Hatalar

| Hata / Belirti | Sebep / Çözüm |
|---|---|
| `'flutter' is not recognized` | Flutter SDK `bin` dizini ortam değişkenlerindeki (`Path`) listesine eklenmemiş. |
| `No connected devices found` | Bir Android emülatörü ya da iOS simülatörü başlatın (`flutter emulators`). |
| `RenderFlex overflowed by ... pixels` | Arayüz ekrana sığmıyor; taşan widget'ı `Expanded` ile sarın ya da gövdeye `SingleChildScrollView` ekleyin. |
| Değişiklikler ekrana yansımıyor | Arayüz durumunu güncelleyen mantığı `setState(() { ... })` bloğu içine alın. |
| Android derleme hatası (Gradle) | Proje yolunda Türkçe karakter ya da boşluk olmadığından emin olun; `flutter clean` ve `flutter pub get` çalıştırın. |
| `flutter pub get`: "Try using the Flutter SDK version …" | Flutter sürümünüz projenin istediğinden eski; `flutter upgrade` çalıştırın. |
| `flutter analyze` çöküyor (`FormatException: Unexpected end of input`) | Proje yolunda Türkçe karakter var (ör. `ŞuBilet`). Yerine `dart analyze` kullanın ya da projeyi Türkçe karakter içermeyen bir klasöre taşıyın. |
| API'ye bağlanılamıyor (`Connection refused`) | Arka uç çalışmıyor ya da HTTP profiliyle başlatılmış; `dotnet run --launch-profile https` kullanın. |
| Gerçek telefonda bağlantı zaman aşımına uğruyor | Arka uç yalnızca `localhost`'u dinliyor ya da IP yanlış; [API adresi](#api-adresi) tablosundaki adımlar. Mac/Windows güvenlik duvarı 7107 portunu engellememeli. |
| `HandshakeException` / `CERTIFICATE_VERIFY_FAILED` | Release derlemede ya da listede olmayan bir adreste geliştirme sertifikası kabul edilmez; debug derleme (`flutter run`) kullanın. |
| Arama sonucu boş ("Sefer bulunamadı") | Seçilen gün ve güzergâhta aktif sefer yok. Örnek veri Development ortamında boş veritabanına eklenir; Ankara → İstanbul **Yarın** ile deneyin. |
| Her açılışta yeniden giriş isteniyor | Arka uçta `Jwt:Anahtar` verilmemiş, yeniden başlayınca eski token geçersiz oluyor. |
| iOS'ta `pod install` / CocoaPods hatası | `brew install cocoapods`, ardından `cd ios && pod install`. |

## Haftalık İlerleme

| Hafta | Lider | Yapılan / Planlanan İşler | Durum |
|:---:|---|---|:---:|
| 1 | Furkan ERDEM | Mobil proje (`/mobile`), Material 3 tema ve Türkçe yerelleştirme; Scaffold, Row, Column ile Sefer Arama ana ekranı; listeden Nereden/Nereye seçimi, Bugün/Yarın ve Türkçe takvimden tarih seçimi (`ElevatedButton`, `FilledButton`, `OutlinedButton`), SnackBar geri bildirimleri; `setState` ile etkileşim, aynı şehirde pasifleşen arama butonu; widget testleri | Tamamlandı |
| 2 | Furkan ERDEM | Kayıt (ad, soyad, e-posta, cep telefonu, şifre) ve giriş formları; `TextFormField` ve web ile aynı `validator` kuralları; şehir seçimi için `DropdownButton` (81 il), sözleşme onayı için `CheckboxListTile`; `SingleChildScrollView` ile klavye taşma koruması; widget testleri | Tamamlandı |
| 3 | Furkan ERDEM | Veri modelleri (`Sefer`, `Otobus`, `Sehir`, `Bilet`); `ListView.builder` ile sefer sonuç listesi, sefer kartları (`Card`, `ListTile`) ve boş durum tasarımı; fiyat/saat sıralaması ve firma filtresi; widget testleri | Tamamlandı |
| 4 | Furkan ERDEM | `Navigator` ile sayfa geçişi ve veri aktarımı; 2+1 / 2+2 otobüs gövdesi ve koltuk yerleşimi görselleştirmesi, birden fazla koltuk seçimi, yolcu cinsiyeti ve yan koltuk kuralı (`AlertDialog`); 1. Sınıf İçi Gösterim (18 Kasım) | Tamamlandı |
| 5 | Furkan ERDEM | Uygulama iskeleti: `NavigationBar` (alt menü), `Drawer` (yan menü), `IndexedStack`; yolcu bilgileri formu (11 haneli algoritma doğrulamalı T.C. kimlik no, ad, soyad, iletişim), kredi kartı simülasyonu (Luhn); ortak arka uca JWT ile kayıt/giriş uç noktaları | Tamamlandı |
| 6 | Semih TAKILAN | `http` paketi, internet ve geliştirme için HTTP izni; `ApiServisi`, `fromJson`/`toJson`, `FutureBuilder` ile sefer listesi; ortak arka uca koltuk durumu, bilet satın alma, Biletlerim, PNR sorgulama ve iptal uç noktaları | Tamamlandı |
| 7 | Semih TAKILAN | Giriş/kayıt ekranlarının API'ye bağlanması; token için `flutter_secure_storage`, kullanıcı bilgisi için `shared_preferences`, oturum için `provider`; koltuk seçimi ve ödemenin API'ye bağlanması; "Biletlerim" (aktif / geçmiş / iptal), PNR + soyad ile sorgulama ekranı ve bilet iptali (`Dismissible`, `AlertDialog`); koltuk bu arada satıldıysa uyarı ve haritanın yenilenmesi | Tamamlandı |
| 8 | Semih TAKILAN | Yönetici (Admin) paneli (özet sayaçları) ve sefer ekleme/düzenleme/silme; bilet detayında PNR içeren QR kod (`qr_flutter`); profil sayfası ve kalıcı açık/koyu tema tercihi | Tamamlandı |
| 9 | Semih TAKILAN | Uçtan uca testler, farklı ekran boyutlarında taşma kontrolleri, `README.md` tamamlanması; 2. Sınıf İçi Gösterim (23 Aralık) ve final teslimi | Devam ediyor (README tamam; uçtan uca testler ve taşma kontrolleri bekliyor) |
