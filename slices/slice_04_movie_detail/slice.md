# Slice 04 — Movie Detail

## Objetivo
Mostrar la pantalla de detalle de una película individual con toda la información disponible del endpoint `/movie/{id}`. Incluye navegación tipada con `go_router`, imagen de fondo (backdrop), géneros, sinopsis completa y el botón de guardar en favoritos (preparado para el slice 05).

---

## Arquitectura — Flujo de Datos

```
Tap en MovieCard → GoRouter push('/movie/{id}')
        ↓
MovieDetailPage recibe int movieId
        ↓
MovieDetailBloc recibe FetchMovieDetail(id)
        ↓
GetMovieDetailUseCase(id)
        ↓
MovieRepository.getMovieDetail(id)
        ↓
MovieRemoteDatasource.getMovieDetail(id)
        ↓
TMDB API /movie/{id}
```

---

## Capa de Dominio

### `features/movies/domain/entities/movie_detail_entity.dart`
```dart
class GenreEntity {
  final int    id;
  final String name;
  const GenreEntity({required this.id, required this.name});
}

class MovieDetailEntity {
  final int    id;
  final String title;
  final String overview;
  final String posterPath;
  final String backdropPath;
  final double voteAverage;
  final int    voteCount;
  final String releaseDate;
  final int    runtime;           // minutos
  final List<GenreEntity> genres;
  final String status;            // "Released", "Post Production", etc.
  final String? tagline;

  const MovieDetailEntity({
    required this.id,
    required this.title,
    required this.overview,
    required this.posterPath,
    required this.backdropPath,
    required this.voteAverage,
    required this.voteCount,
    required this.releaseDate,
    required this.runtime,
    required this.genres,
    required this.status,
    this.tagline,
  });

  String get fullPosterUrl   => 'https://image.tmdb.org/t/p/w500$posterPath';
  String get fullBackdropUrl => 'https://image.tmdb.org/t/p/w1280$backdropPath';
  String get runtimeFormatted {
    final h = runtime ~/ 60;
    final m = runtime % 60;
    return h > 0 ? '${h}h ${m}m' : '${m}m';
  }
}
```

### Agregar a `movie_repository.dart`
```dart
Future<Either<Failure, MovieDetailEntity>> getMovieDetail(int id);
```

### `features/movies/domain/usecases/get_movie_detail.dart`
```dart
import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/movie_detail_entity.dart';
import '../repositories/movie_repository.dart';

class GetMovieDetailParams {
  final int id;
  const GetMovieDetailParams({required this.id});
}

class GetMovieDetail implements UseCase<MovieDetailEntity, GetMovieDetailParams> {
  final MovieRepository repository;
  GetMovieDetail(this.repository);

  @override
  Future<Either<Failure, MovieDetailEntity>> call(GetMovieDetailParams params) {
    return repository.getMovieDetail(params.id);
  }
}
```

---

## Capa de Datos

### Endpoint TMDB
```
GET https://api.themoviedb.org/3/movie/{movie_id}?api_key=<key>
```

**Respuesta relevante:**
```json
{
  "id": 27205,
  "title": "Inception",
  "overview": "Cobb, a skilled thief...",
  "poster_path": "/9gk7adHYeDvHkCSEqAvQNLV5Uge.jpg",
  "backdrop_path": "/s3TBrRGB1iav7gFOCNx3H31MoES.jpg",
  "vote_average": 8.367,
  "vote_count": 36789,
  "release_date": "2010-07-15",
  "runtime": 148,
  "genres": [
    { "id": 28, "name": "Action" },
    { "id": 878, "name": "Science Fiction" }
  ],
  "status": "Released",
  "tagline": "Your mind is the scene of the crime."
}
```

### `features/movies/data/models/movie_detail_model.dart`
```dart
import '../../domain/entities/movie_detail_entity.dart';

class GenreModel extends GenreEntity {
  const GenreModel({required super.id, required super.name});

  factory GenreModel.fromJson(Map<String, dynamic> json) =>
      GenreModel(id: json['id'] as int, name: json['name'] as String);
}

class MovieDetailModel extends MovieDetailEntity {
  const MovieDetailModel({
    required super.id,
    required super.title,
    required super.overview,
    required super.posterPath,
    required super.backdropPath,
    required super.voteAverage,
    required super.voteCount,
    required super.releaseDate,
    required super.runtime,
    required super.genres,
    required super.status,
    super.tagline,
  });

  factory MovieDetailModel.fromJson(Map<String, dynamic> json) {
    return MovieDetailModel(
      id:           json['id'] as int,
      title:        json['title'] as String? ?? '',
      overview:     json['overview'] as String? ?? '',
      posterPath:   json['poster_path'] as String? ?? '',
      backdropPath: json['backdrop_path'] as String? ?? '',
      voteAverage:  (json['vote_average'] as num?)?.toDouble() ?? 0.0,
      voteCount:    json['vote_count'] as int? ?? 0,
      releaseDate:  json['release_date'] as String? ?? '',
      runtime:      json['runtime'] as int? ?? 0,
      genres: (json['genres'] as List? ?? [])
          .map((g) => GenreModel.fromJson(g as Map<String, dynamic>))
          .toList(),
      status:   json['status'] as String? ?? '',
      tagline:  json['tagline'] as String?,
    );
  }
}
```

### Agregar a `MovieRemoteDatasource`
```dart
Future<MovieDetailModel> getMovieDetail(int id);
```

```dart
// Implementación en MovieRemoteDatasourceImpl
@override
Future<MovieDetailModel> getMovieDetail(int id) async {
  try {
    final response = await dio.get(ApiConstants.movieDetail(id));
    return MovieDetailModel.fromJson(
      response.data as Map<String, dynamic>,
    );
  } on DioException catch (e) {
    throw ServerException(e.message ?? 'Error al cargar detalle');
  }
}
```

### Agregar a `MovieRepositoryImpl`
```dart
@override
Future<Either<Failure, MovieDetailEntity>> getMovieDetail(int id) async {
  try {
    final detail = await remoteDatasource.getMovieDetail(id);
    return Right(detail);
  } on ServerException catch (e) {
    return Left(ServerFailure(e.message));
  }
}
```

---

## State Management — BLoC

### `features/movies/presentation/bloc/movie_detail_event.dart`
```dart
abstract class MovieDetailEvent {}

class FetchMovieDetail extends MovieDetailEvent {
  final int movieId;
  FetchMovieDetail(this.movieId);
}
```

### `features/movies/presentation/bloc/movie_detail_state.dart`
```dart
import '../../domain/entities/movie_detail_entity.dart';

abstract class MovieDetailState {}

class MovieDetailInitial extends MovieDetailState {}
class MovieDetailLoading extends MovieDetailState {}
class MovieDetailError   extends MovieDetailState { final String message; MovieDetailError(this.message); }

class MovieDetailLoaded extends MovieDetailState {
  final MovieDetailEntity movie;
  final bool isFavorite;   // se gestiona en slice 05
  MovieDetailLoaded({required this.movie, this.isFavorite = false});
}
```

### `features/movies/presentation/bloc/movie_detail_bloc.dart`
```dart
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/get_movie_detail.dart';
import 'movie_detail_event.dart';
import 'movie_detail_state.dart';

class MovieDetailBloc extends Bloc<MovieDetailEvent, MovieDetailState> {
  final GetMovieDetail getMovieDetail;

  MovieDetailBloc(this.getMovieDetail) : super(MovieDetailInitial()) {
    on<FetchMovieDetail>(_onFetch);
  }

  Future<void> _onFetch(
    FetchMovieDetail event,
    Emitter<MovieDetailState> emit,
  ) async {
    emit(MovieDetailLoading());
    final result = await getMovieDetail(GetMovieDetailParams(id: event.movieId));
    result.fold(
      (failure) => emit(MovieDetailError(failure.message)),
      (movie)   => emit(MovieDetailLoaded(movie: movie)),
    );
  }
}
```

---

## Capa de Presentación — UI

### `features/movies/presentation/pages/movie_detail_page.dart`
```dart
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../bloc/movie_detail_bloc.dart';
import '../bloc/movie_detail_event.dart';
import '../bloc/movie_detail_state.dart';
import '../widgets/genre_chip.dart';
import '../widgets/rating_bar_widget.dart';

class MovieDetailPage extends StatefulWidget {
  final int movieId;
  const MovieDetailPage({super.key, required this.movieId});

  @override
  State<MovieDetailPage> createState() => _MovieDetailPageState();
}

class _MovieDetailPageState extends State<MovieDetailPage> {
  @override
  void initState() {
    super.initState();
    context.read<MovieDetailBloc>().add(FetchMovieDetail(widget.movieId));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<MovieDetailBloc, MovieDetailState>(
        builder: (context, state) {
          if (state is MovieDetailLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is MovieDetailError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(state.message),
                  ElevatedButton(
                    onPressed: () => context.read<MovieDetailBloc>()
                        .add(FetchMovieDetail(widget.movieId)),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }
          if (state is MovieDetailLoaded) {
            final movie = state.movie;
            return CustomScrollView(
              slivers: [
                // --- SliverAppBar con backdrop ---
                SliverAppBar(
                  expandedHeight: 280,
                  pinned: true,
                  flexibleSpace: FlexibleSpaceBar(
                    title: Text(
                      movie.title,
                      style: const TextStyle(fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    background: CachedNetworkImage(
                      imageUrl: movie.fullBackdropUrl,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => Container(color: Colors.grey[900]),
                    ),
                  ),
                  actions: [
                    // Botón favoritos (conectado en slice 05)
                    IconButton(
                      icon: Icon(
                        state.isFavorite ? Icons.favorite : Icons.favorite_border,
                        color: state.isFavorite ? Colors.red : null,
                      ),
                      onPressed: () {
                        // TODO slice 05: dispatch ToggleFavorite
                      },
                    ),
                  ],
                ),

                // --- Contenido ---
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Tagline
                        if (movie.tagline != null && movie.tagline!.isNotEmpty)
                          Text(
                            '"${movie.tagline}"',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontStyle: FontStyle.italic),
                          ),
                        const SizedBox(height: 12),

                        // Meta info
                        _MetaRow(movie: movie),
                        const SizedBox(height: 16),

                        // Géneros
                        Wrap(
                          spacing: 8,
                          children: movie.genres
                              .map((g) => GenreChip(label: g.name))
                              .toList(),
                        ),
                        const SizedBox(height: 16),

                        // Sinopsis
                        Text('Sinopsis', style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 8),
                        Text(movie.overview),

                        const SizedBox(height: 24),

                        // Rating visual
                        RatingBarWidget(voteAverage: movie.voteAverage),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }
          return const SizedBox();
        },
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final dynamic movie;
  const _MetaRow({required this.movie});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.star, color: Colors.amber, size: 16),
        const SizedBox(width: 4),
        Text('${movie.voteAverage.toStringAsFixed(1)} (${movie.voteCount})'),
        const SizedBox(width: 16),
        const Icon(Icons.schedule, size: 16),
        const SizedBox(width: 4),
        Text(movie.runtimeFormatted),
        const SizedBox(width: 16),
        const Icon(Icons.calendar_today, size: 16),
        const SizedBox(width: 4),
        Text(movie.releaseDate),
      ],
    );
  }
}
```

### `features/movies/presentation/widgets/genre_chip.dart`
```dart
import 'package:flutter/material.dart';

class GenreChip extends StatelessWidget {
  final String label;
  const GenreChip({super.key, required this.label});

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label, style: const TextStyle(fontSize: 12)),
      padding: const EdgeInsets.symmetric(horizontal: 4),
    );
  }
}
```

### `features/movies/presentation/widgets/rating_bar_widget.dart`
```dart
import 'package:flutter/material.dart';

class RatingBarWidget extends StatelessWidget {
  final double voteAverage; // 0.0 – 10.0
  const RatingBarWidget({super.key, required this.voteAverage});

  @override
  Widget build(BuildContext context) {
    final ratio = voteAverage / 10.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Puntuación', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(
            child: LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              color: _colorForRating(ratio),
            ),
          ),
          const SizedBox(width: 12),
          Text('${voteAverage.toStringAsFixed(1)}/10'),
        ]),
      ],
    );
  }

  Color _colorForRating(double ratio) {
    if (ratio >= 0.7) return Colors.green;
    if (ratio >= 0.5) return Colors.orange;
    return Colors.red;
  }
}
```

---

## Router — Ruta adicional

```dart
GoRoute(
  path: '/movie/:id',
  builder: (context, state) {
    final id = int.parse(state.pathParameters['id']!);
    return BlocProvider(
      create: (_) => sl<MovieDetailBloc>(),
      child: MovieDetailPage(movieId: id),
    );
  },
),
```

---

## Registro DI

```dart
// UseCases
sl.registerLazySingleton(() => GetMovieDetail(sl()));

// BLoC
sl.registerFactory(() => MovieDetailBloc(sl()));
```

---

## Criterios de Completitud

- [ ] Navegación desde `MovieCard` hacia `/movie/{id}` funciona
- [ ] Endpoint `/movie/{id}` retorna y parsea correctamente
- [ ] `SliverAppBar` muestra backdrop con efecto parallax al hacer scroll
- [ ] Información completa visible: título, tagline, géneros, sinopsis, rating, duración, fecha
- [ ] Estado `Loading` muestra `CircularProgressIndicator`
- [ ] Estado `Error` muestra mensaje + botón retry
- [ ] Botón favorito visible (funcionalidad delegada al slice 05)
- [ ] Botón back de la AppBar navega correctamente
