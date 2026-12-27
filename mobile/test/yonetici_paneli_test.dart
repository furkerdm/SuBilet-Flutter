import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile/services/oturum_saglayici.dart';
import 'package:mobile/yonetici_paneli_sayfasi.dart';

import 'yardimcilar/sahte_sunucu.dart';

Map<String, dynamic> seferJson({int id = 1, required DateTime kalkis}) => {
  'id': id,
  'firmaId': 1,
  'firmaAd': 'Anadolu Ekspres',
  'otobusId': 11,
  'otobusPlaka': '06 ABC 123',
  'koltukDuzeni': 1,
  'kalkisSehirId': 6,
  'kalkisSehirAd': 'Ankara',
  'varisSehirId': 34,
  'varisSehirAd': 'İstanbul',
  'kalkisZamani': kalkis.toIso8601String(),
  'tahminiVarisZamani': kalkis.add(const Duration(hours: 5)).toIso8601String(),
  'fiyat': 650.0,
  'durumId': 2,
};

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> paneliAc(
    WidgetTester tester,
    SahteSunucu sunucu, {
    Size ekran = const Size(390, 844),
  }) async {
    tester.view.physicalSize = ekran * 3;
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final oturum = await girisliOturum(sunucu, roller: ['Admin']);
    await tester.pumpWidget(
      ChangeNotifierProvider<OturumSaglayici>.value(
        value: oturum,
        child: MaterialApp(
          locale: const Locale('tr', 'TR'),
          supportedLocales: const [Locale('tr', 'TR')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: YoneticiPaneliSayfasi(apiServisi: sunucu.api),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  SahteSunucu panelSunucusu(List<Map<String, dynamic>> seferler) =>
      SahteSunucu({
        'GET /api/panel/ozet': (_) => (
          200,
          {'sehirSayisi': 81, 'firmaSayisi': 5, 'seferSayisi': 1, 'biletSayisi': 3},
        ),
        'GET /api/seferler': (_) => (200, seferler),
        'GET /api/sehirler': (_) => (
          200,
          [
            {'id': 6, 'ad': 'Ankara', 'plakaKodu': 6},
            {'id': 34, 'ad': 'İstanbul', 'plakaKodu': 34},
          ],
        ),
        'GET /api/panel/firmalar': (_) => (
          200,
          [
            {'id': 1, 'ad': 'Anadolu Ekspres'},
          ],
        ),
        'GET /api/panel/otobusler': (_) => (
          200,
          [
            {'id': 11, 'firmaId': 1, 'plaka': '06 ABC 123'},
          ],
        ),
      });

  testWidgets('Panel özet sayılarını ve seferleri gösterir', (tester) async {
    final sunucu = panelSunucusu([
      seferJson(kalkis: DateTime(2026, 12, 24, 9, 30)),
    ]);
    await paneliAc(tester, sunucu);

    expect(find.text('81'), findsOneWidget);
    expect(find.text('Ankara → İstanbul'), findsOneWidget);
    expect(find.textContaining('Anadolu Ekspres (06 ABC 123)'), findsOneWidget);
  });

  for (final ekran in const [Size(320, 568), Size(360, 640), Size(411, 891)]) {
    testWidgets('Panel ${ekran.width.toInt()} px ekranda ve büyük yazıda taşmaz', (
      tester,
    ) async {
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearAllTestValues);
      await paneliAc(
        tester,
        panelSunucusu([seferJson(kalkis: DateTime(2030, 1, 1, 10))]),
        ekran: ekran,
      );

      expect(find.text('Bilet'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('Sunucu 403 dönerse yetki mesajı gösterilir', (tester) async {
    final sunucu = panelSunucusu([]);
    sunucu.cevaplar['GET /api/panel/ozet'] =
        (_) => (403, {'message': 'Bu işlem için yetkiniz yok.'});
    await paneliAc(tester, sunucu);

    expect(find.text('Bu işlem için yetkiniz yok.'), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    expect(find.text('Sefer Ekle'), findsNothing);
  });

  testWidgets('Bir aydan eski sefer düzenlenirken tarih seçici açılır', (
    tester,
  ) async {
    final eski = DateTime.now().subtract(const Duration(days: 45));
    await paneliAc(tester, panelSunucusu([seferJson(kalkis: eski)]));

    await tester.tap(find.byTooltip('Düzenle'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kalkış Zamanı'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(DatePickerDialog), findsOneWidget);
  });
}
