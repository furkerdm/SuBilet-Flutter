import 'enumlar.dart';
import 'json_yardimcilari.dart';

/// Biletlerim ekranındaki sekmeler
enum BiletGrubu { aktif, gecmis, iptal }

/// `GET /api/biletler`, `GET /api/biletler/sorgula` ve iptal cevabındaki bilet.
/// Alan adları API ile aynıdır.
class Bilet {
  final int id;
  final int odemeId;
  final String pnrKodu;
  final int koltukNo;
  final String yolcuAd;
  final String yolcuSoyad;

  /// PNR sorgulamasında (giriş yapılmadan) maskeli gelir: 100******46
  final String tcKimlikNo;
  final Cinsiyet cinsiyet;
  final double ucret;
  final BiletDurumu durum;
  final DateTime satisTarihi;

  /// Sunucunun iptal kuralına göre (kalkışa en az 1 saat); iptal düğmesi bununla gösterilir
  final bool iptalEdilebilir;
  final BiletSeferi sefer;

  Bilet({
    required this.id,
    required this.odemeId,
    required this.pnrKodu,
    required this.koltukNo,
    required this.yolcuAd,
    required this.yolcuSoyad,
    required this.tcKimlikNo,
    required this.cinsiyet,
    required this.ucret,
    this.durum = BiletDurumu.aktif,
    required this.satisTarihi,
    this.iptalEdilebilir = false,
    required this.sefer,
  });

  String get yolcuAdSoyad => '$yolcuAd $yolcuSoyad';

  /// Bilet aktif olsa da seferi iptal edilmişse yolcu bunu görmelidir
  String get durumMetni =>
      durum == BiletDurumu.aktif && sefer.durum == SeferDurumu.iptal
      ? 'Sefer İptal'
      : durum.gorunenAd;

  /// QR kodun içeriği; web'deki PDF biletle (BiletPdfServisi.QrKodUret) harfi
  /// harfine aynıdır, biri değişirse diğeri de değişmelidir.
  String get qrIcerigi {
    String iki(int s) => s.toString().padLeft(2, '0');
    final k = sefer.kalkisZamani;
    final tarih =
        '${iki(k.day)}.${iki(k.month)}.${k.year} ${iki(k.hour)}:${iki(k.minute)}';
    return 'SUBILET|PNR:$pnrKodu|YOLCU:$yolcuAdSoyad'
        '|GUZERGAH:${sefer.kalkisSehirAd}-${sefer.varisSehirAd}'
        '|TARIH:$tarih|KOLTUK:$koltukNo';
  }

  /// İptal edilen bilet ya da iptal edilen seferin bileti "İptal",
  /// kalkışı geçmiş bilet "Geçmiş" sekmesindedir (web'deki Biletlerim ile aynı kural).
  BiletGrubu grup(DateTime simdi) {
    if (durum == BiletDurumu.iptal || sefer.durum == SeferDurumu.iptal) {
      return BiletGrubu.iptal;
    }
    if (!sefer.kalkisZamani.isAfter(simdi) ||
        sefer.durum == SeferDurumu.tamamlandi) {
      return BiletGrubu.gecmis;
    }
    return BiletGrubu.aktif;
  }

  factory Bilet.fromJson(Map<String, dynamic> json) => Bilet(
    id: json['id'] as int,
    odemeId: json['odemeId'] as int,
    pnrKodu: json['pnrKodu'] as String,
    koltukNo: json['koltukNo'] as int,
    yolcuAd: json['yolcuAd'] as String,
    yolcuSoyad: json['yolcuSoyad'] as String,
    tcKimlikNo: json['tcKimlikNo'] as String,
    cinsiyet: Cinsiyet.fromJson(json['cinsiyet']),
    ucret: jsonDouble(json['ucret']),
    durum: BiletDurumu.fromJson(json['durumId']),
    satisTarihi: jsonTarih(json['satisTarihi']),
    iptalEdilebilir: json['iptalEdilebilir'] as bool? ?? false,
    sefer: BiletSeferi.fromJson(json['sefer'] as Map<String, dynamic>),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'odemeId': odemeId,
    'pnrKodu': pnrKodu,
    'koltukNo': koltukNo,
    'yolcuAd': yolcuAd,
    'yolcuSoyad': yolcuSoyad,
    'tcKimlikNo': tcKimlikNo,
    'cinsiyet': cinsiyet.deger,
    'ucret': ucret,
    'durumId': durum.deger,
    'satisTarihi': tarihJson(satisTarihi),
    'iptalEdilebilir': iptalEdilebilir,
    'sefer': sefer.toJson(),
  };
}

/// Biletin içindeki sefer özeti
class BiletSeferi {
  final int id;
  final String firmaAd;
  final String? firmaLogoUrl;
  final String otobusPlaka;
  final String kalkisSehirAd;
  final String varisSehirAd;
  final DateTime kalkisZamani;
  final DateTime tahminiVarisZamani;
  final SeferDurumu durum;

  BiletSeferi({
    required this.id,
    required this.firmaAd,
    this.firmaLogoUrl,
    required this.otobusPlaka,
    required this.kalkisSehirAd,
    required this.varisSehirAd,
    required this.kalkisZamani,
    required this.tahminiVarisZamani,
    this.durum = SeferDurumu.aktif,
  });

  factory BiletSeferi.fromJson(Map<String, dynamic> json) => BiletSeferi(
    id: json['id'] as int,
    firmaAd: json['firmaAd'] as String,
    firmaLogoUrl: json['firmaLogoUrl'] as String?,
    otobusPlaka: json['otobusPlaka'] as String? ?? '',
    kalkisSehirAd: json['kalkisSehirAd'] as String,
    varisSehirAd: json['varisSehirAd'] as String,
    kalkisZamani: jsonTarih(json['kalkisZamani']),
    tahminiVarisZamani: jsonTarih(json['tahminiVarisZamani']),
    durum: SeferDurumu.fromJson(json['durumId']),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'firmaAd': firmaAd,
    'firmaLogoUrl': firmaLogoUrl,
    'otobusPlaka': otobusPlaka,
    'kalkisSehirAd': kalkisSehirAd,
    'varisSehirAd': varisSehirAd,
    'kalkisZamani': tarihJson(kalkisZamani),
    'tahminiVarisZamani': tarihJson(tahminiVarisZamani),
    'durumId': durum.deger,
  };
}
