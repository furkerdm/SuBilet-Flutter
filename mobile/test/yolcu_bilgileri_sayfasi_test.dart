import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/models/enumlar.dart';
import 'package:mobile/models/sefer.dart';
import 'package:mobile/models/yolcu_bilgisi.dart';
import 'package:mobile/odeme_sayfasi.dart';
import 'package:mobile/yolcu_bilgileri_sayfasi.dart';

import 'yardimcilar/sahte_sunucu.dart';

void main() {
  final sefer = Sefer(
    id: 1,
    firmaId: 1,
    firmaAd: 'Anadolu Ekspres',
    otobusId: 11,
    koltukDuzeni: KoltukDuzeni.ikiArtiIki,
    kalkisSehirId: 6,
    kalkisSehirAd: 'Ankara',
    varisSehirId: 34,
    varisSehirAd: 'İstanbul',
    kalkisZamani: DateTime(2026, 11, 20, 9, 30),
    tahminiVarisZamani: DateTime(2026, 11, 20, 15, 0),
    fiyat: 500,
  );

  test('T.C. Kimlik Numarası algoritması geçerli ve geçersiz numaraları ayırır', () {
    expect(YolcuBilgisi.tcKimlikHatasi('10000000146'), isNull);
    expect(YolcuBilgisi.tcKimlikHatasi(''), 'T.C. kimlik numarasını girin.');
    expect(
      YolcuBilgisi.tcKimlikHatasi('12345'),
      'T.C. kimlik numarası 11 haneli rakam olmalıdır.',
    );
    expect(
      YolcuBilgisi.tcKimlikHatasi('01234567890'),
      'T.C. kimlik numarası 0 ile başlayamaz.',
    );
    expect(
      YolcuBilgisi.tcKimlikHatasi('10000000145'),
      'Geçersiz T.C. kimlik numarası.',
    );
  });

  testWidgets('Geçerli yolcu ve iletişim bilgileriyle ödeme sayfasına geçer', (
      tester,
      ) async {
    tester.view.physicalSize = const Size(600, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    Future<void> yaz(String key, String metin) async {
      final alan = find.byKey(ValueKey(key));
      await tester.ensureVisible(alan);
      await tester.enterText(alan, metin);
    }

    await tester.pumpWidget(
      MaterialApp(
        home: YolcuBilgileriSayfasi(
          sefer: sefer,
          koltuklar: const {3: Cinsiyet.kadin},
          apiServisi: SahteSunucu({}).api,
        ),
      ),
    );

    expect(find.text('Koltuk 3 · Kadın Yolcu'), findsOneWidget);

    await yaz('tc-3', '10000000146');
    await yaz('ad-3', 'Ayşe');
    await yaz('soyad-3', 'Yılmaz');
    await yaz('yolcuEposta', 'ayse@ornek.com');
    await yaz('yolcuTelefon', '5321234567');

    await tester.tap(find.text('Ödemeye Geç (500 TL)'));
    await tester.pumpAndSettle();

    expect(find.byType(OdemeSayfasi), findsOneWidget);
  });
}