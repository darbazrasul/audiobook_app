import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/app_routes.dart';
import '../../../../core/widgets/book_cover.dart';
import '../bloc/player_bloc.dart';
import 'play_pause_button.dart';

/// Persistent "now playing" bar shown above the navigation bar.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final hasBook = context.select((PlayerBloc b) => b.state.hasBook);
    return AnimatedSize(
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      alignment: Alignment.bottomCenter,
      child: hasBook ? const _MiniPlayerBar() : const SizedBox(width: double.infinity),
    );
  }
}

class _MiniPlayerBar extends StatelessWidget {
  const _MiniPlayerBar();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.select(
      (PlayerBloc b) => (book: b.state.book, chapter: b.state.chapter, isPlaying: b.state.isPlaying),
    );
    final book = state.book;
    if (book == null) return const SizedBox.shrink();

    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      child: InkWell(
        onTap: () => context.push(AppRoutes.player),
        child: SafeArea(
          top: false,
          // The navigation bar below handles the inset in the shell; on other
          // pages this bar is the bottom-most element.
          bottom: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const _MiniProgress(),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 4, 8),
                child: Row(
                  children: [
                    BookCover(cover: book.cover, title: book.title, width: 36, radius: 4, elevation: 0),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            book.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                          ),
                          Text(
                            state.chapter?.title ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Skip back',
                      onPressed: () => context.read<PlayerBloc>().add(const PlayerSkipBackRequested()),
                      icon: const Icon(Icons.replay_rounded),
                    ),
                    const PlayPauseButton(size: 44, filled: false),
                    if (!state.isPlaying)
                      IconButton(
                        tooltip: 'Close player',
                        onPressed: () => context.read<PlayerBloc>().add(const PlayerClosed()),
                        icon: const Icon(Icons.close_rounded),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniProgress extends StatelessWidget {
  const _MiniProgress();

  @override
  Widget build(BuildContext context) {
    final progress = context.select((PlayerBloc b) => b.state.chapterProgress);
    return LinearProgressIndicator(value: progress, minHeight: 2);
  }
}
