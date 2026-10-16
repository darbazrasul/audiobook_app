import 'package:bloc/bloc.dart';
import 'package:flutter/foundation.dart';

/// Logs bloc errors everywhere and transitions in debug builds. Position
/// ticks from the player are skipped to keep the log readable.
class AppBlocObserver extends BlocObserver {
  const AppBlocObserver();

  @override
  void onEvent(Bloc<dynamic, dynamic> bloc, Object? event) {
    super.onEvent(bloc, event);
    if (kDebugMode && !_isNoisy(event)) debugPrint('[${bloc.runtimeType}] $event');
  }

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    debugPrint('[${bloc.runtimeType}] error: $error\n$stackTrace');
    super.onError(bloc, error, stackTrace);
  }

  bool _isNoisy(Object? event) {
    final name = event.runtimeType.toString();
    return name.contains('Position') || name.contains('Progressed') || name.contains('Ticked');
  }
}
