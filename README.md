# ŞuBilet – Çevrim İçi Otobüs Bileti Satış Mobil Uygulaması

BLM4587 iOS ile Mobil Uygulama Geliştirme I (Flutter) dersi dönem projesi (2026–2027 Güz).

ŞuBilet Mobil, Türkiye genelindeki otobüs firmalarının seferlerini tek bir çatı altında toplayarak kullanıcıların şehirlerarası sefer arayıp karşılaştırabildiği, interaktif koltuk planı üzerinden seçim yapıp bilet alabildiği bir mobil pazar yeri uygulamasıdır. Proje; Flutter mobil istemcisi ile C# ASP.NET Core Web API arka uç servisinin entegrasyonu üzerine kuruludur.

Arka uç, ŞuBilet web projesiyle **ortaktır** ve [semihtakilan/SuBilet](https://github.com/semihtakilan/SuBilet) deposunda geliştirilir. Web sitesi ve mobil uygulama aynı API'yi ve aynı PostgreSQL veritabanını kullanır; mobilin ihtiyaç duyduğu uç noktalar o depoya eklenir. Bu depoda yalnızca Flutter uygulaması bulunur.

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

### 1. Gereksinimleri kurun

- **Flutter SDK:** Flutter 3.47.9 veya üstü (stable, Dart 3.13.7+). Kontrol: `flutter --version`; eskiyse `flutter upgrade`
- **Android Geliştirme Ortamı:** Android Studio, Android SDK Build-Tools ve Android Emulator
- **Ortam kontrolü:** `flutter doctor` komutunun sorunsuz olduğunu doğrulayın.

### 2. Projeyi indirin

```bash
git clone https://github.com/furkerdm/SuBilet-Flutter.git
cd SuBilet-Flutter/mobile
```

### 3. Paketleri yükleyin

```bash
flutter pub get
```

### 4. Uygulamayı başlatın

Bir Android emülatör, iOS simülatörü veya fiziksel cihaz bağlıyken:

```bash
flutter run        # birden fazla cihaz varsa: flutter run -d <cihaz kimliği>
```

### 5. Ortak arka ucu çalıştırın (6. haftadan itibaren)

Uygulama 6. haftadan itibaren verileri ortak Web API'den alır. Arka ucu kurmak için [web deposunun README'sindeki](https://github.com/semihtakilan/SuBilet#kurulum-sıfırdan) adımları izleyin ve `dotnet run --launch-profile https` ile başlatın. Uygulama, bilgisayardaki API'ye `https://localhost:7107` üzerinden bağlanır. Debug derlemede yerel sunucunun geliştirme sertifikası kabul edilir; ayrıca bir ayar gerekmez.

- **Android emülatör:** Bilgisayardaki API'ye `https://10.0.2.2:7107` ile ulaşılır; uygulama bu adresi kendisi seçer.
- **iOS simülatörü:** `https://localhost:7107` kullanılır. İlk derlemeden önce CocoaPods kurulu olmalıdır (`brew install cocoapods`).
- **Gerçek cihaz:** Telefon ve bilgisayar aynı ağda olmalı. Arka ucu `dotnet run --urls https://0.0.0.0:7107` ile başlatın; `lib/services/api_servisi.dart` içinde `gercekCihazKullan` değerini `true`, `yerelIp` değerini bilgisayarın yerel IP adresi yapın.

## Proje Yapısı

Bu depoda yalnızca Flutter uygulaması bulunur. Arka uç (Web API ve veritabanı migration'ları) web projesiyle ortaktır ve [semihtakilan/SuBilet](https://github.com/semihtakilan/SuBilet) deposundadır.

```text
SuBilet-Flutter/
└── mobile/                      # Flutter mobil uygulaması (paket adı: mobile)
    ├── lib/
    │   ├── main.dart            # Başlangıç noktası, Material 3 teması, Sefer Arama ekranı
    │   ├── models/              # (3. haftadan itibaren) Sefer, Bilet veri modelleri
    │   ├── services/            # (6. haftadan itibaren) ApiServisi, http entegrasyonu
    │   ├── pages/               # Sefer listesi, koltuk seçimi, biletlerim, yönetim sayfaları
    │   └── widgets/             # Tekrar kullanılabilir arayüz bileşenleri
    └── pubspec.yaml             # Paket bağımlılıkları ve varlık ayarları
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
| 8 | Semih TAKILAN | Yönetici (Admin) paneli (özet sayaçları) ve sefer ekleme/düzenleme/silme; bilet detayında PNR içeren QR kod (`qr_flutter`); profil sayfası ve kalıcı açık/koyu tema tercihi | Devam ediyor (QR kodlu bilet detayı, profil ve tema tamam; yönetici paneli ve sefer yönetimi bekliyor) |
| 9 | Semih TAKILAN | Uçtan uca testler, farklı ekran boyutlarında taşma kontrolleri, `README.md` tamamlanması; 2. Sınıf İçi Gösterim (23 Aralık) ve final teslimi | – |
