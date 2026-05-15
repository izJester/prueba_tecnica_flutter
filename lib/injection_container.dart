import 'package:get_it/get_it.dart';
import 'package:dio/dio.dart';
import 'core/network/dio_client.dart';

// Movies feature
import 'features/movies/data/datasources/remote/movie_remote_datasource.dart';
import 'features/movies/data/repositories/movie_repository_impl.dart';
import 'features/movies/domain/repositories/movie_repository.dart';
import 'features/movies/domain/usecases/get_popular_movies.dart';
import 'features/movies/presentation/bloc/movie_list_bloc.dart';

import 'features/movies/domain/usecases/search_movies.dart';
import 'features/movies/presentation/bloc/search_bloc.dart';

import 'features/movies/domain/usecases/get_movie_detail.dart';
import 'features/movies/presentation/bloc/movie_detail_bloc.dart';

import 'features/movies/data/datasources/local/movie_local_datasource.dart';
import 'features/movies/data/local/hive/movie_hive_model.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'features/movies/domain/repositories/favorites_repository.dart';
import 'features/movies/data/repositories/favorites_repository_impl.dart';
import 'features/movies/domain/usecases/toggle_favorite.dart';
import 'features/movies/domain/usecases/get_favorites.dart';
import 'features/movies/domain/usecases/is_favorite.dart';
import 'features/movies/presentation/bloc/favorites_bloc.dart';
import 'features/settings/presentation/cubit/theme_cubit.dart';

final sl = GetIt.instance;

Future<void> initDependencies() async {
  // ── Core ───────────────────────────────────────────────────────────────────
  sl.registerLazySingleton<Dio>(() => DioClient.instance);

  // ── Movies — Datasources ───────────────────────────────────────────────────
  sl.registerLazySingleton<MovieLocalDatasource>(
    () => MovieLocalDatasourceImpl(
      favoritesBox: Hive.box<MovieHiveModel>('favorites'),
      cacheBox: Hive.box<MovieHiveModel>('popular_cache'),
    ),
  );

  sl.registerLazySingleton<MovieRemoteDatasource>(
    () => MovieRemoteDatasourceImpl(sl()),
  );

  // ── Movies — Repositories ──────────────────────────────────────────────────
  sl.registerLazySingleton<MovieRepository>(
    () => MovieRepositoryImpl(sl(), sl()),
  );

  sl.registerLazySingleton<FavoritesRepository>(
    () => FavoritesRepositoryImpl(sl()),
  );

  // ── Movies — UseCases ─────────────────────────────────────────────────────
  sl.registerLazySingleton(() => GetPopularMovies(sl()));
  sl.registerLazySingleton(() => SearchMovies(sl()));
  sl.registerLazySingleton(() => GetMovieDetail(sl()));
  sl.registerLazySingleton(() => ToggleFavorite(sl()));
  sl.registerLazySingleton(() => GetFavorites(sl()));
  sl.registerLazySingleton(() => IsFavorite(sl()));

  // ── Movies — BLoCs ────────────────────────────────────────────────────────
  // registerFactory ensures a fresh BLoC per page push
  sl.registerFactory(() => MovieListBloc(sl()));
  sl.registerFactory(() => SearchBloc(sl()));
  sl.registerFactory(() => MovieDetailBloc(
        getMovieDetail: sl(),
        isFavorite: sl(),
        toggleFavorite: sl(),
      ));
  sl.registerFactory(() => FavoritesBloc(
        getFavorites: sl(),
        toggleFavorite: sl(),
      ));
  sl.registerFactory(() => ThemeCubit());
}
