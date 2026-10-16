import 'dart:convert';

import 'package:hive_ce/hive.dart';

import '../models/book_dto.dart';

/// Keeps the last successful catalog response on disk so the library still
/// opens offline.
class CatalogCacheDataSource {
  const CatalogCacheDataSource(this._box);

  static const String _booksKey = 'books';
  static const String _categoriesKey = 'categories';

  final Box<String> _box;

  Future<void> saveBooks(List<BookDto> books) =>
      _box.put(_booksKey, jsonEncode(books.map((b) => b.toJson()).toList()));

  List<BookDto>? readBooks() =>
      _decodeList(_box.get(_booksKey))?.map(BookDto.fromJson).toList();

  Future<void> saveCategories(List<CategoryDto> categories) => _box.put(
        _categoriesKey,
        jsonEncode(categories.map((c) => c.toJson()).toList()),
      );

  List<CategoryDto>? readCategories() =>
      _decodeList(_box.get(_categoriesKey))?.map(CategoryDto.fromJson).toList();

  Future<void> clear() => _box.clear();

  Iterable<Map<String, dynamic>>? _decodeList(String? raw) {
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } on FormatException {
      return null;
    }
  }
}
