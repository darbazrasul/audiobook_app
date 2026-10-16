import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/favorites_repository.dart';

/// The ids of saved books. Rebuilds whenever the Hive box changes.
class FavoritesCubit extends Cubit<Set<String>> {
  FavoritesCubit(this._repository) : super(_repository.ids) {
    _subscription = _repository.watch().listen(emit);
  }

  final FavoritesRepository _repository;
  late final StreamSubscription<Set<String>> _subscription;

  bool isFavorite(String bookId) => state.contains(bookId);

  Future<void> toggle(String bookId) => _repository.toggle(bookId);

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
