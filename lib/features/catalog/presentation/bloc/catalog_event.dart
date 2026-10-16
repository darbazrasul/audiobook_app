part of 'catalog_bloc.dart';

sealed class CatalogEvent extends Equatable {
  const CatalogEvent();

  @override
  List<Object?> get props => [];
}

final class CatalogStarted extends CatalogEvent {
  const CatalogStarted();
}

final class CatalogRefreshed extends CatalogEvent {
  const CatalogRefreshed();
}

final class CatalogCategorySelected extends CatalogEvent {
  const CatalogCategorySelected(this.categoryId);

  /// Null clears the filter. Selecting the active category also clears it.
  final String? categoryId;

  @override
  List<Object?> get props => [categoryId];
}

/// Deletes the offline copy of the catalog and fetches it again.
final class CatalogCacheCleared extends CatalogEvent {
  const CatalogCacheCleared();
}
