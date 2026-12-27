import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:mobile/models/enumlar.dart';
import 'package:mobile/models/satin_alma.dart';
import 'package:mobile/models/yolcu_bilgisi.dart';
import 'package:mobile/services/api_servisi.dart';

void main() {
  test('Uçtan uca akış: sefer ekleme, arama, koltuk, bilet kesme, PNR ve iptal', () async {
    final mockSeferJson = {
      'id': 10,
      'firmaId': 1,
      'firmaAd': 'ŞuBilet Turizm',
      'firmaLogoUrl': null,
      'otobusId': 5,
      'otobusPlaka': '06 ABC 01',
      'koltukDuzeni': 1,
      'koltukSayisi': 41,
      'bosKoltukSayisi': 41,
      'ozellikler': ['Wi-Fi'],
      'kalkisSehirId': 6,
      'kalkisSehirAd': 'Ankara',
      'varisSehirId': 34,
      'varisSehirAd': 'İstanbul',
      'kalkisZamani': '2026-12-30T10:00:00',
      'tahminiVarisZamani': '2026-12-30T15:00:00',
      'fiyat': 500,
      'durumId': 0,
      'durum': 'Aktif',
    };

    var biletDurumId = 0; // 0: Aktif, 1: İptal

    final mockClient = MockClient((request) async {
      final yol = request.url.path;

      if (request.method == 'POST' && yol == '/api/seferler') {
        return http.Response(jsonEncode(mockSeferJson), 201,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }

      if (request.method == 'GET' && yol == '/api/sehirler') {
        return http.Response(
          jsonEncode([
            {'id': 6, 'ad': 'Ankara', 'plakaKodu': 6},
            {'id': 34, 'ad': 'İstanbul', 'plakaKodu': 34},
          ]),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.method == 'GET' && yol == '/api/seferler') {
        return http.Response(jsonEncode([mockSeferJson]), 200,
            headers: {'content-type': 'application/json; charset=utf-8'});
      }

      if (request.method == 'GET' && yol == '/api/seferler/10/koltuklar') {
        return http.Response(
          jsonEncode({
            'koltukDuzeni': 1,
            'koltukSayisi': 41,
            'doluKoltuklar': [
              {'koltukNo': 2, 'cinsiyet': 1},
            ],
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.method == 'POST' && yol == '/api/biletler') {
        return http.Response(
          jsonEncode({
            'odemeId': 99,
            'toplamTutar': 500,
            'kartSonDortHane': '4242',
            'biletler': [
              {'id': 77, 'pnrKodu': 'SB1234', 'koltukNo': 3},
            ],
          }),
          201,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.method == 'GET' && yol == '/api/biletler/sorgula') {
        return http.Response(
          jsonEncode({
            'id': 77,
            'odemeId': 99,
            'pnrKodu': 'SB1234',
            'koltukNo': 3,
            'yolcuAd': 'Ali',
            'yolcuSoyad': 'Yılmaz',
            'tcKimlikNo': '100******46',
            'cinsiyet': 1,
            'ucret': 500,
            'durumId': biletDurumId,
            'satisTarihi': '2026-12-26T12:00:00',
            'iptalEdilebilir': biletDurumId == 0,
            'sefer': {
              'id': 10,
              'firmaAd': 'ŞuBilet Turizm',
              'otobusPlaka': '06 ABC 01',
              'kalkisSehirAd': 'Ankara',
              'varisSehirAd': 'İstanbul',
              'kalkisZamani': '2026-12-30T10:00:00',
              'tahminiVarisZamani': '2026-12-30T15:00:00',
              'durumId': 0,
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      if (request.method == 'POST' && yol == '/api/biletler/77/iptal') {
        biletDurumId = 1;
        return http.Response(
          jsonEncode({
            'message': 'Bilet iptal edildi.',
            'bilet': {
              'id': 77,
              'odemeId': 99,
              'pnrKodu': 'SB1234',
              'koltukNo': 3,
              'yolcuAd': 'Ali',
              'yolcuSoyad': 'Yılmaz',
              'tcKimlikNo': '100******46',
              'cinsiyet': 1,
              'ucret': 500,
              'durumId': 1,
              'satisTarihi': '2026-12-26T12:00:00',
              'iptalEdilebilir': false,
              'sefer': {
                'id': 10,
                'firmaAd': 'ŞuBilet Turizm',
                'otobusPlaka': '06 ABC 01',
                'kalkisSehirAd': 'Ankara',
                'varisSehirAd': 'İstanbul',
                'kalkisZamani': '2026-12-30T10:00:00',
                'tahminiVarisZamani': '2026-12-30T15:00:00',
                'durumId': 0,
              },
            },
          }),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      }

      return http.Response('Not Found', 404);
    });

    final api = ApiServisi(baseUrl: 'https://test.local', client: mockClient);
    api.tokenAyarla('sahte-jwt-token');

    // 1. Sefer ekleme
    final eklenen = await api.seferEkle({
      'firmaId': 1,
      'otobusId': 5,
      'kalkisSehirId': 6,
      'varisSehirId': 34,
      'kalkisZamani': '2026-12-30T10:00:00',
      'tahminiVarisZamani': '2026-12-30T15:00:00',
      'fiyat': 500,
      'durum': 0,
    });
    expect(eklenen.id, 10);
    expect(eklenen.durum, SeferDurumu.aktif);

    // 2. Sefer arama
    final bulunan = await api.seferleriAra(
      kalkisSehir: 'Ankara',
      varisSehir: 'İstanbul',
      tarih: DateTime(2026, 12, 30),
    );
    expect(bulunan, hasLength(1));
    expect(bulunan.first.firmaAd, 'ŞuBilet Turizm');

    // 3. Koltuk durumu sorgulama
    final dolu = await api.doluKoltuklariGetir(10);
    expect(dolu[2], Cinsiyet.erkek);
    expect(dolu.containsKey(3), isFalse);

    // 4. Bilet kesme
    final satis = await api.biletSatinAl(
      SatinAlmaIstegi(
        seferId: 10,
        kartSonDortHane: '4242',
        iletisimEposta: 'ali@ornek.com',
        iletisimTelefon: '5551112233',
        yolcular: [
          YolcuBilgisi(
            koltukNo: 3,
            cinsiyet: Cinsiyet.erkek,
            tcKimlikNo: '10000000146',
            ad: 'Ali',
            soyad: 'Yılmaz',
          ),
        ],
      ),
    );
    expect(satis.biletler.first.pnrKodu, 'SB1234');

    // 5. PNR sorgulama
    final sorgu = await api.pnrIleSorgula(pnrKodu: 'SB1234', soyad: 'Yılmaz');
    expect(sorgu.first.durum, BiletDurumu.aktif);

    // 6. Bilet iptal
    final iptal = await api.biletIptalEt(77);
    expect(iptal.durum, BiletDurumu.iptal);
    expect(iptal.iptalEdilebilir, isFalse);
  });
}