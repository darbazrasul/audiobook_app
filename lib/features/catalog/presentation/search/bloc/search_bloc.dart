import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../../core/bloc/event_transformers.dart';
import '../../../../../core/error/failures.dart';
import '../../../../../core/result/result.dart';
import '../../../domain/entities/book.dart';
import '../../../domain/repositories/catalog_repository.dart';

part 'search_event.dart';
part 'search_state.dart';

/// Search-as-you-type over the catalog API.
///
/// Typing is debounced; a newer query cancels an in-flight one so results
/// never arrive out of order.
class SearchBloc extends Bloc<SearchEvent, SearchState> {
  SearchBloc(this._repository, {Duration debounce = const Duration(milliseconds: 300)})
      : super(const SearchState()) {
    on<SearchQueryChanged>(_onQueryChanged, transformer: debounceRestartable(debounce));
    on<SearchCategoryChanged>(_onCategoryChanged, transformer: restartable());
  }

  final CatalogRepository _repository;

  Future<void> _onQueryChanged(SearchQueryChanged event, Emitter<SearchState> emit) {
    return _search(emit, query: event.query.trim(), categoryId: state.categoryId);
  }

  Future<void> _onCategoryChanged(SearchCategoryChanged event, Emitter<SearchState> emit) {
    final categoryId = event.categoryId == state.categoryId ? null : event.categoryId;
    return _search(emit, query: state.query, categoryId: categoryId);
  }

  Future<void> _search(
    Emitter<SearchState> emit, {
    required String query,
    required String? categoryId,
  }) async {
    if (query.isEmpty && categoryId == null) {
      emit(const SearchState());
      return;
    }

    emit(
      state.copyWith(
        status: SearchStatus.loading,
        query: query,
        categoryId: () => categoryId,
      ),
    );

    final result = await _repository.getBooks(query: query, categoryId: categoryId);

    switch (result) {
      case Ok(value: final books):
        emit(
          state.copyWith(
            status: books.isEmpty ? SearchStatus.empty : SearchStatus.success,
            results: books,
            failure: () => null,
          ),
        );
      case Err(:final failure):
        if (failure is CancelledFailure) return;
        emit(state.copyWith(status: SearchStatus.failure, failure: () => failure));
    }
  }
}
