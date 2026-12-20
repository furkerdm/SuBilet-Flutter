import 'package:flutter/material.dart';

import '../models/bilet.dart';
import '../models/enumlar.dart';
import 'koltuk_dugmesi.dart';

/// Biletlerim listesinde ve PNR sorgulama sonucunda tek bileti gösteren kart.
class BiletKarti extends StatelessWidget {
  final Bilet bilet;

  /// "Bileti İptal Et" düğmesine basılınca çalışır; düğme yalnızca sunucunun
  /// iptal edilebilir dediği bilette görünür.
  final VoidCallback onIptal;

  /// Karta ya da "QR Kod" düğmesine dokununca çalışır
  final VoidCallback onDetay;

  const BiletKarti({
    super.key,
    required this.bilet,
    required this.onIptal,
    required this.onDetay,
  });

  static String _tarihSaat(DateTime z) {
    String iki(int s) => s.toString().padLeft(2, '0');
    return '${iki(z.day)}.${iki(z.month)}.${z.year} ${iki(z.hour)}:${iki(z.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final renkler = Theme.of(context).colorScheme;
    final gecersiz = bilet.durumMetni != BiletDurumu.aktif.gorunenAd;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onDetay,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Wrap(
                      spacing: 8,
                      children: [
                        Chip(
                          label: Text(
                            bilet.pnrKodu,
                            style: const TextStyle(
                              fontFamily: 'monospace',
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Chip(
                          label: Text(bilet.durumMetni),
                          backgroundColor: gecersiz
                              ? renkler.errorContainer
                              : null,
                          labelStyle: gecersiz
                              ? TextStyle(color: renkler.onErrorContainer)
                              : null,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${bilet.ucret.toStringAsFixed(0)} TL',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${bilet.sefer.kalkisSehirAd} → ${bilet.sefer.varisSehirAd}',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${bilet.sefer.firmaAd} · ${_tarihSaat(bilet.sefer.kalkisZamani)}',
              ),
              const Divider(height: 20),
              Row(
                children: [
                  CircleAvatar(
                    radius: 6,
                    backgroundColor: KoltukRenkleri.cinsiyet(bilet.cinsiyet),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${bilet.yolcuAdSoyad} · Koltuk ${bilet.koltukNo} '
                      '(${bilet.cinsiyet.gorunenAd})',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Dar ekranda düğmeler alt alta geçer
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  children: [
                    if (bilet.iptalEdilebilir)
                      OutlinedButton.icon(
                        onPressed: onIptal,
                        icon: const Icon(Icons.cancel_outlined),
                        label: const Text('Bileti İptal Et'),
                      ),
                    FilledButton.tonalIcon(
                      onPressed: onDetay,
                      icon: const Icon(Icons.qr_code_2),
                      label: const Text('QR Kod'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
