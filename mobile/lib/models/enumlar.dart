// Değerler web projesindeki enum'larla (Models/Enumlar.cs) aynıdır; API bu
// sayıları gönderir ve bekler (ör. `durumId: 1`, `cinsiyet: 2`).

enum KoltukDuzeni {
  ikiArtiBir(1, '2+1'),
  ikiArtiIki(2, '2+2');

  final int deger;
  final String gorunenAd;
  const KoltukDuzeni(this.deger, this.gorunenAd);

  static KoltukDuzeni fromJson(Object? deger) =>
      _enumDegeri(values, (e) => e.deger, deger);
}

enum SeferDurumu {
  aktif(0, 'Aktif'),
  iptal(1, 'İptal'),
  tamamlandi(2, 'Tamamlandı');

  final int deger;
  final String gorunenAd;
  const SeferDurumu(this.deger, this.gorunenAd);

  static SeferDurumu fromJson(Object? deger) =>
      _enumDegeri(values, (e) => e.deger, deger);
}

enum BiletDurumu {
  aktif(0, 'Aktif'),
  iptal(1, 'İptal');

  final int deger;
  final String gorunenAd;
  const BiletDurumu(this.deger, this.gorunenAd);

  static BiletDurumu fromJson(Object? deger) =>
      _enumDegeri(values, (e) => e.deger, deger);
}

enum Cinsiyet {
  erkek(1, 'Erkek'),
  kadin(2, 'Kadın');

  final int deger;
  final String gorunenAd;
  const Cinsiyet(this.deger, this.gorunenAd);

  static Cinsiyet fromJson(Object? deger) =>
      _enumDegeri(values, (e) => e.deger, deger);
}

// Bilinmeyen bir değer gelirse hata fırlatılır: sunucuyla sözleşme bozulmuşsa
// sessizce yanlış veri göstermek yerine fark edilsin.
T _enumDegeri<T extends Enum>(
  List<T> degerler,
  int Function(T) sayi,
  Object? deger,
) {
  for (final e in degerler) {
    if (sayi(e) == deger) return e;
  }
  throw FormatException('Bilinmeyen $T değeri: $deger');
}
