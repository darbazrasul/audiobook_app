import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/duration_format.dart';
import '../../../settings/domain/app_settings.dart';
import '../bloc/player_bloc.dart';

/// Bottom sheets opened from the player page. Each sheet reuses the
/// caller's [PlayerBloc] so it reflects live state.
abstract final class PlayerSheets {
  static Future<void> speed(BuildContext context) => _show(context, const _SpeedSheet());

  static Future<void> sleepTimer(BuildContext context) => _show(context, const _SleepTimerSheet());

  static Future<void> chapters(BuildContext context) => _show(context, const _ChaptersSheet(), scrollable: true);

  static Future<void> _show(BuildContext context, Widget child, {bool scrollable = false}) {
    final bloc = context.read<PlayerBloc>();
    return showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: scrollable,
      builder: (_) => BlocProvider.value(value: bloc, child: child),
    );
  }
}

class _SheetTitle extends StatelessWidget {
  const _SheetTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
      child: Text(title, style: Theme.of(context).textTheme.titleLarge),
    );
  }
}

class _SpeedSheet extends StatelessWidget {
  const _SpeedSheet();

  @override
  Widget build(BuildContext context) {
    final speed = context.select((PlayerBloc b) => b.state.speed);
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SheetTitle('Playback speed'),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text(
              '${speed.toStringAsFixed(2)}×',
              style: Theme.of(context).textTheme.displaySmall,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Slider(
              value: speed.clamp(0.5, 3.0).toDouble(),
              min: 0.5,
              max: 3.0,
              divisions: 50,
              label: '${speed.toStringAsFixed(2)}×',
              onChanged: (value) => context.read<PlayerBloc>().add(
                    PlayerSpeedChanged(double.parse(value.toStringAsFixed(2))),
                  ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final option in AppSettings.speedOptions)
                  ChoiceChip(
                    label: Text('$option×'),
                    selected: (speed - option).abs() < 0.01,
                    onSelected: (_) => context.read<PlayerBloc>().add(PlayerSpeedChanged(option)),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SleepTimerSheet extends StatelessWidget {
  const _SleepTimerSheet();

  static const List<int> _minutes = [5, 10, 15, 30, 45, 60];

  @override
  Widget build(BuildContext context) {
    final timer = context.select((PlayerBloc b) => b.state.sleepTimer);
    final bloc = context.read<PlayerBloc>();

    void set(PlayerSleepTimerSet event) {
      bloc.add(event);
      Navigator.pop(context);
    }

    return SafeArea(
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _SheetTitle('Sleep timer'),
            if (timer.mode == SleepTimerMode.countdown)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                child: Text('${timer.remaining.clock} remaining'),
              ),
            for (final minutes in _minutes)
              ListTile(
                leading: const Icon(Icons.timer_outlined),
                title: Text('$minutes minutes'),
                onTap: () => set(PlayerSleepTimerSet.after(Duration(minutes: minutes))),
              ),
            ListTile(
              leading: const Icon(Icons.bookmark_outline_rounded),
              title: const Text('End of chapter'),
              trailing: timer.mode == SleepTimerMode.endOfChapter ? const Icon(Icons.check_rounded) : null,
              onTap: () => set(const PlayerSleepTimerSet.endOfChapter()),
            ),
            if (timer.isActive)
              ListTile(
                leading: const Icon(Icons.timer_off_outlined),
                title: const Text('Turn off timer'),
                onTap: () => set(const PlayerSleepTimerSet.off()),
              ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }
}

class _ChaptersSheet extends StatelessWidget {
  const _ChaptersSheet();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = context.select(
      (PlayerBloc b) => (book: b.state.book, index: b.state.chapterIndex, playing: b.state.isPlaying),
    );
    final book = state.book;
    if (book == null) return const SizedBox.shrink();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.6,
      minChildSize: 0.3,
      maxChildSize: 0.95,
      builder: (context, scrollController) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _SheetTitle('Chapters'),
          Expanded(
            child: ListView.builder(
              controller: scrollController,
              itemCount: book.chapters.length,
              itemBuilder: (context, index) {
                final chapter = book.chapters[index];
                final isCurrent = index == state.index;
                return ListTile(
                  selected: isCurrent,
                  leading: SizedBox(
                    width: 28,
                    child: Center(
                      child: isCurrent
                          ? Icon(state.playing ? Icons.graphic_eq_rounded : Icons.pause_rounded)
                          : Text('${index + 1}', style: theme.textTheme.titleSmall),
                    ),
                  ),
                  title: Text(chapter.title, maxLines: 2, overflow: TextOverflow.ellipsis),
                  trailing: Text(chapter.duration.clock, style: theme.textTheme.labelMedium),
                  onTap: () {
                    context.read<PlayerBloc>().add(PlayerChapterSelected(index));
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
