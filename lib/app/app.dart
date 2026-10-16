import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../core/config/app_config.dart';
import '../core/di/injection.dart';
import '../core/theme/app_theme.dart';
import '../features/catalog/presentation/bloc/catalog_bloc.dart';
import '../features/downloads/presentation/bloc/downloads_bloc.dart';
import '../features/favorites/presentation/cubit/favorites_cubit.dart';
import '../features/player/presentation/bloc/player_bloc.dart';
import '../features/progress/presentation/cubit/progress_cubit.dart';
import '../features/settings/domain/app_settings.dart';
import '../features/settings/presentation/cubit/settings_cubit.dart';
import 'router/app_router.dart';

class FolioApp extends StatefulWidget {
  const FolioApp({super.key});

  @override
  State<FolioApp> createState() => _FolioAppState();
}

class _FolioAppState extends State<FolioApp> {
  late final GoRouter _router = AppRouter.create();
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => sl<SettingsCubit>()),
        BlocProvider(create: (_) => sl<CatalogBloc>()..add(const CatalogStarted())),
        BlocProvider(create: (_) => sl<FavoritesCubit>()),
        BlocProvider(create: (_) => sl<ProgressCubit>()),
        BlocProvider(create: (_) => sl<DownloadsBloc>()..add(const DownloadsStarted())),
        BlocProvider(create: (_) => sl<PlayerBloc>(), lazy: false),
      ],
      child: BlocSelector<SettingsCubit, AppSettings, ThemeMode>(
        selector: (settings) => settings.themeMode,
        builder: (context, themeMode) => MaterialApp.router(
          title: AppConfig.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeMode,
          routerConfig: _router,
          scaffoldMessengerKey: _messengerKey,
          builder: (context, child) => _AppNotices(
            messengerKey: _messengerKey,
            child: child ?? const SizedBox.shrink(),
          ),
        ),
      ),
    );
  }
}

/// Turns one-shot notices from app-wide blocs into snackbars.
class _AppNotices extends StatelessWidget {
  const _AppNotices({required this.messengerKey, required this.child});

  final GlobalKey<ScaffoldMessengerState> messengerKey;
  final Widget child;

  void _show(String message) {
    messengerKey.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<PlayerBloc, PlayerState>(
          listenWhen: (a, b) => a.notice.id != b.notice.id,
          listener: (_, state) => _show(state.notice.message),
        ),
        BlocListener<DownloadsBloc, DownloadsState>(
          listenWhen: (a, b) => a.notice.id != b.notice.id,
          listener: (_, state) => _show(state.notice.message),
        ),
      ],
      child: child,
    );
  }
}
