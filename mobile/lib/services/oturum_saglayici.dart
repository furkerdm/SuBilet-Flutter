import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_servisi.dart';

class OturumSaglayici extends ChangeNotifier {
  static const _tokenAnahtari = 'subilet_jwt_token';
  static const _kullaniciAnahtari = 'subilet_kullanici_json';

  final ApiServisi apiServisi;
  final FlutterSecureStorage _secureStorage;

  KullaniciBilgisi? _kullanici;
  bool _baslatiliyor = true;

  OturumSaglayici({
    required this.apiServisi,
    FlutterSecureStorage? secureStorage,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage() {
    // 401 cevabı geldiğinde oturumu otomatik kapat
    apiServisi.onYetkisizIstek = () {
      oturumuKapat();
    };
  }

  KullaniciBilgisi? get kullanici => _kullanici;
  bool get girisYapildiMi => _kullanici != null && (apiServisi.token?.isNotEmpty ?? false);
  bool get baslatiliyor => _baslatiliyor;

  /// Uygulama açılışında kayıtlı token ve kullanıcıyı yükler, `/api/hesap/ben` ile teyit eder.
  Future<void> oturumuYukle() async {
    _baslatiliyor = true;
    notifyListeners();

    try {
      final kayitliToken = await _secureStorage.read(key: _tokenAnahtari);
      final prefs = await SharedPreferences.getInstance();
      final kayitliKullaniciJson = prefs.getString(_kullaniciAnahtari);

      if (kayitliToken == null || kayitliToken.isEmpty) {
        _kullanici = null;
        apiServisi.tokenAyarla(null);
        return;
      }

      apiServisi.tokenAyarla(kayitliToken);
      if (kayitliKullaniciJson != null) {
        _kullanici = KullaniciBilgisi.fromJson(
          jsonDecode(kayitliKullaniciJson) as Map<String, dynamic>,
        );
      }

      // Sunucudan token geçerliliğini ve güncel kullanıcı bilgisini doğrula (geçersizse 401 -> oturumuKapat)
      final guncelKullanici = await apiServisi.benGetir();
      _kullanici = guncelKullanici;
      await prefs.setString(_kullaniciAnahtari, jsonEncode(guncelKullanici.toJson()));
    } catch (_) {
      // Ağ hatası dışında 401 geldiyse onYetkisizIstek zaten oturumuKapat()'ı çağırmıştır.
    } finally {
      _baslatiliyor = false;
      notifyListeners();
    }
  }

  Future<void> girisYap({required String eposta, required String sifre}) async {
    final yanit = await apiServisi.girisYap(eposta: eposta, sifre: sifre);
    await _oturumuKaydet(yanit);
  }

  Future<void> kayitOl({
    required String ad,
    required String soyad,
    required String eposta,
    required String telefon,
    required String sifre,
  }) async {
    final yanit = await apiServisi.kayitOl(
      ad: ad,
      soyad: soyad,
      eposta: eposta,
      telefon: telefon,
      sifre: sifre,
    );
    await _oturumuKaydet(yanit);
  }

  Future<void> _oturumuKaydet(TokenYaniti yanit) async {
    apiServisi.tokenAyarla(yanit.token);
    _kullanici = yanit.kullanici;

    await _secureStorage.write(key: _tokenAnahtari, value: yanit.token);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kullaniciAnahtari, jsonEncode(yanit.kullanici.toJson()));

    notifyListeners();
  }

  Future<void> oturumuKapat() async {
    apiServisi.tokenAyarla(null);
    _kullanici = null;

    await _secureStorage.delete(key: _tokenAnahtari);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kullaniciAnahtari);

    notifyListeners();
  }
}