import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'models/enumlar.dart';
import 'models/sefer.dart';
import 'models/yolcu_bilgisi.dart';
import 'odeme_sayfasi.dart';
import 'services/api_servisi.dart';
import 'widgets/koltuk_dugmesi.dart';
import 'widgets/sefer_karti.dart';

class YolcuBilgileriSayfasi extends StatefulWidget {
  final Sefer sefer;
  final Map<int, Cinsiyet> koltuklar;
  final ApiServisi? apiServisi;

  const YolcuBilgileriSayfasi({
    super.key,
    required this.sefer,
    required this.koltuklar,
    this.apiServisi,
  });

  @override
  State<YolcuBilgileriSayfasi> createState() => _YolcuBilgileriSayfasiState();
}

class _YolcuBilgileriSayfasiState extends State<YolcuBilgileriSayfasi> {
  final _formKey = GlobalKey<FormState>();
  final _epostaController = TextEditingController();
  final _telefonController = TextEditingController();

  late final List<int> _koltukNolari = widget.koltuklar.keys.toList()..sort();
  late final Map<int, TextEditingController> _tcControllers = {
    for (final no in _koltukNolari) no: TextEditingController(),
  };
  late final Map<int, TextEditingController> _adControllers = {
    for (final no in _koltukNolari) no: TextEditingController(),
  };
  late final Map<int, TextEditingController> _soyadControllers = {
    for (final no in _koltukNolari) no: TextEditingController(),
  };

  @override
  void dispose() {
    _epostaController.dispose();
    _telefonController.dispose();
    for (final c in _tcControllers.values) {
      c.dispose();
    }
    for (final c in _adControllers.values) {
      c.dispose();
    }
    for (final c in _soyadControllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _odemeyeGec() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final yolcular = [
      for (final no in _koltukNolari)
        YolcuBilgisi(
          koltukNo: no,
          cinsiyet: widget.koltuklar[no]!,
          tcKimlikNo: _tcControllers[no]!.text.trim(),
          ad: _adControllers[no]!.text.trim(),
          soyad: _soyadControllers[no]!.text.trim(),
        ),
    ];

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OdemeSayfasi(
          sefer: widget.sefer,
          koltuklar: Map.of(widget.koltuklar),
          yolcular: yolcular,
          iletisimEposta: _epostaController.text.trim(),
          iletisimTelefon: _telefonController.text.trim(),
          apiServisi: widget.apiServisi,
        ),
      ),
    );
  }

  Widget _yolcuKarti(int no) {
    final cinsiyet = widget.koltuklar[no]!;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 10,
                  backgroundColor: KoltukRenkleri.cinsiyet(cinsiyet),
                  child: Text(
                    cinsiyet == Cinsiyet.kadin ? 'K' : 'E',
                    style: const TextStyle(
                      fontSize: 11,
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'Koltuk $no · ${cinsiyet.gorunenAd} Yolcu',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            TextFormField(
              key: ValueKey('tc-$no'),
              controller: _tcControllers[no],
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(11),
              ],
              decoration: const InputDecoration(
                labelText: 'T.C. Kimlik Numarası',
                prefixIcon: Icon(Icons.badge_outlined),
                border: OutlineInputBorder(),
              ),
              validator: YolcuBilgisi.tcKimlikHatasi,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 12,
              children: [
                Expanded(
                  child: TextFormField(
                    key: ValueKey('ad-$no'),
                    controller: _adControllers[no],
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Ad',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                    validator: (d) => (d == null || d.trim().isEmpty)
                        ? 'Ad alanını girin.'
                        : null,
                  ),
                ),
                Expanded(
                  child: TextFormField(
                    key: ValueKey('soyad-$no'),
                    controller: _soyadControllers[no],
                    textCapitalization: TextCapitalization.words,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Soyad',
                      border: OutlineInputBorder(),
                    ),
                    validator: (d) => (d == null || d.trim().isEmpty)
                        ? 'Soyad alanını girin.'
                        : null,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _iletisimKarti() {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            const Text(
              'İletişim Bilgileri',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            TextFormField(
              key: const ValueKey('yolcuEposta'),
              controller: _epostaController,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'E-posta',
                hintText: 'bilet@ornek.com',
                prefixIcon: Icon(Icons.email_outlined),
                border: OutlineInputBorder(),
              ),
              validator: (d) {
                if (d == null || d.trim().isEmpty) {
                  return 'E-posta adresini girin.';
                }
                final regex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                if (!regex.hasMatch(d.trim())) {
                  return 'Geçerli bir e-posta adresi girin.';
                }
                return null;
              },
            ),
            TextFormField(
              key: const ValueKey('yolcuTelefon'),
              controller: _telefonController,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(11),
              ],
              decoration: const InputDecoration(
                labelText: 'Cep Telefonu',
                hintText: '5XX XXX XX XX',
                prefixIcon: Icon(Icons.phone_outlined),
                border: OutlineInputBorder(),
              ),
              validator: (d) {
                final rakamlar = (d ?? '').replaceAll(RegExp(r'\D'), '');
                if (rakamlar.length < 10 || rakamlar.length > 11) {
                  return 'Geçerli bir telefon numarası girin (10 veya 11 hane).';
                }
                return null;
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final toplam = _koltukNolari.length * widget.sefer.fiyat;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Yolcu Bilgileri'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          padding: const EdgeInsets.only(top: 6, bottom: 16),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SeferKarti(sefer: widget.sefer),
              for (final no in _koltukNolari) _yolcuKarti(no),
              _iletisimKarti(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Material(
        elevation: 8,
        color: Theme.of(context).colorScheme.surface,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: FilledButton(
              onPressed: _odemeyeGec,
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(52),
              ),
              child: Text(
                'Ödemeye Geç (${toplam.toStringAsFixed(0)} TL)',
              ),
            ),
          ),
        ),
      ),
    );
  }
}