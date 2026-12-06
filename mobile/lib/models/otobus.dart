import 'enumlar.dart';

class Otobus {
  final int id;
  final int? firmaId;
  final String plaka;
  final KoltukDuzeni koltukDuzeni;
  final int koltukSayisi;
  final List<String> ozellikler;

  Otobus({
    required this.id,
    this.firmaId,
    required this.plaka,
    required this.koltukDuzeni,
    required this.koltukSayisi,
    this.ozellikler = const [],
  });

  /// Alan adları web projesindeki Otobus varlığıyla aynı (yönetici paneli, 8. hafta)
  factory Otobus.fromJson(Map<String, dynamic> json) => Otobus(
    id: json['id'] as int,
    firmaId: json['firmaId'] as int?,
    plaka: json['plaka'] as String,
    koltukDuzeni: KoltukDuzeni.fromJson(json['koltukDuzeni']),
    koltukSayisi: json['koltukSayisi'] as int,
    ozellikler: (json['ozellikler'] as List<dynamic>? ?? const [])
        .cast<String>(),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'firmaId': firmaId,
    'plaka': plaka,
    'koltukDuzeni': koltukDuzeni.deger,
    'koltukSayisi': koltukSayisi,
    'ozellikler': ozellikler,
  };
}