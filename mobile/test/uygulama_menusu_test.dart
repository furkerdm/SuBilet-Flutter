import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:mobile/main.dart';
import 'package:mobile/services/oturum_saglayici.dart';
import 'package:mobile/services/tema_saglayici.dart';

import 'yardimcilar/sahte_sunucu.dart';

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    SharedPreferences.setMockInitialValues({});
  });

  Future<void> menuyuAc(WidgetTester tester, OturumSaglayici oturum) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: oturum),
          ChangeNotifierProvider(create: (_) => TemaSaglayici()),
        ],
        child: const MaterialApp(
          home: Scaffold(drawer: UygulamaMenusu(), body: SizedBox()),
        ),
      ),
    );
    tester.state<ScaffoldState>(find.byType(Scaffold)).openDrawer();
    await tester.pumpAndSettle();
  }

  testWidgets('Giriş yapılmamışken menüde giriş ve kayıt var, çıkış yok', (
    tester,
  ) async {
    await menuyuAc(tester, OturumSaglayici(apiServisi: SahteSunucu({}).api));

    expect(find.text('Giriş Yap'), findsOneWidget);
    expect(find.text('Kayıt Ol'), findsOneWidget);
    expect(find.text('Çıkış Yap'), findsNothing);
    expect(find.text('Yönetici Paneli'), findsNothing);
  });

  testWidgets('Yolcu menüde çıkışı görür, yönetici panelini görmez', (
    tester,
  ) async {
    await menuyuAc(tester, await girisliOturum(SahteSunucu({})));

    expect(find.text('Çıkış Yap'), findsOneWidget);
    expect(find.text('Giriş Yap'), findsNothing);
    expect(find.text('Yönetici Paneli'), findsNothing);
  });

  testWidgets('Yönetici menüde yönetici panelini ve çıkışı görür', (
    tester,
  ) async {
    await menuyuAc(
      tester,
      await girisliOturum(SahteSunucu({}), roller: ['Admin']),
    );

    expect(find.text('Yönetici Paneli'), findsOneWidget);
    expect(find.text('Çıkış Yap'), findsOneWidget);
    expect(find.text('Giriş Yap'), findsNothing);
  });
}
