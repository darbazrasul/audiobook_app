part of 'player_bloc.dart';

sealed class PlayerEvent extends Equatable {
  const PlayerEvent();

  @override
  List<Object?> get props => [];
}

/// Play [book]. Without [chapterIndex] it resumes from saved progress.
final class PlayerBookOpened extends PlayerEvent {
  const PlayerBookOpened(this.book, {this.chapterIndex, this.position, this.autoplay = true});

  final Book book;
  final int? chapterIndex;
  final Duration? position;
  final bool autoplay;

  @override
  List<Object?> get props => [book.id, chapterIndex, position, autoplay];
}

final class PlayerPlayPauseToggled extends PlayerEvent {
  const PlayerPlayPauseToggled();
}

final class PlayerSeekRequested extends PlayerEvent {
  const PlayerSeekRequested(this.position);

  final Duration position;

  @override
  List<Object?> get props => [position];
}

final class PlayerSkipForwardRequested extends PlayerEvent {
  const PlayerSkipForwardRequested();
}

final class PlayerSkipBackRequested extends PlayerEvent {
  const PlayerSkipBackRequested();
}

final class PlayerChapterSelected extends PlayerEvent {
  const PlayerChapterSelected(this.index);

  final int index;

  @override
  List<Object?> get props => [index];
}

final class PlayerNextChapterRequested extends PlayerEvent {
  const PlayerNextChapterRequested();
}

final class PlayerPreviousChapterRequested extends PlayerEvent {
  const PlayerPreviousChapterRequested();
}

final class PlayerSpeedChanged extends PlayerEvent {
  const PlayerSpeedChanged(this.speed);

  final double speed;

  @override
  List<Object?> get props => [speed];
}

final class PlayerSleepTimerSet extends PlayerEvent {
  const PlayerSleepTimerSet.off()
      : mode = SleepTimerMode.off,
        duration = Duration.zero;

  const PlayerSleepTimerSet.after(this.duration) : mode = SleepTimerMode.countdown;

  const PlayerSleepTimerSet.endOfChapter()
      : mode = SleepTimerMode.endOfChapter,
        duration = Duration.zero;

  final SleepTimerMode mode;
  final Duration duration;

  @override
  List<Object?> get props => [mode, duration];
}

/// Stop playback and dismiss the mini player.
final class PlayerClosed extends PlayerEvent {
  const PlayerClosed();
}

final class _SnapshotReceived extends PlayerEvent {
  const _SnapshotReceived(this.snapshot);

  final PlaybackSnapshot snapshot;

  @override
  List<Object?> get props => [snapshot];
}

final class _PositionReceived extends PlayerEvent {
  const _PositionReceived(this.position);

  final Duration position;

  @override
  List<Object?> get props => [position];
}

final class _DurationReceived extends PlayerEvent {
  const _DurationReceived(this.duration);

  final Duration? duration;

  @override
  List<Object?> get props => [duration];
}

final class _SleepTimerTicked extends PlayerEvent {
  const _SleepTimerTicked();
}

final class _ChapterEndPaused extends PlayerEvent {
  const _ChapterEndPaused();
}
