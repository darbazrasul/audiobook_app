import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:hive_ce/hive.dart';
import 'package:path_provider/path_provider.dart';

import '../../catalog/domain/entities/book.dart';
import '../../catalog/domain/entities/chapter.dart';
import '../domain/download_record.dart';

typedef DirectoryProvider = Future<Directory> Function();

/// Downloads chapter audio with Dio and tracks what is stored on the device.
class DownloadRepository {
  DownloadRepository({
    required Dio dio,
    required Box<String> box,
    DirectoryProvider? baseDirectory,
  })  : _dio = dio,
        _box = box,
        _baseDirectory = baseDirectory ?? getApplicationDocumentsDirectory;

  final Dio _dio;
  final Box<String> _box;
  final DirectoryProvider _baseDirectory;
  Directory? _base;

  /// Resolves the storage directory and drops records whose files are gone
  /// (for example after the OS cleared app storage). Call once at startup.
  Future<void> init() async {
    _base = await _baseDirectory();
    final missing = [
      for (final record in getAll().values)
        if (!File(_absolute(record.relativePath)).existsSync()) record.chapterId,
    ];
    if (missing.isNotEmpty) await _box.deleteAll(missing);
  }

  Map<String, DownloadRecord> getAll() {
    final result = <String, DownloadRecord>{};
    for (final key in _box.keys.cast<String>()) {
      final record = _decode(_box.get(key));
      if (record != null) result[key] = record;
    }
    return result;
  }

  /// Absolute path of a downloaded chapter, or null when not on the device.
  String? localPathFor(String chapterId) {
    final record = _decode(_box.get(chapterId));
    if (record == null || _base == null) return null;
    final path = _absolute(record.relativePath);
    return File(path).existsSync() ? path : null;
  }

  int get totalBytes => getAll().values.fold(0, (sum, r) => sum + r.bytes);

  Future<DownloadRecord> download({
    required Book book,
    required Chapter chapter,
    CancelToken? cancelToken,
    void Function(double progress)? onProgress,
  }) async {
    _base ??= await _baseDirectory();
    final relativePath = 'audiobooks/${book.id}/${chapter.id}.mp3';
    final target = File(_absolute(relativePath));
    await target.parent.create(recursive: true);
    final partial = File('${target.path}.part');

    try {
      await _dio.download(
        chapter.audioUrl,
        partial.path,
        cancelToken: cancelToken,
        deleteOnError: true,
        onReceiveProgress: (received, total) {
          if (total > 0) onProgress?.call(received / total);
        },
      );
      await partial.rename(target.path);
    } catch (_) {
      if (partial.existsSync()) await partial.delete();
      rethrow;
    }

    final record = DownloadRecord(
      chapterId: chapter.id,
      bookId: book.id,
      relativePath: relativePath,
      bytes: await target.length(),
      downloadedAt: DateTime.now(),
    );
    await _box.put(chapter.id, jsonEncode(record.toJson()));
    return record;
  }

  Future<void> delete(String chapterId) async {
    final record = _decode(_box.get(chapterId));
    if (record != null) await _deleteFile(record.relativePath);
    await _box.delete(chapterId);
  }

  Future<void> deleteBook(String bookId) async {
    final records = getAll().values.where((r) => r.bookId == bookId).toList();
    for (final record in records) {
      await _deleteFile(record.relativePath);
    }
    await _box.deleteAll(records.map((r) => r.chapterId));
  }

  Future<void> deleteAll() async {
    for (final record in getAll().values) {
      await _deleteFile(record.relativePath);
    }
    await _box.clear();
  }

  Stream<Map<String, DownloadRecord>> watch() async* {
    yield getAll();
    yield* _box.watch().map((_) => getAll());
  }

  String _absolute(String relativePath) => '${_base!.path}/$relativePath';

  Future<void> _deleteFile(String relativePath) async {
    if (_base == null) return;
    final file = File(_absolute(relativePath));
    if (file.existsSync()) await file.delete();
  }

  DownloadRecord? _decode(String? raw) {
    if (raw == null) return null;
    try {
      return DownloadRecord.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }
}
