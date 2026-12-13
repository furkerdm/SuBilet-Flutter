import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/models/enumlar.dart';
import 'package:mobile/models/yolcu_bilgisi.dart';
import 'package:mobile/odeme_sayfasi.dart';
import 'package:mobile/widgets/bilet_onay_diyalogu.dart';

import 'yardimcilar/sahte_sunucu.dart';

void main() {
  final sefer = ornekSefer();

  const koltuklar = {7: Cinsiyet.erkek, 3: Cinsiyet.kadin};

  const yolcular = [
    YolcuBilgisi(
      koltukNo: 3,
      cinsiyet: Cinsiyet.kadin,
      tcKimlikNo: '10000000146',
      ad: 'Ayşe',
      soyad: 'Yılmaz',
    ),
    YolcuBilgisi(
      koltukNo: 7,
      cinsiyet: Cinsiyet.erkek,
      tcKimlikNo: '10000000146',
      ad: 'Ali',
      soyad: 'Yılmaz',
    ),
  ];

  late SahteSunucu sunucu;
  bool? sayfaSonucu;

  setUp(() {
    sayfaSonucu = null;
    sunucu = SahteSunucu({
      'POST /api/biletler': (_) => (
        201,
        {
          'odemeId': 1,
          'toplamTutar': 1000,
          'kartSonDortHane': '4444',
          'biletler': [
            {'id': 1, 'pnrKodu': 'SB2K7P', 'koltukNo': 3},
            {'id': 2, 'pnrKodu': 'TR4M9Z', 'koltukNo': 7},
          ],
        },
      ),
    });
    sunucu.api.tokenAyarla('deneme-token');
  });

  // Sayfa bir "Ana sayfa"nın üstüne açılır; böylece onaydan sonra ana sayfaya
  // dönüş de sınanır
  Future<void> sayfayiAc(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () async => sayfaSonucu = await Navigator.push<bool>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => OdemeSayfasi(
                      sefer: sefer,
                      koltuklar: koltuklar,
                      yolcular: yolcular,
                      iletisimEposta: 'ayse@ornek.com',
                      iletisimTelefon: '5321234567',
                      apiServisi: sunucu.api,
                      simdi: DateTime(2026, 11, 15),
                    ),
                  ),
                ),
                child: const Text('Ana sayfa'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Ana sayfa'));
    await tester.pumpAndSettle();
  }

  Future<void> yaz(WidgetTester tester, String alan, String metin) async {
    final bulucu = find.byKey(ValueKey(alan));
    await tester.ensureVisible(bulucu);
    await tester.enterText(bulucu, metin);
  }

  Future<void> kartiDoldur(
    WidgetTester tester, {
    String numara = '4242424242424242',
    String sonKullanma = '1228',
  }) async {
    await yaz(tester, 'kartSahibi', 'Ayşe Yılmaz');
    await yaz(tester, 'kartNumarasi', numara);
    await yaz(tester, 'sonKullanma', sonKullanma);
    await yaz(tester, 'cvv', '123');
  }

  Future<void> odemeYap(WidgetTester tester) async {
    await tester.tap(find.text('1000 TL Öde'));
    await tester.pumpAndSettle();
  }

  testWidgets('Sefer, koltuklar ve toplam tutar gösterilir', (tester) async {
    await sayfayiAc(tester);

    expect(find.text('Anadolu Ekspres'), findsOneWidget);
    expect(find.text('Koltuk 3 · Kadın'), findsOneWidget);
    expect(find.text('Koltuk 7 · Erkek'), findsOneWidget);
    expect(find.text('1000 TL'), findsOneWidget);
    expect(find.text('1000 TL Öde'), findsOneWidget);

    // Koltuklar numara sırasıyla listelenir
    expect(
      tester.getTopLeft(find.text('Koltuk 3 · Kadın')).dy,
      lessThan(tester.getTopLeft(find.text('Koltuk 7 · Erkek')).dy),
    );
  });

  testWidgets('Boş form gönderilmez, her alan için hata çıkar', (tester) async {
    await sayfayiAc(tester);
    await odemeYap(tester);

    expect(find.byType(BiletOnayDiyalogu), findsNothing);
    expect(find.text('Kart üzerindeki adı girin.'), findsOneWidget);
    expect(find.text('Kart numarasını girin.'), findsOneWidget);
    expect(
      find.text('Son kullanma tarihini AA/YY biçiminde girin.'),
      findsOneWidget,
    );
    expect(
      find.text('Kartın arkasındaki 3 haneli kodu girin.'),
      findsOneWidget,
    );
  });

  testWidgets('Luhn\'a uymayan kart ve geçmiş tarih reddedilir', (
    tester,
  ) async {
    await sayfayiAc(tester);
    await kartiDoldur(tester, numara: '4242424242424241', sonKullanma: '1026');
    await odemeYap(tester);

    expect(find.byType(BiletOnayDiyalogu), findsNothing);
    expect(find.text('Kart numarası geçersiz.'), findsOneWidget);
    expect(find.text('Kartın son kullanma tarihi geçmiş.'), findsOneWidget);
  });

  testWidgets('Alanlar yazarken biçimlenir', (tester) async {
    await sayfayiAc(tester);
    await kartiDoldur(tester);
    await tester.pump();

    expect(find.text('4242 4242 4242 4242'), findsOneWidget);
    expect(find.text('12/28'), findsOneWidget);
  });

  testWidgets('Ödeme sonrası her koltuğun PNR kodu diyalogda gösterilir', (
    tester,
  ) async {
    await sayfayiAc(tester);
    await kartiDoldur(tester, numara: '5555555555554444');

    await tester.tap(find.text('1000 TL Öde'));
    await tester.pump();
    await tester.pumpAndSettle();

    // Kartın yalnızca son 4 hanesi gönderilir
    final istek = sunucu.istekler.single;
    expect(istek.headers['Authorization'], 'Bearer deneme-token');
    expect(istek.body, isNot(contains('5555')));
    expect(jsonDecode(istek.body), containsPair('kartSonDortHane', '4444'));

    expect(find.byType(BiletOnayDiyalogu), findsOneWidget);
    expect(find.text('Ödeme başarılı'), findsOneWidget);
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('pnr-3'))).data,
      'SB2K7P',
    );
    expect(
      tester.widget<Text>(find.byKey(const ValueKey('pnr-7'))).data,
      'TR4M9Z',
    );
    expect(find.text('**** **** **** 4444'), findsOneWidget);
    expect(find.text('20.11.2026 Cuma 09:30'), findsOneWidget);

    // Kart bilgileri ekranda bırakılmaz
    final numara = tester.widget<TextFormField>(
      find.byKey(const ValueKey('kartNumarasi')),
    );
    expect(numara.controller!.text, isEmpty);

    // Diyalog dışına dokunmak onu kapatmaz
    await tester.tapAt(const Offset(5, 5));
    await tester.pumpAndSettle();
    expect(find.byType(BiletOnayDiyalogu), findsOneWidget);

    await tester.tap(find.text('Ana Sayfaya Dön'));
    await tester.pumpAndSettle();
    expect(find.byType(BiletOnayDiyalogu), findsNothing);
    expect(find.byType(OdemeSayfasi), findsNothing);
    expect(find.text('Ana sayfa'), findsOneWidget);
  });

  testWidgets(
    'Koltuk bu arada satıldıysa uyarılır ve koltuk seçimine dönülür',
    (tester) async {
      const mesaj = 'Seçtiğiniz koltuklardan biri az önce satıldı.';
      sunucu.cevaplar['POST /api/biletler'] = (_) => (409, {'message': mesaj});
      await sayfayiAc(tester);
      await kartiDoldur(tester);
      await odemeYap(tester);

      expect(find.byType(BiletOnayDiyalogu), findsNothing);
      expect(find.text('Bilet alınamadı'), findsOneWidget);
      expect(find.textContaining(mesaj), findsOneWidget);

      await tester.tap(find.text('Koltuk Seçimine Dön'));
      await tester.pumpAndSettle();
      expect(find.byType(OdemeSayfasi), findsNothing);
      expect(sayfaSonucu, isTrue);
    },
  );

  testWidgets('Sunucu hatasında sayfada kalınır ve yeniden denenebilir', (
    tester,
  ) async {
    sunucu.cevaplar['POST /api/biletler'] = (_) =>
        (500, {'message': 'Sunucu hatası'});
    await sayfayiAc(tester);
    await kartiDoldur(tester);
    await odemeYap(tester);

    expect(find.text('Sunucu hatası'), findsOneWidget);
    expect(find.byType(OdemeSayfasi), findsOneWidget);
    expect(find.text('1000 TL Öde'), findsOneWidget);
  });
}
