import 'package:equatable/equatable.dart';

import '../../catalog/domain/entities/book.dart';

enum PlaybackPhase { idle, loading, buffering, ready, completed, error }

/// Everything about the player except the fast-moving position.
class PlaybackSnapshot extends Equatable {
  const PlaybackSnapshot({
    this.playing = false,
    this.phase = PlaybackPhase.idle,
    this.speed = 1.0,
    this.chapterIndex,
    this.bufferedPosition = Duration.zero,
    this.errorMessage,
  });

  final bool playing;
  final PlaybackPhase phase;
  final double speed;
  final int? chapterIndex;
  final Duration bufferedPosition;
  final String? errorMessage;

  @override
  List<Object?> get props => [playing, phase, speed, chapterIndex, bufferedPosition, errorMessage];
}

class PlaybackRequest {
  PlaybackRequest({
    required this.book,
    required this.sources,
    required this.chapterIndex,
    this.position = Duration.zero,
    this.speed = 1.0,
    this.autoplay = true,
  }) : assert(sources.length == book.chapters.length, 'One source per chapter');

  final Book book;

  /// One URI per chapter: `file://` when downloaded, `https://` otherwise.
  final List<Uri> sources;
  final int chapterIndex;
  final Duration position;
  final double speed;
  final bool autoplay;
}

/// The audio engine as the app sees it. Implemented by
/// `AudiobookAudioHandler` (just_audio + audio_service), and easy to fake in
/// tests.
abstract interface class AudioPlayerService {
  Stream<PlaybackSnapshot> get snapshots;
  Stream<Duration> get positions;

  /// The real duration of the current chapter once the file is loaded.
  Stream<Duration?> get durations;

  /// Fires when playback paused because the "end of chapter" sleep timer ran.
  Stream<void> get chapterEndPauses;

  Duration get currentPosition;

  Future<void> load(PlaybackRequest request);
  Future<void> play();
  Future<void> pause();
  Future<void> seek(Duration position);
  Future<void> seekBy(Duration offset);
  Future<void> skipToQueueItem(int index);
  Future<void> skipToNext();
  Future<void> skipToPrevious();
  Future<void> setSpeed(double speed);
  Future<void> stop();

  /// Intervals used by the lock-screen / notification skip buttons.
  void configureSkipIntervals({required Duration forward, required Duration backward});

  void setPauseAtChapterEnd(bool enabled);
}
