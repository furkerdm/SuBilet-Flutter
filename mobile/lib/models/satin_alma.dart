import 'json_yardimcilari.dart';
import 'yolcu_bilgisi.dart';

/// `POST /api/biletler` isteği. Kart numarası ve CVV telefondan çıkmaz,
/// yalnızca son 4 hane gönderilir. Fiyat gönderilmez; sunucu seferin fiyatını kullanır.
class SatinAlmaIstegi {
  final int seferId;
  final String kartSonDortHane;
  final String iletisimEposta;
  final String iletisimTelefon;
  final List<YolcuBilgisi> yolcular;

  const SatinAlmaIstegi({
    required this.seferId,
    required this.kartSonDortHane,
    required this.iletisimEposta,
    required this.iletisimTelefon,
    required this.yolcular,
  });

  Map<String, dynamic> toJson() => {
    'seferId': seferId,
    'kartSonDortHane': kartSonDortHane,
    'iletisimEposta': iletisimEposta.trim(),
    'iletisimTelefon': iletisimTelefon.trim(),
    'yolcular': [for (final y in yolcular) y.toJson()],
  };
}

/// `POST /api/biletler` başarılı cevabı (201): her koltuğun sunucuda üretilen PNR'ı
class SatinAlmaYaniti {
  final int odemeId;
  final double toplamTutar;
  final String kartSonDortHane;
  final List<SatilanBilet> biletler;

  const SatinAlmaYaniti({
    required this.odemeId,
    required this.toplamTutar,
    required this.kartSonDortHane,
    required this.biletler,
  });

  factory SatinAlmaYaniti.fromJson(Map<String, dynamic> json) =>
      SatinAlmaYaniti(
        odemeId: json['odemeId'] as int,
        toplamTutar: jsonDouble(json['toplamTutar']),
        kartSonDortHane: json['kartSonDortHane'] as String,
        biletler: [
          for (final b in json['biletler'] as List<dynamic>)
            SatilanBilet.fromJson(b as Map<String, dynamic>),
        ],
      );
}

class SatilanBilet {
  final int id;
  final String pnrKodu;
  final int koltukNo;

  const SatilanBilet({
    required this.id,
    required this.pnrKodu,
    required this.koltukNo,
  });

  factory SatilanBilet.fromJson(Map<String, dynamic> json) => SatilanBilet(
    id: json['id'] as int,
    pnrKodu: json['pnrKodu'] as String,
    koltukNo: json['koltukNo'] as int,
  );
}
