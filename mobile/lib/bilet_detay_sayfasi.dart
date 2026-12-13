import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import 'bilet_iptali.dart';
import 'models/bilet.dart';
import 'services/api_servisi.dart';

/// Tek biletin bütün bilgileri ve binişte okutulacak QR kod.
class BiletDetaySayfasi extends StatefulWidget {
  final Bilet bilet;
  final ApiServisi apiServisi;

  /// Bilet bu sayfada iptal edilince çalışır; önceki ekrandaki liste güncellenir
  final ValueChanged<Bilet> onDegisti;

  const BiletDetaySayfasi({
    super.key,
    required this.bilet,
    required this.apiServisi,
    required this.onDegisti,
  });

  @override
  State<BiletDetaySayfasi> createState() => _BiletDetaySayfasiState();
}

class _BiletDetaySayfasiState extends State<BiletDetaySayfasi> {
  late Bilet _bilet = widget.bilet;

  Future<void> _iptalEt() async {
    final iptalEdilen = await biletiIptalEt(
      context,
      apiServisi: widget.apiServisi,
      bilet: _bilet,
    );
    if (iptalEdilen == null) return;
    widget.onDegisti(iptalEdilen);
    if (mounted) setState(() => _bilet = iptalEdilen);
  }

  Future<void> _pnrKopyala() async {
    await Clipboard.setData(ClipboardData(text: _bilet.pnrKodu));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('PNR kodu kopyalandı.')));
  }

  static String _tarihSaat(DateTime z) {
    String iki(int s) => s.toString().padLeft(2, '0');
    return '${iki(z.day)}.${iki(z.month)}.${z.year} ${iki(z.hour)}:${iki(z.minute)}';
  }

  // Ekrana bakan biri numarayı okuyamasın diye her zaman maskeli gösterilir
  static String _maskeliTc(String tc) =>
      tc.length == 11 ? '${tc.substring(0, 3)}******${tc.substring(9)}' : tc;

  Widget _qrKarti() {
    final renkler = Theme.of(context).colorScheme;
    final iptal = _bilet.grup(DateTime.now()) == BiletGrubu.iptal;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Okuyucular açık zemin ister; koyu temada da beyaz kalır
            Opacity(
              opacity: iptal ? 0.25 : 1,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: QrImageView(
                  data: _bilet.qrIcerigi,
                  size: 200,
                  padding: EdgeInsets.zero,
                  errorCorrectionLevel: QrErrorCorrectLevel.Q,
                  semanticsLabel: '${_bilet.pnrKodu} PNR kodlu biletin QR kodu',
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: Text(
                    _bilet.pnrKodu,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 3,
                      color: renkler.primary,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _pnrKopyala,
                  tooltip: 'PNR kodunu kopyala',
                  icon: const Icon(Icons.copy, size: 20),
                ),
              ],
            ),
            Text(
              iptal
                  ? 'Bu bilet iptal edildi, binişte kullanılamaz.'
                  : 'Binişte bu QR kodu görevliye gösterin.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: iptal ? renkler.error : renkler.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _satir(String baslik, String deger) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      // Dar ekranda ya da büyük yazıda değer alt satıra geçer, taşmaz
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        spacing: 16,
        children: [
          Text(
            baslik,
            style: TextStyle(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          Text(deger, style: const TextStyle(fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sefer = _bilet.sefer;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Bilet Detayı'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _qrKarti(),
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    '${sefer.kalkisSehirAd} → ${sefer.varisSehirAd}',
                    style: Theme.of(context).textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  Text(sefer.firmaAd),
                  const Divider(height: 20),
                  _satir('Durum', _bilet.durumMetni),
                  _satir('Kalkış', _tarihSaat(sefer.kalkisZamani)),
                  _satir('Tahmini varış', _tarihSaat(sefer.tahminiVarisZamani)),
                  if (sefer.otobusPlaka.isNotEmpty)
                    _satir('Otobüs', sefer.otobusPlaka),
                  _satir('Koltuk', '${_bilet.koltukNo}'),
                  _satir('Yolcu', _bilet.yolcuAdSoyad),
                  _satir('Cinsiyet', _bilet.cinsiyet.gorunenAd),
                  _satir('T.C. Kimlik No', _maskeliTc(_bilet.tcKimlikNo)),
                  _satir('Ücret', '${_bilet.ucret.toStringAsFixed(0)} TL'),
                  _satir('Satış tarihi', _tarihSaat(_bilet.satisTarihi)),
                ],
              ),
            ),
          ),
          if (_bilet.iptalEdilebilir) ...[
            const SizedBox(height: 16),
            OutlinedButton.icon(
              onPressed: _iptalEt,
              icon: const Icon(Icons.cancel_outlined),
              label: const Text('Bileti İptal Et'),
            ),
          ],
        ],
      ),
    );
  }
}
