import 'package:equatable/equatable.dart';

/// A chapter saved on the device for offline listening.
class DownloadRecord extends Equatable {
  const DownloadRecord({
    required this.chapterId,
    required this.bookId,
    required this.relativePath,
    required this.bytes,
    required this.downloadedAt,
  });

  factory DownloadRecord.fromJson(Map<String, dynamic> json) => DownloadRecord(
        chapterId: json['chapterId'] as String,
        bookId: json['bookId'] as String,
        relativePath: json['relativePath'] as String,
        bytes: (json['bytes'] as num).toInt(),
        downloadedAt: DateTime.fromMillisecondsSinceEpoch((json['downloadedAt'] as num).toInt()),
      );

  final String chapterId;
  final String bookId;

  /// Relative to the app documents directory. iOS changes the absolute
  /// container path between app updates, so absolute paths are never stored.
  final String relativePath;
  final int bytes;
  final DateTime downloadedAt;

  Map<String, dynamic> toJson() => {
        'chapterId': chapterId,
        'bookId': bookId,
        'relativePath': relativePath,
        'bytes': bytes,
        'downloadedAt': downloadedAt.millisecondsSinceEpoch,
      };

  @override
  List<Object?> get props => [chapterId, bookId, relativePath, bytes, downloadedAt];
}
