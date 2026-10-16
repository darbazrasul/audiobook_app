import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/book.dart';
import '../../domain/entities/category.dart';
import '../../domain/repositories/catalog_repository.dart';
import '../datasources/catalog_cache_data_source.dart';
import '../datasources/catalog_remote_data_source.dart';
import '../models/book_dto.dart';

/// Network-first repository with an on-disk fallback.
///
/// The full catalog is cached after every successful fetch. If a later
/// request fails (offline, server down) the cached copy is served instead, and
/// search/filtering is done locally against it.
class CatalogRepositoryImpl implements CatalogRepository {
  CatalogRepositoryImpl({
    required CatalogRemoteDataSource remote,
    required CatalogCacheDataSource cache,
  })  : _remote = remote,
        _cache = cache;

  final CatalogRemoteDataSource _remote;
  final CatalogCacheDataSource _cache;

  /// In-memory copy so detail pages open instantly.
  final Map<String, Book> _memory = {};

  @override
  Future<Result<List<Book>>> getBooks({String? query, String? categoryId}) async {
    final isFullCatalog = (query == null || query.isEmpty) && categoryId == null;
    try {
      final dtos = await _remote.fetchBooks(query: query, categoryId: categoryId);
      if (isFullCatalog) await _cache.saveBooks(dtos);
      return Ok(_remember(dtos));
    } on DioException catch (e) {
      final cached = _cache.readBooks();
      if (cached != null && e.type != DioExceptionType.cancel) {
        return Ok(_filterLocally(_remember(cached), query, categoryId));
      }
      return Err(failureFromDio(e));
    } catch (e, st) {
      debugPrint('getBooks failed: $e\n$st');
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<Result<Book>> getBook(String id) async {
    try {
      final dto = await _remote.fetchBook(id);
      return Ok(_remember([dto]).single);
    } on DioException catch (e) {
      final known = _memory[id] ?? _findCached(id);
      if (known != null) return Ok(known);
      return Err(failureFromDio(e));
    } catch (e, st) {
      debugPrint('getBook($id) failed: $e\n$st');
      return const Err(UnknownFailure());
    }
  }

  @override
  Book? peekBook(String id) => _memory[id];

  @override
  Future<Result<List<BookCategory>>> getCategories() async {
    try {
      final dtos = await _remote.fetchCategories();
      await _cache.saveCategories(dtos);
      return Ok(dtos.map((c) => c.toEntity()).toList());
    } on DioException catch (e) {
      final cached = _cache.readCategories();
      if (cached != null) return Ok(cached.map((c) => c.toEntity()).toList());
      return Err(failureFromDio(e));
    } catch (e, st) {
      debugPrint('getCategories failed: $e\n$st');
      return const Err(UnknownFailure());
    }
  }

  @override
  Future<void> clearCache() async {
    _memory.clear();
    await _cache.clear();
  }

  List<Book> _remember(List<BookDto> dtos) {
    final books = dtos.map((d) => d.toEntity()).toList();
    for (final book in books) {
      _memory[book.id] = book;
    }
    return books;
  }

  Book? _findCached(String id) {
    final cached = _cache.readBooks();
    if (cached == null) return null;
    for (final dto in cached) {
      if (dto.id == id) return dto.toEntity();
    }
    return null;
  }

  List<Book> _filterLocally(List<Book> books, String? query, String? categoryId) {
    final terms = (query ?? '').toLowerCase().split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    return books.where((book) {
      if (categoryId != null && book.categoryId != categoryId) return false;
      final haystack = '${book.title} ${book.author} ${book.narrator}'.toLowerCase();
      return terms.every(haystack.contains);
    }).toList();
  }
}
