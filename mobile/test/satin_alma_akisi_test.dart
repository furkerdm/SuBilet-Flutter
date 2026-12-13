import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/koltuk_secimi_sayfasi.dart';
import 'package:mobile/models/enumlar.dart';
import 'package:mobile/widgets/koltuk_dugmesi.dart';

import 'yardimcilar/sahte_sunucu.dart';

void main() {
  testWidgets('Ödemede koltuk satılmışsa harita yenilenir ve seçim kalkar', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(600, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // Koltuk 3, kullanıcı formu doldururken başkasına satılır
    var satildi = false;
    final sunucu = SahteSunucu({
      'GET /api/seferler/1/koltuklar': (_) => (
        200,
        {
          'doluKoltuklar': [
            if (satildi) {'koltukNo': 3, 'cinsiyet': 1},
          ],
        },
      ),
      'POST /api/biletler': (_) {
        satildi = true;
        return (409, {'message': 'Koltuk az önce satıldı.'});
      },
    })..api.tokenAyarla('deneme-token');

    await tester.pumpWidget(
      MaterialApp(
        home: KoltukSecimiSayfasi(
          sefer: ornekSefer(),
          koltukSayisi: 8,
          apiServisi: sunucu.api,
        ),
      ),
    );
    await tester.pumpAndSettle();

    for (final no in [3, 6]) {
      await tester.tap(find.byKey(ValueKey('koltuk-$no')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kadın'));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.text('Devam Et'));
    await tester.pumpAndSettle();

    final alanlar = {
      'tc-3': '10000000146',
      'ad-3': 'Ayşe',
      'soyad-3': 'Yılmaz',
      'tc-6': '10000000146',
      'ad-6': 'Elif',
      'soyad-6': 'Yılmaz',
      'yolcuEposta': 'ayse@ornek.com',
      'yolcuTelefon': '5321234567',
    };
    for (final alan in alanlar.entries) {
      final bulucu = find.byKey(ValueKey(alan.key));
      await tester.ensureVisible(bulucu);
      await tester.enterText(bulucu, alan.value);
    }
    await tester.tap(find.text('Ödemeye Geç (1000 TL)'));
    await tester.pumpAndSettle();

    final kart = {
      'kartSahibi': 'Ayşe Yılmaz',
      'kartNumarasi': '4242424242424242',
      'sonKullanma': '1235',
      'cvv': '123',
    };
    for (final alan in kart.entries) {
      final bulucu = find.byKey(ValueKey(alan.key));
      await tester.ensureVisible(bulucu);
      await tester.enterText(bulucu, alan.value);
    }
    await tester.tap(find.text('1000 TL Öde'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Koltuk Seçimine Dön'));
    await tester.pumpAndSettle();

    KoltukDugmesi dugme(int no) =>
        tester.widget<KoltukDugmesi>(find.byKey(ValueKey('koltuk-$no')));
    expect(dugme(3).doluCinsiyet, Cinsiyet.erkek);
    expect(dugme(3).seciliCinsiyet, isNull);
    expect(dugme(6).seciliCinsiyet, Cinsiyet.kadin);
    expect(
      find.textContaining('3 numaralı koltuk artık seçilemiyor'),
      findsOneWidget,
    );
  });
}
