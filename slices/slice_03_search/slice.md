# Slice 03 — Search

## Objetivo
Implementar la búsqueda de películas por título usando el endpoint `/search/movie` de TMDB. Incluye debounce para no saturar la API, estado de búsqueda independiente del listado principal, y una barra de búsqueda integrada en la UI.

---

## Arquitectura — Flujo de Datos

```
Usuario escribe en SearchBar
        ↓ (debounce 500ms)
SearchBloc recibe SearchMovies(query)
        ↓
SearchMoviesUseCase(query, page)
        ↓
MovieRepository.searchMovies(query, page)
        ↓
MovieRemoteDatasource.searchMovies(query, page)
        ↓
TMDB API /search/movie?query=<texto>
```

---

## Capa de Dominio

### Agregar a `movie_repository.dart`
```dart
Future<Either<Failure, List<MovieEntity>>> searchMovies(
  String query, {
  int page = 1,
});
```

### `features/movies/domain/usecases/search_movies.dart`
```dart
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/movie_entity.dart';
import '../repositories/movie_repository.dart';

class SearchMoviesParams {
  final String query;
  final int page;
  const SearchMoviesParams({required this.query, this.page = 1});
}

class SearchMovies implements UseCase<List<MovieEntity>, SearchMoviesParams> {
  final MovieRepository repository;
  SearchMovies(this.repository);

  @override
  Future<Either<Failure, List<MovieEntity>>> call(SearchMoviesParams params) {
    return repository.searchMovies(params.query, page: params.page);
  }
}
```

---

## Capa de Datos

### Endpoint TMDB
```
GET https://api.themoviedb.org/3/search/movie?api_key=<key>&query=inception&page=1
```

**Respuesta:** Misma estructura que `/movie/popular` — array `results` de objetos movie.

### Agregar a `MovieRemoteDatasource`
```dart
Future<List<MovieModel>> searchMovies(String query, int page);
```

### Implementación en `MovieRemoteDatasourceImpl`
```dart
@override
Future<List<MovieModel>> searchMovies(String query, int page) async {
  try {
    final response = await dio.get(
      ApiConstants.searchMovies,   // '/search/movie'
      queryParameters: {
        'query': query,
        'page':  page,
        'include_adult': false,
      },
    );
    final results = response.data['results'] as List;
    return results
        .map((e) => MovieModel.fromJson(e as Map<String, dynamic>))
        .toList();
  } on DioException catch (e) {
    throw ServerException(e.message ?? 'Error al buscar');
  }
}
```

### Agregar a `MovieRepositoryImpl`
```dart
@override
Future<Either<Failure, List<MovieEntity>>> searchMovies(
  String query, {
  int page = 1,
}) async {
  try {
    final movies = await remoteDatasource.searchMovies(query, page);
    return Right(movies);
  } on ServerException catch (e) {
    return Left(ServerFailure(e.message));
  }
}
```

---

## State Management — BLoC

### `features/movies/presentation/bloc/search_event.dart`
```dart
abstract class SearchEvent {}

class SearchMoviesEvent extends SearchEvent {
  final String query;
  final int page;
  SearchMoviesEvent({required this.query, this.page = 1});
}

class ClearSearchEvent extends SearchEvent {}
```

### `features/movies/presentation/bloc/search_state.dart`
```dart
import '../../domain/entities/movie_entity.dart';

abstract class SearchState {}

class SearchInitial extends SearchState {}
class SearchLoading extends SearchState {}
class SearchEmpty   extends SearchState {}   // query vacío o sin resultados
class SearchError   extends SearchState { final String message; SearchError(this.message); }

class SearchLoaded extends SearchState {
  final List<MovieEntity> movies;
  final String query;
  SearchLoaded({required this.movies, required this.query});
}
```

### `features/movies/presentation/bloc/search_bloc.dart`
```dart
import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/search_movies.dart';
import 'search_event.dart';
import 'search_state.dart';

class SearchBloc extends Bloc<SearchEvent, SearchState> {
  final SearchMovies searchMovies;

  // Debounce interno (también se puede hacer con rxdart)
  Timer? _debounce;

  SearchBloc(this.searchMovies) : super(SearchInitial()) {
    on<SearchMoviesEvent>(_onSearch);
    on<ClearSearchEvent>((_, emit) => emit(SearchInitial()));
  }

  Future<void> _onSearch(
    SearchMoviesEvent event,
    Emitter<SearchState> emit,
  ) async {
    if (event.query.isEmpty) {
      emit(SearchInitial());
      return;
    }

    emit(SearchLoading());

    final result = await searchMovies(
      SearchMoviesParams(query: event.query, page: event.page),
    );

    result.fold(
      (failure) => emit(SearchError(failure.message)),
      (movies) => movies.isEmpty
          ? emit(SearchEmpty())
          : emit(SearchLoaded(movies: movies, query: event.query)),
    );
  }
}
```

---

## Capa de Presentación — UI

### `features/movies/presentation/pages/search_page.dart`
```dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/search_bloc.dart';
import '../bloc/search_event.dart';
import '../bloc/search_state.dart';
import '../widgets/movie_card.dart';
import '../widgets/movie_loading_grid.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _controller = TextEditingController();
  Timer? _debounce;

  void _onQueryChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      context.read<SearchBloc>().add(SearchMoviesEvent(query: query));
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _controller,
          autofocus: true,
          onChanged: _onQueryChanged,
          decoration: const InputDecoration(
            hintText: 'Buscar película...',
            border: InputBorder.none,
          ),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () {
              _controller.clear();
              context.read<SearchBloc>().add(ClearSearchEvent());
            },
          ),
        ],
      ),
      body: BlocBuilder<SearchBloc, SearchState>(
        builder: (context, state) {
          return switch (state) {
            SearchInitial() => const _SearchHint(),
            SearchLoading() => const MovieLoadingGrid(),
            SearchEmpty()   => const _EmptyResults(),
            SearchError(message: final msg) => _ErrorView(message: msg),
            SearchLoaded(movies: final movies) => GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.65,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: movies.length,
              itemBuilder: (context, i) => MovieCard(movie: movies[i]),
            ),
            _ => const SizedBox(),
          };
        },
      ),
    );
  }
}

class _SearchHint extends StatelessWidget {
  const _SearchHint();
  @override
  Widget build(BuildContext context) => const Center(
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.movie_filter_outlined, size: 80, color: Colors.grey),
        SizedBox(height: 16),
        Text('Escribe el título de una película', style: TextStyle(color: Colors.grey)),
      ],
    ),
  );
}

class _EmptyResults extends StatelessWidget {
  const _EmptyResults();
  @override
  Widget build(BuildContext context) => const Center(
    child: Text('No se encontraron resultados 🎬'),
  );
}

class _ErrorView extends StatelessWidget {
  final String message;
  const _ErrorView({required this.message});
  @override
  Widget build(BuildContext context) => Center(child: Text(message));
}
```

---

## Router — Ruta adicional

```dart
// En AppRouter.router → routes:
GoRoute(
  path: '/search',
  builder: (context, state) => BlocProvider(
    create: (_) => sl<SearchBloc>(),
    child: const SearchPage(),
  ),
),
```

---

## Registro DI

```dart
// UseCases
sl.registerLazySingleton(() => SearchMovies(sl()));

// BLoC (factory porque puede haber múltiples instancias)
sl.registerFactory(() => SearchBloc(sl()));
```

---

## Criterios de Completitud

- [ ] Endpoint `/search/movie` llamado correctamente con el query
- [ ] Debounce de 500ms funciona (no dispara por cada tecla)
- [ ] Estado `SearchInitial` → hint visual visible
- [ ] Estado `SearchLoading` → shimmer visible
- [ ] Estado `SearchLoaded` → grid con resultados
- [ ] Estado `SearchEmpty` → mensaje de "sin resultados"
- [ ] Estado `SearchError` → mensaje de error
- [ ] Botón `clear` limpia el campo y vuelve a `SearchInitial`
- [ ] Navegar a `/search` desde el ícono de la AppBar del listado
