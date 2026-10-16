import 'package:hive_ce/hive.dart';

/// Saved ("hearted") books, keyed by book id.
class FavoritesRepository {
  const FavoritesRepository(this._box);

  final Box<bool> _box;

  Set<String> get ids => _box.keys.cast<String>().toSet();

  bool contains(String bookId) => _box.get(bookId) ?? false;

  Future<void> toggle(String bookId) =>
      contains(bookId) ? _box.delete(bookId) : _box.put(bookId, true);

  /// Emits the current set, then again after every change.
  Stream<Set<String>> watch() async* {
    yield ids;
    yield* _box.watch().map((_) => ids);
  }
}
