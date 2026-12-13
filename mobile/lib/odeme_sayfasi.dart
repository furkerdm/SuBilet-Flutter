import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models/enumlar.dart';
import 'models/kart_dogrulama.dart';
import 'models/odeme_sonucu.dart';
import 'models/satin_alma.dart';
import 'models/sefer.dart';
import 'models/yolcu_bilgisi.dart';
import 'services/api_servisi.dart';
import 'widgets/bilet_onay_diyalogu.dart';
import 'widgets/kart_bicimleyicileri.dart';
import 'widgets/koltuk_dugmesi.dart';
import 'widgets/sefer_karti.dart';
import 'giris_sayfasi.dart';

class OdemeSayfasi extends StatefulWidget {
  final Sefer sefer;
  final Map<int, Cinsiyet> koltuklar;
  final List<YolcuBilgisi> yolcular;
  final String iletisimEposta;
  final String iletisimTelefon;
  final ApiServisi apiServisi;
  final DateTime? simdi;

  const OdemeSayfasi({
    super.key,
    required this.sefer,
    required this.koltuklar,
    required this.yolcular,
    required this.iletisimEposta,
    required this.iletisimTelefon,
    required this.apiServisi,
    this.simdi,
  });

  @override
  State<OdemeSayfasi> createState() => _OdemeSayfasiState();
}

class _OdemeSayfasiState extends State<OdemeSayfasi> {
  final _formAnahtari = GlobalKey<FormState>();
  final _kartSahibi = TextEditingController();
  final _kartNumarasi = TextEditingController();
  final _sonKullanma = TextEditingController();
  final _cvv = TextEditingController();

  bool _isleniyor = false;

  List<int> get _koltukNolari => widget.koltuklar.keys.toList()..sort();

  double get _toplam => widget.koltuklar.length * widget.sefer.fiyat;

  @override
  void dispose() {
    _kartSahibi.dispose();
    _kartNumarasi.dispose();
    _sonKullanma.dispose();
    _cvv.dispose();
    super.dispose();
  }

  Future<void> _odemeYap() async {
    FocusScope.of(context).unfocus();
    if (!_formAnahtari.currentState!.validate()) return;

    if (widget.apiServisi.token?.isEmpty ?? true) {
      final girisBasarili = await Navigator.push<bool>(
        context,
        MaterialPageRoute(builder: (_) => const GirisSayfasi()),
      );
      if (girisBasarili != true || !mounted) return;
    }

    setState(() => _isleniyor = true);
    final sonDortHane = KartDogrulama.sonDortHane(_kartNumarasi.text);

    try {
      final yanit = await widget.apiServisi.biletSatinAl(
        SatinAlmaIstegi(
          seferId: widget.sefer.id,
          kartSonDortHane: sonDortHane,
          iletisimEposta: widget.iletisimEposta,
          iletisimTelefon: widget.iletisimTelefon,
          yolcular: widget.yolcular,
        ),
      );
      if (!mounted) return;

      // PNR kodlarını ve tutarı sunucu belirler
      final sonuc = OdemeSonucu(
        sefer: widget.sefer,
        kartSonDortHane: yanit.kartSonDortHane,
        toplamTutar: yanit.toplamTutar,
        odemeTarihi: DateTime.now(),
        biletler: [
          for (final b in yanit.biletler)
            BiletOzeti(
              koltukNo: b.koltukNo,
              cinsiyet: widget.koltuklar[b.koltukNo]!,
              pnrKodu: b.pnrKodu,
            ),
        ],
      );

      _kartSahibi.clear();
      _kartNumarasi.clear();
      _sonKullanma.clear();
      _cvv.clear();
      setState(() => _isleniyor = false);

      await BiletOnayDiyalogu.goster(
        context,
        sonuc,
        onTamam: () => Navigator.of(context).popUntil((route) => route.isFirst),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isleniyor = false);
      // 409: koltuk bu arada satıldı ya da sefer satışa kapandı
      if (e is ApiHatasi && e.durumKodu == 409) {
        await _satinAlinamadi(e.mesaj);
      } else {
        _hataGoster(e.toString());
      }
    }
  }

  void _hataGoster(String mesaj) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mesaj),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  Future<void> _satinAlinamadi(String mesaj) async {
    final koltukSecimineDon = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.event_seat_outlined),
        title: const Text('Bilet alınamadı'),
        content: Text('$mesaj\n\nKartınızdan ödeme alınmadı.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Kapat'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Koltuk Seçimine Dön'),
          ),
        ],
      ),
    );
    // Koltuk haritası "true" sonucunu alınca dolu koltukları yeniden çeker
    if (koltukSecimineDon == true && mounted) Navigator.pop(context, true);
  }

  Widget _koltukOzeti() {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Koltuklar',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            for (final no in _koltukNolari)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 6,
                      backgroundColor: KoltukRenkleri.cinsiyet(
                        widget.koltuklar[no]!,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('Koltuk $no · ${widget.koltuklar[no]!.gorunenAd}'),
                    const Spacer(),
                    Text('${widget.sefer.fiyat.toStringAsFixed(0)} TL'),
                  ],
                ),
              ),
            const Divider(height: 20),
            Row(
              children: [
                const Text(
                  'Toplam',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                Text(
                  '${_toplam.toStringAsFixed(0)} TL',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _kartFormu() {
    final renkler = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Form(
        key: _formAnahtari,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 14,
          children: [
            Text(
              'Kart Bilgileri',
              style: Theme.of(context).textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.bold),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.lock_outline, size: 18, color: renkler.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Bu bir ödeme simülasyonudur; kartınızdan para çekilmez. '
                        'Kart numaranız saklanmaz, yalnızca son 4 hanesi kaydedilir.',
                    style: TextStyle(
                      fontSize: 13,
                      color: renkler.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            TextFormField(
              key: const ValueKey('kartSahibi'),
              controller: _kartSahibi,
              enabled: !_isleniyor,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.creditCardName],
              decoration: const InputDecoration(
                labelText: 'Kart üzerindeki ad soyad',
                prefixIcon: Icon(Icons.person_outline),
                border: OutlineInputBorder(),
              ),
              validator: KartDogrulama.kartSahibiHatasi,
            ),
            TextFormField(
              key: const ValueKey('kartNumarasi'),
              controller: _kartNumarasi,
              enabled: !_isleniyor,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.creditCardNumber],
              inputFormatters: [KartNumarasiBicimleyici()],
              decoration: const InputDecoration(
                labelText: 'Kart numarası',
                hintText: '0000 0000 0000 0000',
                helperText: 'Deneme için: 4242 4242 4242 4242',
                prefixIcon: Icon(Icons.credit_card),
                border: OutlineInputBorder(),
              ),
              validator: KartDogrulama.kartNumarasiHatasi,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Expanded(
                  child: TextFormField(
                    key: const ValueKey('sonKullanma'),
                    controller: _sonKullanma,
                    enabled: !_isleniyor,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [
                      AutofillHints.creditCardExpirationDate,
                    ],
                    inputFormatters: [SonKullanmaBicimleyici()],
                    decoration: const InputDecoration(
                      labelText: 'Son kullanma',
                      hintText: 'AA/YY',
                      prefixIcon: Icon(Icons.event),
                      border: OutlineInputBorder(),
                      errorMaxLines: 2,
                    ),
                    validator: (metin) => KartDogrulama.sonKullanmaHatasi(
                      metin,
                      simdi: widget.simdi,
                    ),
                  ),
                ),
                Expanded(
                  child: TextFormField(
                    key: const ValueKey('cvv'),
                    controller: _cvv,
                    enabled: !_isleniyor,
                    keyboardType: TextInputType.number,
                    obscureText: true,
                    autofillHints: const [AutofillHints.creditCardSecurityCode],
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    onFieldSubmitted: (_) => _odemeYap(),
                    decoration: const InputDecoration(
                      labelText: 'CVV',
                      hintText: '000',
                      prefixIcon: Icon(Icons.password),
                      border: OutlineInputBorder(),
                      errorMaxLines: 2,
                    ),
                    validator: KartDogrulama.cvvHatasi,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _odemeCubugu() {
    return Material(
      elevation: 8,
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: FilledButton(
            onPressed: _isleniyor ? null : _odemeYap,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: _isleniyor
                ? const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2.5),
                ),
                SizedBox(width: 12),
                Text('Ödeme işleniyor...'),
              ],
            )
                : Text('${_toplam.toStringAsFixed(0)} TL Öde'),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isleniyor,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Ödeme'),
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 6, bottom: 16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SeferKarti(sefer: widget.sefer),
              _koltukOzeti(),
              _kartFormu(),
            ],
          ),
        ),
        bottomNavigationBar: _odemeCubugu(),
      ),
    );
  }
}