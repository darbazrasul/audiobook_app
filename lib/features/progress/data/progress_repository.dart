import 'dart:convert';

import 'package:hive_ce/hive.dart';

import '../domain/listening_progress.dart';

/// Persists one [ListeningProgress] per book.
class ProgressRepository {
  const ProgressRepository(this._box);

  final Box<String> _box;

  ListeningProgress? get(String bookId) => _decode(_box.get(bookId));

  Map<String, ListeningProgress> getAll() {
    final result = <String, ListeningProgress>{};
    for (final key in _box.keys.cast<String>()) {
      final progress = _decode(_box.get(key));
      if (progress != null) result[key] = progress;
    }
    return result;
  }

  Future<void> save(ListeningProgress progress) =>
      _box.put(progress.bookId, jsonEncode(progress.toJson()));

  Future<void> remove(String bookId) => _box.delete(bookId);

  Future<void> clear() => _box.clear();

  /// Emits all progress now and after every change.
  Stream<Map<String, ListeningProgress>> watchAll() async* {
    yield getAll();
    yield* _box.watch().map((_) => getAll());
  }

  ListeningProgress? _decode(String? raw) {
    if (raw == null) return null;
    try {
      return ListeningProgress.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}
