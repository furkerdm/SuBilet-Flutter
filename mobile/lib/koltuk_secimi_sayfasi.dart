import 'package:flutter/material.dart';

import 'models/enumlar.dart';
import 'models/koltuk_plani.dart';
import 'models/sefer.dart';
import 'services/api_servisi.dart';
import 'yolcu_bilgileri_sayfasi.dart';
import 'widgets/koltuk_dugmesi.dart';
import 'widgets/sefer_karti.dart';

class KoltukSecimiSayfasi extends StatefulWidget {
  static const enFazlaKoltuk = 5;

  final Sefer sefer;
  final int? koltukSayisi;
  /// Verilirse ilk açılışta sunucudan çekilmez
  final Map<int, Cinsiyet>? doluKoltuklar;
  final ApiServisi apiServisi;

  const KoltukSecimiSayfasi({
    super.key,
    required this.sefer,
    this.koltukSayisi,
    this.doluKoltuklar,
    required this.apiServisi,
  });

  @override
  State<KoltukSecimiSayfasi> createState() => _KoltukSecimiSayfasiState();
}

class _KoltukSecimiSayfasiState extends State<KoltukSecimiSayfasi> {
  late final KoltukPlani _plan = KoltukPlani(
    widget.sefer.koltukDuzeni,
    widget.koltukSayisi ??
        widget.sefer.koltukSayisi ??
        (widget.sefer.koltukDuzeni == KoltukDuzeni.ikiArtiBir ? 41 : 46),
  );

  late Map<int, Cinsiyet> _doluKoltuklar = widget.doluKoltuklar ?? {};
  bool _yukleniyor = false;
  String? _hataMesaji;

  final Map<int, Cinsiyet> _secimler = {};

  List<int> get _seciliKoltuklar => _secimler.keys.toList()..sort();

  @override
  void initState() {
    super.initState();
    if (widget.doluKoltuklar == null) {
      _koltuklariYukle();
    }
  }

  Future<void> _koltuklariYukle() async {
    setState(() {
      _yukleniyor = true;
      _hataMesaji = null;
    });
    try {
      final dolu = await widget.apiServisi.doluKoltuklariGetir(widget.sefer.id);
      if (!mounted) return;
      setState(() {
        _doluKoltuklar = dolu;
        _yukleniyor = false;
      });
      _gecersizSecimleriKaldir();
    } catch (e) {
      if (!mounted) return;
      // Dolu koltuklar bilinmeden seçim yaptırılmaz
      setState(() {
        _yukleniyor = false;
        _hataMesaji = e.toString();
      });
    }
  }

  // Harita yenilenince bu arada satılan ya da yanına karşı cinsten yolcu
  // oturan koltukların seçimi kaldırılır ve kullanıcıya söylenir
  void _gecersizSecimleriKaldir() {
    final gecersiz = _seciliKoltuklar.where((no) {
      final yan = _plan.yanKoltuk(no);
      final yandaki = yan == null ? null : _doluKoltuklar[yan];
      return _doluKoltuklar.containsKey(no) ||
          (yandaki != null && yandaki != _secimler[no]);
    }).toList();
    if (gecersiz.isEmpty) return;

    setState(() => gecersiz.forEach(_secimler.remove));
    _bildir(
      '${gecersiz.join(', ')} numaralı koltuk artık seçilemiyor. '
      'Lütfen başka bir koltuk seçin.',
    );
  }

  Widget _hataEkrani() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_hataMesaji!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _koltuklariYukle,
              child: const Text('Tekrar Dene'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _koltugaDokun(int no) async {
    if (_secimler.containsKey(no)) {
      setState(() => _secimler.remove(no));
      return;
    }

    if (_secimler.length >= KoltukSecimiSayfasi.enFazlaKoltuk) {
      _bildir(
        'Bir seferde en fazla ${KoltukSecimiSayfasi.enFazlaKoltuk} '
            'koltuk seçebilirsiniz.',
      );
      return;
    }

    final cinsiyet = await _cinsiyetSor(no);
    if (cinsiyet == null || !mounted) return;

    final yan = _plan.yanKoltuk(no);
    final yandaki = yan == null ? null : _doluKoltuklar[yan];
    if (yan != null && yandaki != null && yandaki != cinsiyet) {
      await _kuralUyarisi(no, yan, yandaki);
      return;
    }

    setState(() => _secimler[no] = cinsiyet);
  }

  Future<Cinsiyet?> _cinsiyetSor(int no) {
    return showDialog<Cinsiyet>(
      context: context,
      builder: (context) => SimpleDialog(
        title: Text('$no numaralı koltuk'),
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              'Bu koltukta seyahat edecek yolcunun cinsiyetini seçin.',
            ),
          ),
          for (final cinsiyet in Cinsiyet.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, cinsiyet),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 8,
                    backgroundColor: KoltukRenkleri.cinsiyet(cinsiyet),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    cinsiyet.gorunenAd,
                    style: const TextStyle(fontSize: 16),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _kuralUyarisi(int no, int yan, Cinsiyet yandaki) {
    final yolcu = yandaki.gorunenAd.toLowerCase();
    return showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded),
        title: const Text('Bu koltuk seçilemez'),
        content: Text(
          'Yanındaki $yan numaralı koltukta $yolcu yolcu seyahat ediyor. '
              '$no numaralı koltuğu yalnızca $yolcu yolcu alabilir; '
              'farklı bir koltuk seçin.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }

  void _bildir(String mesaj) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(content: Text(mesaj), duration: const Duration(seconds: 2)),
      );
  }

  Future<void> _devamEt() async {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    final koltuklarDegisti = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (context) => YolcuBilgileriSayfasi(
          sefer: widget.sefer,
          koltuklar: Map.of(_secimler),
          apiServisi: widget.apiServisi,
        ),
      ),
    );
    // Ödemede sunucu koltukları reddettiyse harita yeniden çekilir
    if (koltuklarDegisti == true && mounted) await _koltuklariYukle();
  }

  Widget _lejant() {
    final renkler = Theme.of(context).colorScheme;

    Widget oge(Color zemin, String metin, {Color? kenar}) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: zemin,
              border: Border.all(color: kenar ?? zemin, width: 1.5),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          const SizedBox(width: 6),
          Text(metin, style: const TextStyle(fontSize: 13)),
        ],
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Wrap(
        spacing: 16,
        runSpacing: 6,
        children: [
          oge(renkler.surfaceContainerLowest, 'Boş', kenar: renkler.outline),
          oge(KoltukRenkleri.secili, 'Seçtiğiniz'),
          oge(KoltukRenkleri.erkek, 'Dolu (erkek)'),
          oge(KoltukRenkleri.kadin, 'Dolu (kadın)'),
        ],
      ),
    );
  }

  Widget _koltuk(int? no) {
    if (no == null) {
      return const SizedBox.square(dimension: KoltukDugmesi.boyut);
    }
    return KoltukDugmesi(
      key: ValueKey('koltuk-$no'),
      no: no,
      doluCinsiyet: _doluKoltuklar[no],
      seciliCinsiyet: _secimler[no],
      onTap: () => _koltugaDokun(no),
    );
  }

  Widget _otobus() {
    final renkler = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
      decoration: BoxDecoration(
        color: renkler.surfaceContainerLowest,
        border: Border.all(color: renkler.outlineVariant, width: 2.5),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(48),
          topRight: Radius.circular(48),
          bottomLeft: Radius.circular(18),
          bottomRight: Radius.circular(18),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: IntrinsicWidth(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: renkler.primaryContainer.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.directions_bus, size: 16, color: renkler.primary),
                  const SizedBox(width: 6),
                  Text(
                    'ÖN · ${widget.sefer.koltukDuzeni.gorunenAd} Düzen',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: renkler.primary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: renkler.surfaceContainerHigh,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: renkler.outlineVariant),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.tire_repair, size: 18, color: renkler.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(
                        'Şoför',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: renkler.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Ön Kapı',
                      style: TextStyle(fontSize: 11, color: renkler.onSurfaceVariant),
                    ),
                    const SizedBox(width: 2),
                    Icon(Icons.login, size: 16, color: renkler.onSurfaceVariant),
                  ],
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1, thickness: 1.5),
            ),
            Column(
              mainAxisSize: MainAxisSize.min,
              spacing: 8,
              children: [
                for (var i = 0; i < _plan.siralar.length; i++) ...[
                  if (i == (_plan.siralar.length / 2).floor())
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          const Expanded(child: Divider(endIndent: 8)),
                          Text(
                            'Orta Kapı',
                            style: TextStyle(
                              fontSize: 11,
                              color: renkler.onSurfaceVariant,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Icon(Icons.sensor_door_outlined, size: 14, color: renkler.onSurfaceVariant),
                        ],
                      ),
                    ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 8,
                    children: [
                      for (final no in _plan.siralar[i].sol) _koltuk(no),
                      SizedBox(
                        width: 24,
                        child: Center(
                          child: Text(
                            '${i + 1}',
                            style: TextStyle(
                              fontSize: 10,
                              color: renkler.onSurfaceVariant,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      for (final no in _plan.siralar[i].sag) _koltuk(no),
                    ],
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _secimCubugu() {
    final renkler = Theme.of(context).colorScheme;
    final secili = _seciliKoltuklar;
    final toplam = secili.length * widget.sefer.fiyat;

    return Material(
      elevation: 8,
      color: renkler.surface,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (secili.isEmpty)
                Text(
                  'Haritadan en fazla ${KoltukSecimiSayfasi.enFazlaKoltuk} '
                      'koltuk seçebilirsiniz.',
                  style: TextStyle(color: renkler.onSurfaceVariant),
                )
              else
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final no in secili)
                      InputChip(
                        label: Text('$no · ${_secimler[no]!.gorunenAd}'),
                        onDeleted: () => setState(() => _secimler.remove(no)),
                        deleteButtonTooltipMessage: 'Kaldır',
                      ),
                  ],
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Toplam',
                          style: TextStyle(color: renkler.onSurfaceVariant),
                        ),
                        Text(
                          '${toplam.toStringAsFixed(0)} TL',
                          key: const ValueKey('toplamTutar'),
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton(
                    onPressed: secili.isEmpty ? null : _devamEt,
                    child: const Text('Devam Et'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sefer = widget.sefer;

    return Scaffold(
      appBar: AppBar(
        title: Text('${sefer.kalkisSehirAd} → ${sefer.varisSehirAd}'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
      ),
      body: _yukleniyor
          ? const Center(child: CircularProgressIndicator())
          : _hataMesaji != null
          ? _hataEkrani()
          : ListView(
        padding: const EdgeInsets.only(bottom: 16),
        children: [
          SeferKarti(sefer: sefer),
          _lejant(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            // Ekrana sığınca ortalanır, sığmayınca yana kaydırılır
            child: Center(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: _otobus(),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar:
          _yukleniyor || _hataMesaji != null ? null : _secimCubugu(),
    );
  }
}