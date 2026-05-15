# Slice 02 — Movie List

## Objetivo
Mostrar la lista de películas populares de TMDB en una pantalla principal con cards visuales, paginación infinita y estados de carga/error. Este slice implementa el flujo completo: API → Repositorio → UseCase → BLoC → UI.

---

## Arquitectura — Flujo de Datos

```
TMDB API /movie/popular
        ↓
MovieRemoteDatasource.getPopularMovies(page)
        ↓
MovieRepositoryImpl  (maneja excepciones → Failure)
        ↓
GetPopularMoviesUseCase(page)
        ↓
MovieListBloc  (emite: Loading | Loaded | Error)
        ↓
MovieListPage  (ListView/GridView con MovieCard)
```

---

## Capa de Dominio

### `features/movies/domain/entities/movie_entity.dart`
```dart
class MovieEntity {
  final int    id;
  final String title;
  final String overview;
  final String posterPath;   // path relativo, ej: "/abc123.jpg"
  final double voteAverage;
  final String releaseDate;
  final List<int> genreIds;

  const MovieEntity({
    required this.id,
    required this.title,
    required this.overview,
    required this.posterPath,
    required this.voteAverage,
    required this.releaseDate,
    required this.genreIds,
  });

  String get fullPosterUrl =>
      'https://image.tmdb.org/t/p/w500$posterPath';
}
```

### `features/movies/domain/repositories/movie_repository.dart`
```dart
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/movie_entity.dart';

abstract class MovieRepository {
  Future<Either<Failure, List<MovieEntity>>> getPopularMovies(int page);
  // Más métodos se agregan en otros slices
}
```

### `features/movies/domain/usecases/get_popular_movies.dart`
```dart
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/movie_entity.dart';
import '../repositories/movie_repository.dart';

class GetPopularMoviesParams {
  final int page;
  const GetPopularMoviesParams({this.page = 1});
}

class GetPopularMovies implements UseCase<List<MovieEntity>, GetPopularMoviesParams> {
  final MovieRepository repository;
  GetPopularMovies(this.repository);

  @override
  Future<Either<Failure, List<MovieEntity>>> call(GetPopularMoviesParams params) {
    return repository.getPopularMovies(params.page);
  }
}
```

---

## Capa de Datos

### Endpoint TMDB
```
GET https://api.themoviedb.org/3/movie/popular?api_key=<key>&page=1
```

**Respuesta relevante:**
```json
{
  "page": 1,
  "results": [
    {
      "id": 123,
      "title": "Inception",
      "overview": "...",
      "poster_path": "/abc.jpg",
      "vote_average": 8.4,
      "release_date": "2010-07-16",
      "genre_ids": [28, 12]
    }
  ],
  "total_pages": 500
}
```

### `features/movies/data/models/movie_model.dart`
```dart
import '../../domain/entities/movie_entity.dart';

class MovieModel extends MovieEntity {
  const MovieModel({
    required super.id,
    required super.title,
    required super.overview,
    required super.posterPath,
    required super.voteAverage,
    required super.releaseDate,
    required super.genreIds,
  });

  factory MovieModel.fromJson(Map<String, dynamic> json) {
    return MovieModel(
      id:           json['id'] as int,
      title:        json['title'] as String? ?? '',
      overview:     json['overview'] as String? ?? '',
      posterPath:   json['poster_path'] as String? ?? '',
      voteAverage:  (json['vote_average'] as num?)?.toDouble() ?? 0.0,
      releaseDate:  json['release_date'] as String? ?? '',
      genreIds:     List<int>.from(json['genre_ids'] ?? []),
    );
  }

  Map<String, dynamic> toJson() => {
    'id':           id,
    'title':        title,
    'overview':     overview,
    'poster_path':  posterPath,
    'vote_average': voteAverage,
    'release_date': releaseDate,
    'genre_ids':    genreIds,
  };
}
```

### `features/movies/data/datasources/remote/movie_remote_datasource.dart`
```dart
import 'package:dio/dio.dart';
import '../../../../../core/constants/api_constants.dart';
import '../../../../../core/error/exceptions.dart';
import '../../models/movie_model.dart';

abstract class MovieRemoteDatasource {
  Future<List<MovieModel>> getPopularMovies(int page);
}

class MovieRemoteDatasourceImpl implements MovieRemoteDatasource {
  final Dio dio;
  MovieRemoteDatasourceImpl(this.dio);

  @override
  Future<List<MovieModel>> getPopularMovies(int page) async {
    try {
      final response = await dio.get(
        ApiConstants.popularMovies,
        queryParameters: {'page': page},
      );
      final results = response.data['results'] as List;
      return results
          .map((e) => MovieModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ServerException(e.message ?? 'Error de red');
    }
  }
}
```

### `features/movies/data/repositories/movie_repository_impl.dart`
```dart
import 'package:dartz/dartz.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/movie_entity.dart';
import '../../domain/repositories/movie_repository.dart';
import '../datasources/remote/movie_remote_datasource.dart';

class MovieRepositoryImpl implements MovieRepository {
  final MovieRemoteDatasource remoteDatasource;
  MovieRepositoryImpl(this.remoteDatasource);

  @override
  Future<Either<Failure, List<MovieEntity>>> getPopularMovies(int page) async {
    try {
      final movies = await remoteDatasource.getPopularMovies(page);
      return Right(movies);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    }
  }
}
```

---

## State Management — BLoC

### `features/movies/presentation/bloc/movie_list_event.dart`
```dart
abstract class MovieListEvent {}

class FetchPopularMovies extends MovieListEvent {
  final int page;
  FetchPopularMovies({this.page = 1});
}
```

### `features/movies/presentation/bloc/movie_list_state.dart`
```dart
import '../../domain/entities/movie_entity.dart';

abstract class MovieListState {}

class MovieListInitial  extends MovieListState {}
class MovieListLoading  extends MovieListState {}
class MovieListError    extends MovieListState { final String message; MovieListError(this.message); }

class MovieListLoaded extends MovieListState {
  final List<MovieEntity> movies;
  final int currentPage;
  final bool hasReachedMax;
  MovieListLoaded({
    required this.movies,
    required this.currentPage,
    this.hasReachedMax = false,
  });
}
```

### `features/movies/presentation/bloc/movie_list_bloc.dart`
```dart
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/get_popular_movies.dart';
import 'movie_list_event.dart';
import 'movie_list_state.dart';

class MovieListBloc extends Bloc<MovieListEvent, MovieListState> {
  final GetPopularMovies getPopularMovies;

  MovieListBloc(this.getPopularMovies) : super(MovieListInitial()) {
    on<FetchPopularMovies>(_onFetch);
  }

  Future<void> _onFetch(FetchPopularMovies event, Emitter<MovieListState> emit) async {
    if (state is MovieListLoading) return;

    final currentMovies = state is MovieListLoaded
        ? (state as MovieListLoaded).movies
        : [];

    emit(MovieListLoading());

    final result = await getPopularMovies(
      GetPopularMoviesParams(page: event.page),
    );

    result.fold(
      (failure) => emit(MovieListError(failure.message)),
      (movies)  => emit(MovieListLoaded(
        movies: [...currentMovies, ...movies],
        currentPage: event.page,
      )),
    );
  }
}
```

---

## Capa de Presentación — UI

### `features/movies/presentation/pages/movie_list_page.dart`
```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/movie_list_bloc.dart';
import '../bloc/movie_list_event.dart';
import '../bloc/movie_list_state.dart';
import '../widgets/movie_card.dart';
import '../widgets/movie_error_widget.dart';
import '../widgets/movie_loading_grid.dart';

class MovieListPage extends StatefulWidget {
  const MovieListPage({super.key});

  @override
  State<MovieListPage> createState() => _MovieListPageState();
}

class _MovieListPageState extends State<MovieListPage> {
  final _scrollController = ScrollController();
  int _currentPage = 1;

  @override
  void initState() {
    super.initState();
    context.read<MovieListBloc>().add(FetchPopularMovies());
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      final state = context.read<MovieListBloc>().state;
      if (state is MovieListLoaded && !state.hasReachedMax) {
        _currentPage++;
        context.read<MovieListBloc>().add(
          FetchPopularMovies(page: _currentPage),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Movie Explorer'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () => context.push('/search'), // slice 03
          ),
        ],
      ),
      body: BlocBuilder<MovieListBloc, MovieListState>(
        builder: (context, state) {
          if (state is MovieListLoading && _currentPage == 1) {
            return const MovieLoadingGrid();
          }
          if (state is MovieListError && _currentPage == 1) {
            return MovieErrorWidget(
              message: state.message,
              onRetry: () => context.read<MovieListBloc>().add(FetchPopularMovies()),
            );
          }
          if (state is MovieListLoaded) {
            return GridView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.65,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: state.movies.length + (state.hasReachedMax ? 0 : 1),
              itemBuilder: (context, index) {
                if (index >= state.movies.length) {
                  return const Center(child: CircularProgressIndicator());
                }
                return MovieCard(movie: state.movies[index]);
              },
            );
          }
          return const SizedBox();
        },
      ),
    );
  }
}
```

### `features/movies/presentation/widgets/movie_card.dart`
```dart
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../../domain/entities/movie_entity.dart';

class MovieCard extends StatelessWidget {
  final MovieEntity movie;
  const MovieCard({super.key, required this.movie});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/movie/${movie.id}'),
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: CachedNetworkImage(
                imageUrl: movie.fullPosterUrl,
                fit: BoxFit.cover,
                width: double.infinity,
                placeholder: (_, __) => const _PosterPlaceholder(),
                errorWidget: (_, __, ___) => const _PosterPlaceholder(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    movie.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 4),
                  Row(children: [
                    const Icon(Icons.star, size: 14, color: Colors.amber),
                    const SizedBox(width: 4),
                    Text(
                      movie.voteAverage.toStringAsFixed(1),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ]),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PosterPlaceholder extends StatelessWidget {
  const _PosterPlaceholder();
  @override
  Widget build(BuildContext context) => Container(color: Colors.grey[800]);
}
```

---

## Registro DI (`injection_container.dart`)

```dart
// Datasources
sl.registerLazySingleton<MovieRemoteDatasource>(
  () => MovieRemoteDatasourceImpl(sl()),
);

// Repositories
sl.registerLazySingleton<MovieRepository>(
  () => MovieRepositoryImpl(sl()),
);

// UseCases
sl.registerLazySingleton(() => GetPopularMovies(sl()));

// BLoCs
sl.registerFactory(() => MovieListBloc(sl()));
```

---

## Router (`core/router/app_router.dart`)

```dart
import 'package:go_router/go_router.dart';
import '../../features/movies/presentation/pages/movie_list_page.dart';

class AppRouter {
  static final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => const MovieListPage(),
      ),
      // Rutas de otros slices se agregan aquí
    ],
  );
}
```

---

## Criterios de Completitud

- [ ] Endpoint `/movie/popular` retorna datos correctamente
- [ ] `MovieModel.fromJson` parsea sin errores
- [ ] BLoC emite `MovieListLoaded` con lista de películas
- [ ] Grid de 2 columnas visible con poster, título y rating
- [ ] Scroll infinito carga página siguiente
- [ ] `CachedNetworkImage` muestra posters correctamente
- [ ] Estado `Loading` muestra shimmer/skeleton
- [ ] Estado `Error` muestra mensaje y botón retry
