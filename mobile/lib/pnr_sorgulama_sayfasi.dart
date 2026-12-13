import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'bilet_detay_sayfasi.dart';
import 'bilet_iptali.dart';
import 'models/bilet.dart';
import 'services/api_servisi.dart';
import 'widgets/bilet_karti.dart';

/// PNR kodu ve yolcunun soyadıyla bilet sorgulama; giriş yapmadan da kullanılır.
class PnrSorgulamaSayfasi extends StatelessWidget {
  final ApiServisi apiServisi;

  const PnrSorgulamaSayfasi({super.key, required this.apiServisi});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bilet Sorgula'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.only(bottom: 16),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        child: PnrSorgulama(apiServisi: apiServisi),
      ),
    );
  }
}

/// Sorgulama formu ve sonucu. Ayrı sayfada ve giriş yapmamış kullanıcının
/// Biletlerim sekmesinde kullanılır.
class PnrSorgulama extends StatefulWidget {
  final ApiServisi apiServisi;

  const PnrSorgulama({super.key, required this.apiServisi});

  @override
  State<PnrSorgulama> createState() => _PnrSorgulamaState();
}

class _PnrSorgulamaState extends State<PnrSorgulama> {
  final _formAnahtari = GlobalKey<FormState>();
  final _pnrController = TextEditingController();
  final _soyadController = TextEditingController();

  List<Bilet> _biletler = [];
  bool _yukleniyor = false;
  String? _hataMesaji;

  @override
  void dispose() {
    _pnrController.dispose();
    _soyadController.dispose();
    super.dispose();
  }

  Future<void> _sorgula() async {
    FocusScope.of(context).unfocus();
    if (_yukleniyor || !_formAnahtari.currentState!.validate()) return;

    setState(() {
      _yukleniyor = true;
      _hataMesaji = null;
      _biletler = [];
    });
    try {
      final sonuc = await widget.apiServisi.pnrIleSorgula(
        pnrKodu: _pnrController.text,
        soyad: _soyadController.text,
      );
      if (!mounted) return;
      setState(() {
        _biletler = sonuc;
        _yukleniyor = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _hataMesaji = e.toString();
        _yukleniyor = false;
      });
    }
  }

  Future<void> _iptalEt(Bilet bilet) async {
    final iptalEdilen = await biletiIptalEt(
      context,
      apiServisi: widget.apiServisi,
      bilet: bilet,
    );
    if (iptalEdilen != null) _biletiGuncelle(iptalEdilen);
  }

  void _biletiGuncelle(Bilet guncel) {
    if (!mounted) return;
    setState(() {
      _biletler = [for (final b in _biletler) b.id == guncel.id ? guncel : b];
    });
  }

  void _detayAc(Bilet bilet) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BiletDetaySayfasi(
          bilet: bilet,
          apiServisi: widget.apiServisi,
          onDegisti: _biletiGuncelle,
        ),
      ),
    );
  }

  Widget _form() {
    return Card(
      margin: const EdgeInsets.all(16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formAnahtari,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              TextFormField(
                key: const ValueKey('pnrKodu'),
                controller: _pnrController,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]')),
                  LengthLimitingTextInputFormatter(8),
                ],
                decoration: const InputDecoration(
                  labelText: 'PNR Kodu',
                  hintText: 'Örn: 72J32N',
                  prefixIcon: Icon(Icons.confirmation_number_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: (d) => (d == null || d.trim().isEmpty)
                    ? 'PNR kodunu girin.'
                    : null,
              ),
              TextFormField(
                key: const ValueKey('pnrSoyad'),
                controller: _soyadController,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.search,
                autocorrect: false,
                decoration: const InputDecoration(
                  labelText: 'Yolcu Soyadı',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                validator: (d) => (d == null || d.trim().isEmpty)
                    ? 'Yolcunun soyadını girin.'
                    : null,
                onFieldSubmitted: (_) => _sorgula(),
              ),
              FilledButton.icon(
                onPressed: _yukleniyor ? null : _sorgula,
                icon: const Icon(Icons.search),
                label: const Text('Bilet Sorgula'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _form(),
        if (_yukleniyor)
          const Padding(
            padding: EdgeInsets.all(24),
            child: Center(child: CircularProgressIndicator()),
          ),
        if (_hataMesaji != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Text(
              _hataMesaji!,
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        for (final bilet in _biletler)
          BiletKarti(
            bilet: bilet,
            onIptal: () => _iptalEt(bilet),
            onDetay: () => _detayAc(bilet),
          ),
      ],
    );
  }
}
