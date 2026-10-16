import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/progress_repository.dart';
import '../../domain/listening_progress.dart';

/// Listening progress for every book, keyed by book id.
class ProgressCubit extends Cubit<Map<String, ListeningProgress>> {
  ProgressCubit(this._repository) : super(_repository.getAll()) {
    _subscription = _repository.watchAll().listen(emit);
  }

  final ProgressRepository _repository;
  late final StreamSubscription<Map<String, ListeningProgress>> _subscription;

  /// Books started but not finished, most recent first.
  List<ListeningProgress> get inProgress => state.values.where((p) => !p.isFinished).toList()
    ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

  Future<void> markFinished(String bookId, int lastChapterIndex) {
    return _repository.save(
      ListeningProgress(
        bookId: bookId,
        chapterIndex: lastChapterIndex,
        position: Duration.zero,
        updatedAt: DateTime.now(),
        isFinished: true,
      ),
    );
  }

  Future<void> reset(String bookId) => _repository.remove(bookId);

  Future<void> clearAll() => _repository.clear();

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
