import 'dart:io';

import 'package:dio/dio.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../catalog/domain/entities/book.dart';
import '../../../catalog/domain/entities/chapter.dart';
import '../../data/download_repository.dart';
import '../../domain/download_record.dart';

part 'downloads_event.dart';
part 'downloads_state.dart';

/// Offline downloads: per-chapter progress, whole-book queues, cancel and
/// delete. Completed downloads are mirrored from Hive, so the UI stays in
/// sync with what is actually on disk.
class DownloadsBloc extends Bloc<DownloadsEvent, DownloadsState> {
  DownloadsBloc(this._repository) : super(DownloadsState(completed: _repository.getAll())) {
    on<DownloadsStarted>(_onStarted);
    on<DownloadChapterRequested>(_onChapterRequested);
    on<DownloadBookRequested>(_onBookRequested);
    on<DownloadCancelled>(_onCancelled);
    on<DownloadBookCancelled>(_onBookCancelled);
    on<DownloadDeleted>(_onDeleted);
    on<DownloadBookDeleted>(_onBookDeleted);
    on<DownloadsCleared>(_onCleared);
    on<_DownloadProgressed>(_onProgressed);
  }

  final DownloadRepository _repository;
  final Map<String, CancelToken> _tokens = {};
  final Map<String, double> _lastReported = {};

  Future<void> _onStarted(DownloadsStarted event, Emitter<DownloadsState> emit) {
    return emit.forEach<Map<String, DownloadRecord>>(
      _repository.watch(),
      onData: (records) => state.copyWith(completed: records),
    );
  }

  Future<void> _onChapterRequested(
    DownloadChapterRequested event,
    Emitter<DownloadsState> emit,
  ) async {
    if (_queue(emit, [event.chapter]).isEmpty) return;
    await _download(emit, event.book, event.chapter);
  }

  Future<void> _onBookRequested(DownloadBookRequested event, Emitter<DownloadsState> emit) async {
    final queued = _queue(emit, event.book.chapters);
    // One chapter at a time keeps bandwidth (and archive.org) happy.
    for (final chapter in queued) {
      if (_tokens[chapter.id]?.isCancelled ?? true) continue;
      await _download(emit, event.book, chapter);
    }
  }

  /// Marks the chapters that are neither downloaded nor already queued as
  /// queued, and returns them.
  List<Chapter> _queue(Emitter<DownloadsState> emit, List<Chapter> chapters) {
    final fresh = chapters
        .where((c) => !_tokens.containsKey(c.id) && !state.completed.containsKey(c.id))
        .toList();
    if (fresh.isEmpty) return fresh;
    for (final chapter in fresh) {
      _tokens[chapter.id] = CancelToken();
    }
    emit(
      state.copyWith(
        active: {...state.active, for (final c in fresh) c.id: 0.0},
        failed: state.failed.difference(fresh.map((c) => c.id).toSet()),
      ),
    );
    return fresh;
  }

  Future<void> _download(Emitter<DownloadsState> emit, Book book, Chapter chapter) async {
    final token = _tokens[chapter.id];
    if (token == null || token.isCancelled) return;
    try {
      final record = await _repository.download(
        book: book,
        chapter: chapter,
        cancelToken: token,
        onProgress: (progress) => _report(chapter.id, progress),
      );
      emit(
        state.copyWith(
          active: Map.of(state.active)..remove(chapter.id),
          completed: {...state.completed, chapter.id: record},
        ),
      );
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) {
        emit(state.copyWith(active: Map.of(state.active)..remove(chapter.id)));
      } else {
        _fail(emit, chapter, failureFromDio(e).message);
      }
    } on FileSystemException catch (e) {
      _fail(emit, chapter, 'Not enough storage? ${e.message}');
    } finally {
      _tokens.remove(chapter.id);
      _lastReported.remove(chapter.id);
    }
  }

  void _fail(Emitter<DownloadsState> emit, Chapter chapter, String reason) {
    emit(
      state.copyWith(
        active: Map.of(state.active)..remove(chapter.id),
        failed: {...state.failed, chapter.id},
        notice: DownloadNotice(
          id: state.notice.id + 1,
          message: 'Couldn\'t download "${chapter.title}". $reason',
        ),
      ),
    );
  }

  /// Dio reports progress very often; forward ~50 updates per file at most.
  void _report(String chapterId, double progress) {
    final last = _lastReported[chapterId] ?? 0;
    if (progress - last >= 0.02 || progress >= 1) {
      _lastReported[chapterId] = progress;
      if (!isClosed) add(_DownloadProgressed(chapterId, progress));
    }
  }

  void _onProgressed(_DownloadProgressed event, Emitter<DownloadsState> emit) {
    if (!state.active.containsKey(event.chapterId)) return;
    emit(state.copyWith(active: {...state.active, event.chapterId: event.progress}));
  }

  void _onCancelled(DownloadCancelled event, Emitter<DownloadsState> emit) {
    _tokens.remove(event.chapterId)?.cancel();
    emit(state.copyWith(active: Map.of(state.active)..remove(event.chapterId)));
  }

  void _onBookCancelled(DownloadBookCancelled event, Emitter<DownloadsState> emit) {
    final ids = event.book.chapters.map((c) => c.id).toSet();
    for (final id in ids) {
      _tokens.remove(id)?.cancel();
    }
    emit(
      state.copyWith(
        active: Map.of(state.active)..removeWhere((id, _) => ids.contains(id)),
      ),
    );
  }

  Future<void> _onDeleted(DownloadDeleted event, Emitter<DownloadsState> emit) async {
    await _repository.delete(event.chapterId);
    emit(state.copyWith(completed: Map.of(state.completed)..remove(event.chapterId)));
  }

  Future<void> _onBookDeleted(DownloadBookDeleted event, Emitter<DownloadsState> emit) async {
    await _repository.deleteBook(event.bookId);
    emit(
      state.copyWith(
        completed: Map.of(state.completed)..removeWhere((_, r) => r.bookId == event.bookId),
      ),
    );
  }

  Future<void> _onCleared(DownloadsCleared event, Emitter<DownloadsState> emit) async {
    for (final token in _tokens.values) {
      token.cancel();
    }
    _tokens.clear();
    await _repository.deleteAll();
    emit(state.copyWith(completed: const {}, active: const {}, failed: const {}));
  }

  @override
  Future<void> close() {
    for (final token in _tokens.values) {
      token.cancel();
    }
    return super.close();
  }
}
