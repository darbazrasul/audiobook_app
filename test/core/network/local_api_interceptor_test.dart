import 'package:audiobook_app/core/network/local_api_interceptor.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fixtures.dart';

void main() {
  late Dio dio;

  setUp(() {
    dio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'))
      ..interceptors.add(
        LocalApiInterceptor(
          latency: Duration.zero,
          loadAsset: (key) async => switch (key) {
            LocalApiInterceptor.booksAsset => booksAssetJson,
            LocalApiInterceptor.categoriesAsset => categoriesAssetJson,
            _ => throw StateError('Unknown asset $key'),
          },
        ),
      );
  });

  List<dynamic> dataOf(Response<dynamic> response) =>
      (response.data as Map<String, dynamic>)['data'] as List<dynamic>;

  test('GET /books returns every book with pagination meta', () async {
    final response = await dio.get<dynamic>('/books');

    expect(response.statusCode, 200);
    expect(dataOf(response), hasLength(2));
    expect((response.data as Map<String, dynamic>)['meta'], containsPair('total', 2));
  });

  test('GET /books?q= matches title, author or narrator, case-insensitively', () async {
    final response = await dio.get<dynamic>('/books', queryParameters: {'q': 'WELLS'});

    expect(dataOf(response).map((b) => (b as Map)['id']), ['time-machine']);
  });

  test('GET /books?category= filters by category', () async {
    final response = await dio.get<dynamic>('/books', queryParameters: {'category': 'adventure'});

    expect(dataOf(response).map((b) => (b as Map)['id']), ['treasure-island']);
  });

  test('GET /books?page=&limit= paginates', () async {
    final response = await dio.get<dynamic>('/books', queryParameters: {'page': 2, 'limit': 1});

    expect(dataOf(response).map((b) => (b as Map)['id']), ['time-machine']);
  });

  test('GET /books/{id} returns one book', () async {
    final response = await dio.get<dynamic>('/books/treasure-island');

    expect(((response.data as Map<String, dynamic>)['data'] as Map)['title'], 'Treasure Island');
  });

  test('GET /books/{unknown} fails with 404', () async {
    await expectLater(
      dio.get<dynamic>('/books/nope'),
      throwsA(
        isA<DioException>()
            .having((e) => e.type, 'type', DioExceptionType.badResponse)
            .having((e) => e.response?.statusCode, 'status', 404),
      ),
    );
  });

  test('GET /categories returns categories', () async {
    final response = await dio.get<dynamic>('/categories');

    expect(dataOf(response), hasLength(2));
  });
}
