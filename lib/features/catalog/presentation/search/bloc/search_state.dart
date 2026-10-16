part of 'search_bloc.dart';

enum SearchStatus { idle, loading, success, empty, failure }

final class SearchState extends Equatable {
  const SearchState({
    this.status = SearchStatus.idle,
    this.query = '',
    this.categoryId,
    this.results = const [],
    this.failure,
  });

  final SearchStatus status;
  final String query;
  final String? categoryId;
  final List<Book> results;
  final Failure? failure;

  bool get isIdle => status == SearchStatus.idle;

  SearchState copyWith({
    SearchStatus? status,
    String? query,
    String? Function()? categoryId,
    List<Book>? results,
    Failure? Function()? failure,
  }) {
    return SearchState(
      status: status ?? this.status,
      query: query ?? this.query,
      categoryId: categoryId != null ? categoryId() : this.categoryId,
      results: results ?? this.results,
      failure: failure != null ? failure() : this.failure,
    );
  }

  @override
  List<Object?> get props => [status, query, categoryId, results, failure];
}
