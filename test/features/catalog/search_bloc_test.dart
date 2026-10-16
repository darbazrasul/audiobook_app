import 'package:audiobook_app/core/error/failures.dart';
import 'package:audiobook_app/core/result/result.dart';
import 'package:audiobook_app/features/catalog/domain/entities/book.dart';
import 'package:audiobook_app/features/catalog/domain/repositories/catalog_repository.dart';
import 'package:audiobook_app/features/catalog/presentation/search/bloc/search_bloc.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fixtures.dart';

class _MockCatalogRepository extends Mock implements CatalogRepository {}

void main() {
  late _MockCatalogRepository repository;
  final book = buildBook();
  const debounce = Duration(milliseconds: 20);

  setUp(() => repository = _MockCatalogRepository());

  void stubSearch(Result<List<Book>> Function() answer) {
    when(
      () => repository.getBooks(
        query: any(named: 'query'),
        categoryId: any(named: 'categoryId'),
      ),
    ).thenAnswer((_) async => answer());
  }

  blocTest<SearchBloc, SearchState>(
    'debounces typing and only searches for the final query',
    setUp: () => stubSearch(() => Ok([book])),
    build: () => SearchBloc(repository, debounce: debounce),
    act: (bloc) => bloc
      ..add(const SearchQueryChanged('tre'))
      ..add(const SearchQueryChanged('treasure')),
    wait: debounce * 4,
    expect: () => [
      const SearchState(status: SearchStatus.loading, query: 'treasure'),
      SearchState(status: SearchStatus.success, query: 'treasure', results: [book]),
    ],
    verify: (_) {
      verify(() => repository.getBooks(query: 'treasure', categoryId: null)).called(1);
      verifyNever(() => repository.getBooks(query: 'tre', categoryId: null));
    },
  );

  blocTest<SearchBloc, SearchState>(
    'reports an empty state when nothing matches',
    setUp: () => stubSearch(() => const Ok([])),
    build: () => SearchBloc(repository, debounce: debounce),
    act: (bloc) => bloc.add(const SearchQueryChanged('zzz')),
    wait: debounce * 4,
    expect: () => [
      const SearchState(status: SearchStatus.loading, query: 'zzz'),
      const SearchState(status: SearchStatus.empty, query: 'zzz'),
    ],
  );

  blocTest<SearchBloc, SearchState>(
    'surfaces failures',
    setUp: () => stubSearch(() => const Err(NetworkFailure())),
    build: () => SearchBloc(repository, debounce: debounce),
    act: (bloc) => bloc.add(const SearchQueryChanged('time')),
    wait: debounce * 4,
    expect: () => [
      const SearchState(status: SearchStatus.loading, query: 'time'),
      const SearchState(status: SearchStatus.failure, query: 'time', failure: NetworkFailure()),
    ],
  );

  blocTest<SearchBloc, SearchState>(
    'selecting a category searches immediately; selecting it again clears it',
    setUp: () => stubSearch(() => Ok([book])),
    build: () => SearchBloc(repository, debounce: debounce),
    act: (bloc) async {
      bloc.add(const SearchCategoryChanged('adventure'));
      await Future<void>.delayed(debounce);
      bloc.add(const SearchCategoryChanged('adventure'));
    },
    expect: () => [
      const SearchState(status: SearchStatus.loading, categoryId: 'adventure'),
      SearchState(status: SearchStatus.success, categoryId: 'adventure', results: [book]),
      const SearchState(),
    ],
  );
}
