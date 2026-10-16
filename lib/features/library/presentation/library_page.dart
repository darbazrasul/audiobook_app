import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/utils/duration_format.dart';
import '../../../core/widgets/state_views.dart';
import '../../catalog/domain/entities/book.dart';
import '../../catalog/presentation/bloc/catalog_bloc.dart';
import '../../catalog/presentation/widgets/book_tiles.dart';
import '../../downloads/presentation/bloc/downloads_bloc.dart';
import '../../downloads/presentation/widgets/download_buttons.dart';
import '../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../progress/presentation/cubit/progress_cubit.dart';

class LibraryPage extends StatelessWidget {
  const LibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Library'),
          centerTitle: false,
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Listening'),
              Tab(text: 'Saved'),
              Tab(text: 'Downloads'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [_ListeningTab(), _SavedTab(), _DownloadsTab()],
        ),
      ),
    );
  }
}

class _ListeningTab extends StatelessWidget {
  const _ListeningTab();

  @override
  Widget build(BuildContext context) {
    final books = context.select((CatalogBloc b) => b.state.books);
    final progress = context.watch<ProgressCubit>().state;

    final entries = [
      for (final book in books)
        if (progress[book.id] case final p?) (book, p),
    ]..sort((a, b) {
        // Unfinished first, then most recently played.
        if (a.$2.isFinished != b.$2.isFinished) return a.$2.isFinished ? 1 : -1;
        return b.$2.updatedAt.compareTo(a.$2.updatedAt);
      });

    if (entries.isEmpty) {
      return const MessageView(
        icon: Icons.headphones_rounded,
        title: 'Nothing playing yet',
        message: 'Books you start will show up here so you can pick up where you left off.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: entries.length,
      itemBuilder: (context, index) {
        final (book, p) = entries[index];
        return BookListTile(
          book: book,
          progress: p.isFinished ? null : p.fractionOf(book),
          subtitle: p.isFinished ? 'Finished' : '${p.remainingIn(book).humanized} left',
          trailing: PopupMenuButton<String>(
            tooltip: 'More',
            onSelected: (_) => context.read<ProgressCubit>().reset(book.id),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'reset', child: Text('Remove from history')),
            ],
          ),
        );
      },
    );
  }
}

class _SavedTab extends StatelessWidget {
  const _SavedTab();

  @override
  Widget build(BuildContext context) {
    final books = context.select((CatalogBloc b) => b.state.books);
    final saved = context.watch<FavoritesCubit>().state;
    final items = books.where((b) => saved.contains(b.id)).toList();

    if (items.isEmpty) {
      return const MessageView(
        icon: Icons.favorite_border_rounded,
        title: 'No saved books',
        message: 'Tap the heart on any book to keep it here.',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final book = items[index];
        return BookListTile(
          book: book,
          trailing: IconButton(
            tooltip: 'Remove from saved',
            onPressed: () => context.read<FavoritesCubit>().toggle(book.id),
            icon: Icon(Icons.favorite_rounded, color: Theme.of(context).colorScheme.primary),
          ),
        );
      },
    );
  }
}

class _DownloadsTab extends StatelessWidget {
  const _DownloadsTab();

  @override
  Widget build(BuildContext context) {
    final books = context.select((CatalogBloc b) => b.state.books);
    final downloads = context.watch<DownloadsBloc>().state;
    final items = books
        .where((b) => downloads.bookIds.contains(b.id) || downloads.isBookDownloading(b))
        .toList();

    if (items.isEmpty) {
      return const MessageView(
        icon: Icons.download_for_offline_outlined,
        title: 'No downloads',
        message: 'Download a book or a single chapter to listen without a connection.',
      );
    }

    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 8),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
          child: Text(
            '${downloads.totalBytes.bytesLabel} on this device',
            style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
        for (final book in items) _DownloadedBookTile(book: book, state: downloads),
      ],
    );
  }
}

class _DownloadedBookTile extends StatelessWidget {
  const _DownloadedBookTile({required this.book, required this.state});

  final Book book;
  final DownloadsState state;

  @override
  Widget build(BuildContext context) {
    final count = state.downloadedCount(book);
    final downloading = state.isBookDownloading(book);
    final subtitle = downloading
        ? 'Downloading… ${(state.bookProgress(book) * 100).round()}%'
        : '$count of ${book.chapters.length} chapters · ${state.bytesFor(book.id).bytesLabel}';

    return BookListTile(
      book: book,
      subtitle: subtitle,
      progress: downloading ? state.bookProgress(book) : null,
      trailing: downloading
          ? IconButton(
              tooltip: 'Cancel',
              onPressed: () => context.read<DownloadsBloc>().add(DownloadBookCancelled(book)),
              icon: const Icon(Icons.close_rounded),
            )
          : IconButton(
              tooltip: 'Remove downloads',
              onPressed: () async {
                final bloc = context.read<DownloadsBloc>();
                if (await confirmRemoveDownload(context, book.title)) {
                  bloc.add(DownloadBookDeleted(book.id));
                }
              },
              icon: const Icon(Icons.delete_outline_rounded),
            ),
    );
  }
}
