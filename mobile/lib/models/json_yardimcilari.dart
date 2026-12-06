// API'den gelen JSON değerlerini Dart tiplerine çeviren küçük yardımcılar.

/// Sayı alanları JSON'da `750` ya da `750.5` gelebilir; ikisi de double olur.
double jsonDouble(Object? deger) => (deger as num).toDouble();

/// Sunucu tarihleri Türkiye saatiyle, saat dilimi bilgisi olmadan gönderir
/// (`2026-12-09T10:00:00`). `DateTime.parse` bunu yerel saat olarak okur;
/// gönderirken de aynı biçim kullanılır, `Z` eklenmez.
DateTime jsonTarih(Object? deger) => DateTime.parse(deger as String);

String tarihJson(DateTime tarih) {
  String iki(int s) => s.toString().padLeft(2, '0');
  return '${tarih.year.toString().padLeft(4, '0')}-${iki(tarih.month)}-${iki(tarih.day)}'
      'T${iki(tarih.hour)}:${iki(tarih.minute)}:${iki(tarih.second)}';
}
