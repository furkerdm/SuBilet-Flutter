import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'giris_sayfasi.dart';
import 'models/bilet.dart';
import 'services/api_servisi.dart';
import 'services/oturum_saglayici.dart';

/// Bilet iptal akışı: onay sorusu, sunucuya istek ve sonucun gösterilmesi.
/// Biletlerim ve PNR sorgulama ekranları aynı akışı kullanır.
///
/// İptal edilen biletin sunucudan gelen son hâlini döner; kullanıcı vazgeçerse
/// ya da sunucu reddederse null döner.
Future<Bilet?> biletiIptalEt(
  BuildContext context, {
  required ApiServisi apiServisi,
  required Bilet bilet,
}) async {
  // Sunucu iptal için bilet sahibinin oturumunu ister; PNR ile sorgulayan
  // ziyaretçi önce giriş yapar ve kaldığı yerden devam eder
  if (!context.read<OturumSaglayici>().girisYapildiMi) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text(
            'Bileti iptal etmek için satın alan hesapla giriş yapın.',
          ),
        ),
      );
    final girisYapildi = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => const GirisSayfasi()),
    );
    if (girisYapildi != true || !context.mounted) return null;
  }

  final onay = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Bilet İptali'),
      content: Text(
        '${bilet.pnrKodu} PNR kodlu (${bilet.sefer.kalkisSehirAd} → '
        '${bilet.sefer.varisSehirAd}, Koltuk ${bilet.koltukNo}) biletinizi '
        'iptal etmek istediğinize emin misiniz?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Vazgeç'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          child: const Text('İptal Et'),
        ),
      ],
    ),
  );
  if (onay != true || !context.mounted) return null;

  final bildirim = ScaffoldMessenger.of(context);
  final hataRengi = Theme.of(context).colorScheme.error;
  try {
    final iptalEdilen = await apiServisi.biletIptalEt(bilet.id);
    bildirim
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text('${bilet.pnrKodu} kodlu bilet iptal edildi.')),
      );
    return iptalEdilen;
  } catch (e) {
    bildirim
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(e.toString()), backgroundColor: hataRengi),
      );
    return null;
  }
}
