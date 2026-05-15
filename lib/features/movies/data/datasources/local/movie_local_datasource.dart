import 'package:hive/hive.dart';
import '../../models/movie_model.dart';
import '../../local/hive/movie_hive_model.dart';

abstract class MovieLocalDatasource {
  // Favoritos
  Future<void> saveFavorite(MovieModel movie);
  Future<void> removeFavorite(int movieId);
  Future<List<MovieModel>> getFavorites();
  Future<bool> isFavorite(int movieId);

  // Cache popular
  Future<void> cachePopularMovies(List<MovieModel> movies, int page);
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
        id: m.id,
        title: m.title,
        overview: m.overview,
        posterPath: m.posterPath,
        voteAverage: m.voteAverage,
        releaseDate: m.releaseDate,
        genreIds: m.genreIds,
      );

  MovieModel _fromHive(MovieHiveModel h) => MovieModel(
        id: h.id,
        title: h.title,
        overview: h.overview,
        posterPath: h.posterPath,
        voteAverage: h.voteAverage,
        releaseDate: h.releaseDate,
        genreIds: h.genreIds,
      );
}
