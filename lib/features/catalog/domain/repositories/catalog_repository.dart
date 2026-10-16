import '../../../../core/result/result.dart';
import '../entities/book.dart';
import '../entities/category.dart';

abstract interface class CatalogRepository {
  /// All books, or those matching [query] and/or [categoryId].
  Future<Result<List<Book>>> getBooks({String? query, String? categoryId});

  Future<Result<Book>> getBook(String id);

  /// The book if it is already in memory, without any I/O.
  Book? peekBook(String id);

  Future<Result<List<BookCategory>>> getCategories();

  /// Drops the offline copy of the catalog.
  Future<void> clearCache();
}
