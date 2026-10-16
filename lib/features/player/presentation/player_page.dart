import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/utils/duration_format.dart';
import '../../../core/widgets/book_cover.dart';
import '../../settings/presentation/cubit/settings_cubit.dart';
import 'bloc/player_bloc.dart';
import 'widgets/play_pause_button.dart';
import 'widgets/player_sheets.dart';
import 'widgets/seek_bar.dart';

/// Full-screen "now playing".
class PlayerPage extends StatelessWidget {
  const PlayerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final book = context.select((PlayerBloc b) => b.state.book);

    return BlocListener<PlayerBloc, PlayerState>(
      listenWhen: (previous, current) => previous.hasBook && !current.hasBook,
      listener: (context, _) => context.pop(),
      child: Scaffold(
        body: book == null
            ? const SizedBox.shrink()
            : Stack(
                fit: StackFit.expand,
                children: [
                  _Backdrop(cover: book.cover),
                  const SafeArea(child: _PlayerBody()),
                ],
              ),
      ),
    );
  }
}

class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.cover});

  final String cover;

  @override
  Widget build(BuildContext context) {
    final surface = Theme.of(context).colorScheme.surface;
    final isAsset = cover.isNotEmpty && !cover.startsWith('http');
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: surface),
        if (isAsset)
          Align(
            alignment: Alignment.topCenter,
            child: FractionallySizedBox(
              heightFactor: 0.7,
              widthFactor: 1,
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 48, sigmaY: 48),
                child: Image.asset(cover, fit: BoxFit.cover, cacheWidth: 120),
              ),
            ),
          ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [surface.withValues(alpha: 0.35), surface.withValues(alpha: 0.85), surface],
              stops: const [0, 0.45, 0.7],
            ),
          ),
        ),
      ],
    );
  }
}

class _PlayerBody extends StatelessWidget {
  const _PlayerBody();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.select(
      (PlayerBloc b) => (
        book: b.state.book,
        chapter: b.state.chapter,
        index: b.state.chapterIndex,
      ),
    );
    final book = state.book;
    if (book == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          _TopBar(title: book.title, onOpenBook: () => context.push(AppRoutes.book(book.id))),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 300),
                  child: BookCover(cover: book.cover, title: book.title, radius: 14, elevation: 8),
                ),
              ),
            ),
          ),
          Text(
            state.chapter?.title ?? '',
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.headlineSmall,
          ),
          const SizedBox(height: 6),
          Text(
            '${book.author} · Chapter ${state.index + 1} of ${book.chapters.length}',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          const SeekBar(),
          const SizedBox(height: 12),
          const _TransportControls(),
          const SizedBox(height: 20),
          const _BottomActions(),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.title, required this.onOpenBook});

  final String title;
  final VoidCallback onOpenBook;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        IconButton(
          tooltip: 'Close',
          onPressed: () => context.pop(),
          icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 30),
        ),
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: onOpenBook,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                children: [
                  Text(
                    'NOW PLAYING',
                    style: theme.textTheme.labelSmall?.copyWith(
                      letterSpacing: 1.6,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Chapters',
          onPressed: () => PlayerSheets.chapters(context),
          icon: const Icon(Icons.format_list_bulleted_rounded),
        ),
      ],
    );
  }
}

class _TransportControls extends StatelessWidget {
  const _TransportControls();

  @override
  Widget build(BuildContext context) {
    final (hasNext, hasPrevious) = context.select((PlayerBloc b) => (b.state.hasNext, b.state.hasPrevious));
    final settings = context.select(
      (SettingsCubit c) => (back: c.state.skipBackSeconds, forward: c.state.skipForwardSeconds),
    );
    final bloc = context.read<PlayerBloc>();

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        IconButton(
          tooltip: hasPrevious ? 'Previous chapter' : 'Restart chapter',
          iconSize: 32,
          onPressed: () => bloc.add(const PlayerPreviousChapterRequested()),
          icon: const Icon(Icons.skip_previous_rounded),
        ),
        IconButton(
          tooltip: 'Back ${settings.back} seconds',
          iconSize: 36,
          onPressed: () => bloc.add(const PlayerSkipBackRequested()),
          icon: _SkipIcon(seconds: settings.back, forward: false),
        ),
        const PlayPauseButton(),
        IconButton(
          tooltip: 'Forward ${settings.forward} seconds',
          iconSize: 36,
          onPressed: () => bloc.add(const PlayerSkipForwardRequested()),
          icon: _SkipIcon(seconds: settings.forward, forward: true),
        ),
        IconButton(
          tooltip: 'Next chapter',
          iconSize: 32,
          onPressed: hasNext ? () => bloc.add(const PlayerNextChapterRequested()) : null,
          icon: const Icon(Icons.skip_next_rounded),
        ),
      ],
    );
  }
}

/// A circular arrow with the skip interval written inside it.
class _SkipIcon extends StatelessWidget {
  const _SkipIcon({required this.seconds, required this.forward});

  final int seconds;
  final bool forward;

  @override
  Widget build(BuildContext context) {
    final iconTheme = IconTheme.of(context);
    final size = iconTheme.size ?? 36;
    Widget arrow = Icon(Icons.replay_rounded, size: size);
    if (forward) {
      arrow = Transform.flip(flipX: true, child: arrow);
    }
    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          arrow,
          Padding(
            padding: EdgeInsets.only(top: size * 0.08),
            child: Text(
              '$seconds',
              style: TextStyle(
                fontSize: size * 0.27,
                fontWeight: FontWeight.w800,
                color: iconTheme.color,
                height: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BottomActions extends StatelessWidget {
  const _BottomActions();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (speed, timer, remaining) = context.select(
      (PlayerBloc b) => (b.state.speed, b.state.sleepTimer, b.state.remainingAtSpeed),
    );

    final timerLabel = switch (timer.mode) {
      SleepTimerMode.off => 'Sleep',
      SleepTimerMode.countdown => timer.remaining.clock,
      SleepTimerMode.endOfChapter => 'End of ch.',
    };

    return Row(
      children: [
        Expanded(
          child: _PillButton(
            icon: Icons.speed_rounded,
            label: '${speed.toStringAsFixed(speed == speed.roundToDouble() ? 1 : 2)}×',
            onTap: () => PlayerSheets.speed(context),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _PillButton(
            icon: timer.isActive ? Icons.bedtime_rounded : Icons.bedtime_outlined,
            label: timerLabel,
            highlighted: timer.isActive,
            onTap: () => PlayerSheets.sleepTimer(context),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Tooltip(
            message: 'Time left in this chapter at the current speed',
            child: Container(
              height: 44,
              alignment: Alignment.center,
              child: Text(
                '${remaining.humanized} left',
                style: theme.textTheme.labelLarge?.copyWith(color: theme.colorScheme.onSurfaceVariant),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PillButton extends StatelessWidget {
  const _PillButton({
    required this.icon,
    required this.label,
    required this.onTap,
    this.highlighted = false,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: highlighted ? scheme.primaryContainer : scheme.surfaceContainerHigh,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 44,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 18, color: highlighted ? scheme.onPrimaryContainer : scheme.onSurfaceVariant),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: highlighted ? scheme.onPrimaryContainer : scheme.onSurface,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
