part of 'downloads_bloc.dart';

enum DownloadStatus { none, queued, downloading, downloaded, failed }

/// A one-shot message for the UI (shown as a snackbar). [id] changes every
/// time so the same text can be shown twice.
final class DownloadNotice extends Equatable {
  const DownloadNotice({this.id = 0, this.message = ''});

  final int id;
  final String message;

  @override
  List<Object?> get props => [id, message];
}

final class DownloadsState extends Equatable {
  const DownloadsState({
    this.completed = const {},
    this.active = const {},
    this.failed = const {},
    this.notice = const DownloadNotice(),
  });

  /// Chapter id → record, for chapters stored on the device.
  final Map<String, DownloadRecord> completed;

  /// Chapter id → progress (0–1) for queued or running downloads.
  final Map<String, double> active;

  /// Chapters whose last attempt failed.
  final Set<String> failed;
  final DownloadNotice notice;

  DownloadStatus statusOf(String chapterId) {
    if (completed.containsKey(chapterId)) return DownloadStatus.downloaded;
    final progress = active[chapterId];
    if (progress != null) return progress > 0 ? DownloadStatus.downloading : DownloadStatus.queued;
    if (failed.contains(chapterId)) return DownloadStatus.failed;
    return DownloadStatus.none;
  }

  double progressOf(String chapterId) => active[chapterId] ?? 0;

  int downloadedCount(Book book) =>
      book.chapters.where((c) => completed.containsKey(c.id)).length;

  bool isBookDownloaded(Book book) =>
      book.chapters.isNotEmpty && downloadedCount(book) == book.chapters.length;

  bool isBookDownloading(Book book) => book.chapters.any((c) => active.containsKey(c.id));

  /// Overall progress of a book download, counting finished chapters.
  double bookProgress(Book book) {
    if (book.chapters.isEmpty) return 0;
    final sum = book.chapters.fold<double>(
      0,
      (total, c) => total + (completed.containsKey(c.id) ? 1 : (active[c.id] ?? 0)),
    );
    return sum / book.chapters.length;
  }

  int bytesFor(String bookId) =>
      completed.values.where((r) => r.bookId == bookId).fold(0, (sum, r) => sum + r.bytes);

  int get totalBytes => completed.values.fold(0, (sum, r) => sum + r.bytes);

  /// Ids of books with at least one downloaded chapter.
  Set<String> get bookIds => completed.values.map((r) => r.bookId).toSet();

  DownloadsState copyWith({
    Map<String, DownloadRecord>? completed,
    Map<String, double>? active,
    Set<String>? failed,
    DownloadNotice? notice,
  }) {
    return DownloadsState(
      completed: completed ?? this.completed,
      active: active ?? this.active,
      failed: failed ?? this.failed,
      notice: notice ?? this.notice,
    );
  }

  @override
  List<Object?> get props => [completed, active, failed, notice];
}
