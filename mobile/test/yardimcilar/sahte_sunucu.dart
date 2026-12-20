import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:mobile/models/enumlar.dart';
import 'package:mobile/models/sefer.dart';
import 'package:mobile/services/api_servisi.dart';
import 'package:mobile/services/oturum_saglayici.dart';

/// Gerçek sunucu yerine verilen cevapları dönen API servisi. Anahtarlar
/// "POST /api/biletler" biçimindedir; gelen istekler [istekler]de saklanır.
class SahteSunucu {
  final Map<String, (int, Object?) Function(http.Request istek)> cevaplar;
  final List<http.Request> istekler = [];

  SahteSunucu(this.cevaplar);

  late final ApiServisi api = ApiServisi(
    baseUrl: 'http://test.local',
    client: MockClient((istek) async {
      istekler.add(istek);
      final cevap = cevaplar['${istek.method} ${istek.url.path}'];
      if (cevap == null) return http.Response('', 404);
      final (kod, govde) = cevap(istek);
      return http.Response.bytes(utf8.encode(jsonEncode(govde)), kod);
    }),
  );

  int istekSayisi(String anahtar) =>
      istekler.where((i) => '${i.method} ${i.url.path}' == anahtar).length;
}

/// Giriş yapılmış oturum; token ve kullanıcı doğrudan sunucudan alınmış gibi.
Future<OturumSaglayici> girisliOturum(
  SahteSunucu sunucu, {
  List<String> roller = const ['Yolcu'],
}) async {
  sunucu.cevaplar['POST /api/hesap/giris'] = (_) => (
    200,
    {
      'token': 'deneme-token',
      'gecerlilikBitisi': '2030-01-01T00:00:00Z',
      'kullanici': {
        'id': '1',
        'ad': 'Ayşe',
        'soyad': 'Yılmaz',
        'eposta': 'ayse@ornek.com',
        'telefon': '05321234567',
        'roller': roller,
      },
    },
  );
  final oturum = OturumSaglayici(apiServisi: sunucu.api);
  await oturum.girisYap(eposta: 'ayse@ornek.com', sifre: 'Sifre123');
  return oturum;
}

/// Sunucunun bilet cevabı (BiletDto)
Map<String, dynamic> biletJson({
  int id = 1,
  String pnr = 'SB2K7P',
  int koltukNo = 3,
  int durumId = 0,
  int seferDurumId = 0,
  bool iptalEdilebilir = true,
  String kalkis = '2030-11-20T09:30:00',
}) => {
  'id': id,
  'odemeId': 1,
  'pnrKodu': pnr,
  'koltukNo': koltukNo,
  'yolcuAd': 'Ayşe',
  'yolcuSoyad': 'Yılmaz',
  'tcKimlikNo': '100******46',
  'cinsiyet': 2,
  'ucret': 500.0,
  'durumId': durumId,
  'satisTarihi': '2026-12-13T10:00:00',
  'iptalEdilebilir': iptalEdilebilir,
  'sefer': {
    'id': 1,
    'firmaAd': 'Anadolu Ekspres',
    'firmaLogoUrl': null,
    'otobusPlaka': '06 ABC 123',
    'kalkisSehirAd': 'Ankara',
    'varisSehirAd': 'İstanbul',
    'kalkisZamani': kalkis,
    'tahminiVarisZamani': kalkis,
    'durumId': seferDurumId,
  },
};

Sefer ornekSefer({
  int id = 1,
  int firmaId = 1,
  String firmaAd = 'Anadolu Ekspres',
  KoltukDuzeni koltukDuzeni = KoltukDuzeni.ikiArtiIki,
  DateTime? kalkis,
  Duration sure = const Duration(hours: 5, minutes: 30),
  double fiyat = 500,
}) {
  final kalkisZamani = kalkis ?? DateTime(2026, 11, 20, 9, 30);
  return Sefer(
    id: id,
    firmaId: firmaId,
    firmaAd: firmaAd,
    otobusId: 10 + id,
    koltukDuzeni: koltukDuzeni,
    kalkisSehirId: 6,
    kalkisSehirAd: 'Ankara',
    varisSehirId: 34,
    varisSehirAd: 'İstanbul',
    kalkisZamani: kalkisZamani,
    tahminiVarisZamani: kalkisZamani.add(sure),
    fiyat: fiyat,
  );
}
