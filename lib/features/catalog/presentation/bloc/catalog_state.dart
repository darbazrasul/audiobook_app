part of 'catalog_bloc.dart';

enum CatalogStatus { initial, loading, success, failure }

final class CatalogState extends Equatable {
  const CatalogState({
    this.status = CatalogStatus.initial,
    this.books = const [],
    this.categories = const [],
    this.selectedCategoryId,
    this.isRefreshing = false,
    this.failure,
  });

  final CatalogStatus status;
  final List<Book> books;
  final List<BookCategory> categories;
  final String? selectedCategoryId;
  final bool isRefreshing;
  final Failure? failure;

  List<Book> get featured => books.where((b) => b.isFeatured).toList();

  List<Book> get visibleBooks => selectedCategoryId == null
      ? books
      : books.where((b) => b.categoryId == selectedCategoryId).toList();

  Book? bookById(String id) {
    for (final book in books) {
      if (book.id == id) return book;
    }
    return null;
  }

  String categoryName(String id) {
    for (final category in categories) {
      if (category.id == id) return category.name;
    }
    return id;
  }

  /// Nullable fields take a function so they can be explicitly cleared.
  CatalogState copyWith({
    CatalogStatus? status,
    List<Book>? books,
    List<BookCategory>? categories,
    String? Function()? selectedCategoryId,
    bool? isRefreshing,
    Failure? Function()? failure,
  }) {
    return CatalogState(
      status: status ?? this.status,
      books: books ?? this.books,
      categories: categories ?? this.categories,
      selectedCategoryId: selectedCategoryId != null ? selectedCategoryId() : this.selectedCategoryId,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      failure: failure != null ? failure() : this.failure,
    );
  }

  @override
  List<Object?> get props => [status, books, categories, selectedCategoryId, isRefreshing, failure];
}
