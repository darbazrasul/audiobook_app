import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/widgets/state_views.dart';
import '../../domain/entities/category.dart';
import '../bloc/catalog_bloc.dart';
import '../widgets/book_tiles.dart';
import 'bloc/search_bloc.dart';

class SearchPage extends StatelessWidget {
  const SearchPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<SearchBloc>(),
      child: const _SearchView(),
    );
  }
}

class _SearchView extends StatefulWidget {
  const _SearchView();

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    context.read<SearchBloc>().add(const SearchQueryChanged(''));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories = context.select((CatalogBloc b) => b.state.categories);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Text('Search', style: theme.textTheme.headlineMedium),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SearchBar(
                controller: _controller,
                focusNode: _focusNode,
                hintText: 'Titles, authors or narrators',
                elevation: const WidgetStatePropertyAll(0),
                backgroundColor: WidgetStatePropertyAll(theme.colorScheme.surfaceContainerHigh),
                leading: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Icon(Icons.search_rounded),
                ),
                trailing: [
                  ValueListenableBuilder<TextEditingValue>(
                    valueListenable: _controller,
                    builder: (context, value, _) => value.text.isEmpty
                        ? const SizedBox.shrink()
                        : IconButton(
                            tooltip: 'Clear',
                            onPressed: _clear,
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ],
                textInputAction: TextInputAction.search,
                onChanged: (query) => context.read<SearchBloc>().add(SearchQueryChanged(query)),
                onSubmitted: (_) => _focusNode.unfocus(),
              ),
            ),
            const SizedBox(height: 12),
            _CategoryFilter(categories: categories),
            const SizedBox(height: 8),
            Expanded(child: _Results(categories: categories)),
          ],
        ),
      ),
    );
  }
}

class _CategoryFilter extends StatelessWidget {
  const _CategoryFilter({required this.categories});

  final List<BookCategory> categories;

  @override
  Widget build(BuildContext context) {
    final selected = context.select((SearchBloc b) => b.state.categoryId);
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: categories.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final category = categories[index];
          return FilterChip(
            label: Text(category.name),
            selected: selected == category.id,
            onSelected: (_) => context.read<SearchBloc>().add(SearchCategoryChanged(category.id)),
          );
        },
      ),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({required this.categories});

  final List<BookCategory> categories;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SearchBloc, SearchState>(
      builder: (context, state) {
        final child = switch (state.status) {
          SearchStatus.idle => _BrowseGrid(categories: categories),
          SearchStatus.loading when state.results.isEmpty => const Center(child: CircularProgressIndicator()),
          SearchStatus.loading || SearchStatus.success => _ResultList(state: state),
          SearchStatus.empty => const MessageView(
              icon: Icons.search_off_rounded,
              title: 'No matches',
              message: 'Try a different title, author or narrator.',
            ),
          SearchStatus.failure => MessageView.error(
              message: state.failure?.message ?? 'Search failed.',
              onAction: () => context.read<SearchBloc>().add(SearchQueryChanged(state.query)),
            ),
        };
        return AnimatedSwitcher(duration: const Duration(milliseconds: 180), child: child);
      },
    );
  }
}

class _ResultList extends StatelessWidget {
  const _ResultList({required this.state});

  final SearchState state;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SizedBox(
          height: 2,
          child: state.status == SearchStatus.loading ? const LinearProgressIndicator() : null,
        ),
        Expanded(
          child: ListView.builder(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.only(bottom: 24),
            itemCount: state.results.length,
            itemBuilder: (context, index) => BookListTile(book: state.results[index]),
          ),
        ),
      ],
    );
  }
}

class _BrowseGrid extends StatelessWidget {
  const _BrowseGrid({required this.categories});

  final List<BookCategory> categories;

  static const List<IconData> _icons = [
    Icons.auto_stories_rounded,
    Icons.sailing_rounded,
    Icons.rocket_launch_rounded,
    Icons.search_rounded,
    Icons.toys_rounded,
    Icons.self_improvement_rounded,
    Icons.dark_mode_rounded,
    Icons.favorite_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = [
      (theme.colorScheme.primaryContainer, theme.colorScheme.onPrimaryContainer),
      (theme.colorScheme.secondaryContainer, theme.colorScheme.onSecondaryContainer),
      (theme.colorScheme.tertiaryContainer, theme.colorScheme.onTertiaryContainer),
    ];

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent: 220,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.6,
      ),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final category = categories[index];
        final (background, foreground) = palette[index % palette.length];
        return Material(
          color: background,
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.read<SearchBloc>().add(SearchCategoryChanged(category.id)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Icon(_icons[index % _icons.length], color: foreground),
                  Text(
                    category.name,
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: foreground,
                      fontFamily: 'Literata',
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
