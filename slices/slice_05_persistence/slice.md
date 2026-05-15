# Slice 05 — Local Persistence (Favoritos + Cache)

## Objetivo
Implementar persistencia local en dos dimensiones:
1. **Favoritos:** El usuario puede marcar/desmarcar películas como favoritas. Se guardan y recuperan aunque la app se cierre.
2. **Cache de listado:** Las películas populares se guardan localmente para que la app funcione offline (al menos con la última sesión cargada).

**Tecnología:** **Hive** (elegido sobre SQLite por su sencillez y rendimiento en Flutter). Hive es NoSQL tipo key-value, ideal para este caso de uso.

---

## Arquitectura — Capas afectadas

```
Capa de Dominio
  └── FavoritesRepository (interface nueva)
  └── usecases: ToggleFavorite, GetFavorites, IsFavorite

Capa de Datos
  └── HiveLocalDatasource (favoritos + cache)
  └── MovieRepositoryImpl actualizado (usa local como fallback)

Capa de Presentación
  └── FavoritesBloc
  └── FavoritesPage
  └── MovieDetailBloc actualizado (carga isFavorite)
```

---

## Setup de Hive

### Inicialización en `main.dart`
```dart
import 'package:hive_flutter/hive_flutter.dart';
import 'data/local/hive/movie_hive_model.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Inicializar Hive
  await Hive.initFlutter();
  
  // Registrar adapters
  Hive.registerAdapter(MovieHiveModelAdapter());
  
  // Abrir boxes
  await Hive.openBox<MovieHiveModel>('favorites');
  await Hive.openBox<MovieHiveModel>('popular_cache');

  await di.initDependencies();
  runApp(const MovieExplorerApp());
}
```

### `features/movies/data/local/hive/movie_hive_model.dart`
```dart
import 'package:hive/hive.dart';

part 'movie_hive_model.g.dart'; // generado por build_runner

@HiveType(typeId: 0)
class MovieHiveModel extends HiveObject {
  @HiveField(0) final int    id;
  @HiveField(1) final String title;
  @HiveField(2) final String overview;
  @HiveField(3) final String posterPath;
  @HiveField(4) final double voteAverage;
  @HiveField(5) final String releaseDate;
  @HiveField(6) final List<int> genreIds;

  MovieHiveModel({
    required this.id,
    required this.title,
    required this.overview,
    required this.posterPath,
    required this.voteAverage,
    required this.releaseDate,
    required this.genreIds,
  });
}
```

> **Generar el adapter:**
> ```bash
> flutter pub run build_runner build --delete-conflicting-outputs
> ```

---

## Capa de Datos — Datasource Local

### `features/movies/data/datasources/local/movie_local_datasource.dart`
```dart
import 'package:hive/hive.dart';
import '../../models/movie_model.dart';
import '../../local/hive/movie_hive_model.dart';

abstract class MovieLocalDatasource {
  // Favoritos
  Future<void>         saveFavorite(MovieModel movie);
  Future<void>         removeFavorite(int movieId);
  Future<List<MovieModel>> getFavorites();
  Future<bool>         isFavorite(int movieId);

  // Cache popular
  Future<void>             cachePopularMovies(List<MovieModel> movies, int page);
  Future<List<MovieModel>> getCachedPopularMovies(int page);
}

class MovieLocalDatasourceImpl implements MovieLocalDatasource {
  final Box<MovieHiveModel> favoritesBox;
  final Box<MovieHiveModel> cacheBox;

  MovieLocalDatasourceImpl({
    required this.favoritesBox,
    required this.cacheBox,
  });

  // ── Favoritos ──────────────────────────────────────────────────────────────

  @override
  Future<void> saveFavorite(MovieModel movie) async {
    await favoritesBox.put(movie.id, _toHive(movie));
  }

  @override
  Future<void> removeFavorite(int movieId) async {
    await favoritesBox.delete(movieId);
  }

  @override
  Future<List<MovieModel>> getFavorites() async {
    return favoritesBox.values.map(_fromHive).toList();
  }

  @override
  Future<bool> isFavorite(int movieId) async {
    return favoritesBox.containsKey(movieId);
  }

  // ── Cache ──────────────────────────────────────────────────────────────────

  @override
  Future<void> cachePopularMovies(List<MovieModel> movies, int page) async {
    // Clave: "page_{n}" para diferenciar páginas cacheadas
    for (final m in movies) {
      await cacheBox.put('p${page}_${m.id}', _toHive(m));
    }
  }

  @override
  Future<List<MovieModel>> getCachedPopularMovies(int page) async {
    final prefix = 'p${page}_';
    return cacheBox.keys
        .where((k) => (k as String).startsWith(prefix))
        .map((k) => _fromHive(cacheBox.get(k)!))
        .toList();
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  MovieHiveModel _toHive(MovieModel m) => MovieHiveModel(
    id:           m.id,
    title:        m.title,
    overview:     m.overview,
    posterPath:   m.posterPath,
    voteAverage:  m.voteAverage,
    releaseDate:  m.releaseDate,
    genreIds:     m.genreIds,
  );

  MovieModel _fromHive(MovieHiveModel h) => MovieModel(
    id:           h.id,
    title:        h.title,
    overview:     h.overview,
    posterPath:   h.posterPath,
    voteAverage:  h.voteAverage,
    releaseDate:  h.releaseDate,
    genreIds:     h.genreIds,
  );
}
```

---

## Actualizar `MovieRepositoryImpl` — Cache Offline

```dart
@override
Future<Either<Failure, List<MovieEntity>>> getPopularMovies(int page) async {
  try {
    final movies = await remoteDatasource.getPopularMovies(page);
    // Guardar en cache tras petición exitosa
    await localDatasource.cachePopularMovies(movies, page);
    return Right(movies);
  } on ServerException catch (e) {
    // Fallback: intentar cache local
    try {
      final cached = await localDatasource.getCachedPopularMovies(page);
      if (cached.isNotEmpty) return Right(cached);
    } catch (_) {}
    return Left(ServerFailure(e.message));
  }
}
```

---

## Capa de Dominio — Favoritos

### `features/movies/domain/repositories/favorites_repository.dart`
```dart
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/movie_entity.dart';

abstract class FavoritesRepository {
  Future<Either<Failure, void>>             toggleFavorite(MovieEntity movie);
  Future<Either<Failure, List<MovieEntity>>> getFavorites();
  Future<Either<Failure, bool>>             isFavorite(int movieId);
}
```

### `features/movies/domain/usecases/toggle_favorite.dart`
```dart
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/movie_entity.dart';
import '../repositories/favorites_repository.dart';

class ToggleFavoriteParams {
  final MovieEntity movie;
  const ToggleFavoriteParams({required this.movie});
}

class ToggleFavorite implements UseCase<void, ToggleFavoriteParams> {
  final FavoritesRepository repository;
  ToggleFavorite(this.repository);

  @override
  Future<Either<Failure, void>> call(ToggleFavoriteParams params) {
    return repository.toggleFavorite(params.movie);
  }
}
```

> Crear de forma análoga: `GetFavorites` (params: `NoParams`) e `IsFavorite` (params: `int movieId`).

---

## State Management — BLoC de Favoritos

### `features/movies/presentation/bloc/favorites_bloc.dart`
```dart
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/movie_entity.dart';
import '../../domain/usecases/get_favorites.dart';
import '../../domain/usecases/toggle_favorite.dart';

// Events
abstract class FavoritesEvent {}
class LoadFavorites  extends FavoritesEvent {}
class ToggleFavoriteEvent extends FavoritesEvent {
  final MovieEntity movie;
  ToggleFavoriteEvent(this.movie);
}

// States
abstract class FavoritesState {}
class FavoritesLoading extends FavoritesState {}
class FavoritesLoaded  extends FavoritesState {
  final List<MovieEntity> favorites;
  FavoritesLoaded(this.favorites);
}
class FavoritesError extends FavoritesState { final String message; FavoritesError(this.message); }

// Bloc
class FavoritesBloc extends Bloc<FavoritesEvent, FavoritesState> {
  final GetFavorites    getFavorites;
  final ToggleFavorite  toggleFavorite;

  FavoritesBloc({required this.getFavorites, required this.toggleFavorite})
      : super(FavoritesLoading()) {
    on<LoadFavorites>(_onLoad);
    on<ToggleFavoriteEvent>(_onToggle);
  }

  Future<void> _onLoad(LoadFavorites _, Emitter<FavoritesState> emit) async {
    emit(FavoritesLoading());
    final result = await getFavorites(NoParams());
    result.fold(
      (f) => emit(FavoritesError(f.message)),
      (list) => emit(FavoritesLoaded(list)),
    );
  }

  Future<void> _onToggle(ToggleFavoriteEvent event, Emitter<FavoritesState> emit) async {
    await toggleFavorite(ToggleFavoriteParams(movie: event.movie));
    add(LoadFavorites()); // recargar la lista
  }
}
```

---

## Capa de Presentación — Pantalla Favoritos

### `features/movies/presentation/pages/favorites_page.dart`
```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/favorites_bloc.dart';
import '../widgets/movie_card.dart';

class FavoritesPage extends StatelessWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis Favoritos')),
      body: BlocBuilder<FavoritesBloc, FavoritesState>(
        builder: (context, state) {
          if (state is FavoritesLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is FavoritesError) {
            return Center(child: Text(state.message));
          }
          if (state is FavoritesLoaded) {
            if (state.favorites.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.favorite_border, size: 80, color: Colors.grey),
                    SizedBox(height: 16),
                    Text('Aún no tienes favoritos'),
                  ],
                ),
              );
            }
            return GridView.builder(
              padding: const EdgeInsets.all(12),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 0.65,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
              ),
              itemCount: state.favorites.length,
              itemBuilder: (ctx, i) => MovieCard(movie: state.favorites[i]),
            );
          }
          return const SizedBox();
        },
      ),
    );
  }
}
```

---

## Navegación — Bottom Navigation Bar

Conectar las tres pantallas principales con un `BottomNavigationBar` o `NavigationBar`:

```dart
// shell_page.dart (wrapping page con NavigationBar)
class ShellPage extends StatefulWidget {
  final Widget child;
  const ShellPage({super.key, required this.child});

  @override
  State<ShellPage> createState() => _ShellPageState();
}

class _ShellPageState extends State<ShellPage> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: widget.child,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() => _selectedIndex = index);
          switch (index) {
            case 0: context.go('/');        break;
            case 1: context.go('/search');  break;
            case 2: context.go('/favorites'); break;
          }
        },
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined),    selectedIcon: Icon(Icons.home),    label: 'Inicio'),
          NavigationDestination(icon: Icon(Icons.search),           selectedIcon: Icon(Icons.search),  label: 'Buscar'),
          NavigationDestination(icon: Icon(Icons.favorite_outline), selectedIcon: Icon(Icons.favorite), label: 'Favoritos'),
        ],
      ),
    );
  }
}
```

---

## Registro DI

```dart
// Local datasource (necesita los boxes de Hive ya abiertos)
sl.registerLazySingleton<MovieLocalDatasource>(() => MovieLocalDatasourceImpl(
  favoritesBox: Hive.box<MovieHiveModel>('favorites'),
  cacheBox: Hive.box<MovieHiveModel>('popular_cache'),
));

// Favorites repository
sl.registerLazySingleton<FavoritesRepository>(
  () => FavoritesRepositoryImpl(sl()),
);

// UseCases
sl.registerLazySingleton(() => ToggleFavorite(sl()));
sl.registerLazySingleton(() => GetFavorites(sl()));
sl.registerLazySingleton(() => IsFavorite(sl()));

// BLoC
sl.registerFactory(() => FavoritesBloc(
  getFavorites: sl(),
  toggleFavorite: sl(),
));
```

---

## Criterios de Completitud

- [ ] `build_runner` genera `movie_hive_model.g.dart` sin errores
- [ ] Hive boxes se abren correctamente al iniciar la app
- [ ] Tap en ❤️ en `MovieDetailPage` guarda la película en favoritos
- [ ] Segundo tap en ❤️ la elimina de favoritos
- [ ] `FavoritesPage` lista las películas guardadas con grid de cards
- [ ] Cerrar y reabrir la app mantiene los favoritos (persistencia real)
- [ ] Con conexión cortada, la app carga películas del cache local
- [ ] `NavigationBar` navega correctamente entre Inicio / Buscar / Favoritos
