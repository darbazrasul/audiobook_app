import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:audio_service/audio_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';

import '../domain/audio_player_service.dart';

/// Background-capable audio engine.
///
/// [just_audio] plays the files; [audio_service] exposes playback to the OS
/// (notification, lock screen, headset buttons, Android Auto / CarPlay
/// metadata). Each chapter is one queue item. Chapters are loaded one at a
/// time, which keeps memory low and makes "pause at end of chapter" exact.
class AudiobookAudioHandler extends BaseAudioHandler implements AudioPlayerService {
  AudiobookAudioHandler({AudioPlayer? player}) : _player = player ?? AudioPlayer() {
    _player.playbackEventStream.listen((_) => _broadcast(), onError: _onPlaybackError);
    _player.playingStream.listen((_) => _broadcast());
    _player.speedStream.listen((_) => _broadcast());
    _player.processingStateStream.listen(_onProcessingState);
    _player.durationStream.listen(_onDuration);
  }

  final AudioPlayer _player;
  final StreamController<void> _chapterEndPauses = StreamController<void>.broadcast();
  final Map<String, Uri> _artworkCache = {};

  List<MediaItem> _items = const [];
  List<Uri> _sources = const [];
  int _index = 0;
  int _loadGeneration = 0;
  bool _pauseAtChapterEnd = false;
  bool _handlingCompletion = false;
  Duration _skipForward = const Duration(seconds: 30);
  Duration _skipBack = const Duration(seconds: 15);

  // ---------------------------------------------------------------------------
  // AudioPlayerService
  // ---------------------------------------------------------------------------

  @override
  Stream<PlaybackSnapshot> get snapshots => playbackState.map(_toSnapshot);

  @override
  Stream<Duration> get positions => _player.positionStream;

  @override
  Stream<Duration?> get durations => _player.durationStream;

  @override
  Stream<void> get chapterEndPauses => _chapterEndPauses.stream;

  @override
  Duration get currentPosition => _player.position;

  @override
  Future<void> load(PlaybackRequest request) async {
    final book = request.book;
    final artwork = await _artworkFor(book.cover);

    _sources = List.unmodifiable(request.sources);
    _items = List.unmodifiable([
      for (final chapter in book.chapters)
        MediaItem(
          id: chapter.id,
          title: chapter.title,
          album: book.title,
          artist: book.author,
          displaySubtitle: book.title,
          displayDescription: 'Read by ${book.narrator}',
          duration: chapter.duration > Duration.zero ? chapter.duration : null,
          artUri: artwork,
          extras: {'bookId': book.id, 'chapterIndex': chapter.index},
        ),
    ]);
    queue.add(_items);

    await _player.setSpeed(request.speed);
    await _loadChapter(request.chapterIndex, position: request.position, play: request.autoplay);
  }

  @override
  Future<void> seekBy(Duration offset) {
    final duration = _player.duration;
    var target = _player.position + offset;
    if (target < Duration.zero) target = Duration.zero;
    if (duration != null && target > duration) target = duration;
    return _player.seek(target);
  }

  @override
  void configureSkipIntervals({required Duration forward, required Duration backward}) {
    _skipForward = forward;
    _skipBack = backward;
  }

  @override
  void setPauseAtChapterEnd(bool enabled) => _pauseAtChapterEnd = enabled;

  // ---------------------------------------------------------------------------
  // AudioHandler (also called by the OS: notification, lock screen, headset)
  // ---------------------------------------------------------------------------

  /// Starts playback without waiting for it to finish. (`AudioPlayer.play`
  /// only completes when playback pauses or stops.)
  @override
  Future<void> play() async {
    if (_items.isEmpty) return;
    unawaited(_player.play());
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> fastForward() => seekBy(_skipForward);

  @override
  Future<void> rewind() => seekBy(-_skipBack);

  @override
  Future<void> skipToQueueItem(int index) => _loadChapter(index, play: true);

  @override
  Future<void> skipToNext() async {
    if (_index + 1 < _items.length) {
      await _loadChapter(_index + 1, play: _player.playing);
    }
  }

  @override
  Future<void> skipToPrevious() async {
    if (_player.position > const Duration(seconds: 3) || _index == 0) {
      await _player.seek(Duration.zero);
    } else {
      await _loadChapter(_index - 1, play: _player.playing);
    }
  }

  @override
  Future<void> setSpeed(double speed) => _player.setSpeed(speed);

  @override
  Future<void> stop() async {
    _loadGeneration++;
    _pauseAtChapterEnd = false;
    await _player.stop();
    _items = const [];
    _sources = const [];
    queue.add(const []);
    mediaItem.add(null);
    _broadcast();
  }

  /// Swiping the app away keeps an audiobook playing, but tidies up if paused.
  @override
  Future<void> onTaskRemoved() async {
    if (!_player.playing) await stop();
  }

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  Future<void> _loadChapter(int index, {Duration position = Duration.zero, required bool play}) async {
    if (_items.isEmpty) return;
    final generation = ++_loadGeneration;
    _index = math.max(0, math.min(index, _items.length - 1));
    mediaItem.add(_items[_index]);
    _broadcast();

    try {
      await _player.setAudioSource(
        AudioSource.uri(_sources[_index], tag: _items[_index]),
        initialPosition: position,
      );
    } on PlayerException catch (e) {
      if (generation == _loadGeneration) _publishError(e.message ?? 'This chapter couldn\'t be played.');
      return;
    } catch (e) {
      // A newer load interrupted this one; nothing to report.
      if (generation == _loadGeneration) _publishError('This chapter couldn\'t be played.');
      return;
    }

    if (generation != _loadGeneration) return;
    if (play) unawaited(_player.play());
  }

  void _onProcessingState(ProcessingState state) {
    if (state != ProcessingState.completed || _handlingCompletion) return;
    _handlingCompletion = true;
    unawaited(_onChapterCompleted().whenComplete(() => _handlingCompletion = false));
  }

  Future<void> _onChapterCompleted() async {
    final hasNext = _index + 1 < _items.length;

    if (_pauseAtChapterEnd) {
      _pauseAtChapterEnd = false;
      await _player.pause();
      // Cue up the next chapter so pressing play continues the story.
      if (hasNext) await _loadChapter(_index + 1, play: false);
      _chapterEndPauses.add(null);
      return;
    }

    if (hasNext) {
      await _loadChapter(_index + 1, play: true);
    } else {
      // End of the book: stop in the "completed" state.
      await _player.pause();
      _broadcast();
    }
  }

  void _onDuration(Duration? duration) {
    final current = mediaItem.value;
    if (duration == null || current == null || _items.isEmpty) return;
    if (current.id != _items[_index].id || current.duration == duration) return;
    mediaItem.add(current.copyWith(duration: duration));
  }

  void _onPlaybackError(Object error, StackTrace stackTrace) {
    debugPrint('Playback error: $error');
    _publishError(error is PlayerException ? (error.message ?? 'Playback error') : '$error');
  }

  void _publishError(String message) {
    playbackState.add(
      playbackState.value.copyWith(
        processingState: AudioProcessingState.error,
        playing: false,
        errorMessage: message,
      ),
    );
  }

  void _broadcast() {
    final playing = _player.playing;
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          MediaControl.rewind,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.fastForward,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [1, 2, 3],
        processingState: switch (_player.processingState) {
          ProcessingState.idle => AudioProcessingState.idle,
          ProcessingState.loading => AudioProcessingState.loading,
          ProcessingState.buffering => AudioProcessingState.buffering,
          ProcessingState.ready => AudioProcessingState.ready,
          ProcessingState.completed => AudioProcessingState.completed,
        },
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
        queueIndex: _items.isEmpty ? null : _index,
      ),
    );
  }

  PlaybackSnapshot _toSnapshot(PlaybackState state) {
    return PlaybackSnapshot(
      playing: state.playing,
      phase: switch (state.processingState) {
        AudioProcessingState.idle => PlaybackPhase.idle,
        AudioProcessingState.loading => PlaybackPhase.loading,
        AudioProcessingState.buffering => PlaybackPhase.buffering,
        AudioProcessingState.ready => PlaybackPhase.ready,
        AudioProcessingState.completed => PlaybackPhase.completed,
        AudioProcessingState.error => PlaybackPhase.error,
      },
      speed: state.speed,
      chapterIndex: state.queueIndex,
      bufferedPosition: state.bufferedPosition,
      errorMessage: state.errorMessage,
    );
  }

  /// The notification needs a file or network URI, so bundled covers are
  /// copied to the cache directory once.
  Future<Uri?> _artworkFor(String cover) async {
    if (cover.isEmpty) return null;
    if (cover.startsWith('http://') || cover.startsWith('https://')) return Uri.parse(cover);
    final cached = _artworkCache[cover];
    if (cached != null) return cached;
    try {
      final directory = await getTemporaryDirectory();
      final file = File('${directory.path}/artwork/${cover.split('/').last}');
      if (!file.existsSync()) {
        await file.parent.create(recursive: true);
        final data = await rootBundle.load(cover);
        await file.writeAsBytes(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
          flush: true,
        );
      }
      return _artworkCache[cover] = Uri.file(file.path);
    } catch (e) {
      debugPrint('Artwork unavailable for $cover: $e');
      return null;
    }
  }
}
