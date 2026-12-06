/// `GET /api/sehirler` cevabındaki şehir: `{ id, ad, plakaKodu }`
class Sehir {
  final int id;
  final String ad;
  final int plakaKodu;

  Sehir({required this.id, required this.ad, required this.plakaKodu});

  factory Sehir.fromJson(Map<String, dynamic> json) => Sehir(
    id: json['id'] as int,
    ad: json['ad'] as String,
    plakaKodu: json['plakaKodu'] as int,
  );

  Map<String, dynamic> toJson() => {'id': id, 'ad': ad, 'plakaKodu': plakaKodu};
}
