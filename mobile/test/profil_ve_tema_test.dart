import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile/main.dart';
import 'package:mobile/profil_sayfasi.dart';
import 'package:mobile/services/tema_saglayici.dart';

import 'yardimcilar/sahte_sunucu.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  Brightness parlaklik(WidgetTester tester) =>
      Theme.of(tester.element(find.byType(NavigationBar))).brightness;

  testWidgets('Yan menüden seçilen koyu tema uygulanır ve saklanır', (
    tester,
  ) async {
    await tester.pumpWidget(const SuBiletApp());
    await tester.pumpAndSettle();
    expect(parlaklik(tester), Brightness.light);

    await tester.tap(find.byTooltip('Gezinme menüsünü aç'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Koyu'));
    await tester.pumpAndSettle();
    expect(parlaklik(tester), Brightness.dark);

    // Uygulama yeniden açılınca tercih korunur
    final yeni = TemaSaglayici();
    await yeni.yukle();
    expect(yeni.mod, ThemeMode.dark);
  });

  test('Tanınmayan kayıt varsa telefonun teması kullanılır', () async {
    SharedPreferences.setMockInitialValues({'subilet_tema': 'mor'});
    final tema = TemaSaglayici();
    await tema.yukle();
    expect(tema.mod, ThemeMode.system);
  });

  testWidgets('Profil sayfası bilgileri gösterir ve çıkış yapar', (
    tester,
  ) async {
    final oturum = await girisliOturum(SahteSunucu({}));
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: oturum),
          ChangeNotifierProvider(create: (_) => TemaSaglayici()),
        ],
        child: const MaterialApp(home: ProfilSayfasi()),
      ),
    );

    expect(find.text('Ayşe Yılmaz'), findsOneWidget);
    expect(find.text('AY'), findsOneWidget);
    expect(find.text('ayse@ornek.com'), findsOneWidget);
    expect(find.text('05321234567'), findsOneWidget);
    expect(find.text('Görünüm'), findsOneWidget);

    await tester.ensureVisible(find.text('Çıkış Yap'));
    await tester.tap(find.text('Çıkış Yap'));
    await tester.pump();
    await tester.pump();
    expect(oturum.girisYapildiMi, isFalse);
  });
}
