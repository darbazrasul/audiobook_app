part of 'downloads_bloc.dart';

sealed class DownloadsEvent extends Equatable {
  const DownloadsEvent();

  @override
  List<Object?> get props => [];
}

/// Starts mirroring the on-disk download records.
final class DownloadsStarted extends DownloadsEvent {
  const DownloadsStarted();
}

final class DownloadChapterRequested extends DownloadsEvent {
  const DownloadChapterRequested(this.book, this.chapter);

  final Book book;
  final Chapter chapter;

  @override
  List<Object?> get props => [book.id, chapter.id];
}

final class DownloadBookRequested extends DownloadsEvent {
  const DownloadBookRequested(this.book);

  final Book book;

  @override
  List<Object?> get props => [book.id];
}

final class DownloadCancelled extends DownloadsEvent {
  const DownloadCancelled(this.chapterId);

  final String chapterId;

  @override
  List<Object?> get props => [chapterId];
}

final class DownloadBookCancelled extends DownloadsEvent {
  const DownloadBookCancelled(this.book);

  final Book book;

  @override
  List<Object?> get props => [book.id];
}

final class DownloadDeleted extends DownloadsEvent {
  const DownloadDeleted(this.chapterId);

  final String chapterId;

  @override
  List<Object?> get props => [chapterId];
}

final class DownloadBookDeleted extends DownloadsEvent {
  const DownloadBookDeleted(this.bookId);

  final String bookId;

  @override
  List<Object?> get props => [bookId];
}

final class DownloadsCleared extends DownloadsEvent {
  const DownloadsCleared();
}

final class _DownloadProgressed extends DownloadsEvent {
  const _DownloadProgressed(this.chapterId, this.progress);

  final String chapterId;
  final double progress;

  @override
  List<Object?> get props => [chapterId, progress];
}
