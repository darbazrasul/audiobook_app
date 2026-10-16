part of 'player_bloc.dart';

enum SleepTimerMode { off, countdown, endOfChapter }

final class SleepTimer extends Equatable {
  const SleepTimer.off()
      : mode = SleepTimerMode.off,
        remaining = Duration.zero;

  const SleepTimer.countdown(this.remaining) : mode = SleepTimerMode.countdown;

  const SleepTimer.endOfChapter()
      : mode = SleepTimerMode.endOfChapter,
        remaining = Duration.zero;

  final SleepTimerMode mode;
  final Duration remaining;

  bool get isActive => mode != SleepTimerMode.off;

  @override
  List<Object?> get props => [mode, remaining];
}

/// A one-shot message (snackbar). A new [id] means "show it".
final class PlayerNotice extends Equatable {
  const PlayerNotice({this.id = 0, this.message = ''});

  final int id;
  final String message;

  PlayerNotice next(String message) => PlayerNotice(id: id + 1, message: message);

  @override
  List<Object?> get props => [id, message];
}

final class PlayerState extends Equatable {
  const PlayerState({
    this.book,
    this.chapterIndex = 0,
    this.isPlaying = false,
    this.phase = PlaybackPhase.idle,
    this.position = Duration.zero,
    this.bufferedPosition = Duration.zero,
    this.chapterDuration,
    this.speed = 1.0,
    this.sleepTimer = const SleepTimer.off(),
    this.notice = const PlayerNotice(),
  });

  final Book? book;
  final int chapterIndex;
  final bool isPlaying;
  final PlaybackPhase phase;

  /// Position inside the current chapter.
  final Duration position;
  final Duration bufferedPosition;

  /// Real duration reported by the decoder; falls back to catalog metadata.
  final Duration? chapterDuration;
  final double speed;
  final SleepTimer sleepTimer;
  final PlayerNotice notice;

  bool get hasBook => book != null;

  bool get isBusy => phase == PlaybackPhase.loading || phase == PlaybackPhase.buffering;

  Chapter? get chapter {
    final chapters = book?.chapters;
    if (chapters == null || chapterIndex < 0 || chapterIndex >= chapters.length) return null;
    return chapters[chapterIndex];
  }

  Duration get duration => chapterDuration ?? chapter?.duration ?? Duration.zero;

  /// 0–1 progress through the current chapter.
  double get chapterProgress {
    final total = duration.inMilliseconds;
    if (total <= 0) return 0;
    return (position.inMilliseconds / total).clamp(0.0, 1.0).toDouble();
  }

  bool get hasNext => book != null && chapterIndex < book!.chapters.length - 1;

  bool get hasPrevious => chapterIndex > 0;

  bool get isLastChapter => book != null && chapterIndex >= book!.chapters.length - 1;

  /// Time left in the chapter at the current speed.
  Duration get remainingAtSpeed {
    final left = duration - position;
    if (left <= Duration.zero || speed <= 0) return Duration.zero;
    return Duration(milliseconds: (left.inMilliseconds / speed).round());
  }

  PlayerState copyWith({
    Book? Function()? book,
    int? chapterIndex,
    bool? isPlaying,
    PlaybackPhase? phase,
    Duration? position,
    Duration? bufferedPosition,
    Duration? Function()? chapterDuration,
    double? speed,
    SleepTimer? sleepTimer,
    PlayerNotice? notice,
  }) {
    return PlayerState(
      book: book != null ? book() : this.book,
      chapterIndex: chapterIndex ?? this.chapterIndex,
      isPlaying: isPlaying ?? this.isPlaying,
      phase: phase ?? this.phase,
      position: position ?? this.position,
      bufferedPosition: bufferedPosition ?? this.bufferedPosition,
      chapterDuration: chapterDuration != null ? chapterDuration() : this.chapterDuration,
      speed: speed ?? this.speed,
      sleepTimer: sleepTimer ?? this.sleepTimer,
      notice: notice ?? this.notice,
    );
  }

  @override
  List<Object?> get props => [
        book,
        chapterIndex,
        isPlaying,
        phase,
        position,
        bufferedPosition,
        chapterDuration,
        speed,
        sleepTimer,
        notice,
      ];
}
