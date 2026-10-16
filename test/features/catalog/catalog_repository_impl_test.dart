import 'package:audiobook_app/core/error/failures.dart';
import 'package:audiobook_app/core/result/result.dart';
import 'package:audiobook_app/features/catalog/data/datasources/catalog_cache_data_source.dart';
import 'package:audiobook_app/features/catalog/data/datasources/catalog_remote_data_source.dart';
import 'package:audiobook_app/features/catalog/data/models/book_dto.dart';
import 'package:audiobook_app/features/catalog/data/repositories/catalog_repository_impl.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fixtures.dart';

class _MockRemote extends Mock implements CatalogRemoteDataSource {}

class _MockCache extends Mock implements CatalogCacheDataSource {}

void main() {
  late _MockRemote remote;
  late _MockCache cache;
  late CatalogRepositoryImpl repository;

  final dto = BookDto.fromJson(bookJson(id: 'time-machine', title: 'The Time Machine'));
  final offline = DioException(
    requestOptions: RequestOptions(path: '/books'),
    type: DioExceptionType.connectionError,
  );

  setUpAll(() => registerFallbackValue(<BookDto>[]));

  setUp(() {
    remote = _MockRemote();
    cache = _MockCache();
    repository = CatalogRepositoryImpl(remote: remote, cache: cache);
    when(() => cache.saveBooks(any())).thenAnswer((_) async {});
  });

  void stubFetch(Future<List<BookDto>> Function() answer) {
    when(
      () => remote.fetchBooks(
        query: any(named: 'query'),
        categoryId: any(named: 'categoryId'),
      ),
    ).thenAnswer((_) => answer());
  }

  test('returns books from the API and caches the full catalog', () async {
    stubFetch(() async => [dto]);

    final result = await repository.getBooks();

    expect(result, isA<Ok<dynamic>>());
    expect(result.valueOrNull!.single.title, 'The Time Machine');
    verify(() => cache.saveBooks([dto])).called(1);
  });

  test('does not overwrite the cache with filtered results', () async {
    stubFetch(() async => [dto]);

    await repository.getBooks(query: 'time');

    verifyNever(() => cache.saveBooks(any()));
  });

  test('falls back to the cached catalog when offline, filtering locally', () async {
    stubFetch(() async => throw offline);
    when(() => cache.readBooks()).thenReturn([
      dto,
      BookDto.fromJson(bookJson(id: 'treasure-island', title: 'Treasure Island')),
    ]);

    final result = await repository.getBooks(query: 'treasure');

    expect(result.valueOrNull!.map((b) => b.id), ['treasure-island']);
  });

  test('returns a NetworkFailure when offline with nothing cached', () async {
    stubFetch(() async => throw offline);
    when(() => cache.readBooks()).thenReturn(null);

    final result = await repository.getBooks();

    expect(result, isA<Err<dynamic>>());
    expect((result as Err).failure, isA<NetworkFailure>());
  });

  test('peekBook returns books already loaded', () async {
    stubFetch(() async => [dto]);
    expect(repository.peekBook('time-machine'), isNull);

    await repository.getBooks();

    expect(repository.peekBook('time-machine')?.title, 'The Time Machine');
  });
}
