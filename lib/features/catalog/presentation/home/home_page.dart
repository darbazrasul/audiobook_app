import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/utils/duration_format.dart';
import '../../../../core/widgets/book_cover.dart';
import '../../../../core/widgets/state_views.dart';
import '../../../player/presentation/bloc/player_bloc.dart';
import '../../../progress/domain/listening_progress.dart';
import '../../../progress/presentation/cubit/progress_cubit.dart';
import '../../domain/entities/book.dart';
import '../bloc/catalog_bloc.dart';
import '../widgets/book_tiles.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<CatalogBloc, CatalogState>(
        buildWhen: (a, b) => a.status != b.status,
        builder: (context, state) => switch (state.status) {
          CatalogStatus.initial || CatalogStatus.loading => const _HomeSkeleton(),
          CatalogStatus.failure => MessageView.error(
              message: state.failure?.message ?? 'Couldn\'t load the library.',
              onAction: () => context.read<CatalogBloc>().add(const CatalogRefreshed()),
            ),
          CatalogStatus.success => const _HomeContent(),
        },
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent();

  Future<void> _refresh(BuildContext context) {
    final bloc = context.read<CatalogBloc>()..add(const CatalogRefreshed());
    return bloc.stream.firstWhere((s) => !s.isRefreshing);
  }

  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<CatalogBloc>().state;

    return RefreshIndicator(
      onRefresh: () => _refresh(context),
      child: CustomScrollView(
        slivers: [
          const SliverToBoxAdapter(child: _Greeting()),
          const SliverToBoxAdapter(child: _ContinueListening()),
          if (catalog.featured.isNotEmpty) ...[
            const SliverToBoxAdapter(child: SectionHeader('Featured')),
            SliverToBoxAdapter(child: _FeaturedCarousel(books: catalog.featured)),
          ],
          const SliverToBoxAdapter(child: SectionHeader('Browse')),
          SliverToBoxAdapter(child: _CategoryChips(state: catalog)),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            sliver: SliverGrid.builder(
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 190,
                mainAxisSpacing: 12,
                crossAxisSpacing: 8,
                childAspectRatio: 0.5,
              ),
              itemCount: catalog.visibleBooks.length,
              itemBuilder: (context, index) => BookGridTile(book: catalog.visibleBooks[index]),
            ),
          ),
        ],
      ),
    );
  }
}

class _Greeting extends StatelessWidget {
  const _Greeting();

  String get _salutation {
    final hour = DateTime.now().hour;
    if (hour < 5) return 'Up late';
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _salutation.toUpperCase(),
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.primary,
                letterSpacing: 1.6,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(AppConfig.appName, style: theme.textTheme.displaySmall),
            const SizedBox(height: 4),
            Text(
              'Classic audiobooks, read aloud by volunteers.',
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContinueListening extends StatelessWidget {
  const _ContinueListening();

  @override
  Widget build(BuildContext context) {
    final catalog = context.select((CatalogBloc b) => b.state.books);
    final progress = context.watch<ProgressCubit>().inProgress;

    final items = <(Book, ListeningProgress)>[
      for (final p in progress)
        if (catalog.where((b) => b.id == p.bookId).firstOrNull case final book? when book.chapters.isNotEmpty)
          (book, p),
    ];
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader('Continue listening'),
        SizedBox(
          height: 128,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final (book, p) = items[index];
              return _ContinueCard(book: book, progress: p);
            },
          ),
        ),
      ],
    );
  }
}

class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.book, required this.progress});

  final Book book;
  final ListeningProgress progress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chapter = book.chapters[progress.chapterIndex.clamp(0, book.chapters.length - 1).toInt()];
    final isCurrent = context.select((PlayerBloc b) => b.state.book?.id == book.id && b.state.isPlaying);

    return SizedBox(
      width: 300,
      child: Material(
        color: theme.colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(AppRoutes.book(book.id)),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                BookCover(cover: book.cover, title: book.title, width: 68, radius: 6, elevation: 1),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        chapter.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(value: progress.fractionOf(book), minHeight: 4),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${progress.remainingIn(book).humanized} left',
                        style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  tooltip: isCurrent ? 'Pause' : 'Resume',
                  onPressed: () => context.read<PlayerBloc>().add(
                        isCurrent ? const PlayerPlayPauseToggled() : PlayerBookOpened(book),
                      ),
                  icon: Icon(isCurrent ? Icons.pause_rounded : Icons.play_arrow_rounded),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FeaturedCarousel extends StatelessWidget {
  const _FeaturedCarousel({required this.books});

  final List<Book> books;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 210,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: books.length,
        separatorBuilder: (_, _) => const SizedBox(width: 14),
        itemBuilder: (context, index) => _FeaturedCard(book: books[index]),
      ),
    );
  }
}

class _FeaturedCard extends StatelessWidget {
  const _FeaturedCard({required this.book});

  final Book book;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return SizedBox(
      width: 320,
      child: Material(
        color: scheme.secondaryContainer,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => context.push(AppRoutes.book(book.id)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BookCover(cover: book.cover, title: book.title, width: 118, radius: 8, elevation: 3),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        book.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontFamily: 'Literata',
                          fontWeight: FontWeight.w700,
                          color: scheme.onSecondaryContainer,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        book.author,
                        style: theme.textTheme.bodySmall?.copyWith(color: scheme.onSecondaryContainer),
                      ),
                      const SizedBox(height: 8),
                      Expanded(
                        child: Text(
                          book.description,
                          overflow: TextOverflow.fade,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: scheme.onSecondaryContainer.withValues(alpha: 0.8),
                            height: 1.35,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: () => context.read<PlayerBloc>().add(PlayerBookOpened(book)),
                        icon: const Icon(Icons.play_arrow_rounded, size: 20),
                        label: const Text('Listen'),
                        style: FilledButton.styleFrom(
                          visualDensity: VisualDensity.compact,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryChips extends StatelessWidget {
  const _CategoryChips({required this.state});

  final CatalogState state;

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CatalogBloc>();
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          ChoiceChip(
            label: const Text('All'),
            selected: state.selectedCategoryId == null,
            onSelected: (_) => bloc.add(const CatalogCategorySelected(null)),
          ),
          for (final category in state.categories)
            if (state.books.any((b) => b.categoryId == category.id))
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: ChoiceChip(
                  label: Text(category.name),
                  selected: state.selectedCategoryId == category.id,
                  onSelected: (_) => bloc.add(CatalogCategorySelected(category.id)),
                ),
              ),
        ],
      ),
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  const _HomeSkeleton();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        physics: const NeverScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        children: [
          const SkeletonBox(width: 120, height: 14),
          const SizedBox(height: 12),
          const SkeletonBox(width: 180, height: 36),
          const SizedBox(height: 32),
          const SkeletonBox(width: 140, height: 22),
          const SizedBox(height: 16),
          const SkeletonBox(height: 190, radius: 20),
          const SizedBox(height: 32),
          const SkeletonBox(width: 100, height: 22),
          const SizedBox(height: 16),
          Row(
            children: [
              for (var i = 0; i < 3; i++) ...[
                if (i > 0) const SizedBox(width: 12),
                const Expanded(child: AspectRatio(aspectRatio: 2 / 3, child: SkeletonBox())),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
