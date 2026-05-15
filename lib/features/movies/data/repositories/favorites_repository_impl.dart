import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/movie_entity.dart';
import '../../domain/repositories/favorites_repository.dart';
import '../datasources/local/movie_local_datasource.dart';
import '../models/movie_model.dart';

class FavoritesRepositoryImpl implements FavoritesRepository {
  final MovieLocalDatasource localDatasource;

  FavoritesRepositoryImpl(this.localDatasource);

  @override
  Future<Either<Failure, void>> toggleFavorite(MovieEntity movie) async {
    try {
      final isFav = await localDatasource.isFavorite(movie.id);
      if (isFav) {
        await localDatasource.removeFavorite(movie.id);
      } else {
        // Mapeamos de Entity a Model para guardarlo
        final movieModel = MovieModel(
          id: movie.id,
          title: movie.title,
          overview: movie.overview,
          posterPath: movie.posterPath,
          voteAverage: movie.voteAverage,
          releaseDate: movie.releaseDate,
          genreIds: movie.genreIds,
        );
        await localDatasource.saveFavorite(movieModel);
      }
      return const Right(null);
    } catch (e) {
      return Left(CacheFailure('Error al modificar favoritos: $e'));
    }
  }

  @override
  Future<Either<Failure, List<MovieEntity>>> getFavorites() async {
    try {
      final favorites = await localDatasource.getFavorites();
      return Right(favorites);
    } catch (e) {
      return Left(CacheFailure('Error al obtener favoritos: $e'));
    }
  }

  @override
  Future<Either<Failure, bool>> isFavorite(int movieId) async {
    try {
      final isFav = await localDatasource.isFavorite(movieId);
      return Right(isFav);
    } catch (e) {
      return Left(CacheFailure('Error al verificar favorito: $e'));
    }
  }
}
