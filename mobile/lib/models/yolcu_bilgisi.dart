import 'enumlar.dart';

class YolcuBilgisi {
  final int koltukNo;
  final Cinsiyet cinsiyet;
  final String tcKimlikNo;
  final String ad;
  final String soyad;

  const YolcuBilgisi({
    required this.koltukNo,
    required this.cinsiyet,
    required this.tcKimlikNo,
    required this.ad,
    required this.soyad,
  });

  /// `POST /api/biletler` isteğindeki bir yolcu (alan adları API ile aynı)
  Map<String, dynamic> toJson() => {
    'koltukNo': koltukNo,
    'cinsiyet': cinsiyet.deger,
    'yolcuAd': ad.trim(),
    'yolcuSoyad': soyad.trim(),
    'tcKimlikNo': tcKimlikNo.trim(),
  };

  /// T.C. Kimlik Numarası doğrulaması (11 hane, 0 ile başlayamaz, 10. ve 11. hane kuralı)
  static String? tcKimlikHatasi(String? deger) {
    final tc = (deger ?? '').trim();
    if (tc.isEmpty) return 'T.C. kimlik numarasını girin.';
    if (!RegExp(r'^\d{11}$').hasMatch(tc)) {
      return 'T.C. kimlik numarası 11 haneli rakam olmalıdır.';
    }
    if (tc.startsWith('0')) {
      return 'T.C. kimlik numarası 0 ile başlayamaz.';
    }

    final haneler = tc.split('').map(int.parse).toList();
    final tekToplam = haneler[0] + haneler[2] + haneler[4] + haneler[6] + haneler[8];
    final ciftToplam = haneler[1] + haneler[3] + haneler[5] + haneler[7];

    final onuncuHane = ((tekToplam * 7) - ciftToplam) % 10;
    if (onuncuHane < 0 ? onuncuHane + 10 != haneler[9] : onuncuHane != haneler[9]) {
      return 'Geçersiz T.C. kimlik numarası.';
    }

    final ilkOnToplam = haneler.sublist(0, 10).reduce((a, b) => a + b);
    if (ilkOnToplam % 10 != haneler[10]) {
      return 'Geçersiz T.C. kimlik numarası.';
    }

    return null;
  }
}