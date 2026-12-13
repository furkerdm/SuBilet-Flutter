import 'package:flutter_test/flutter_test.dart';

import 'package:mobile/models/iletisim_dogrulama.dart';

void main() {
  test('Yalnızca cep telefonu kabul edilir (web ile aynı)', () {
    for (final gecerli in [
      '5321234567',
      '05321234567',
      '+90 532 123 45 67',
      '0 (532) 123-45-67',
    ]) {
      expect(IletisimDogrulama.cepTelefonuHatasi(gecerli), isNull);
    }
    // Sabit hat, eksik hane ve boş değer reddedilir
    for (final gecersiz in ['3121234567', '53212345', '', null]) {
      expect(IletisimDogrulama.cepTelefonuHatasi(gecersiz), isNotNull);
    }
  });

  test('E-posta biçimi uzun uzantıları ve artı işaretini kabul eder', () {
    for (final gecerli in [
      'a@b.com',
      'ad+bilet@ornek.online',
      'a.b@c.edu.tr',
    ]) {
      expect(IletisimDogrulama.epostaHatasi(gecerli), isNull);
    }
    for (final gecersiz in ['ornek.com', 'a@b', 'a@b..com', 'a b@c.com', '']) {
      expect(IletisimDogrulama.epostaHatasi(gecersiz), isNotNull);
    }
  });

  test('Ad ve soyad 2-50 karakter olmalıdır', () {
    expect(IletisimDogrulama.adHatasi('Ay', 'Ad'), isNull);
    expect(
      IletisimDogrulama.adHatasi('A', 'Ad'),
      'Ad 2-50 karakter olmalıdır.',
    );
    expect(
      IletisimDogrulama.adHatasi('  ', 'Soyad'),
      'Soyad alanı boş bırakılamaz.',
    );
    expect(IletisimDogrulama.adHatasi('a' * 51, 'Ad'), isNotNull);
  });

  test('Yolcu adı yalnızca harflerden oluşur', () {
    expect(IletisimDogrulama.yolcuAdiHatasi('Ayşe Gül', 'Ad'), isNull);
    expect(
      IletisimDogrulama.yolcuAdiHatasi('Ayşe2', 'Ad'),
      'Ad yalnızca harflerden oluşmalıdır.',
    );
  });
}
