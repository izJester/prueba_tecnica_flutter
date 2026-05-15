import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/movie_entity.dart';

abstract class FavoritesRepository {
  Future<Either<Failure, void>> toggleFavorite(MovieEntity movie);
  Future<Either<Failure, List<MovieEntity>>> getFavorites();
  Future<Either<Failure, bool>> isFavorite(int movieId);
}
