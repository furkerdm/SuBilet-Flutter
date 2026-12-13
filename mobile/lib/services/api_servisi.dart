import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../models/bilet.dart';
import '../models/enumlar.dart';
import '../models/satin_alma.dart';
import '../models/sefer.dart';
import '../models/sehir.dart';

typedef DoluKoltukHaritasi = Map<int, Cinsiyet>;

class ApiHatasi implements Exception {
  final int? durumKodu;
  final String mesaj;

  const ApiHatasi(this.mesaj, {this.durumKodu});

  @override
  String toString() => mesaj;
}

class ApiServisi {
  /// Gerçek cihazda test ederken true yapıp bilgisayarın yerel IP adresini yazın.
  static const bool gercekCihazKullan = false;
  static const String yerelIp = '192.168.1.100';
  static const int apiPort = 7107; // Backend launchSettings.json içindeki HTTP portu

  static String get varsayilanBaseUrl {
    if (!kIsWeb && Platform.isAndroid) {
      final host = gercekCihazKullan ? yerelIp : '10.0.2.2';
      return 'https://$host:$apiPort';
    }
    return 'https://localhost:$apiPort';
  }
  final String baseUrl;
  final http.Client _client;
  String? _token;

  ApiServisi({String? baseUrl, http.Client? client})
      : baseUrl = baseUrl ?? varsayilanBaseUrl,
        _client = client ?? http.Client();

  void tokenAyarla(String? token) => _token = token;

  Map<String, String> get _headers => {
    'Content-Type': 'application/json; charset=utf-8',
    'Accept': 'application/json',
    if (_token != null && _token!.isNotEmpty) 'Authorization': 'Bearer $_token',
  };

  Uri _uri(String yol, [Map<String, String>? sorgu]) {
    final temizYol = yol.startsWith('/') ? yol : '/$yol';
    return Uri.parse('$baseUrl$temizYol').replace(queryParameters: sorgu);
  }

  List<Sehir>? _sehirOnbellegi;

  Future<List<Sehir>> sehirleriGetir() async {
    final yanit = await _istekYap(() => _client.get(_uri('/api/sehirler'), headers: _headers));
    final liste = _jsonListeCoz(yanit);
    return _sehirOnbellegi =
        liste.map((e) => Sehir.fromJson(e as Map<String, dynamic>)).toList();
  }

  // Arama ekranı şehir adlarıyla çalışıyor; API ise şehir Id'si bekliyor
  Future<int> _sehirIdBul(String ad) async {
    final sehirler = _sehirOnbellegi ?? await sehirleriGetir();
    for (final sehir in sehirler) {
      if (sehir.ad == ad) return sehir.id;
    }
    throw ApiHatasi('$ad şehri sunucuda bulunamadı.');
  }

  Future<List<Sefer>> seferleriAra({
    required String kalkisSehir,
    required String varisSehir,
    required DateTime tarih,
  }) async {
    final gun = tarih.day.toString().padLeft(2, '0');
    final ay = tarih.month.toString().padLeft(2, '0');
    final tarihStr = '${tarih.year}-$ay-$gun';

    final uri = _uri('/api/seferler', {
      'kalkisSehirId': '${await _sehirIdBul(kalkisSehir)}',
      'varisSehirId': '${await _sehirIdBul(varisSehir)}',
      'tarih': tarihStr,
    });

    final yanit = await _istekYap(() => _client.get(uri, headers: _headers));
    final liste = _jsonListeCoz(yanit);
    return liste.map((e) => Sefer.fromJson(e as Map<String, dynamic>)).toList();
  }

  // GET /api/seferler/{id}/koltuklar → { koltukDuzeni, koltukSayisi, doluKoltuklar: [{ koltukNo, cinsiyet }] }
  Future<DoluKoltukHaritasi> doluKoltuklariGetir(int seferId) async {
    final yanit = await _istekYap(
      () => _client.get(_uri('/api/seferler/$seferId/koltuklar'), headers: _headers),
    );
    final veri = jsonDecode(utf8.decode(yanit.bodyBytes)) as Map<String, dynamic>;
    return {
      for (final oge in veri['doluKoltuklar'] as List<dynamic>)
        (oge as Map<String, dynamic>)['koltukNo'] as int: Cinsiyet.fromJson(oge['cinsiyet']),
    };
  }

  Future<SatinAlmaYaniti> biletSatinAl(SatinAlmaIstegi istek) async {
    final yanit = await _istekYap(
          () => _client.post(
        _uri('/api/biletler'),
        headers: _headers,
        body: jsonEncode(istek.toJson()),
      ),
    );
    final map = jsonDecode(utf8.decode(yanit.bodyBytes)) as Map<String, dynamic>;
    return SatinAlmaYaniti.fromJson(map);
  }

  // GET /api/biletler/sorgula?pnr=&soyad= — ikisi de zorunlu; bulunamazsa 404
  Future<List<Bilet>> pnrIleSorgula({required String pnrKodu, required String soyad}) async {
    final sorgu = <String, String>{
      'pnr': pnrKodu.trim().toUpperCase(),
      'soyad': soyad.trim(),
    };
    final yanit = await _istekYap(
          () => _client.get(_uri('/api/biletler/sorgula', sorgu), headers: _headers),
    );
    final veri = jsonDecode(utf8.decode(yanit.bodyBytes));
    if (veri is List) {
      return veri.map((e) => Bilet.fromJson(e as Map<String, dynamic>)).toList();
    }
    return [Bilet.fromJson(veri as Map<String, dynamic>)];
  }

  // POST /api/biletler/{id}/iptal — token gerekir; 403 başkasının bileti, 409 süre geçti / zaten iptal
  Future<Bilet> biletIptalEt(int biletId) async {
    final yanit = await _istekYap(
      () => _client.post(_uri('/api/biletler/$biletId/iptal'), headers: _headers),
    );
    final veri = jsonDecode(utf8.decode(yanit.bodyBytes)) as Map<String, dynamic>;
    return Bilet.fromJson(veri['bilet'] as Map<String, dynamic>);
  }

  Future<http.Response> _istekYap(Future<http.Response> Function() cagri) async {
    try {
      final yanit = await cagri().timeout(const Duration(seconds: 15));
      if (yanit.statusCode >= 200 && yanit.statusCode < 300) return yanit;
      if (yanit.statusCode == 401) {
        throw const ApiHatasi('Bu işlem için giriş yapmanız gerekiyor.', durumKodu: 401);
      }
      throw ApiHatasi(_hataMesajiAyikla(yanit), durumKodu: yanit.statusCode);
    } on ApiHatasi {
      rethrow;
    } on SocketException {
      throw const ApiHatasi('Sunucuya bağlanılamadı. Ağ bağlantınızı kontrol edin.');
    } catch (e) {
      throw ApiHatasi('Beklenmeyen bir hata oluştu: $e');
    }
  }

  List<dynamic> _jsonListeCoz(http.Response yanit) {
    final veri = jsonDecode(utf8.decode(yanit.bodyBytes));
    if (veri is List) return veri;
    if (veri is Map<String, dynamic> && veri['items'] is List) {
      return veri['items'] as List<dynamic>;
    }
    throw const ApiHatasi('Sunucudan beklenen liste formatı alınamadı.');
  }

  String _hataMesajiAyikla(http.Response yanit) {
    try {
      final metin = utf8.decode(yanit.bodyBytes);
      if (metin.isEmpty) return 'Sunucu hatası (${yanit.statusCode}).';
      final json = jsonDecode(metin);
      if (json is Map<String, dynamic>) {
        // Doğrulama hatasında (400) ilk alanın ilk mesajı gösterilir
        final hatalar = json['errors'];
        if (hatalar is Map<String, dynamic>) {
          for (final mesajlar in hatalar.values) {
            if (mesajlar is List && mesajlar.isNotEmpty) return mesajlar.first.toString();
          }
        }
        return (json['mesaj'] ?? json['message'] ?? json['title'] ?? 'İşlem başarısız.').toString();
      }
      return metin;
    } catch (_) {
      return 'Sunucu hatası (${yanit.statusCode}).';
    }
  }
}