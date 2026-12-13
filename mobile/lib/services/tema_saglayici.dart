import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Açık / koyu tema tercihi; telefonda saklanır ve sonraki açılışta uygulanır.
class TemaSaglayici extends ChangeNotifier {
  static const _anahtar = 'subilet_tema';

  ThemeMode _mod = ThemeMode.system;

  ThemeMode get mod => _mod;

  Future<void> yukle() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _mod =
          ThemeMode.values.asNameMap()[prefs.getString(_anahtar)] ??
          ThemeMode.system;
      notifyListeners();
    } catch (_) {
      // Tercih okunamazsa telefonun teması kullanılır
    }
  }

  Future<void> sec(ThemeMode mod) async {
    if (mod == _mod) return;
    _mod = mod;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_anahtar, mod.name);
  }
}
