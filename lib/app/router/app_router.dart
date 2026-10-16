import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/catalog/presentation/details/book_details_page.dart';
import '../../features/catalog/presentation/home/home_page.dart';
import '../../features/catalog/presentation/search/search_page.dart';
import '../../features/library/presentation/library_page.dart';
import '../../features/player/presentation/player_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../view/shell_scaffold.dart';
import 'app_routes.dart';

/// Tabs live in a [StatefulShellRoute] so each keeps its own navigation
/// stack and scroll position. Book details and the player are pushed above
/// the shell on the root navigator.
abstract final class AppRouter {
  static final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

  static GoRouter create() {
    return GoRouter(
      navigatorKey: rootNavigatorKey,
      initialLocation: AppRoutes.home,
      debugLogDiagnostics: false,
      routes: [
        StatefulShellRoute.indexedStack(
          builder: (context, state, navigationShell) => ShellScaffold(navigationShell: navigationShell),
          branches: [
            StatefulShellBranch(
              routes: [GoRoute(path: AppRoutes.home, builder: (_, _) => const HomePage())],
            ),
            StatefulShellBranch(
              routes: [GoRoute(path: AppRoutes.search, builder: (_, _) => const SearchPage())],
            ),
            StatefulShellBranch(
              routes: [GoRoute(path: AppRoutes.library, builder: (_, _) => const LibraryPage())],
            ),
            StatefulShellBranch(
              routes: [GoRoute(path: AppRoutes.settings, builder: (_, _) => const SettingsPage())],
            ),
          ],
        ),
        GoRoute(
          path: AppRoutes.bookPattern,
          builder: (_, state) => BookDetailsPage(bookId: state.pathParameters['id']!),
        ),
        GoRoute(
          path: AppRoutes.player,
          pageBuilder: (_, state) => CustomTransitionPage<void>(
            key: state.pageKey,
            child: const PlayerPage(),
            transitionDuration: const Duration(milliseconds: 380),
            reverseTransitionDuration: const Duration(milliseconds: 300),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              final curved = CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
                reverseCurve: Curves.easeInCubic,
              );
              return SlideTransition(
                position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).animate(curved),
                child: child,
              );
            },
          ),
        ),
      ],
    );
  }
}
