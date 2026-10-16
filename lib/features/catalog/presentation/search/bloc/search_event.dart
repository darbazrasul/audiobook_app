part of 'search_bloc.dart';

sealed class SearchEvent extends Equatable {
  const SearchEvent();

  @override
  List<Object?> get props => [];
}

final class SearchQueryChanged extends SearchEvent {
  const SearchQueryChanged(this.query);

  final String query;

  @override
  List<Object?> get props => [query];
}

final class SearchCategoryChanged extends SearchEvent {
  const SearchCategoryChanged(this.categoryId);

  /// Selecting the active category again clears the filter.
  final String? categoryId;

  @override
  List<Object?> get props => [categoryId];
}
