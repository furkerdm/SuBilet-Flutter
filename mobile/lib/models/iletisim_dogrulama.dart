/// Kayıt ve yolcu formlarındaki alan kuralları; web sitesiyle (KayitViewModel,
/// TelefonNoAttribute) aynıdır. Farklı olursa sunucu formu 400 ile reddeder.
class IletisimDogrulama {
  static final _cepKalibi = RegExp(r'^(?:\+90|90|0)?5\d{9}$');
  static final _epostaKalibi = RegExp(r'^[^@\s]+@[^@\s.]+(\.[^@\s.]+)+$');

  static final _harfKalibi = RegExp(r'^[a-zA-ZçÇğĞıİöÖşŞüÜ\s]+$');

  /// Ad ve soyad 2-50 karakter olmalıdır; [alan] mesajın başına yazılır.
  static String? adHatasi(String? deger, String alan) {
    final metin = (deger ?? '').trim();
    if (metin.isEmpty) return '$alan alanı boş bırakılamaz.';
    if (metin.length < 2 || metin.length > 50) {
      return '$alan 2-50 karakter olmalıdır.';
    }
    return null;
  }

  /// Biletteki yolcu adı ve soyadı ayrıca yalnızca harflerden oluşmalıdır.
  static String? yolcuAdiHatasi(String? deger, String alan) {
    final hata = adHatasi(deger, alan);
    if (hata != null) return hata;
    return _harfKalibi.hasMatch(deger!.trim())
        ? null
        : '$alan yalnızca harflerden oluşmalıdır.';
  }

  static String? epostaHatasi(String? deger) {
    final metin = (deger ?? '').trim();
    if (metin.isEmpty) return 'E-posta adresi girin.';
    if (metin.length > 100 || !_epostaKalibi.hasMatch(metin)) {
      return 'Geçerli bir e-posta adresi girin.';
    }
    return null;
  }

  /// Yalnızca cep telefonu: 5XX XXX XX XX; başta +90, 90 ya da 0 olabilir.
  static String? cepTelefonuHatasi(String? deger) {
    final metin = (deger ?? '').trim();
    if (metin.isEmpty) return 'Telefon numarası girin.';
    final sade = metin.replaceAll(RegExp(r'[\s\-().]'), '');
    if (!_cepKalibi.hasMatch(sade)) {
      return 'Geçerli bir cep telefonu girin (05XX XXX XX XX).';
    }
    return null;
  }
}
