import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/config/app_config.dart';
import '../../../core/utils/duration_format.dart';
import '../../catalog/presentation/bloc/catalog_bloc.dart';
import '../../downloads/presentation/bloc/downloads_bloc.dart';
import '../../progress/presentation/cubit/progress_cubit.dart';
import '../domain/app_settings.dart';
import 'cubit/settings_cubit.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsCubit>().state;
    final cubit = context.read<SettingsCubit>();
    final downloadedBytes = context.select((DownloadsBloc b) => b.state.totalBytes);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings'), centerTitle: false),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          const _Section('Appearance'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.brightness_auto_rounded), label: Text('System')),
                ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode_rounded), label: Text('Light')),
                ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode_rounded), label: Text('Dark')),
              ],
              selected: {settings.themeMode},
              onSelectionChanged: (selection) => cubit.setThemeMode(selection.first),
            ),
          ),
          const _Section('Playback'),
          _ChoiceRow<double>(
            title: 'Default speed',
            subtitle: 'Used when you start a new book',
            options: AppSettings.speedOptions,
            selected: settings.playbackSpeed,
            label: (speed) => '${_trimSpeed(speed)}×',
            onSelected: cubit.setPlaybackSpeed,
          ),
          _ChoiceRow<int>(
            title: 'Skip forward',
            options: AppSettings.skipOptions,
            selected: settings.skipForwardSeconds,
            label: (s) => '${s}s',
            onSelected: cubit.setSkipForward,
          ),
          _ChoiceRow<int>(
            title: 'Skip back',
            options: AppSettings.skipOptions,
            selected: settings.skipBackSeconds,
            label: (s) => '${s}s',
            onSelected: cubit.setSkipBack,
          ),
          const _Section('Storage'),
          ListTile(
            leading: const Icon(Icons.download_for_offline_outlined),
            title: const Text('Downloaded audio'),
            subtitle: Text(downloadedBytes == 0 ? 'Nothing downloaded' : downloadedBytes.bytesLabel),
            trailing: downloadedBytes == 0
                ? null
                : TextButton(
                    onPressed: () => _confirm(
                      context,
                      title: 'Delete all downloads?',
                      body: 'Every downloaded chapter will be removed from this device.',
                      action: 'Delete',
                      onConfirm: () => context.read<DownloadsBloc>().add(const DownloadsCleared()),
                    ),
                    child: const Text('Delete all'),
                  ),
          ),
          ListTile(
            leading: const Icon(Icons.history_rounded),
            title: const Text('Listening history'),
            subtitle: const Text('Progress and finished books'),
            trailing: TextButton(
              onPressed: () => _confirm(
                context,
                title: 'Clear listening history?',
                body: 'Saved positions for every book will be forgotten.',
                action: 'Clear',
                onConfirm: () => context.read<ProgressCubit>().clearAll(),
              ),
              child: const Text('Clear'),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.cached_rounded),
            title: const Text('Refresh catalog'),
            subtitle: const Text('Drop the offline copy and reload'),
            onTap: () {
              context.read<CatalogBloc>().add(const CatalogCacheCleared());
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Catalog refreshed')),
              );
            },
          ),
          const _Section('About'),
          const ListTile(
            leading: Icon(Icons.auto_stories_outlined),
            title: Text(AppConfig.appName),
            subtitle: Text(
              'Recordings are public-domain audiobooks from LibriVox, read by volunteers '
              'and hosted by the Internet Archive.',
            ),
          ),
        ],
      ),
    );
  }

  static String _trimSpeed(double speed) =>
      speed == speed.roundToDouble() ? speed.toStringAsFixed(1) : '$speed';

  Future<void> _confirm(
    BuildContext context, {
    required String title,
    required String body,
    required String action,
    required VoidCallback onConfirm,
  }) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: Text(action)),
        ],
      ),
    );
    if (confirmed ?? false) onConfirm();
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
      child: Text(
        title.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.primary,
          letterSpacing: 1.4,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ChoiceRow<T> extends StatelessWidget {
  const _ChoiceRow({
    required this.title,
    required this.options,
    required this.selected,
    required this.label,
    required this.onSelected,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final List<T> options;
  final T selected;
  final String Function(T value) label;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: theme.textTheme.titleMedium),
          if (subtitle != null)
            Text(
              subtitle!,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final option in options)
                ChoiceChip(
                  label: Text(label(option)),
                  selected: option == selected,
                  onSelected: (_) => onSelected(option),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
