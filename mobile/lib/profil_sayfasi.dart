import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/api_servisi.dart';
import 'services/oturum_saglayici.dart';
import 'widgets/tema_secimi.dart';

/// Giriş yapan kullanıcının bilgileri, tema tercihi ve çıkış.
class ProfilSayfasi extends StatelessWidget {
  final Widget? menu;

  const ProfilSayfasi({super.key, this.menu});

  Future<void> _cikisYap(BuildContext context) async {
    final bildirim = ScaffoldMessenger.of(context);
    await context.read<OturumSaglayici>().oturumuKapat();
    bildirim.showSnackBar(const SnackBar(content: Text('Oturum kapatıldı.')));
  }

  static String _basHarfler(KullaniciBilgisi k) => [
    k.ad,
    k.soyad,
  ].where((m) => m.isNotEmpty).map((m) => m.characters.first).join();

  Widget _bilgi(IconData ikon, String baslik, String deger) => ListTile(
    leading: Icon(ikon),
    title: Text(baslik),
    subtitle: Text(deger.isEmpty ? 'Belirtilmemiş' : deger),
  );

  @override
  Widget build(BuildContext context) {
    final kullanici = context.watch<OturumSaglayici>().kullanici;
    final renkler = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hesabım'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      drawer: menu,
      body: kullanici == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                CircleAvatar(
                  radius: 36,
                  backgroundColor: renkler.primary,
                  foregroundColor: renkler.onPrimary,
                  child: Text(
                    _basHarfler(kullanici),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  kullanici.adSoyad,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Column(
                    children: [
                      _bilgi(Icons.email_outlined, 'E-posta', kullanici.eposta),
                      _bilgi(
                        Icons.phone_outlined,
                        'Cep Telefonu',
                        kullanici.telefon,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: TemaSecimi(),
                  ),
                ),
                const SizedBox(height: 16),
                FilledButton.tonalIcon(
                  onPressed: () => _cikisYap(context),
                  icon: const Icon(Icons.logout),
                  label: const Text('Çıkış Yap'),
                ),
              ],
            ),
    );
  }
}
