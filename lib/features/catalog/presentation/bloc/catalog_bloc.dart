import 'dart:async';

import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/result/result.dart';
import '../../domain/entities/book.dart';
import '../../domain/entities/category.dart';
import '../../domain/repositories/catalog_repository.dart';

part 'catalog_event.dart';
part 'catalog_state.dart';

/// App-wide catalog: every book and category, plus the home-screen filter.
class CatalogBloc extends Bloc<CatalogEvent, CatalogState> {
  CatalogBloc(this._repository) : super(const CatalogState()) {
    on<CatalogStarted>(_onStarted, transformer: droppable());
    on<CatalogRefreshed>(_onRefreshed, transformer: droppable());
    on<CatalogCategorySelected>(_onCategorySelected);
    on<CatalogCacheCleared>(_onCacheCleared, transformer: droppable());
  }

  final CatalogRepository _repository;

  Future<void> _onStarted(CatalogStarted event, Emitter<CatalogState> emit) async {
    if (state.status == CatalogStatus.success) return;
    emit(state.copyWith(status: CatalogStatus.loading));
    await _load(emit);
  }

  Future<void> _onRefreshed(CatalogRefreshed event, Emitter<CatalogState> emit) async {
    emit(state.copyWith(isRefreshing: true));
    await _load(emit);
  }

  void _onCategorySelected(CatalogCategorySelected event, Emitter<CatalogState> emit) {
    final next = event.categoryId == state.selectedCategoryId ? null : event.categoryId;
    emit(state.copyWith(selectedCategoryId: () => next));
  }

  Future<void> _onCacheCleared(CatalogCacheCleared event, Emitter<CatalogState> emit) async {
    await _repository.clearCache();
    emit(state.copyWith(isRefreshing: true));
    await _load(emit);
  }

  Future<void> _load(Emitter<CatalogState> emit) async {
    final (books, categories) = await (
      _repository.getBooks(),
      _repository.getCategories(),
    ).wait;

    switch (books) {
      case Ok(value: final list):
        emit(
          state.copyWith(
            status: CatalogStatus.success,
            books: list,
            categories: categories.valueOrNull ?? state.categories,
            isRefreshing: false,
            failure: () => null,
          ),
        );
      case Err(:final failure):
        emit(
          state.copyWith(
            // Keep showing what we have if this was a refresh.
            status: state.books.isEmpty ? CatalogStatus.failure : CatalogStatus.success,
            isRefreshing: false,
            failure: () => failure,
          ),
        );
    }
  }
}
