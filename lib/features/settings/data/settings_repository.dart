import 'package:flutter/material.dart' show ThemeMode;
import 'package:hive_ce/hive.dart';

import '../domain/app_settings.dart';

class SettingsRepository {
  const SettingsRepository(this._box);

  static const String _themeMode = 'themeMode';
  static const String _speed = 'playbackSpeed';
  static const String _skipForward = 'skipForwardSeconds';
  static const String _skipBack = 'skipBackSeconds';

  final Box<dynamic> _box;

  AppSettings load() {
    const defaults = AppSettings();
    final themeName = _box.get(_themeMode) as String?;
    return AppSettings(
      themeMode: ThemeMode.values.firstWhere(
        (mode) => mode.name == themeName,
        orElse: () => defaults.themeMode,
      ),
      playbackSpeed: (_box.get(_speed) as num?)?.toDouble() ?? defaults.playbackSpeed,
      skipForwardSeconds: (_box.get(_skipForward) as num?)?.toInt() ?? defaults.skipForwardSeconds,
      skipBackSeconds: (_box.get(_skipBack) as num?)?.toInt() ?? defaults.skipBackSeconds,
    );
  }

  Future<void> save(AppSettings settings) => _box.putAll({
        _themeMode: settings.themeMode.name,
        _speed: settings.playbackSpeed,
        _skipForward: settings.skipForwardSeconds,
        _skipBack: settings.skipBackSeconds,
      });
}
