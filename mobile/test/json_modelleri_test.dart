import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/models/bilet.dart';
import 'package:mobile/models/enumlar.dart';
import 'package:mobile/models/otobus.dart';
import 'package:mobile/models/satin_alma.dart';
import 'package:mobile/models/sefer.dart';
import 'package:mobile/models/sehir.dart';
import 'package:mobile/models/yolcu_bilgisi.dart';

// Örnekler web API'sinin gerçek cevaplarından alındı (6 Aralık 2026, geçici veritabanı).
const seferJson = '''
{"id":900,"firmaId":1,"firmaAd":"Anadolu Ekspres","otobusId":1,"otobusPlaka":"06 ABC 123",
 "kalkisSehirId":6,"kalkisSehirAd":"Ankara","varisSehirId":16,"varisSehirAd":"Bursa",
 "kalkisZamani":"2026-12-09T10:00:00","tahminiVarisZamani":"2026-12-09T16:30:00",
 "fiyat":750.00,"durumId":0,"durum":"Aktif","firmaLogoUrl":null,"koltukDuzeni":1,
 "koltukSayisi":45,"bosKoltukSayisi":44,"ozellikler":["Wi-Fi","Priz"]}
''';

const biletJson = '''
{"id":87,"odemeId":900,"pnrKodu":"TSTIK1","koltukNo":5,"yolcuAd":"Işıl","yolcuSoyad":"IŞIKLI",
 "tcKimlikNo":"100******46","cinsiyet":2,"ucret":750,"durumId":0,"durum":"Aktif",
 "satisTarihi":"2026-12-06T14:46:07.163314","iptalEdilebilir":true,
 "sefer":{"id":900,"firmaAd":"Anadolu Ekspres","firmaLogoUrl":null,"otobusPlaka":"06 ABC 123",
  "kalkisSehirAd":"Ankara","varisSehirAd":"Bursa","kalkisZamani":"2026-12-09T10:00:00",
  "tahminiVarisZamani":"2026-12-09T16:30:00","durumId":0,"durum":"Aktif"}}
''';

Map<String, dynamic> coz(String json) =>
    jsonDecode(json) as Map<String, dynamic>;

void main() {
  group('Sefer', () {
    test('API cevabından okunur', () {
      final sefer = Sefer.fromJson(coz(seferJson));

      expect(sefer.id, 900);
      expect(sefer.firmaAd, 'Anadolu Ekspres');
      expect(sefer.otobusPlaka, '06 ABC 123');
      expect(sefer.kalkisSehirAd, 'Ankara');
      expect(sefer.varisSehirAd, 'Bursa');
      expect(sefer.koltukDuzeni, KoltukDuzeni.ikiArtiBir);
      expect(sefer.koltukSayisi, 45);
      expect(sefer.bosKoltukSayisi, 44);
      expect(sefer.ozellikler, ['Wi-Fi', 'Priz']);
      expect(sefer.kalkisZamani, DateTime(2026, 12, 9, 10));
      expect(sefer.kalkisZamani.isUtc, isFalse);
      expect(sefer.fiyat, 750.0);
      expect(sefer.durum, SeferDurumu.aktif);
      expect(sefer.firmaLogoUrl, isNull);
    });

    test('eski API cevabında olmayan alanlar boş kalır', () {
      final json = coz(seferJson)
        ..remove('koltukSayisi')
        ..remove('bosKoltukSayisi')
        ..remove('ozellikler');
      final sefer = Sefer.fromJson(json);

      expect(sefer.koltukSayisi, isNull);
      expect(sefer.bosKoltukSayisi, isNull);
      expect(sefer.ozellikler, isEmpty);
    });

    test('toJson sunucunun beklediği gövdeyi üretir', () {
      final json = Sefer.fromJson(coz(seferJson)).toJson();

      expect(json, {
        'firmaId': 1,
        'otobusId': 1,
        'kalkisSehirId': 6,
        'varisSehirId': 16,
        'kalkisZamani': '2026-12-09T10:00:00',
        'tahminiVarisZamani': '2026-12-09T16:30:00',
        'fiyat': 750.0,
        'durum': 0,
      });
    });

    test('bilinmeyen durum değeri hata verir', () {
      final json = coz(seferJson)..['durumId'] = 9;
      expect(() => Sefer.fromJson(json), throwsFormatException);
    });
  });

  test('Sehir okunur ve yazılır; plaka kodu sayıdır', () {
    final sehir = Sehir.fromJson(
      coz('{"id":34,"ad":"İstanbul","plakaKodu":34}'),
    );

    expect(sehir.ad, 'İstanbul');
    expect(sehir.plakaKodu, 34);
    expect(sehir.toJson(), {'id': 34, 'ad': 'İstanbul', 'plakaKodu': 34});
  });

  group('Bilet', () {
    test('API cevabından okunur', () {
      final bilet = Bilet.fromJson(coz(biletJson));

      expect(bilet.pnrKodu, 'TSTIK1');
      expect(bilet.yolcuAdSoyad, 'Işıl IŞIKLI');
      expect(bilet.tcKimlikNo, '100******46');
      expect(bilet.cinsiyet, Cinsiyet.kadin);
      expect(bilet.ucret, 750.0);
      expect(bilet.durum, BiletDurumu.aktif);
      expect(bilet.iptalEdilebilir, isTrue);
      expect(bilet.satisTarihi.second, 7);
      expect(bilet.sefer.kalkisSehirAd, 'Ankara');
      expect(bilet.sefer.kalkisZamani, DateTime(2026, 12, 9, 10));
    });

    test('toJson ve fromJson birbirini bozmaz', () {
      final bilet = Bilet.fromJson(coz(biletJson));
      final tekrar = Bilet.fromJson(bilet.toJson());

      expect(tekrar.toJson(), bilet.toJson());
    });

    test('Biletlerim grubu web ile aynı kuralla belirlenir', () {
      final kalkistanOnce = DateTime(2026, 12, 8);
      final kalkistanSonra = DateTime(2026, 12, 10);

      expect(
        Bilet.fromJson(coz(biletJson)).grup(kalkistanOnce),
        BiletGrubu.aktif,
      );
      expect(
        Bilet.fromJson(coz(biletJson)).grup(kalkistanSonra),
        BiletGrubu.gecmis,
      );

      final iptal = coz(biletJson)..['durumId'] = 1;
      expect(Bilet.fromJson(iptal).grup(kalkistanOnce), BiletGrubu.iptal);

      final seferIptal = coz(biletJson);
      (seferIptal['sefer'] as Map<String, dynamic>)['durumId'] = 1;
      expect(Bilet.fromJson(seferIptal).grup(kalkistanSonra), BiletGrubu.iptal);
    });
  });

  test('Otobus okunur ve yazılır', () {
    const json =
        '{"id":3,"firmaId":1,"plaka":"06 FP 777","koltukDuzeni":2,"koltukSayisi":40,"ozellikler":["Wi-Fi"]}';
    final otobus = Otobus.fromJson(coz(json));

    expect(otobus.koltukDuzeni, KoltukDuzeni.ikiArtiIki);
    expect(otobus.toJson(), coz(json));
  });

  group('Satın alma', () {
    test('istek PLAN.md sözleşmesindeki gövdeyi üretir; fiyat ve kart numarası yok', () {
      final istek = SatinAlmaIstegi(
        seferId: 105,
        kartSonDortHane: '4242',
        iletisimEposta: ' ali@example.com ',
        iletisimTelefon: '5321234567',
        yolcular: const [
          YolcuBilgisi(
            koltukNo: 7,
            cinsiyet: Cinsiyet.erkek,
            tcKimlikNo: '34567891238',
            ad: ' Ali ',
            soyad: 'Kaya',
          ),
        ],
      );

      expect(istek.toJson(), {
        'seferId': 105,
        'kartSonDortHane': '4242',
        'iletisimEposta': 'ali@example.com',
        'iletisimTelefon': '5321234567',
        'yolcular': [
          {
            'koltukNo': 7,
            'cinsiyet': 1,
            'yolcuAd': 'Ali',
            'yolcuSoyad': 'Kaya',
            'tcKimlikNo': '34567891238',
          },
        ],
      });
    });

    test('cevaptaki PNR kodları okunur', () {
      const json =
          '{"odemeId":2,"toplamTutar":720.00,"kartSonDortHane":"4242","biletler":[{"id":87,"pnrKodu":"72J32N","koltukNo":7}]}';
      final yanit = SatinAlmaYaniti.fromJson(coz(json));

      expect(yanit.odemeId, 2);
      expect(yanit.toplamTutar, 720.0);
      expect(yanit.biletler.single.pnrKodu, '72J32N');
      expect(yanit.biletler.single.koltukNo, 7);
    });
  });
}
