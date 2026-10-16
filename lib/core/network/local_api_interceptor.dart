import 'dart:convert';
import 'dart:math' as math;

import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../config/app_config.dart';

typedef AssetLoader = Future<String> Function(String key);

/// A tiny in-process "backend" for Dio.
///
/// It answers API requests from the JSON files in `assets/api/` instead of
/// the network, with the same routes, query parameters, pagination envelope
/// and status codes a real server would use. Remove it (set
/// `USE_LOCAL_API=false`) and the rest of the app talks to [AppConfig.apiBaseUrl]
/// without any other change.
///
/// Routes:
/// * `GET /books?q=&category=&featured=&page=&limit=`
/// * `GET /books/{id}`
/// * `GET /categories`
class LocalApiInterceptor extends Interceptor {
  LocalApiInterceptor({
    AssetLoader? loadAsset,
    this.latency = AppConfig.localApiLatency,
  }) : _loadAsset = loadAsset ?? rootBundle.loadString;

  static const String booksAsset = 'assets/api/books.json';
  static const String categoriesAsset = 'assets/api/categories.json';

  final AssetLoader _loadAsset;
  final Duration latency;

  List<Map<String, dynamic>>? _books;
  List<Map<String, dynamic>>? _categories;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      if (latency > Duration.zero) await Future<void>.delayed(latency);
      final data = await _route(options);
      handler.resolve(
        Response<dynamic>(
          requestOptions: options,
          statusCode: 200,
          statusMessage: 'OK',
          data: data,
        ),
      );
    } on _HttpError catch (e) {
      handler.reject(
        DioException.badResponse(
          statusCode: e.statusCode,
          requestOptions: options,
          response: Response<dynamic>(
            requestOptions: options,
            statusCode: e.statusCode,
            data: <String, dynamic>{'message': e.message},
          ),
        ),
      );
    } catch (error, stackTrace) {
      handler.reject(
        DioException(
          requestOptions: options,
          error: error,
          stackTrace: stackTrace,
          message: 'Local API failed: $error',
        ),
      );
    }
  }

  Future<Map<String, dynamic>> _route(RequestOptions options) async {
    if (options.method.toUpperCase() != 'GET') {
      throw const _HttpError(405, 'Method not allowed');
    }
    final segments = Uri.parse(options.path).pathSegments.where((s) => s.isNotEmpty).toList();

    return switch (segments) {
      ['categories'] => {'data': await _loadCategories()},
      ['books'] => _listBooks(await _loadBooks(), options.queryParameters),
      ['books', final id] => {'data': _findBook(await _loadBooks(), id)},
      _ => throw _HttpError(404, 'No route for ${options.path}'),
    };
  }

  Map<String, dynamic> _listBooks(
    List<Map<String, dynamic>> books,
    Map<String, dynamic> params,
  ) {
    final query = (params['q'] as String?)?.trim().toLowerCase() ?? '';
    final category = params['category'] as String?;
    final featuredOnly = '${params['featured']}' == 'true';
    final page = int.tryParse('${params['page'] ?? 1}') ?? 1;
    final limit = int.tryParse('${params['limit'] ?? 20}') ?? 20;

    final filtered = books.where((book) {
      if (category != null && category.isNotEmpty && book['categoryId'] != category) {
        return false;
      }
      if (featuredOnly && book['featured'] != true) return false;
      if (query.isEmpty) return true;
      final haystack = [book['title'], book['author'], book['narrator']]
          .whereType<String>()
          .join(' ')
          .toLowerCase();
      return query.split(RegExp(r'\s+')).every(haystack.contains);
    }).toList();

    final start = math.min<int>(math.max<int>(0, (page - 1) * limit), filtered.length);
    final end = math.min<int>(start + math.max<int>(0, limit), filtered.length);

    return {
      'data': filtered.sublist(start, end),
      'meta': {'page': page, 'limit': limit, 'total': filtered.length},
    };
  }

  Map<String, dynamic> _findBook(List<Map<String, dynamic>> books, String id) {
    for (final book in books) {
      if (book['id'] == id) return book;
    }
    throw _HttpError(404, 'Book "$id" not found');
  }

  Future<List<Map<String, dynamic>>> _loadBooks() async {
    return _books ??= await _readList(booksAsset, 'books');
  }

  Future<List<Map<String, dynamic>>> _loadCategories() async {
    return _categories ??= await _readList(categoriesAsset, 'categories');
  }

  Future<List<Map<String, dynamic>>> _readList(String asset, String key) async {
    final decoded = jsonDecode(await _loadAsset(asset)) as Map<String, dynamic>;
    return (decoded[key] as List<dynamic>)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList(growable: false);
  }
}

class _HttpError implements Exception {
  const _HttpError(this.statusCode, this.message);

  final int statusCode;
  final String message;
}
