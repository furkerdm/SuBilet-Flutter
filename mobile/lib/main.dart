import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';

import 'giris_sayfasi.dart';
import 'kayit_sayfasi.dart';
import 'models/bilet.dart';
import 'models/enumlar.dart';
import 'sefer_listesi_sayfasi.dart';
import 'sehirler.dart';
import 'services/api_servisi.dart';
import 'services/oturum_saglayici.dart';
import 'widgets/koltuk_dugmesi.dart';

class _GelistirmeHttpOverrides extends HttpOverrides {
  static const _yerelSunucular = {
    'localhost',
    '127.0.0.1',
    '10.0.2.2',
    ApiServisi.yerelIp,
  };

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback =
          (cert, host, port) => _yerelSunucular.contains(host);
  }
}

void main() {
  if (kDebugMode) HttpOverrides.global = _GelistirmeHttpOverrides();
  runApp(const SuBiletApp());
}

class SuBiletApp extends StatefulWidget {
  const SuBiletApp({super.key});

  @override
  State<SuBiletApp> createState() => _SuBiletAppState();
}

class _SuBiletAppState extends State<SuBiletApp> {
  late final ApiServisi _apiServisi;
  late final OturumSaglayici _oturumSaglayici;

  @override
  void initState() {
    super.initState();
    _apiServisi = ApiServisi();
    _oturumSaglayici = OturumSaglayici(apiServisi: _apiServisi)..oturumuYukle();
  }

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<OturumSaglayici>.value(
      value: _oturumSaglayici,
      child: MaterialApp(
        title: 'ŞuBilet',
        debugShowCheckedModeBanner: false,
        locale: const Locale('tr', 'TR'),
        supportedLocales: const [Locale('tr', 'TR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: Colors.indigo,
        ),
        home: const AnaIskelet(),
      ),
    );
  }
}

class AnaIskelet extends StatefulWidget {
  const AnaIskelet({super.key});

  @override
  State<AnaIskelet> createState() => _AnaIskeletState();
}

class _AnaIskeletState extends State<AnaIskelet> {
  int _seciliSekme = 0;

  @override
  Widget build(BuildContext context) {
    final oturum = context.watch<OturumSaglayici>();
    final apiServisi = oturum.apiServisi;

    return Scaffold(
      body: IndexedStack(
        index: _seciliSekme,
        children: [
          SeferAramaSayfasi(apiServisi: apiServisi),
          BiletlerimSayfasi(apiServisi: apiServisi),
          oturum.girisYapildiMi ? const _ProfilSayfasi() : const GirisSayfasi(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _seciliSekme,
        onDestinationSelected: (indeks) => setState(() => _seciliSekme = indeks),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.directions_bus_outlined),
            selectedIcon: Icon(Icons.directions_bus),
            label: 'Sefer Ara',
          ),
          NavigationDestination(
            icon: Icon(Icons.confirmation_number_outlined),
            selectedIcon: Icon(Icons.confirmation_number),
            label: 'Biletlerim',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Hesabım',
          ),
        ],
      ),
    );
  }
}

class _ProfilSayfasi extends StatelessWidget {
  const _ProfilSayfasi();

  @override
  Widget build(BuildContext context) {
    final oturum = context.watch<OturumSaglayici>();
    final kullanici = oturum.kullanici;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Hesabım'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      drawer: const UygulamaMenusu(),
      body: kullanici == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const CircleAvatar(
                    radius: 36,
                    backgroundColor: Colors.indigo,
                    child: Icon(Icons.person, size: 40, color: Colors.white),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    kullanici.adSoyad,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(kullanici.eposta),
                  if (kullanici.telefon.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(kullanici.telefon),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          FilledButton.tonalIcon(
            onPressed: () async {
              await context.read<OturumSaglayici>().oturumuKapat();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Oturum kapatıldı.')),
                );
              }
            },
            icon: const Icon(Icons.logout),
            label: const Text('Çıkış Yap'),
          ),
        ],
      ),
    );
  }
}

class BiletlerimSayfasi extends StatefulWidget {
  final ApiServisi? apiServisi;

  const BiletlerimSayfasi({super.key, this.apiServisi});

  @override
  State<BiletlerimSayfasi> createState() => _BiletlerimSayfasiState();
}

class _BiletlerimSayfasiState extends State<BiletlerimSayfasi> {
  final _pnrController = TextEditingController();
  final _soyadController = TextEditingController();

  List<Bilet> _uyeBiletleri = [];
  List<Bilet> _misafirBiletleri = [];
  bool _yukleniyor = false;
  String? _hataMesaji;
  bool _sorgulandi = false;
  bool _sonGirisDurumu = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final girisYapildi = context.watch<OturumSaglayici>().girisYapildiMi;
    if (girisYapildi != _sonGirisDurumu) {
      _sonGirisDurumu = girisYapildi;
      _hataMesaji = null;
      if (girisYapildi) {
        _uyeBiletleriniYukle();
      } else {
        _uyeBiletleri = [];
      }
    }
  }

  @override
  void dispose() {
    _pnrController.dispose();
    _soyadController.dispose();
    super.dispose();
  }

  Future<void> _uyeBiletleriniYukle() async {
    setState(() {
      _yukleniyor = true;
      _hataMesaji = null;
    });

    try {
      final api = widget.apiServisi ?? context.read<OturumSaglayici>().apiServisi;
      final liste = await api.biletlerimiGetir();
      if (!mounted) return;
      setState(() {
        _uyeBiletleri = liste;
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

  Future<void> _pnrSorgula() async {
    FocusScope.of(context).unfocus();
    final pnr = _pnrController.text.trim();
    final soyad = _soyadController.text.trim();
    if (pnr.isEmpty || soyad.isEmpty) {
      setState(() => _hataMesaji = 'PNR kodunu ve yolcunun soyadını girin.');
      return;
    }

    setState(() {
      _yukleniyor = true;
      _hataMesaji = null;
      _sorgulandi = true;
    });

    try {
      final api = widget.apiServisi ?? context.read<OturumSaglayici>().apiServisi;
      final sonuc = await api.pnrIleSorgula(pnrKodu: pnr, soyad: soyad);
      if (!mounted) return;
      setState(() {
        _misafirBiletleri = sonuc;
        _yukleniyor = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _misafirBiletleri = [];
        _hataMesaji = e.toString();
        _yukleniyor = false;
      });
    }
  }

  Future<void> _iptalEt(Bilet bilet) async {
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
            ),
            child: const Text('İptal Et'),
          ),
        ],
      ),
    );

    if (onay != true || !mounted) return;

    setState(() => _yukleniyor = true);
    try {
      final api = widget.apiServisi ?? context.read<OturumSaglayici>().apiServisi;
      await api.biletIptalEt(bilet.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${bilet.pnrKodu} kodlu bilet iptal edildi.')),
      );
      if (context.read<OturumSaglayici>().girisYapildiMi) {
        await _uyeBiletleriniYukle();
      } else {
        await _pnrSorgula();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _yukleniyor = false);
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

  Widget _biletKarti(Bilet bilet) {
    final iptal = bilet.durum == BiletDurumu.iptal;
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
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
                const SizedBox(width: 8),
                Chip(label: Text(bilet.durum.gorunenAd)),
                const Spacer(),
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
                    '${bilet.yolcuAdSoyad} · Koltuk ${bilet.koltukNo} (${bilet.cinsiyet.gorunenAd})',
                  ),
                ),
              ],
            ),
            if (bilet.iptalEdilebilir && !iptal) ...[
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed: () => _iptalEt(bilet),
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('Bileti İptal Et'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _biletListesi(List<Bilet> liste, String bosMesaj) {
    if (liste.isEmpty) {
      return RefreshIndicator(
        onRefresh: _uyeBiletleriniYukle,
        child: ListView(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 80, left: 24, right: 24),
              child: Text(
                bosMesaj,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _uyeBiletleriniYukle,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: liste.length,
        itemBuilder: (context, index) => _biletKarti(liste[index]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final oturum = context.watch<OturumSaglayici>();

    // Giriş yapmış kullanıcı için Aktif / Geçmiş / İptal sekmeli görünüm
    if (oturum.girisYapildiMi) {
      final simdi = DateTime.now();
      final aktif = _uyeBiletleri.where((b) => b.grup(simdi) == BiletGrubu.aktif).toList();
      final gecmis = _uyeBiletleri.where((b) => b.grup(simdi) == BiletGrubu.gecmis).toList();
      final iptal = _uyeBiletleri.where((b) => b.grup(simdi) == BiletGrubu.iptal).toList();

      return DefaultTabController(
        length: 3,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Biletlerim'),
            backgroundColor: Colors.indigo,
            foregroundColor: Colors.white,
            centerTitle: true,
            actions: [
              IconButton(
                icon: const Icon(Icons.refresh),
                tooltip: 'Yenile',
                onPressed: _yukleniyor ? null : _uyeBiletleriniYukle,
              ),
            ],
            bottom: TabBar(
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white70,
              indicatorColor: Colors.white,
              tabs: [
                Tab(text: 'Aktif (${aktif.length})'),
                Tab(text: 'Geçmiş (${gecmis.length})'),
                Tab(text: 'İptal (${iptal.length})'),
              ],
            ),
          ),
          drawer: const UygulamaMenusu(),
          body: _yukleniyor
              ? const Center(child: CircularProgressIndicator())
              : _hataMesaji != null
              ? Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(_hataMesaji!, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: _uyeBiletleriniYukle,
                    child: const Text('Tekrar Dene'),
                  ),
                ],
              ),
            ),
          )
              : TabBarView(
            children: [
              _biletListesi(aktif, 'Aktif biletiniz bulunmuyor.'),
              _biletListesi(gecmis, 'Geçmiş biletiniz bulunmuyor.'),
              _biletListesi(iptal, 'İptal edilmiş biletiniz bulunmuyor.'),
            ],
          ),
        ),
      );
    }

    // Giriş yapmamış kullanıcı için PNR sorgulama + Giriş daveti
    return Scaffold(
      appBar: AppBar(
        title: const Text('Biletlerim'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      drawer: const UygulamaMenusu(),
      body: Column(
        children: [
          Card(
            margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            color: Colors.indigo.shade50,
            child: ListTile(
              leading: const Icon(Icons.login, color: Colors.indigo),
              title: const Text('Tüm biletlerinizi görmek için giriş yapın'),
              trailing: TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const GirisSayfasi()),
                  );
                },
                child: const Text('Giriş Yap'),
              ),
            ),
          ),
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _pnrController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      labelText: 'PNR Kodu',
                      hintText: 'Örn: 72J32N',
                      prefixIcon: Icon(Icons.confirmation_number_outlined),
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _pnrSorgula(),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _soyadController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Yolcu Soyadı',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => _pnrSorgula(),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _yukleniyor ? null : _pnrSorgula,
                    icon: const Icon(Icons.search),
                    label: const Text('Bilet Sorgula'),
                  ),
                ],
              ),
            ),
          ),
          if (_yukleniyor)
            const Padding(
              padding: EdgeInsets.all(24),
              child: CircularProgressIndicator(),
            )
          else if (_hataMesaji != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                _hataMesaji!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
                textAlign: TextAlign.center,
              ),
            )
          else if (_sorgulandi && _misafirBiletleri.isEmpty)
              const Padding(
                padding: EdgeInsets.all(24),
                child: Text('Bu PNR koduna ait bilet bulunamadı.'),
              )
            else
              Expanded(
                child: ListView.builder(
                  itemCount: _misafirBiletleri.length,
                  itemBuilder: (context, index) => _biletKarti(_misafirBiletleri[index]),
                ),
              ),
        ],
      ),
    );
  }
}

class UygulamaMenusu extends StatelessWidget {
  const UygulamaMenusu({super.key});

  @override
  Widget build(BuildContext context) {
    final oturum = context.watch<OturumSaglayici>();
    final kullanici = oturum.kullanici;

    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: Colors.indigo),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Icon(
                  Icons.directions_bus_rounded,
                  color: Colors.white,
                  size: 40,
                ),
                const SizedBox(height: 8),
                Text(
                  kullanici != null ? kullanici.adSoyad : 'ŞuBilet',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  kullanici != null ? kullanici.eposta : 'Şehirlerarası Otobüs Bileti',
                  style: const TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
          if (!oturum.girisYapildiMi) ...[
            ListTile(
              leading: const Icon(Icons.login),
              title: const Text('Giriş Yap'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const GirisSayfasi()),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.person_add_outlined),
              title: const Text('Kayıt Ol'),
              onTap: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const KayitSayfasi()),
                );
              },
            ),
          ] else
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('Çıkış Yap'),
              onTap: () async {
                Navigator.pop(context);
                await oturum.oturumuKapat();
              },
            ),
        ],
      ),
    );
  }
}

// SeferAramaSayfasi ve _SeferAramaSayfasiState mevcut haliyle aynı kalır.

class SeferAramaSayfasi extends StatefulWidget {
  final ApiServisi? apiServisi;

  const SeferAramaSayfasi({super.key, this.apiServisi});

  @override
  State<SeferAramaSayfasi> createState() => _SeferAramaSayfasiState();
}

class _SeferAramaSayfasiState extends State<SeferAramaSayfasi> {
  String _kalkis = 'Ankara';
  String _varis = 'İstanbul';

  bool get _aramaYapilabilir => _kalkis != _varis;

  static const _gunAdlari = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];

  DateTime _secilenTarih = DateUtils.dateOnly(DateTime.now());
  String _secilenEtiket = 'Bugün';

  String _tarihMetni(DateTime tarih) {
    final gun = tarih.day.toString().padLeft(2, '0');
    final ay = tarih.month.toString().padLeft(2, '0');
    return '$gun.$ay.${tarih.year}';
  }

  void _sehirleriDegistir() {
    setState(() {
      final temp = _kalkis;
      _kalkis = _varis;
      _varis = temp;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Kalkış ve varış noktaları yer değiştirdi.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  Widget _sehirSecimi({required bool kalkisMi}) {
    return DropdownButton<String>(
      key: ValueKey(kalkisMi ? 'kalkisSecimi' : 'varisSecimi'),
      value: kalkisMi ? _kalkis : _varis,
      isExpanded: true,
      isDense: true,
      menuMaxHeight: 400,
      underline: const SizedBox.shrink(),
      selectedItemBuilder: (context) => [
        for (final sehir in sehirler)
          Text(
            sehir,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
      ],
      items: [
        for (final sehir in sehirler)
          DropdownMenuItem(value: sehir, child: Text(sehir)),
      ],
      onChanged: (secilen) => _sehirSec(secilen, kalkisMi: kalkisMi),
    );
  }

  void _sehirSec(String? secilen, {required bool kalkisMi}) {
    if (secilen == null) return;

    setState(() {
      if (kalkisMi) {
        _kalkis = secilen;
      } else {
        _varis = secilen;
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '${kalkisMi ? 'Kalkış' : 'Varış'} noktası $secilen olarak seçildi.',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _tarihiSec(DateTime tarih, String etiket) {
    setState(() {
      _secilenTarih = tarih;
      _secilenEtiket = etiket;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Tarih $etiket (${_tarihMetni(tarih)}) olarak seçildi.'),
        duration: const Duration(seconds: 1),
      ),
    );
  }

  void _tarihAyarla(int gunEkle, String etiket) {
    final bugun = DateUtils.dateOnly(DateTime.now());
    _tarihiSec(DateUtils.addDaysToDate(bugun, gunEkle), etiket);
  }

  Future<void> _takvimdenSec() async {
    final bugun = DateUtils.dateOnly(DateTime.now());
    final yarin = DateUtils.addDaysToDate(bugun, 1);
    final secilen = await showDatePicker(
      context: context,
      initialDate: _secilenTarih.isBefore(bugun) ? bugun : _secilenTarih,
      firstDate: bugun,
      lastDate: DateUtils.addDaysToDate(bugun, 90),
      helpText: 'Seyahat tarihini seçin',
    );
    if (secilen == null || !mounted) return;

    final String etiket;
    if (DateUtils.isSameDay(secilen, bugun)) {
      etiket = 'Bugün';
    } else if (DateUtils.isSameDay(secilen, yarin)) {
      etiket = 'Yarın';
    } else {
      etiket = _gunAdlari[secilen.weekday - 1];
    }
    _tarihiSec(DateUtils.dateOnly(secilen), etiket);
  }

  void _seferAra() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => SeferListesiSayfasi(
          kalkisSehir: _kalkis,
          varisSehir: _varis,
          tarih: _secilenTarih,
          apiServisi: widget.apiServisi,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final girisYapildi = context.watch<OturumSaglayici>().girisYapildiMi;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      drawer: const UygulamaMenusu(),
      appBar: AppBar(
        title: const Text('ŞuBilet - Otobüs Bileti'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        centerTitle: true,
        actions: [
          // Giriş yapan kullanıcıya yeniden giriş ekranı açılmaz
          if (!girisYapildi)
            IconButton(
              icon: const Icon(Icons.account_circle),
              tooltip: 'Giriş Yap',
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const GirisSayfasi()),
                );
              },
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListTile(
                        leading: const Icon(
                          Icons.location_on,
                          color: Colors.indigo,
                        ),
                        title: const Text('Kalkış Noktası'),
                        subtitle: _sehirSecimi(kalkisMi: true),
                        trailing: IconButton(
                          icon: const Icon(
                            Icons.swap_vert,
                            color: Colors.indigo,
                          ),
                          tooltip: 'Yön Değiştir',
                          onPressed: _sehirleriDegistir,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: ListTile(
                        leading: const Icon(Icons.flag, color: Colors.indigo),
                        title: const Text('Varış Noktası'),
                        subtitle: _sehirSecimi(kalkisMi: false),
                      ),
                    ),
                    if (!_aramaYapilabilir)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 18,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'Kalkış ve varış noktası aynı olamaz.',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.today),
                            label: const Text('Bugün'),
                            style: _secilenEtiket == 'Bugün'
                                ? OutlinedButton.styleFrom(
                              backgroundColor: Colors.indigo.shade50,
                              side: const BorderSide(
                                color: Colors.indigo,
                                width: 2,
                              ),
                            )
                                : null,
                            onPressed: () => _tarihAyarla(0, 'Bugün'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.wb_sunny_outlined),
                            label: const Text('Yarın'),
                            style: _secilenEtiket == 'Yarın'
                                ? OutlinedButton.styleFrom(
                              backgroundColor: Colors.indigo.shade50,
                              side: const BorderSide(
                                color: Colors.indigo,
                                width: 2,
                              ),
                            )
                                : null,
                            onPressed: () => _tarihAyarla(1, 'Yarın'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.calendar_month),
                        label: const Text('Takvimden Tarih Seç'),
                        onPressed: _takvimdenSec,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade50,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.calendar_today,
                            size: 18,
                            color: Colors.indigo,
                          ),
                          const SizedBox(width: 8),
                          // Dar ekranda ya da büyük yazıda alt satıra geçer, taşmaz
                          Flexible(
                            child: Text(
                              'Seyahat Tarihi: ${_tarihMetni(_secilenTarih)} ($_secilenEtiket)',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.search),
                        label: const Text(
                          'Otobüs Bileti Bul',
                          style: TextStyle(fontSize: 16),
                        ),
                        onPressed: _aramaYapilabilir ? _seferAra : null,
                      ),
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