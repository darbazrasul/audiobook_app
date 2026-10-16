import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/error/failures.dart';
import '../../../../../core/result/result.dart';
import '../../../domain/entities/book.dart';
import '../../../domain/repositories/catalog_repository.dart';

enum BookDetailsStatus { loading, success, failure }

final class BookDetailsState extends Equatable {
  const BookDetailsState({this.status = BookDetailsStatus.loading, this.book, this.failure});

  final BookDetailsStatus status;
  final Book? book;
  final Failure? failure;

  @override
  List<Object?> get props => [status, book, failure];
}

/// Loads one book by id (`GET /books/{id}`). If the catalog already has it in
/// memory the page renders immediately and refreshes quietly.
class BookDetailsCubit extends Cubit<BookDetailsState> {
  BookDetailsCubit(this._repository, {required this.bookId})
      : super(_initialState(_repository.peekBook(bookId)));

  final CatalogRepository _repository;
  final String bookId;

  static BookDetailsState _initialState(Book? cached) => cached == null
      ? const BookDetailsState()
      : BookDetailsState(status: BookDetailsStatus.success, book: cached);

  Future<void> load() async {
    if (state.book == null) emit(const BookDetailsState());
    final result = await _repository.getBook(bookId);
    if (isClosed) return;
    switch (result) {
      case Ok(value: final book):
        emit(BookDetailsState(status: BookDetailsStatus.success, book: book));
      case Err(:final failure):
        // Keep showing the cached copy if we have one.
        if (state.book == null) {
          emit(BookDetailsState(status: BookDetailsStatus.failure, failure: failure));
        }
    }
  }
}
