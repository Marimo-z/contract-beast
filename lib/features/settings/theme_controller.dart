import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/dicts/app_dicts.dart';
import '../../data/repositories/providers.dart';

final themeModeProvider = StreamProvider<ThemeMode>((ref) {
  return ref.watch(settingsRepositoryProvider).watchThemeMode().map((code) {
    return code == ThemeModeDict.dark ? ThemeMode.dark : ThemeMode.light;
  });
});

class ThemeController {
  ThemeController(this._ref);

  final Ref _ref;

  Future<void> setMode(ThemeMode mode) {
    final code =
        mode == ThemeMode.dark ? ThemeModeDict.dark : ThemeModeDict.light;
    return _ref.read(settingsRepositoryProvider).setThemeMode(code);
  }

  Future<void> toggle() async {
    final current = _ref.read(themeModeProvider).valueOrNull ?? ThemeMode.light;
    await setMode(current == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
  }
}

final themeControllerProvider = Provider<ThemeController>((ref) {
  return ThemeController(ref);
});
