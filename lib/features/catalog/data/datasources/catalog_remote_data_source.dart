import 'package:dio/dio.dart';

import '../../../../core/network/endpoints.dart';
import '../models/book_dto.dart';

/// Talks to the catalog API through Dio. Throws [DioException] on failure;
/// the repository turns those into `Failure`s.
class CatalogRemoteDataSource {
  const CatalogRemoteDataSource(this._dio);

  final Dio _dio;

  Future<List<BookDto>> fetchBooks({
    String? query,
    String? categoryId,
    int page = 1,
    int limit = 100,
    CancelToken? cancelToken,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      Endpoints.books,
      queryParameters: {
        if (query != null && query.isNotEmpty) 'q': query,
        if (categoryId != null && categoryId.isNotEmpty) 'category': categoryId,
        'page': page,
        'limit': limit,
      },
      cancelToken: cancelToken,
    );
    return _list(response.data).map(BookDto.fromJson).toList();
  }

  Future<BookDto> fetchBook(String id) async {
    final response = await _dio.get<Map<String, dynamic>>(Endpoints.book(id));
    final data = response.data?['data'];
    if (data is! Map) {
      throw DioException(
        requestOptions: response.requestOptions,
        response: response,
        type: DioExceptionType.badResponse,
        message: 'Malformed book payload',
      );
    }
    return BookDto.fromJson(Map<String, dynamic>.from(data));
  }

  Future<List<CategoryDto>> fetchCategories() async {
    final response = await _dio.get<Map<String, dynamic>>(Endpoints.categories);
    return _list(response.data).map(CategoryDto.fromJson).toList();
  }

  Iterable<Map<String, dynamic>> _list(Map<String, dynamic>? body) {
    final data = body?['data'];
    if (data is! List) return const [];
    return data.map((e) => Map<String, dynamic>.from(e as Map));
  }
}
