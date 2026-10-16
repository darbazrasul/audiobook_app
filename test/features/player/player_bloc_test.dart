import 'dart:async';

import 'package:audiobook_app/features/downloads/data/download_repository.dart';
import 'package:audiobook_app/features/player/domain/audio_player_service.dart';
import 'package:audiobook_app/features/player/presentation/bloc/player_bloc.dart';
import 'package:audiobook_app/features/progress/data/progress_repository.dart';
import 'package:audiobook_app/features/progress/domain/listening_progress.dart';
import 'package:audiobook_app/features/settings/data/settings_repository.dart';
import 'package:audiobook_app/features/settings/domain/app_settings.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fixtures.dart';

class _MockProgressRepository extends Mock implements ProgressRepository {}

class _MockDownloadRepository extends Mock implements DownloadRepository {}

class _MockSettingsRepository extends Mock implements SettingsRepository {}

/// In-memory audio engine that records what the bloc asked it to do.
class _FakeAudioPlayer implements AudioPlayerService {
  final snapshotController = StreamController<PlaybackSnapshot>.broadcast();
  final positionController = StreamController<Duration>.broadcast();
  final durationController = StreamController<Duration?>.broadcast();
  final chapterEndController = StreamController<void>.broadcast();

  PlaybackRequest? lastRequest;
  int playCalls = 0;
  int pauseCalls = 0;
  Duration? lastSeek;
  double? lastSpeed;

  @override
  Stream<PlaybackSnapshot> get snapshots => snapshotController.stream;

  @override
  Stream<Duration> get positions => positionController.stream;

  @override
  Stream<Duration?> get durations => durationController.stream;

  @override
  Stream<void> get chapterEndPauses => chapterEndController.stream;

  @override
  Duration get currentPosition => Duration.zero;

  @override
  Future<void> load(PlaybackRequest request) async {
    lastRequest = request;
  }

  @override
  Future<void> play() async {
    playCalls++;
  }

  @override
  Future<void> pause() async {
    pauseCalls++;
  }

  @override
  Future<void> seek(Duration position) async {
    lastSeek = position;
  }

  @override
  Future<void> seekBy(Duration offset) async {
    lastSeek = offset;
  }

  @override
  Future<void> setSpeed(double speed) async {
    lastSpeed = speed;
  }

  @override
  Future<void> skipToNext() async {}

  @override
  Future<void> skipToPrevious() async {}

  @override
  Future<void> skipToQueueItem(int index) async {}

  @override
  Future<void> stop() async {}

  @override
  void configureSkipIntervals({required Duration forward, required Duration backward}) {}

  @override
  void setPauseAtChapterEnd(bool enabled) {}
}

void main() {
  late _FakeAudioPlayer audio;
  late _MockProgressRepository progress;
  late _MockDownloadRepository downloads;
  late _MockSettingsRepository settings;

  final book = buildBook(chapters: 3);

  setUpAll(() {
    registerFallbackValue(
      ListeningProgress(bookId: 'x', chapterIndex: 0, position: Duration.zero, updatedAt: DateTime(2020)),
    );
  });

  setUp(() {
    audio = _FakeAudioPlayer();
    progress = _MockProgressRepository();
    downloads = _MockDownloadRepository();
    settings = _MockSettingsRepository();

    when(() => progress.get(any())).thenReturn(null);
    when(() => progress.save(any())).thenAnswer((_) async {});
    when(() => downloads.localPathFor(any())).thenReturn(null);
    when(() => settings.load()).thenReturn(const AppSettings(playbackSpeed: 1.25));
  });

  PlayerBloc buildBloc() => PlayerBloc(
        player: audio,
        progress: progress,
        downloads: downloads,
        settings: settings,
      );

  blocTest<PlayerBloc, PlayerState>(
    'opening a new book starts at chapter 1 with the default speed',
    build: buildBloc,
    act: (bloc) => bloc.add(PlayerBookOpened(book)),
    verify: (bloc) {
      final request = audio.lastRequest!;
      expect(request.chapterIndex, 0);
      expect(request.position, Duration.zero);
      expect(request.speed, 1.25);
      expect(request.sources.first.toString(), book.chapters.first.audioUrl);
      expect(bloc.state.book, book);
      expect(bloc.state.phase, PlaybackPhase.loading);
    },
  );

  blocTest<PlayerBloc, PlayerState>(
    'resumes from saved progress, replaying a couple of seconds',
    setUp: () => when(() => progress.get(book.id)).thenReturn(
      ListeningProgress(
        bookId: book.id,
        chapterIndex: 2,
        position: const Duration(seconds: 90),
        updatedAt: DateTime(2026),
      ),
    ),
    build: buildBloc,
    act: (bloc) => bloc.add(PlayerBookOpened(book)),
    verify: (_) {
      expect(audio.lastRequest!.chapterIndex, 2);
      expect(audio.lastRequest!.position, const Duration(seconds: 88));
    },
  );

  blocTest<PlayerBloc, PlayerState>(
    'plays downloaded chapters from disk',
    setUp: () => when(() => downloads.localPathFor(book.chapters.first.id)).thenReturn('/data/ch1.mp3'),
    build: buildBloc,
    act: (bloc) => bloc.add(PlayerBookOpened(book)),
    verify: (_) {
      expect(audio.lastRequest!.sources.first, Uri.file('/data/ch1.mp3'));
      expect(audio.lastRequest!.sources[1].scheme, 'https');
    },
  );

  blocTest<PlayerBloc, PlayerState>(
    'toggle pauses while playing',
    build: buildBloc,
    seed: () => PlayerState(book: book, isPlaying: true, phase: PlaybackPhase.ready),
    act: (bloc) => bloc.add(const PlayerPlayPauseToggled()),
    verify: (_) => expect(audio.pauseCalls, 1),
  );

  blocTest<PlayerBloc, PlayerState>(
    'mirrors engine snapshots into state',
    build: buildBloc,
    seed: () => PlayerState(book: book, phase: PlaybackPhase.loading),
    act: (bloc) => audio.snapshotController.add(
      const PlaybackSnapshot(playing: true, phase: PlaybackPhase.ready, speed: 1.5, chapterIndex: 1),
    ),
    expect: () => [
      PlayerState(book: book, isPlaying: true, phase: PlaybackPhase.ready, speed: 1.5, chapterIndex: 1),
    ],
  );

  blocTest<PlayerBloc, PlayerState>(
    'finishing the last chapter marks the book as finished',
    build: buildBloc,
    seed: () => PlayerState(book: book, chapterIndex: 2, isPlaying: true, phase: PlaybackPhase.ready),
    act: (bloc) => audio.snapshotController.add(
      const PlaybackSnapshot(phase: PlaybackPhase.completed, chapterIndex: 2),
    ),
    verify: (_) {
      final saved = verify(() => progress.save(captureAny())).captured.last as ListeningProgress;
      expect(saved.bookId, book.id);
      expect(saved.isFinished, isTrue);
    },
  );

  blocTest<PlayerBloc, PlayerState>(
    'sleep timer counts down and then pauses',
    build: buildBloc,
    seed: () => PlayerState(book: book, isPlaying: true, phase: PlaybackPhase.ready),
    act: (bloc) => bloc.add(const PlayerSleepTimerSet.after(Duration(seconds: 1))),
    wait: const Duration(milliseconds: 1200),
    expect: () => [
      PlayerState(
        book: book,
        isPlaying: true,
        phase: PlaybackPhase.ready,
        sleepTimer: const SleepTimer.countdown(Duration(seconds: 1)),
      ),
      PlayerState(book: book, isPlaying: true, phase: PlaybackPhase.ready),
    ],
    verify: (_) => expect(audio.pauseCalls, 1),
  );
}
