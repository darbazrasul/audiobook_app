import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart' show ThemeMode;

class AppSettings extends Equatable {
  const AppSettings({
    this.themeMode = ThemeMode.system,
    this.playbackSpeed = 1.0,
    this.skipForwardSeconds = 30,
    this.skipBackSeconds = 15,
  });

  static const List<double> speedOptions = [0.75, 1.0, 1.25, 1.5, 1.75, 2.0];
  static const List<int> skipOptions = [10, 15, 30, 45, 60];

  final ThemeMode themeMode;

  /// Speed used when a new book starts playing.
  final double playbackSpeed;
  final int skipForwardSeconds;
  final int skipBackSeconds;

  Duration get skipForward => Duration(seconds: skipForwardSeconds);
  Duration get skipBack => Duration(seconds: skipBackSeconds);

  AppSettings copyWith({
    ThemeMode? themeMode,
    double? playbackSpeed,
    int? skipForwardSeconds,
    int? skipBackSeconds,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      playbackSpeed: playbackSpeed ?? this.playbackSpeed,
      skipForwardSeconds: skipForwardSeconds ?? this.skipForwardSeconds,
      skipBackSeconds: skipBackSeconds ?? this.skipBackSeconds,
    );
  }

  @override
  List<Object?> get props => [themeMode, playbackSpeed, skipForwardSeconds, skipBackSeconds];
}
