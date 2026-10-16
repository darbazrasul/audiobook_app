import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/utils/duration_format.dart';
import '../../../../core/widgets/book_cover.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../downloads/presentation/widgets/download_buttons.dart';
import '../../../favorites/presentation/cubit/favorites_cubit.dart';
import '../../../player/presentation/bloc/player_bloc.dart';
import '../../../player/presentation/widgets/mini_player.dart';
import '../../../progress/presentation/cubit/progress_cubit.dart';
import '../../domain/entities/book.dart';
import '../../domain/entities/chapter.dart';
import '../bloc/catalog_bloc.dart';
import 'cubit/book_details_cubit.dart';

class BookDetailsPage extends StatelessWidget {
  const BookDetailsPage({super.key, required this.bookId});

  final String bookId;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<BookDetailsCubit>(param1: bookId)..load(),
      child: Scaffold(
        bottomNavigationBar: const MiniPlayer(),
        body: BlocBuilder<BookDetailsCubit, BookDetailsState>(
          builder: (context, state) {
            final book = state.book;
            if (book != null) return _BookDetailsView(book: book);
            return switch (state.status) {
              BookDetailsStatus.failure => _Bare(
                  child: MessageView.error(
                    message: state.failure?.message ?? 'This book couldn\'t be loaded.',
                    onAction: () => context.read<BookDetailsCubit>().load(),
                  ),
                ),
              _ => const _Bare(child: Center(child: CircularProgressIndicator())),
            };
          },
        ),
      ),
    );
  }
}

class _Bare extends StatelessWidget {
  const _Bare({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        const SliverAppBar(),
        SliverFillRemaining(hasScrollBody: false, child: child),
      ],
    );
  }
}

class _BookDetailsView extends StatelessWidget {
  const _BookDetailsView({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isFavorite = context.select((FavoritesCubit c) => c.state.contains(book.id));

    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          stretch: true,
          expandedHeight: 380,
          backgroundColor: theme.colorScheme.surface,
          actions: [
            IconButton(
              tooltip: isFavorite ? 'Remove from saved' : 'Save',
              onPressed: () {
                HapticFeedback.lightImpact();
                context.read<FavoritesCubit>().toggle(book.id);
              },
              icon: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                child: Icon(
                  isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                  key: ValueKey(isFavorite),
                  color: isFavorite ? theme.colorScheme.primary : null,
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
          flexibleSpace: FlexibleSpaceBar(
            stretchModes: const [StretchMode.zoomBackground],
            background: _CoverBackdrop(book: book),
          ),
        ),
        SliverToBoxAdapter(child: _Header(book: book)),
        SliverToBoxAdapter(child: _Actions(book: book)),
        SliverToBoxAdapter(child: _Description(text: book.description)),
        SliverToBoxAdapter(
          child: SectionHeader(
            'Chapters',
            trailing: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(
                book.totalSections > book.chapters.length
                    ? '${book.chapters.length} of ${book.totalSections} sections'
                    : '${book.chapters.length} sections',
                style: theme.textTheme.labelMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          ),
        ),
        SliverList.builder(
          itemCount: book.chapters.length,
          itemBuilder: (context, index) => _ChapterTile(book: book, chapter: book.chapters[index]),
        ),
        SliverToBoxAdapter(child: _Attribution(book: book)),
      ],
    );
  }
}

class _CoverBackdrop extends StatelessWidget {
  const _CoverBackdrop({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    return Stack(
      fit: StackFit.expand,
      children: [
        if (book.cover.isNotEmpty && !book.cover.startsWith('http'))
          ImageFiltered(
            imageFilter: ImageFilter.blur(sigmaX: 36, sigmaY: 36),
            child: Image.asset(book.cover, fit: BoxFit.cover, cacheWidth: 120),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [surface.withValues(alpha: 0.15), surface.withValues(alpha: 0.55), surface],
              stops: const [0, 0.6, 1],
            ),
          ),
        ),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(top: 56, bottom: 20),
            child: Center(child: BookCover(cover: book.cover, title: book.title, elevation: 6)),
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final category = context.select((CatalogBloc b) => b.state.categoryName(book.categoryId));

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 0),
      child: Column(
        children: [
          Text(book.title, textAlign: TextAlign.center, style: theme.textTheme.headlineMedium),
          const SizedBox(height: 6),
          Text(book.author, style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary)),
          const SizedBox(height: 2),
          Text(
            'Read by ${book.narrator}',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _MetaPill(icon: Icons.schedule_rounded, label: book.totalDuration.humanized),
              _MetaPill(icon: Icons.category_outlined, label: category),
              if (book.published.isNotEmpty) _MetaPill(icon: Icons.history_edu_rounded, label: book.published),
              _MetaPill(icon: Icons.translate_rounded, label: book.language),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(label, style: theme.textTheme.labelMedium),
        ],
      ),
    );
  }
}

class _Actions extends StatelessWidget {
  const _Actions({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isThisPlaying = context.select((PlayerBloc b) => b.state.book?.id == book.id && b.state.isPlaying);
    final progress = context.select((ProgressCubit c) => c.state[book.id]);

    final (String label, String? detail) = switch (progress) {
      _ when isThisPlaying => ('Pause', null),
      null => ('Play', book.chapters.isEmpty ? null : book.chapters.first.title),
      final p when p.isFinished => ('Listen again', 'Finished'),
      final p => (
          'Resume',
          '${book.chapters[p.chapterIndex.clamp(0, book.chapters.length - 1).toInt()].title}'
              ' · ${p.remainingIn(book).humanized} left',
        ),
    };

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  onPressed: book.chapters.isEmpty
                      ? null
                      : () {
                          final player = context.read<PlayerBloc>();
                          if (isThisPlaying) {
                            player.add(const PlayerPlayPauseToggled());
                          } else if (progress?.isFinished ?? false) {
                            player.add(PlayerBookOpened(book, chapterIndex: 0, position: Duration.zero));
                          } else {
                            player.add(PlayerBookOpened(book));
                          }
                        },
                  icon: Icon(isThisPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                  label: Text(label),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox.square(dimension: 52, child: BookDownloadButton(book: book)),
            ],
          ),
          if (detail != null) ...[
            const SizedBox(height: 10),
            Text(
              detail,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
          if (progress != null && !progress.isFinished) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(value: progress.fractionOf(book), minHeight: 4),
            ),
          ],
        ],
      ),
    );
  }
}

class _Description extends StatefulWidget {
  const _Description({required this.text});

  final String text;

  @override
  State<_Description> createState() => _DescriptionState();
}

class _DescriptionState extends State<_Description> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: GestureDetector(
        onTap: () => setState(() => _expanded = !_expanded),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.text,
                maxLines: _expanded ? null : 4,
                overflow: _expanded ? TextOverflow.visible : TextOverflow.ellipsis,
                style: theme.textTheme.bodyLarge?.copyWith(height: 1.5),
              ),
              const SizedBox(height: 4),
              Text(
                _expanded ? 'Show less' : 'Read more',
                style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.primary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChapterTile extends StatelessWidget {
  const _ChapterTile({required this.book, required this.chapter});

  final Book book;
  final Chapter chapter;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (isCurrent, isPlaying) = context.select(
      (PlayerBloc b) => (
        b.state.book?.id == book.id && b.state.chapterIndex == chapter.index,
        b.state.isPlaying,
      ),
    );
    final saved = context.select((ProgressCubit c) => c.state[book.id]);
    final listened = saved != null && (saved.isFinished || saved.chapterIndex > chapter.index);

    return ListTile(
      contentPadding: const EdgeInsets.only(left: 20, right: 8),
      onTap: () => context.read<PlayerBloc>().add(
            isCurrent ? const PlayerPlayPauseToggled() : PlayerBookOpened(book, chapterIndex: chapter.index),
          ),
      leading: SizedBox(
        width: 32,
        child: Center(
          child: isCurrent
              ? Icon(
                  isPlaying ? Icons.graphic_eq_rounded : Icons.pause_circle_outline_rounded,
                  color: theme.colorScheme.primary,
                )
              : Text(
                  '${chapter.index + 1}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontFamily: 'Literata',
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
        ),
      ),
      title: Text(
        chapter.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: theme.textTheme.bodyLarge?.copyWith(
          fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w500,
          color: isCurrent ? theme.colorScheme.primary : null,
        ),
      ),
      subtitle: Text(listened ? '${chapter.duration.humanized} · Played' : chapter.duration.humanized),
      trailing: ChapterDownloadButton(book: book, chapter: chapter),
    );
  }
}

class _Attribution extends StatelessWidget {
  const _Attribution({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.volunteer_activism_outlined, size: 20, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(width: 12),
            Expanded(
              child: SelectableText(
                'A public-domain LibriVox recording, hosted by the Internet Archive.\n${book.sourceUrl}',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
