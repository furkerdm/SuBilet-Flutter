import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'giris_sayfasi.dart';
import 'kayit_sayfasi.dart';
import 'sefer_listesi_sayfasi.dart';
import 'sehirler.dart';

void main() => runApp(const SuBiletApp());

class SuBiletApp extends StatelessWidget {
  const SuBiletApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'ŞuBilet',
      debugShowCheckedModeBanner: false,
      // Takvim ve diyalog gibi hazır bileşenler Türkçe görünsün
      locale: const Locale('tr', 'TR'),
      supportedLocales: const [Locale('tr', 'TR')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.indigo,
      ),
      home: const AnaIskelet(),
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
    return Scaffold(
      body: IndexedStack(
        index: _seciliSekme,
        children: const [
          SeferAramaSayfasi(),
          _BiletlerimYerTutucu(),
          GirisSayfasi(),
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

class _BiletlerimYerTutucu extends StatelessWidget {
  const _BiletlerimYerTutucu();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Biletlerim'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        centerTitle: true,
      ),
      drawer: const UygulamaMenusu(),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.confirmation_number_outlined,
                size: 64,
                color: Colors.indigo,
              ),
              SizedBox(height: 12),
              Text(
                'Henüz aktif biletiniz bulunmuyor',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 6),
              Text(
                'Satın aldığınız biletler ve PNR sorgulama ekranı 7. haftada burada listelenecek.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class UygulamaMenusu extends StatelessWidget {
  const UygulamaMenusu({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: Colors.indigo),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Icon(
                  Icons.directions_bus_rounded,
                  color: Colors.white,
                  size: 40,
                ),
                SizedBox(height: 8),
                Text(
                  'ŞuBilet',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Şehirlerarası Otobüs Bileti',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
              ],
            ),
          ),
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
        ],
      ),
    );
  }
}

class SeferAramaSayfasi extends StatefulWidget {
  const SeferAramaSayfasi({super.key});

  @override
  State<SeferAramaSayfasi> createState() => _SeferAramaSayfasiState();
}

class _SeferAramaSayfasiState extends State<SeferAramaSayfasi> {
  String _kalkis = 'Ankara';
  String _varis = 'İstanbul';

  // Kalkış ve varış aynı şehir olamaz (web tarafındaki kural)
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

  // Başlangıçta bugünün tarihi (saat bilgisi olmadan)
  DateTime _secilenTarih = DateUtils.dateOnly(DateTime.now());
  String _secilenEtiket = 'Bugün';

  // 05.11.2026 biçiminde tarih metni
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

  // Kalkış ya da varış şehrini 81 il arasından seçtiren açılır liste
  Widget _sehirSecimi({required bool kalkisMi}) {
    return DropdownButton<String>(
      key: ValueKey(kalkisMi ? 'kalkisSecimi' : 'varisSecimi'),
      value: kalkisMi ? _kalkis : _varis,
      isExpanded: true,
      isDense: true,
      menuMaxHeight: 400,
      underline: const SizedBox.shrink(),
      // Kapalıyken seçili şehir kalın, açılan listede normal yazılır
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

  // Açılır listeden seçilen şehri kaydeder ve kullanıcıya bildirir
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

  // Seçilen tarihi kaydeder ve kullanıcıya bildirir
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

  // Tarihi gün sayısı ekleyerek güncelleyen fonksiyon
  void _tarihAyarla(int gunEkle, String etiket) {
    final bugun = DateUtils.dateOnly(DateTime.now());
    _tarihiSec(DateUtils.addDaysToDate(bugun, gunEkle), etiket);
  }

  // Takvimden bugünden 90 gün sonrasına kadar bir tarih seçtirir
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
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      drawer: const UygulamaMenusu(),
      appBar: AppBar(
        title: const Text('ŞuBilet - Otobüs Bileti'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        centerTitle: true,
        actions: [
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
                    // Kalkış Noktası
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
                    // Varış Noktası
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
                            Text(
                              'Kalkış ve varış noktası aynı olamaz.',
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 16),
                    // Tarih Seçim Butonları (Bugün / Yarın)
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
                    // Takvimden başka bir tarih seçimi
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.calendar_month),
                        label: const Text('Takvimden Tarih Seç'),
                        onPressed: _takvimdenSec,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Seçilen Tarihin Ekranda Gösterildiği Kısım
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
                          Text(
                            'Seyahat Tarihi: ${_tarihMetni(_secilenTarih)} ($_secilenEtiket)',
                            style: TextStyle(
                              color: Colors.grey.shade800,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    // Sefer Ara Butonu
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.search),
                        label: const Text(
                          'Otobüs Bileti Bul',
                          style: TextStyle(fontSize: 16),
                        ),
                        // Kural sağlanmıyorsa buton pasif olur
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