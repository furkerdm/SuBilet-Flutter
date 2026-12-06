import 'enumlar.dart';
import 'json_yardimcilari.dart';

/// `GET /api/seferler` cevabındaki sefer. Alan adları API ile aynıdır.
class Sefer {
  final int id;
  final int firmaId;
  final String firmaAd;
  final String? firmaLogoUrl;
  final int otobusId;
  final String otobusPlaka;
  final KoltukDuzeni koltukDuzeni;

  /// Sunucudan gelmeyen örnek veride boş kalır
  final int? koltukSayisi;
  final int? bosKoltukSayisi;
  final List<String> ozellikler;
  final int kalkisSehirId;
  final String kalkisSehirAd;
  final int varisSehirId;
  final String varisSehirAd;
  final DateTime kalkisZamani;
  final DateTime tahminiVarisZamani;
  final double fiyat;
  final SeferDurumu durum;

  Sefer({
    required this.id,
    required this.firmaId,
    required this.firmaAd,
    this.firmaLogoUrl,
    required this.otobusId,
    this.otobusPlaka = '',
    required this.koltukDuzeni,
    this.koltukSayisi,
    this.bosKoltukSayisi,
    this.ozellikler = const [],
    required this.kalkisSehirId,
    required this.kalkisSehirAd,
    required this.varisSehirId,
    required this.varisSehirAd,
    required this.kalkisZamani,
    required this.tahminiVarisZamani,
    required this.fiyat,
    this.durum = SeferDurumu.aktif,
  });

  // API durumu iki alanla gönderir: `durumId` (sayı) ve `durum` (metin). Sayı kullanılır.
  factory Sefer.fromJson(Map<String, dynamic> json) => Sefer(
    id: json['id'] as int,
    firmaId: json['firmaId'] as int,
    firmaAd: json['firmaAd'] as String,
    firmaLogoUrl: json['firmaLogoUrl'] as String?,
    otobusId: json['otobusId'] as int,
    otobusPlaka: json['otobusPlaka'] as String? ?? '',
    koltukDuzeni: KoltukDuzeni.fromJson(json['koltukDuzeni']),
    koltukSayisi: json['koltukSayisi'] as int?,
    bosKoltukSayisi: json['bosKoltukSayisi'] as int?,
    ozellikler: (json['ozellikler'] as List<dynamic>? ?? const [])
        .cast<String>(),
    kalkisSehirId: json['kalkisSehirId'] as int,
    kalkisSehirAd: json['kalkisSehirAd'] as String,
    varisSehirId: json['varisSehirId'] as int,
    varisSehirAd: json['varisSehirAd'] as String,
    kalkisZamani: jsonTarih(json['kalkisZamani']),
    tahminiVarisZamani: jsonTarih(json['tahminiVarisZamani']),
    fiyat: jsonDouble(json['fiyat']),
    durum: SeferDurumu.fromJson(json['durumId']),
  );

  /// `POST` / `PUT /api/seferler` gövdesi (yönetici paneli, 8. hafta).
  /// Sunucu yalnızca bu alanları okur; adlar ve plakalar kimliklerden bulunur.
  Map<String, dynamic> toJson() => {
    'firmaId': firmaId,
    'otobusId': otobusId,
    'kalkisSehirId': kalkisSehirId,
    'varisSehirId': varisSehirId,
    'kalkisZamani': tarihJson(kalkisZamani),
    'tahminiVarisZamani': tarihJson(tahminiVarisZamani),
    'fiyat': fiyat,
    'durum': durum.deger,
  };
}
