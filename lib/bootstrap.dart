import 'dart:async';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:bloc/bloc.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/bloc/app_bloc_observer.dart';
import 'core/config/app_config.dart';
import 'core/di/injection.dart';
import 'core/storage/hive_boxes.dart';
import 'features/player/data/audiobook_audio_handler.dart';

/// Initialises storage, the background audio service and dependency
/// injection, then runs the app.
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();

  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('FlutterError: ${details.exceptionAsString()}');
  };

  Bloc.observer = const AppBlocObserver();

  await HiveBoxes.init();

  // Audiobooks are spoken word: duck/pause correctly around calls,
  // navigation prompts and other apps.
  final session = await AudioSession.instance;
  await session.configure(const AudioSessionConfiguration.speech());

  final audioHandler = await AudioService.init(
    builder: AudiobookAudioHandler.new,
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.example.audiobook_app.playback',
      androidNotificationChannelName: '${AppConfig.appName} playback',
      androidNotificationChannelDescription: 'Playback controls for the current audiobook',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );

  // Pause when headphones are unplugged or Bluetooth disconnects.
  session.becomingNoisyEventStream.listen((_) => audioHandler.pause());

  await configureDependencies(audioPlayer: audioHandler);

  runApp(const FolioApp());
}
