import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile/giris_sayfasi.dart';
import 'package:mobile/main.dart';
import 'package:mobile/pnr_sorgulama_sayfasi.dart';
import 'package:mobile/services/oturum_saglayici.dart';
import 'package:mobile/widgets/bilet_karti.dart';

import 'yardimcilar/sahte_sunucu.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  Widget uygulama(OturumSaglayici oturum, Widget sayfa) =>
      ChangeNotifierProvider.value(
        value: oturum,
        child: MaterialApp(home: sayfa),
      );

  Future<void> sorgula(WidgetTester tester) async {
    await tester.enterText(find.byKey(const ValueKey('pnrKodu')), 'sb2k7p');
    await tester.enterText(find.byKey(const ValueKey('pnrSoyad')), 'Yılmaz');
    await tester.tap(find.widgetWithText(FilledButton, 'Bilet Sorgula'));
    await tester.pumpAndSettle();
  }

  group('PNR sorgulama', () {
    testWidgets('Giriş yapmadan PNR ve soyadla bilet bulunur', (tester) async {
      final sunucu = SahteSunucu({
        'GET /api/biletler/sorgula': (_) => (200, biletJson()),
      });
      await tester.pumpWidget(
        uygulama(
          OturumSaglayici(apiServisi: sunucu.api),
          PnrSorgulamaSayfasi(apiServisi: sunucu.api),
        ),
      );
      await sorgula(tester);

      expect(sunucu.istekler.single.url.queryParameters, {
        'pnr': 'SB2K7P',
        'soyad': 'Yılmaz',
      });
      expect(find.byType(BiletKarti), findsOneWidget);
      expect(find.text('Ankara → İstanbul'), findsOneWidget);
    });

    testWidgets('Boş form gönderilmez, bulunamayan bilet söylenir', (
      tester,
    ) async {
      final sunucu = SahteSunucu({
        'GET /api/biletler/sorgula': (_) =>
            (404, {'message': 'Eşleşen bir bilet bulunamadı.'}),
      });
      await tester.pumpWidget(
        uygulama(
          OturumSaglayici(apiServisi: sunucu.api),
          PnrSorgulamaSayfasi(apiServisi: sunucu.api),
        ),
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Bilet Sorgula'));
      await tester.pumpAndSettle();
      expect(find.text('PNR kodunu girin.'), findsOneWidget);
      expect(sunucu.istekler, isEmpty);

      await sorgula(tester);
      expect(find.text('Eşleşen bir bilet bulunamadı.'), findsOneWidget);
      expect(find.byType(BiletKarti), findsNothing);
    });

    testWidgets('Ziyaretçi iptal isterse giriş ekranı açılır', (tester) async {
      final sunucu = SahteSunucu({
        'GET /api/biletler/sorgula': (_) => (200, biletJson()),
      });
      await tester.pumpWidget(
        uygulama(
          OturumSaglayici(apiServisi: sunucu.api),
          PnrSorgulamaSayfasi(apiServisi: sunucu.api),
        ),
      );
      await sorgula(tester);
      await tester.ensureVisible(find.text('Bileti İptal Et'));
      await tester.tap(find.text('Bileti İptal Et'));
      await tester.pumpAndSettle();

      expect(find.byType(GirisSayfasi), findsOneWidget);
      expect(sunucu.istekSayisi('POST /api/biletler/1/iptal'), 0);
    });
  });

  group('Bilet iptali', () {
    late SahteSunucu sunucu;

    Future<void> biletlerimiAc(WidgetTester tester) async {
      final oturum = await girisliOturum(sunucu);
      await tester.pumpWidget(
        uygulama(oturum, BiletlerimSayfasi(apiServisi: sunucu.api)),
      );
      await tester.pumpAndSettle();
    }

    setUp(() {
      sunucu = SahteSunucu({
        'GET /api/biletler': (_) => (200, [biletJson()]),
        'POST /api/biletler/1/iptal': (_) => (
          200,
          {
            'message': 'Bilet iptal edildi.',
            'bilet': biletJson(durumId: 1, iptalEdilebilir: false),
          },
        ),
      });
    });

    testWidgets('Kaydırılıp onaylanan bilet silinmez, İptal sekmesine geçer', (
      tester,
    ) async {
      await biletlerimiAc(tester);
      expect(find.text('Aktif (1)'), findsOneWidget);

      await tester.drag(find.byType(Dismissible), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(find.text('Bilet İptali'), findsOneWidget);
      await tester.tap(find.text('İptal Et').last);
      await tester.pumpAndSettle();

      expect(sunucu.istekSayisi('POST /api/biletler/1/iptal'), 1);
      expect(find.text('Aktif (0)'), findsOneWidget);
      expect(find.text('İptal (1)'), findsOneWidget);

      await tester.tap(find.text('İptal (1)'));
      await tester.pumpAndSettle();
      expect(find.byType(BiletKarti), findsOneWidget);
      expect(find.text('Bileti İptal Et'), findsNothing);
    });

    testWidgets('Vazgeçilirse istek gönderilmez', (tester) async {
      await biletlerimiAc(tester);
      await tester.tap(find.text('Bileti İptal Et'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Vazgeç'));
      await tester.pumpAndSettle();

      expect(sunucu.istekSayisi('POST /api/biletler/1/iptal'), 0);
      expect(find.text('Aktif (1)'), findsOneWidget);
    });

    testWidgets('Sunucu reddederse nedeni gösterilir, bilet yerinde kalır', (
      tester,
    ) async {
      const mesaj = 'Kalkışa 1 saatten az kaldı.';
      sunucu.cevaplar['POST /api/biletler/1/iptal'] = (_) =>
          (409, {'message': mesaj});
      await biletlerimiAc(tester);
      await tester.tap(find.text('Bileti İptal Et'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('İptal Et').last);
      await tester.pumpAndSettle();

      expect(find.text(mesaj), findsOneWidget);
      expect(find.text('Aktif (1)'), findsOneWidget);
    });

    testWidgets('Sekme yeniden açılınca liste yenilenir', (tester) async {
      final oturum = await girisliOturum(sunucu);
      Widget sekme(bool gorunuyor) => uygulama(
        oturum,
        BiletlerimSayfasi(apiServisi: sunucu.api, gorunuyor: gorunuyor),
      );
      await tester.pumpWidget(sekme(false));
      await tester.pumpAndSettle();
      expect(find.text('Aktif (1)'), findsOneWidget);

      // Bu arada yeni bir bilet alınır
      sunucu.cevaplar['GET /api/biletler'] = (_) =>
          (200, [biletJson(), biletJson(id: 2, pnr: 'TR4M9Z', koltukNo: 4)]);
      await tester.pumpWidget(sekme(true));
      await tester.pumpAndSettle();
      expect(find.text('Aktif (2)'), findsOneWidget);
    });
  });
}
