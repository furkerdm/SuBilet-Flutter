import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile/kayit_sayfasi.dart';
import 'package:mobile/services/api_servisi.dart';
import 'package:mobile/services/oturum_saglayici.dart';

const sozlesmeHatasi = 'Kayıt olmak için üyelik sözleşmesini onaylamalısınız.';

// Kayıt formunun metin alanlarını geçerli bilgilerle doldurur
Future<void> alanlariDoldur(WidgetTester tester) async {
  const bilgiler = {
    'Ad': 'Semih',
    'Soyad': 'Takılan',
    'E-posta': 'semih@ornek.com',
    'Cep Telefonu': '5321234567',
    'Şifre': 'Sifre123',
  };
  for (final alan in bilgiler.entries) {
    await tester.enterText(
      find.widgetWithText(TextFormField, alan.key),
      alan.value,
    );
  }
}

Future<void> kayitOlaBas(WidgetTester tester) async {
  final buton = find.text('Kayıt Ol');
  await tester.ensureVisible(buton);
  await tester.tap(buton);
  await tester.pump();
}

void main() {
  testWidgets('Klavye açıkken kayıt formu taşmaz ve kaydırılabilir', (
    tester,
  ) async {
    // Küçük bir telefon ekranı ve açık klavye
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const MaterialApp(home: KayitSayfasi()));

    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsOneWidget);

    // Klavyenin altında kalan giriş bağlantısına kaydırılarak ulaşılır
    final girisBaglantisi = find.text(
      'Zaten bir hesabınız var mı? Giriş Yapın',
    );
    expect(girisBaglantisi.hitTestable(), findsNothing);
    await tester.ensureVisible(girisBaglantisi);
    await tester.pumpAndSettle();
    expect(girisBaglantisi.hitTestable(), findsOneWidget);
  });

  testWidgets('Sözleşme onaylanmadan kayıt olunamaz', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: KayitSayfasi()));
    await alanlariDoldur(tester);

    await kayitOlaBas(tester);

    expect(find.text(sozlesmeHatasi), findsOneWidget);
    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets('Sözleşme onaylanınca kayıt tamamlanır', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});

    Map<String, dynamic>? istek;
    final oturum = OturumSaglayici(
      apiServisi: ApiServisi(
        baseUrl: 'http://test.local',
        client: MockClient((i) async {
          expect(i.url.path, '/api/hesap/kayit');
          istek = jsonDecode(i.body) as Map<String, dynamic>;
          return http.Response.bytes(
            utf8.encode(
              jsonEncode({
                'token': 'deneme-token',
                'gecerlilikBitisi': '2026-12-31T00:00:00Z',
                'kullanici': {'id': '1', 'ad': 'Semih', 'soyad': 'Takılan'},
              }),
            ),
            201,
          );
        }),
      ),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: oturum,
        child: const MaterialApp(home: KayitSayfasi()),
      ),
    );
    await alanlariDoldur(tester);

    final onay = find.byType(CheckboxListTile);
    await tester.ensureVisible(onay);
    await tester.tap(onay);
    await kayitOlaBas(tester);

    await tester.pump();

    expect(istek!['telefon'], '5321234567');
    expect(oturum.girisYapildiMi, isTrue);
    expect(find.text(sozlesmeHatasi), findsNothing);
    expect(find.text('Kayıt başarılı! Hoş geldin Semih'), findsOneWidget);
  });
}
