import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeProvider extends ChangeNotifier {
  ThemeMode mode = ThemeMode.light;

  ThemeProvider() {
    _load();
  }

  bool get isDark => mode == ThemeMode.dark;

  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      mode = (p.getBool('dark') ?? false) ? ThemeMode.dark : ThemeMode.light;
      notifyListeners();
    } catch (_) {}
  }

  Future<void> setDark(bool v) async {
    mode = v ? ThemeMode.dark : ThemeMode.light;
    notifyListeners();
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool('dark', v);
    } catch (_) {}
  }
}