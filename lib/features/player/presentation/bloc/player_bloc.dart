import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../catalog/domain/entities/book.dart';
import '../../../catalog/domain/entities/chapter.dart';
import '../../../downloads/data/download_repository.dart';
import '../../../progress/data/progress_repository.dart';
import '../../../progress/domain/listening_progress.dart';
import '../../../settings/data/settings_repository.dart';
import '../../domain/audio_player_service.dart';

part 'player_event.dart';
part 'player_state.dart';

/// Owns "what is playing": the current book and chapter, transport
/// controls, speed, the sleep timer and saving listening progress.
///
/// The audio engine ([AudioPlayerService]) is the source of truth for
/// playback; this bloc mirrors it into immutable UI state.
class PlayerBloc extends Bloc<PlayerEvent, PlayerState> {
  PlayerBloc({
    required AudioPlayerService player,
    required ProgressRepository progress,
    required DownloadRepository downloads,
    required SettingsRepository settings,
  })  : _player = player,
        _progress = progress,
        _downloads = downloads,
        _settings = settings,
        super(const PlayerState()) {
    on<PlayerBookOpened>(_onBookOpened);
    on<PlayerPlayPauseToggled>(_onPlayPauseToggled);
    on<PlayerSeekRequested>(_onSeekRequested);
    on<PlayerSkipForwardRequested>(_onSkipForward);
    on<PlayerSkipBackRequested>(_onSkipBack);
    on<PlayerChapterSelected>(_onChapterSelected);
    on<PlayerNextChapterRequested>(_onNextChapter);
    on<PlayerPreviousChapterRequested>(_onPreviousChapter);
    on<PlayerSpeedChanged>(_onSpeedChanged);
    on<PlayerSleepTimerSet>(_onSleepTimerSet);
    on<PlayerClosed>(_onClosed);
    on<_SnapshotReceived>(_onSnapshot);
    on<_PositionReceived>(_onPosition);
    on<_DurationReceived>(_onDuration);
    on<_SleepTimerTicked>(_onSleepTimerTicked);
    on<_ChapterEndPaused>(_onChapterEndPaused);

    _subscriptions = [
      _player.snapshots.listen((s) => add(_SnapshotReceived(s))),
      _player.positions.listen((p) => add(_PositionReceived(p))),
      _player.durations.listen((d) => add(_DurationReceived(d))),
      _player.chapterEndPauses.listen((_) => add(const _ChapterEndPaused())),
    ];
  }

  /// When resuming, replay a moment of audio so the listener finds their place.
  static const Duration resumeRewind = Duration(seconds: 2);

  final AudioPlayerService _player;
  final ProgressRepository _progress;
  final DownloadRepository _downloads;
  final SettingsRepository _settings;

  late final List<StreamSubscription<Object?>> _subscriptions;
  Timer? _sleepTicker;
  DateTime _lastSavedAt = DateTime.fromMillisecondsSinceEpoch(0);

  // ---------------------------------------------------------------------------
  // Commands
  // ---------------------------------------------------------------------------

  Future<void> _onBookOpened(PlayerBookOpened event, Emitter<PlayerState> emit) async {
    final book = event.book;
    if (book.chapters.isEmpty) return;

    final isLoaded = state.book?.id == book.id &&
        state.phase != PlaybackPhase.idle &&
        state.phase != PlaybackPhase.error &&
        state.phase != PlaybackPhase.completed;

    // Same book, no specific chapter: just resume.
    if (isLoaded && event.chapterIndex == null) {
      if (!state.isPlaying) await _player.play();
      return;
    }
    // Same book, another chapter: jump inside the loaded queue.
    if (isLoaded && event.chapterIndex != null && event.position == null) {
      add(PlayerChapterSelected(event.chapterIndex!));
      return;
    }

    if (state.book != null && state.book!.id != book.id) await _saveProgress();

    final (index, position) = _resolveStart(book, event);
    final settings = _settings.load();
    final speed = state.book == null ? settings.playbackSpeed : state.speed;

    emit(
      state.copyWith(
        book: () => book,
        chapterIndex: index,
        position: position,
        bufferedPosition: Duration.zero,
        chapterDuration: () => null,
        phase: PlaybackPhase.loading,
        speed: speed,
      ),
    );

    _player.configureSkipIntervals(forward: settings.skipForward, backward: settings.skipBack);
    try {
      await _player.load(
        PlaybackRequest(
          book: book,
          sources: [for (final chapter in book.chapters) _sourceFor(chapter)],
          chapterIndex: index,
          position: position,
          speed: speed,
          autoplay: event.autoplay,
        ),
      );
    } catch (e) {
      emit(state.copyWith(phase: PlaybackPhase.error, notice: state.notice.next('Couldn\'t start "${book.title}".')));
    }
  }

  Future<void> _onPlayPauseToggled(PlayerPlayPauseToggled event, Emitter<PlayerState> emit) async {
    final book = state.book;
    if (book == null) return;

    if (state.isPlaying) {
      await _player.pause();
    } else if (state.phase == PlaybackPhase.completed && state.isLastChapter) {
      add(PlayerBookOpened(book, chapterIndex: 0, position: Duration.zero));
    } else if (state.phase == PlaybackPhase.idle || state.phase == PlaybackPhase.error) {
      // Recover after an error or after the OS stopped the service.
      add(PlayerBookOpened(book, chapterIndex: state.chapterIndex, position: state.position));
    } else {
      await _player.play();
    }
  }

  Future<void> _onSeekRequested(PlayerSeekRequested event, Emitter<PlayerState> emit) async {
    emit(state.copyWith(position: event.position));
    await _player.seek(event.position);
  }

  Future<void> _onSkipForward(PlayerSkipForwardRequested event, Emitter<PlayerState> emit) {
    return _player.seekBy(_settings.load().skipForward);
  }

  Future<void> _onSkipBack(PlayerSkipBackRequested event, Emitter<PlayerState> emit) {
    return _player.seekBy(-_settings.load().skipBack);
  }

  Future<void> _onChapterSelected(PlayerChapterSelected event, Emitter<PlayerState> emit) async {
    if (state.book == null || event.index == state.chapterIndex && state.phase != PlaybackPhase.completed) {
      if (!state.isPlaying) await _player.play();
      return;
    }
    await _saveProgress();
    emit(state.copyWith(chapterIndex: event.index, position: Duration.zero, chapterDuration: () => null));
    await _player.skipToQueueItem(event.index);
  }

  Future<void> _onNextChapter(PlayerNextChapterRequested event, Emitter<PlayerState> emit) async {
    if (!state.hasNext) return;
    await _saveProgress();
    await _player.skipToNext();
  }

  Future<void> _onPreviousChapter(PlayerPreviousChapterRequested event, Emitter<PlayerState> emit) {
    return _player.skipToPrevious();
  }

  Future<void> _onSpeedChanged(PlayerSpeedChanged event, Emitter<PlayerState> emit) async {
    emit(state.copyWith(speed: event.speed));
    await _player.setSpeed(event.speed);
  }

  void _onSleepTimerSet(PlayerSleepTimerSet event, Emitter<PlayerState> emit) {
    _sleepTicker?.cancel();
    _sleepTicker = null;
    _player.setPauseAtChapterEnd(event.mode == SleepTimerMode.endOfChapter);

    switch (event.mode) {
      case SleepTimerMode.off:
        emit(state.copyWith(sleepTimer: const SleepTimer.off()));
      case SleepTimerMode.endOfChapter:
        emit(state.copyWith(sleepTimer: const SleepTimer.endOfChapter()));
      case SleepTimerMode.countdown:
        emit(state.copyWith(sleepTimer: SleepTimer.countdown(event.duration)));
        _sleepTicker = Timer.periodic(const Duration(seconds: 1), (_) => add(const _SleepTimerTicked()));
    }
  }

  Future<void> _onClosed(PlayerClosed event, Emitter<PlayerState> emit) async {
    await _saveProgress();
    _sleepTicker?.cancel();
    _sleepTicker = null;
    await _player.stop();
    emit(PlayerState(speed: state.speed));
  }

  // ---------------------------------------------------------------------------
  // Engine updates
  // ---------------------------------------------------------------------------

  Future<void> _onSnapshot(_SnapshotReceived event, Emitter<PlayerState> emit) async {
    final snapshot = event.snapshot;
    final previous = state;
    if (previous.book == null) return;

    final chapterIndex = snapshot.chapterIndex ?? previous.chapterIndex;
    final chapterChanged = chapterIndex != previous.chapterIndex;
    final newError = snapshot.phase == PlaybackPhase.error && previous.phase != PlaybackPhase.error;

    emit(
      previous.copyWith(
        isPlaying: snapshot.playing,
        phase: snapshot.phase,
        speed: snapshot.speed,
        bufferedPosition: snapshot.bufferedPosition,
        chapterIndex: chapterIndex,
        position: chapterChanged ? Duration.zero : null,
        chapterDuration: chapterChanged ? () => null : null,
        notice: newError
            ? previous.notice.next(snapshot.errorMessage ?? 'Playback failed. Check your connection.')
            : null,
      ),
    );

    final finishedBook = snapshot.phase == PlaybackPhase.completed &&
        previous.phase != PlaybackPhase.completed &&
        state.isLastChapter;

    if (finishedBook) {
      await _saveProgress(finished: true);
    } else if (chapterChanged || (previous.isPlaying && !snapshot.playing)) {
      await _saveProgress();
    }
  }

  Future<void> _onPosition(_PositionReceived event, Emitter<PlayerState> emit) async {
    if (state.book == null || state.phase == PlaybackPhase.loading) return;
    emit(state.copyWith(position: event.position));
    if (state.isPlaying && DateTime.now().difference(_lastSavedAt) >= AppConfig.progressSaveInterval) {
      await _saveProgress();
    }
  }

  void _onDuration(_DurationReceived event, Emitter<PlayerState> emit) {
    final duration = event.duration;
    if (state.book == null || duration == null || duration <= Duration.zero) return;
    emit(state.copyWith(chapterDuration: () => duration));
  }

  Future<void> _onSleepTimerTicked(_SleepTimerTicked event, Emitter<PlayerState> emit) async {
    final timer = state.sleepTimer;
    if (timer.mode != SleepTimerMode.countdown) return;
    final remaining = timer.remaining - const Duration(seconds: 1);
    if (remaining > Duration.zero) {
      emit(state.copyWith(sleepTimer: SleepTimer.countdown(remaining)));
      return;
    }
    _sleepTicker?.cancel();
    _sleepTicker = null;
    emit(state.copyWith(sleepTimer: const SleepTimer.off()));
    await _player.pause();
  }

  void _onChapterEndPaused(_ChapterEndPaused event, Emitter<PlayerState> emit) {
    emit(state.copyWith(sleepTimer: const SleepTimer.off()));
  }

  // ---------------------------------------------------------------------------
  // Helpers
  // ---------------------------------------------------------------------------

  /// Where to start [book]: an explicit chapter/position from the event,
  /// otherwise the saved progress (minus a short rewind), otherwise the start.
  (int, Duration) _resolveStart(Book book, PlayerBookOpened event) {
    final saved = _progress.get(book.id);
    final lastIndex = book.chapters.length - 1;
    int clampIndex(int i) => math.max(0, math.min(i, lastIndex));

    if (event.chapterIndex != null) {
      final index = clampIndex(event.chapterIndex!);
      if (event.position != null) return (index, event.position!);
      final resume = saved != null && !saved.isFinished && saved.chapterIndex == index
          ? _rewound(saved.position)
          : Duration.zero;
      return (index, resume);
    }
    if (saved == null || saved.isFinished) return (0, Duration.zero);
    return (clampIndex(saved.chapterIndex), _rewound(saved.position));
  }

  Duration _rewound(Duration position) =>
      position > resumeRewind ? position - resumeRewind : Duration.zero;

  Uri _sourceFor(Chapter chapter) {
    final localPath = _downloads.localPathFor(chapter.id);
    return localPath != null ? Uri.file(localPath) : Uri.parse(chapter.audioUrl);
  }

  Future<void> _saveProgress({bool finished = false}) async {
    final book = state.book;
    if (book == null) return;
    // Finishing is recorded once; don't overwrite it with a normal save.
    if (!finished && state.phase == PlaybackPhase.completed && state.isLastChapter) return;
    _lastSavedAt = DateTime.now();
    await _progress.save(
      ListeningProgress(
        bookId: book.id,
        chapterIndex: state.chapterIndex,
        position: finished ? Duration.zero : state.position,
        updatedAt: _lastSavedAt,
        isFinished: finished,
      ),
    );
  }

  @override
  Future<void> close() async {
    _sleepTicker?.cancel();
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    return super.close();
  }
}
