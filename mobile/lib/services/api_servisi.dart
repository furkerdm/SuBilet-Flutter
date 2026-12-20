import 'dart:async';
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

class KullaniciBilgisi {
  final String id;
  final String ad;
  final String soyad;
  final String eposta;
  final String telefon;
  final List<String> roller;

  const KullaniciBilgisi({
    required this.id,
    required this.ad,
    required this.soyad,
    required this.eposta,
    required this.telefon,
    this.roller = const [],
  });

  String get adSoyad => '$ad $soyad'.trim();
  bool get yoneticiMi => roller.contains('Admin');

  factory KullaniciBilgisi.fromJson(Map<String, dynamic> json) => KullaniciBilgisi(
    id: json['id'] as String,
    ad: json['ad'] as String? ?? '',
    soyad: json['soyad'] as String? ?? '',
    eposta: json['eposta'] as String? ?? '',
    telefon: json['telefon'] as String? ?? '',
    roller: (json['roller'] as List<dynamic>? ?? const []).cast<String>(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'ad': ad,
    'soyad': soyad,
    'eposta': eposta,
    'telefon': telefon,
    'roller': roller,
  };
}

class TokenYaniti {
  final String token;
  final DateTime gecerlilikBitisi;
  final KullaniciBilgisi kullanici;

  const TokenYaniti({
    required this.token,
    required this.gecerlilikBitisi,
    required this.kullanici,
  });

  factory TokenYaniti.fromJson(Map<String, dynamic> json) => TokenYaniti(
    token: json['token'] as String,
    gecerlilikBitisi: DateTime.parse(json['gecerlilikBitisi'] as String),
    kullanici: KullaniciBilgisi.fromJson(json['kullanici'] as Map<String, dynamic>),
  );
}

class PanelOzet {
  final int sehirSayisi;
  final int firmaSayisi;
  final int seferSayisi;
  final int biletSayisi;

  const PanelOzet({
    required this.sehirSayisi,
    required this.firmaSayisi,
    required this.seferSayisi,
    required this.biletSayisi,
  });

  factory PanelOzet.fromJson(Map<String, dynamic> json) => PanelOzet(
    sehirSayisi: json['sehirSayisi'] as int? ?? 0,
    firmaSayisi: json['firmaSayisi'] as int? ?? 0,
    seferSayisi: json['seferSayisi'] as int? ?? 0,
    biletSayisi: json['biletSayisi'] as int? ?? 0,
  );
}

class FirmaSecenegi {
  final int id;
  final String ad;

  const FirmaSecenegi({required this.id, required this.ad});

  factory FirmaSecenegi.fromJson(Map<String, dynamic> json) => FirmaSecenegi(
    id: json['id'] as int,
    ad: json['ad'] as String? ?? '',
  );
}

class OtobusSecenegi {
  final int id;
  final int firmaId;
  final String plaka;

  const OtobusSecenegi({
    required this.id,
    required this.firmaId,
    required this.plaka,
  });

  factory OtobusSecenegi.fromJson(Map<String, dynamic> json) => OtobusSecenegi(
    id: json['id'] as int,
    firmaId: json['firmaId'] as int? ?? 0,
    plaka: json['plaka'] as String? ?? '',
  );
}

class ApiServisi {
  static const bool gercekCihazKullan = false;
  static const String yerelIp = '192.168.1.100';
  static const int apiPort = 7107;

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

  /// Sunucu 401 döndürdüğünde (token süresi dolmuş veya geçersiz) oturumu kapatmak için tetiklenir.
  VoidCallback? onYetkisizIstek;

  ApiServisi({String? baseUrl, http.Client? client})
      : baseUrl = baseUrl ?? varsayilanBaseUrl,
        _client = client ?? http.Client();

  String? get token => _token;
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

  // --- HESAP / AUTH UÇ NOKTALARI ---

  Future<TokenYaniti> girisYap({
    required String eposta,
    required String sifre,
  }) async {
    final yanit = await _istekYap(
          () => _client.post(
        _uri('/api/hesap/giris'),
        headers: _headers,
        body: jsonEncode({'eposta': eposta.trim(), 'sifre': sifre}),
      ),
      oturumKontrolu: false, // Yanlış şifre 401'i oturum düşürme tetiklemesin
    );
    final map = jsonDecode(utf8.decode(yanit.bodyBytes)) as Map<String, dynamic>;
    return TokenYaniti.fromJson(map);
  }

  Future<TokenYaniti> kayitOl({
    required String ad,
    required String soyad,
    required String eposta,
    required String telefon,
    required String sifre,
  }) async {
    final yanit = await _istekYap(
          () => _client.post(
        _uri('/api/hesap/kayit'),
        headers: _headers,
        body: jsonEncode({
          'ad': ad.trim(),
          'soyad': soyad.trim(),
          'eposta': eposta.trim(),
          'telefon': telefon.trim(),
          'sifre': sifre,
        }),
      ),
      oturumKontrolu: false,
    );
    final map = jsonDecode(utf8.decode(yanit.bodyBytes)) as Map<String, dynamic>;
    return TokenYaniti.fromJson(map);
  }

  Future<KullaniciBilgisi> benGetir() async {
    final yanit = await _istekYap(
          () => _client.get(_uri('/api/hesap/ben'), headers: _headers),
    );
    final map = jsonDecode(utf8.decode(yanit.bodyBytes)) as Map<String, dynamic>;
    return KullaniciBilgisi.fromJson(map);
  }

  // --- SEFER & KOLTUK UÇ NOKTALARI ---

  List<Sehir>? _sehirOnbellegi;

  Future<List<Sehir>> sehirleriGetir() async {
    final yanit = await _istekYap(() => _client.get(_uri('/api/sehirler'), headers: _headers));
    final liste = _jsonListeCoz(yanit);
    return _sehirOnbellegi =
        liste.map((e) => Sehir.fromJson(e as Map<String, dynamic>)).toList();
  }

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

  // --- BİLET UÇ NOKTALARI ---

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

  /// GET /api/biletler — giriş yapan kullanıcının tüm biletleri
  Future<List<Bilet>> biletlerimiGetir() async {
    final yanit = await _istekYap(
          () => _client.get(_uri('/api/biletler'), headers: _headers),
    );
    final liste = _jsonListeCoz(yanit);
    return liste.map((e) => Bilet.fromJson(e as Map<String, dynamic>)).toList();
  }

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

  Future<Bilet> biletIptalEt(int biletId) async {
    final yanit = await _istekYap(
          () => _client.post(_uri('/api/biletler/$biletId/iptal'), headers: _headers),
    );
    final veri = jsonDecode(utf8.decode(yanit.bodyBytes)) as Map<String, dynamic>;
    return Bilet.fromJson(veri['bilet'] as Map<String, dynamic>);
  }
  // --- YÖNETİCİ PANELİ & SEFER CRUD UÇ NOKTALARI ---

  /// GET /api/panel/ozet — yalnızca Admin rolüne açık özet sayaçları
  Future<PanelOzet> panelOzetGetir() async {
    final yanit = await _istekYap(
          () => _client.get(_uri('/api/panel/ozet'), headers: _headers),
    );
    final map = jsonDecode(utf8.decode(yanit.bodyBytes)) as Map<String, dynamic>;
    return PanelOzet.fromJson(map);
  }

  /// GET /api/panel/firmalar
  Future<List<FirmaSecenegi>> firmalariGetir() async {
    final yanit = await _istekYap(
          () => _client.get(_uri('/api/panel/firmalar'), headers: _headers),
    );
    final liste = _jsonListeCoz(yanit);
    return liste
        .map((e) => FirmaSecenegi.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// GET /api/panel/otobusler?firmaId=...
  Future<List<OtobusSecenegi>> otobusleriGetir({int? firmaId}) async {
    final sorgu = firmaId != null ? {'firmaId': '$firmaId'} : null;
    final yanit = await _istekYap(
          () => _client.get(_uri('/api/panel/otobusler', sorgu), headers: _headers),
    );
    final liste = _jsonListeCoz(yanit);
    return liste
        .map((e) => OtobusSecenegi.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// GET /api/seferler (filtresiz) — yönetim paneli için tüm seferler
  Future<List<Sefer>> tumSeferleriGetir() async {
    final yanit = await _istekYap(
          () => _client.get(_uri('/api/seferler'), headers: _headers),
    );
    final liste = _jsonListeCoz(yanit);
    return liste.map((e) => Sefer.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// POST /api/seferler — JWT token ve Admin/FirmaYetkilisi rolü gerekir
  Future<Sefer> seferEkle(Map<String, dynamic> govde) async {
    final yanit = await _istekYap(
          () => _client.post(
        _uri('/api/seferler'),
        headers: _headers,
        body: jsonEncode(govde),
      ),
    );
    final map = jsonDecode(utf8.decode(yanit.bodyBytes)) as Map<String, dynamic>;
    return Sefer.fromJson(map);
  }

  /// PUT /api/seferler/{id} — 204 No Content döner
  Future<void> seferGuncelle(int id, Map<String, dynamic> govde) async {
    await _istekYap(
          () => _client.put(
        _uri('/api/seferler/$id'),
        headers: _headers,
        body: jsonEncode(govde),
      ),
    );
  }

  /// DELETE /api/seferler/{id} — 204 No Content döner
  Future<void> seferSil(int id) async {
    await _istekYap(
          () => _client.delete(_uri('/api/seferler/$id'), headers: _headers),
    );
  }

  Future<http.Response> _istekYap(
      Future<http.Response> Function() cagri, {
        bool oturumKontrolu = true,
      }) async {
    try {
      final yanit = await cagri().timeout(const Duration(seconds: 15));
      if (yanit.statusCode >= 200 && yanit.statusCode < 300) return yanit;
      if (yanit.statusCode == 401) {
        if (oturumKontrolu && _token != null && _token!.isNotEmpty) {
          onYetkisizIstek?.call();
        }
        throw ApiHatasi(
          _hataMesajiAyikla(yanit, varsayilan: 'Oturumunuz sona erdi. Lütfen tekrar giriş yapın.'),
          durumKodu: 401,
        );
      }
      if (yanit.statusCode == 403) {
        throw ApiHatasi(
          _hataMesajiAyikla(
            yanit,
            varsayilan: 'Bu işlem için yetkiniz bulunmuyor (403).',
          ),
          durumKodu: 403,
        );
      }

      throw ApiHatasi(_hataMesajiAyikla(yanit), durumKodu: yanit.statusCode);
    } on ApiHatasi {
      rethrow;
    } on SocketException {
      throw const ApiHatasi('Sunucuya bağlanılamadı. Ağ bağlantınızı kontrol edin.');
    } on TimeoutException {
      throw const ApiHatasi('Sunucu zamanında yanıt vermedi. Lütfen tekrar deneyin.');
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

  String _hataMesajiAyikla(http.Response yanit, {String varsayilan = 'İşlem başarısız.'}) {
    try {
      final metin = utf8.decode(yanit.bodyBytes);
      if (metin.isEmpty) return 'Sunucu hatası (${yanit.statusCode}).';
      final json = jsonDecode(metin);
      if (json is Map<String, dynamic>) {
        final hatalar = json['errors'];
        if (hatalar is Map<String, dynamic>) {
          for (final mesajlar in hatalar.values) {
            if (mesajlar is List && mesajlar.isNotEmpty) return mesajlar.first.toString();
          }
        }
        return (json['mesaj'] ?? json['message'] ?? json['title'] ?? varsayilan).toString();
      }
      return metin;
    } catch (_) {
      return 'Sunucu hatası (${yanit.statusCode}).';
    }
  }
}