import 'enumlar.dart';
import 'sefer.dart';

/// Ödemesi yapılan tek bir koltuğun bileti
class BiletOzeti {
  final int koltukNo;
  final Cinsiyet cinsiyet;
  final String pnrKodu;

  const BiletOzeti({
    required this.koltukNo,
    required this.cinsiyet,
    required this.pnrKodu,
  });
}

/// Simüle ödemenin sonucu; bilet onay diyaloğunda gösterilir.
/// Kart bilgilerinden yalnızca son 4 hane tutulur.
class OdemeSonucu {
  final Sefer sefer;
  final List<BiletOzeti> biletler;
  final String kartSonDortHane;

  /// Sunucunun hesapladığı tutar
  final double toplamTutar;
  final DateTime odemeTarihi;

  const OdemeSonucu({
    required this.sefer,
    required this.biletler,
    required this.kartSonDortHane,
    required this.toplamTutar,
    required this.odemeTarihi,
  });
}
