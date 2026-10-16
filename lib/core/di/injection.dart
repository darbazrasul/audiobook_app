import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';
import 'package:hive_ce/hive.dart';

import '../../features/catalog/data/datasources/catalog_cache_data_source.dart';
import '../../features/catalog/data/datasources/catalog_remote_data_source.dart';
import '../../features/catalog/data/repositories/catalog_repository_impl.dart';
import '../../features/catalog/domain/repositories/catalog_repository.dart';
import '../../features/catalog/presentation/bloc/catalog_bloc.dart';
import '../../features/catalog/presentation/details/cubit/book_details_cubit.dart';
import '../../features/catalog/presentation/search/bloc/search_bloc.dart';
import '../../features/downloads/data/download_repository.dart';
import '../../features/downloads/presentation/bloc/downloads_bloc.dart';
import '../../features/favorites/data/favorites_repository.dart';
import '../../features/favorites/presentation/cubit/favorites_cubit.dart';
import '../../features/player/domain/audio_player_service.dart';
import '../../features/player/presentation/bloc/player_bloc.dart';
import '../../features/progress/data/progress_repository.dart';
import '../../features/progress/presentation/cubit/progress_cubit.dart';
import '../../features/settings/data/settings_repository.dart';
import '../../features/settings/presentation/cubit/settings_cubit.dart';
import '../network/dio_factory.dart';
import '../storage/hive_boxes.dart';

/// Service locator. Only the composition root (bootstrap, app widget,
/// route builders) reads from it; everything else gets constructor injection.
final GetIt sl = GetIt.instance;

/// Registers every dependency. Hive boxes must already be open and the audio
/// engine already started (see `bootstrap.dart`).
Future<void> configureDependencies({required AudioPlayerService audioPlayer}) async {
  // Core
  sl
    ..registerLazySingleton<Dio>(DioFactory.createApiClient, instanceName: DioInstance.api)
    ..registerLazySingleton<Dio>(DioFactory.createTransferClient, instanceName: DioInstance.transfer)
    ..registerSingleton<AudioPlayerService>(audioPlayer);

  // Data
  sl
    ..registerLazySingleton(() => CatalogRemoteDataSource(sl<Dio>(instanceName: DioInstance.api)))
    ..registerLazySingleton(() => CatalogCacheDataSource(Hive.box<String>(HiveBoxes.catalogCache)))
    ..registerLazySingleton<CatalogRepository>(
      () => CatalogRepositoryImpl(remote: sl(), cache: sl()),
    )
    ..registerLazySingleton(() => FavoritesRepository(Hive.box<bool>(HiveBoxes.favorites)))
    ..registerLazySingleton(() => ProgressRepository(Hive.box<String>(HiveBoxes.progress)))
    ..registerLazySingleton(() => SettingsRepository(Hive.box<dynamic>(HiveBoxes.settings)))
    ..registerSingleton(
      DownloadRepository(
        dio: sl<Dio>(instanceName: DioInstance.transfer),
        box: Hive.box<String>(HiveBoxes.downloads),
      ),
    );
  await sl<DownloadRepository>().init();

  // Presentation. App-wide blocs are created once by the app widget; screen
  // blocs are factories so every screen gets a fresh instance.
  sl
    ..registerFactory(() => SettingsCubit(sl()))
    ..registerFactory(() => CatalogBloc(sl()))
    ..registerFactory(() => FavoritesCubit(sl()))
    ..registerFactory(() => ProgressCubit(sl()))
    ..registerFactory(() => DownloadsBloc(sl()))
    ..registerFactory(
      () => PlayerBloc(player: sl(), progress: sl(), downloads: sl(), settings: sl()),
    )
    ..registerFactory(() => SearchBloc(sl()))
    ..registerFactoryParam<BookDetailsCubit, String, void>(
      (bookId, _) => BookDetailsCubit(sl(), bookId: bookId),
    );
}
