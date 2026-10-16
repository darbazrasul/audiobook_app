import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../catalog/domain/entities/book.dart';
import '../../../catalog/domain/entities/chapter.dart';
import '../bloc/downloads_bloc.dart';

/// Per-chapter download control: download → progress (tap to cancel) →
/// downloaded (tap to remove) → retry on failure.
class ChapterDownloadButton extends StatelessWidget {
  const ChapterDownloadButton({super.key, required this.book, required this.chapter});

  final Book book;
  final Chapter chapter;

  @override
  Widget build(BuildContext context) {
    final (status, progress) = context.select(
      (DownloadsBloc b) => (b.state.statusOf(chapter.id), b.state.progressOf(chapter.id)),
    );
    final bloc = context.read<DownloadsBloc>();
    final scheme = Theme.of(context).colorScheme;

    return switch (status) {
      DownloadStatus.none => IconButton(
          tooltip: 'Download chapter',
          onPressed: () => bloc.add(DownloadChapterRequested(book, chapter)),
          icon: const Icon(Icons.download_for_offline_outlined),
        ),
      DownloadStatus.queued || DownloadStatus.downloading => IconButton(
          tooltip: 'Cancel download',
          onPressed: () => bloc.add(DownloadCancelled(chapter.id)),
          icon: _ProgressRing(progress: status == DownloadStatus.queued ? null : progress),
        ),
      DownloadStatus.downloaded => IconButton(
          tooltip: 'Remove download',
          onPressed: () async {
            final confirmed = await confirmRemoveDownload(context, chapter.title);
            if (confirmed) bloc.add(DownloadDeleted(chapter.id));
          },
          icon: Icon(Icons.download_done_rounded, color: scheme.primary),
        ),
      DownloadStatus.failed => IconButton(
          tooltip: 'Retry download',
          onPressed: () => bloc.add(DownloadChapterRequested(book, chapter)),
          icon: Icon(Icons.error_outline_rounded, color: scheme.error),
        ),
    };
  }
}

/// Whole-book download control, shown next to the play button.
class BookDownloadButton extends StatelessWidget {
  const BookDownloadButton({super.key, required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final (downloaded, downloading, progress) = context.select(
      (DownloadsBloc b) => (
        b.state.isBookDownloaded(book),
        b.state.isBookDownloading(book),
        b.state.bookProgress(book),
      ),
    );
    final bloc = context.read<DownloadsBloc>();

    if (downloading) {
      return IconButton.outlined(
        tooltip: 'Cancel download',
        onPressed: () => bloc.add(DownloadBookCancelled(book)),
        icon: _ProgressRing(progress: progress),
      );
    }
    if (downloaded) {
      return IconButton.outlined(
        tooltip: 'Remove downloads',
        onPressed: () async {
          final confirmed = await confirmRemoveDownload(context, book.title);
          if (confirmed) bloc.add(DownloadBookDeleted(book.id));
        },
        icon: Icon(Icons.download_done_rounded, color: Theme.of(context).colorScheme.primary),
      );
    }
    return IconButton.outlined(
      tooltip: 'Download for offline listening',
      onPressed: () => bloc.add(DownloadBookRequested(book)),
      icon: const Icon(Icons.download_rounded),
    );
  }
}

Future<bool> confirmRemoveDownload(BuildContext context, String name) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Remove download?'),
      content: Text('"$name" will be deleted from this device. You can still stream it.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')),
        FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Remove')),
      ],
    ),
  );
  return result ?? false;
}

class _ProgressRing extends StatelessWidget {
  const _ProgressRing({required this.progress});

  /// Null shows an indeterminate ring (queued).
  final double? progress;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 24,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CircularProgressIndicator(
            value: progress == null || progress == 0 ? null : progress,
            strokeWidth: 2.5,
          ),
          const Icon(Icons.stop_rounded, size: 14),
        ],
      ),
    );
  }
}
