import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../entities/movie_entity.dart';
import '../entities/movie_detail_entity.dart';

abstract class MovieRepository {
  Future<Either<Failure, List<MovieEntity>>> getPopularMovies(int page);
  Future<Either<Failure, List<MovieEntity>>> searchMovies(
    String query, {
    int page = 1,
  });
  Future<Either<Failure, MovieDetailEntity>> getMovieDetail(int id);
}
