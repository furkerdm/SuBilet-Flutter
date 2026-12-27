import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'models/enumlar.dart';
import 'models/json_yardimcilari.dart';
import 'models/sefer.dart';
import 'models/sehir.dart';
import 'services/api_servisi.dart';
import 'services/oturum_saglayici.dart';

class YoneticiPaneliSayfasi extends StatefulWidget {
  final ApiServisi apiServisi;

  const YoneticiPaneliSayfasi({super.key, required this.apiServisi});

  @override
  State<YoneticiPaneliSayfasi> createState() => _YoneticiPaneliSayfasiState();
}

class _YoneticiPaneliSayfasiState extends State<YoneticiPaneliSayfasi> {
  PanelOzet? _ozet;
  List<Sefer> _seferler = [];
  List<Sehir> _sehirler = [];
  List<FirmaSecenegi> _firmalar = [];
  bool _yukleniyor = true;
  String? _hataMesaji;
  int? _hataDurumKodu;

  @override
  void initState() {
    super.initState();
    _verileriYukle();
  }

  Future<void> _verileriYukle() async {
    setState(() {
      _yukleniyor = true;
      _hataMesaji = null;
      _hataDurumKodu = null;
    });

    try {
      final sonuclar = await Future.wait([
        widget.apiServisi.panelOzetGetir(),
        widget.apiServisi.tumSeferleriGetir(),
        widget.apiServisi.sehirleriGetir(),
        widget.apiServisi.firmalariGetir(),
      ]);
      if (!mounted) return;
      setState(() {
        _ozet = sonuclar[0] as PanelOzet;
        _seferler = sonuclar[1] as List<Sefer>;
        _sehirler = sonuclar[2] as List<Sehir>;
        _firmalar = sonuclar[3] as List<FirmaSecenegi>;
        _yukleniyor = false;
      });
    } on ApiHatasi catch (e) {
      if (!mounted) return;
      setState(() {
        _hataMesaji = e.mesaj;
        _hataDurumKodu = e.durumKodu;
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

  Future<void> _seferFormuAc({Sefer? mevcut}) async {
    final kaydedildi = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => _SeferFormSayfasi(
          apiServisi: widget.apiServisi,
          sehirler: _sehirler,
          firmalar: _firmalar,
          mevcutSefer: mevcut,
        ),
      ),
    );
    if (kaydedildi == true && mounted) {
      await _verileriYukle();
    }
  }

  Future<void> _seferSil(Sefer sefer) async {
    final onay = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Seferi Sil'),
        content: Text(
          '${sefer.kalkisSehirAd} → ${sefer.varisSehirAd} (${_tarihSaat(sefer.kalkisZamani)}) '
              'seferini silmek istediğinize emin misiniz?',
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
            ),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (onay != true || !mounted) return;

    try {
      await widget.apiServisi.seferSil(sefer.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sefer silindi.')),
      );
      await _verileriYukle();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  String _tarihSaat(DateTime z) {
    String iki(int s) => s.toString().padLeft(2, '0');
    return '${iki(z.day)}.${iki(z.month)}.${z.year} ${iki(z.hour)}:${iki(z.minute)}';
  }

  Widget _ozetSatiri(Widget sol, Widget sag) =>
      Row(children: [Expanded(child: sol), Expanded(child: sag)]);

  Widget _ozetKarti(String baslik, int deger, IconData ikon) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(ikon, color: Colors.indigo, size: 28),
            const SizedBox(height: 6),
            Text(
              '$deger',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            Text(baslik, style: const TextStyle(fontSize: 13)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final kullanici = context.watch<OturumSaglayici>().kullanici;
    final yetkiliMi = kullanici?.yoneticiMi ?? false;

    if (!yetkiliMi) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Yönetici Paneli'),
          backgroundColor: Colors.indigo,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Bu sayfaya yalnızca yönetici (Admin) rolündeki kullanıcılar erişebilir.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Yönetici Paneli'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Yenile',
            onPressed: _yukleniyor ? null : _verileriYukle,
          ),
        ],
      ),
      floatingActionButton: _hataMesaji == null
          ? FloatingActionButton.extended(
        onPressed: () => _seferFormuAc(),
        icon: const Icon(Icons.add),
        label: const Text('Sefer Ekle'),
      )
          : null,
      body: _yukleniyor
          ? const Center(child: CircularProgressIndicator())
          : _hataMesaji != null
          ? Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _hataDurumKodu == 403 || _hataDurumKodu == 401
                    ? Icons.lock_outline
                    : Icons.error_outline,
                size: 48,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: 12),
              Text(_hataMesaji!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _verileriYukle,
                child: const Text('Tekrar Dene'),
              ),
            ],
          ),
        ),
      )
          : RefreshIndicator(
        onRefresh: _verileriYukle,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
          children: [
            // Kartların yüksekliği içeriğe göredir; dar ekranda ve büyük yazıda taşmaz
            if (_ozet != null) ...[
              _ozetSatiri(
                _ozetKarti('Şehir', _ozet!.sehirSayisi, Icons.location_city),
                _ozetKarti('Firma', _ozet!.firmaSayisi, Icons.business),
              ),
              _ozetSatiri(
                _ozetKarti('Sefer', _ozet!.seferSayisi, Icons.directions_bus),
                _ozetKarti('Bilet', _ozet!.biletSayisi, Icons.confirmation_number),
              ),
            ],
            const Padding(
              padding: EdgeInsets.fromLTRB(4, 16, 4, 8),
              child: Text(
                'Seferler',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            if (_seferler.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Henüz kayıtlı sefer bulunmuyor.',
                  textAlign: TextAlign.center,
                ),
              )
            else
              for (final sefer in _seferler)
                Card(
                  margin: const EdgeInsets.symmetric(vertical: 4),
                  child: ListTile(
                    title: Text(
                      '${sefer.kalkisSehirAd} → ${sefer.varisSehirAd}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${sefer.firmaAd} (${sefer.otobusPlaka})\n'
                          '${_tarihSaat(sefer.kalkisZamani)} · ${sefer.fiyat.toStringAsFixed(0)} TL · ${sefer.durum.gorunenAd}',
                    ),
                    isThreeLine: true,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit_outlined),
                          tooltip: 'Düzenle',
                          onPressed: () => _seferFormuAc(mevcut: sefer),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.delete_outline,
                            color: Theme.of(context).colorScheme.error,
                          ),
                          tooltip: 'Sil',
                          onPressed: () => _seferSil(sefer),
                        ),
                      ],
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}

class _SeferFormSayfasi extends StatefulWidget {
  final ApiServisi apiServisi;
  final List<Sehir> sehirler;
  final List<FirmaSecenegi> firmalar;
  final Sefer? mevcutSefer;

  const _SeferFormSayfasi({
    required this.apiServisi,
    required this.sehirler,
    required this.firmalar,
    this.mevcutSefer,
  });

  @override
  State<_SeferFormSayfasi> createState() => _SeferFormSayfasiState();
}

class _SeferFormSayfasiState extends State<_SeferFormSayfasi> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _fiyatController;

  int? _firmaId;
  int? _otobusId;
  List<OtobusSecenegi> _otobusler = [];
  bool _otobusYukleniyor = false;

  late int _kalkisSehirId;
  late int _varisSehirId;
  late DateTime _kalkisZamani;
  late DateTime _varisZamani;
  late SeferDurumu _durum;
  bool _kaydediliyor = false;

  bool get _duzenlemeMi => widget.mevcutSefer != null;

  @override
  void initState() {
    super.initState();
    final s = widget.mevcutSefer;
    _fiyatController = TextEditingController(
      text: s != null ? s.fiyat.toStringAsFixed(0) : '',
    );

    _firmaId = s?.firmaId ?? (widget.firmalar.isNotEmpty ? widget.firmalar.first.id : null);
    _otobusId = s?.otobusId;

    _kalkisSehirId =
        s?.kalkisSehirId ?? (widget.sehirler.isNotEmpty ? widget.sehirler.first.id : 1);
    _varisSehirId = s?.varisSehirId ??
        (widget.sehirler.length > 1 ? widget.sehirler[1].id : _kalkisSehirId);
    _kalkisZamani = s?.kalkisZamani ?? DateTime.now().add(const Duration(days: 1));
    _varisZamani = s?.tahminiVarisZamani ?? _kalkisZamani.add(const Duration(hours: 5));
    _durum = s?.durum ?? SeferDurumu.aktif;

    if (_firmaId != null) {
      _otobusleriYukle(_firmaId!, seciliOtobusuKoru: _duzenlemeMi);
    }
  }

  @override
  void dispose() {
    _fiyatController.dispose();
    super.dispose();
  }

  Future<void> _otobusleriYukle(int firmaId, {bool seciliOtobusuKoru = false}) async {
    setState(() {
      _otobusYukleniyor = true;
      if (!seciliOtobusuKoru) _otobusId = null;
    });

    try {
      final liste = await widget.apiServisi.otobusleriGetir(firmaId: firmaId);
      if (!mounted) return;
      setState(() {
        _otobusler = liste;
        if (liste.isEmpty) {
          _otobusId = null;
        } else if (!liste.any((o) => o.id == _otobusId)) {
          _otobusId = liste.first.id;
        }
        _otobusYukleniyor = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _otobusler = [];
        _otobusId = null;
        _otobusYukleniyor = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Otobüsler yüklenemedi: $e'),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _tarihSaatSec({required bool kalkisMi}) async {
    final mevcut = kalkisMi ? _kalkisZamani : _varisZamani;
    // Düzenlenen sefer bu aralığın dışındaysa aralık sefer tarihine genişletilir
    // (tarih seçici, başlangıç tarihi aralıkta değilse hata verir)
    final ilk = DateTime.now().subtract(const Duration(days: 30));
    final son = DateTime.now().add(const Duration(days: 365));
    final tarih = await showDatePicker(
      context: context,
      initialDate: mevcut,
      firstDate: mevcut.isBefore(ilk) ? mevcut : ilk,
      lastDate: mevcut.isAfter(son) ? mevcut : son,
    );
    if (tarih == null || !mounted) return;

    final saat = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(mevcut),
    );
    if (saat == null || !mounted) return;

    final secilen = DateTime(tarih.year, tarih.month, tarih.day, saat.hour, saat.minute);
    setState(() {
      if (kalkisMi) {
        _kalkisZamani = secilen;
        if (!_varisZamani.isAfter(_kalkisZamani)) {
          _varisZamani = _kalkisZamani.add(const Duration(hours: 4));
        }
      } else {
        _varisZamani = secilen;
      }
    });
  }

  Future<void> _kaydet() async {
    if (!_formKey.currentState!.validate()) return;
    if (_firmaId == null || _otobusId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen firma ve otobüs seçin.')),
      );
      return;
    }

    final govde = {
      'firmaId': _firmaId,
      'otobusId': _otobusId,
      'kalkisSehirId': _kalkisSehirId,
      'varisSehirId': _varisSehirId,
      'kalkisZamani': tarihJson(_kalkisZamani),
      'tahminiVarisZamani': tarihJson(_varisZamani),
      'fiyat': double.parse(_fiyatController.text.trim().replaceAll(',', '.')),
      'durum': _durum.deger,
    };

    setState(() => _kaydediliyor = true);
    try {
      if (_duzenlemeMi) {
        await widget.apiServisi.seferGuncelle(widget.mevcutSefer!.id, govde);
      } else {
        await widget.apiServisi.seferEkle(govde);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(_duzenlemeMi ? 'Sefer güncellendi.' : 'Sefer oluşturuldu.'),
          backgroundColor: Colors.green,
        ),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _kaydediliyor = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString()),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  String _tarihSaatMetni(DateTime z) {
    String iki(int s) => s.toString().padLeft(2, '0');
    return '${iki(z.day)}.${iki(z.month)}.${z.year} ${iki(z.hour)}:${iki(z.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_duzenlemeMi ? 'Sefer Düzenle' : 'Yeni Sefer Ekle'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DropdownButtonFormField<int>(
                value: _firmaId,
                decoration: const InputDecoration(
                  labelText: 'Firma',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final f in widget.firmalar)
                    DropdownMenuItem(value: f.id, child: Text(f.ad)),
                ],
                onChanged: (v) {
                  if (v == null || v == _firmaId) return;
                  setState(() => _firmaId = v);
                  _otobusleriYukle(v);
                },
                validator: (v) => v == null ? 'Firma seçin.' : null,
              ),
              const SizedBox(height: 12),
              if (_otobusYukleniyor)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Center(child: CircularProgressIndicator()),
                )
              else
                DropdownButtonFormField<int>(
                  value: _otobusId,
                  decoration: const InputDecoration(
                    labelText: 'Otobüs',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final o in _otobusler)
                      DropdownMenuItem(value: o.id, child: Text(o.plaka)),
                  ],
                  onChanged: _otobusler.isEmpty
                      ? null
                      : (v) {
                    if (v != null) setState(() => _otobusId = v);
                  },
                  validator: (v) =>
                  v == null ? 'Bu firmaya ait bir otobüs seçin.' : null,
                ),
              const SizedBox(height: 12),
              if (widget.sehirler.isNotEmpty) ...[
                DropdownButtonFormField<int>(
                  value: _kalkisSehirId,
                  decoration: const InputDecoration(
                    labelText: 'Kalkış Şehri',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final s in widget.sehirler)
                      DropdownMenuItem(value: s.id, child: Text(s.ad)),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _kalkisSehirId = v);
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<int>(
                  value: _varisSehirId,
                  decoration: const InputDecoration(
                    labelText: 'Varış Şehri',
                    border: OutlineInputBorder(),
                  ),
                  items: [
                    for (final s in widget.sehirler)
                      DropdownMenuItem(value: s.id, child: Text(s.ad)),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _varisSehirId = v);
                  },
                ),
                const SizedBox(height: 12),
              ],
              ListTile(
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(4),
                ),
                leading: const Icon(Icons.schedule),
                title: const Text('Kalkış Zamanı'),
                subtitle: Text(_tarihSaatMetni(_kalkisZamani)),
                onTap: () => _tarihSaatSec(kalkisMi: true),
              ),
              const SizedBox(height: 12),
              ListTile(
                shape: RoundedRectangleBorder(
                  side: BorderSide(color: Colors.grey.shade400),
                  borderRadius: BorderRadius.circular(4),
                ),
                leading: const Icon(Icons.flag),
                title: const Text('Tahmini Varış Zamanı'),
                subtitle: Text(_tarihSaatMetni(_varisZamani)),
                onTap: () => _tarihSaatSec(kalkisMi: false),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _fiyatController,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: const InputDecoration(
                  labelText: 'Fiyat (TL)',
                  border: OutlineInputBorder(),
                ),
                validator: (v) {
                  final f = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                  if (f == null || f <= 0) return '0\'dan büyük bir fiyat girin.';
                  return null;
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<SeferDurumu>(
                value: _durum,
                decoration: const InputDecoration(
                  labelText: 'Sefer Durumu',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final d in SeferDurumu.values)
                    DropdownMenuItem(value: d, child: Text(d.gorunenAd)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _durum = v);
                },
              ),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: _kaydediliyor ? null : _kaydet,
                icon: const Icon(Icons.save),
                label: Text(_kaydediliyor ? 'Kaydediliyor...' : 'Kaydet'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}