import 'dart:async';

import 'package:flutter/material.dart' show ThemeMode;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/settings_repository.dart';
import '../../domain/app_settings.dart';

class SettingsCubit extends Cubit<AppSettings> {
  SettingsCubit(this._repository) : super(_repository.load());

  final SettingsRepository _repository;

  void setThemeMode(ThemeMode mode) => _update(state.copyWith(themeMode: mode));

  void setPlaybackSpeed(double speed) => _update(state.copyWith(playbackSpeed: speed));

  void setSkipForward(int seconds) => _update(state.copyWith(skipForwardSeconds: seconds));

  void setSkipBack(int seconds) => _update(state.copyWith(skipBackSeconds: seconds));

  void _update(AppSettings settings) {
    emit(settings);
    unawaited(_repository.save(settings));
  }
}
