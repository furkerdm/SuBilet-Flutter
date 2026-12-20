import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile/bilet_detay_sayfasi.dart';
import 'package:mobile/main.dart';
import 'package:mobile/models/bilet.dart';

import 'yardimcilar/sahte_sunucu.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  test('QR içeriği web sitesindeki PDF biletle aynıdır', () {
    expect(
      Bilet.fromJson(biletJson()).qrIcerigi,
      'SUBILET|PNR:SB2K7P|YOLCU:Ayşe Yılmaz|GUZERGAH:Ankara-İstanbul'
      '|TARIH:20.11.2030 09:30|KOLTUK:3',
    );
  });

  test('Seferi iptal edilen biletin durumu "Sefer İptal" görünür', () {
    String durum(int bilet, int sefer) =>
        Bilet.fromJson(biletJson(durumId: bilet, seferDurumId: sefer))
            .durumMetni;
    expect(durum(0, 0), 'Aktif');
    expect(durum(0, 1), 'Sefer İptal');
    expect(durum(1, 1), 'İptal');
  });

  testWidgets('Karttan detay açılır; burada iptal edilince liste güncellenir', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final sunucu = SahteSunucu({
      'GET /api/biletler': (_) =>
          (200, [biletJson()..['tcKimlikNo'] = '10000000146']),
      'POST /api/biletler/1/iptal': (_) => (
        200,
        {
          'message': 'Bilet iptal edildi.',
          'bilet': biletJson(durumId: 1, iptalEdilebilir: false),
        },
      ),
    });
    final oturum = await girisliOturum(sunucu);
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: oturum,
        child: MaterialApp(home: BiletlerimSayfasi(apiServisi: sunucu.api)),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('QR Kod'));
    await tester.pumpAndSettle();

    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text('SB2K7P'), findsOneWidget);
    expect(find.text('06 ABC 123'), findsOneWidget);
    // T.C. kimlik numarası açık yazılmaz
    expect(find.text('100******46'), findsOneWidget);

    await tester.tap(find.text('Bileti İptal Et'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('İptal Et').last);
    await tester.pumpAndSettle();
    expect(
      find.text('Bu bilet iptal edildi, binişte kullanılamaz.'),
      findsOneWidget,
    );
    expect(find.text('Bileti İptal Et'), findsNothing);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('İptal (1)'), findsOneWidget);
  });

  testWidgets('Küçük ekranda ve büyük yazıda taşmaz', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);

    await tester.pumpWidget(
      MaterialApp(
        home: BiletDetaySayfasi(
          bilet: Bilet.fromJson(biletJson()),
          apiServisi: SahteSunucu({}).api,
          onDegisti: (_) {},
        ),
      ),
    );
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
