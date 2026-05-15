import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/movie_entity.dart';
import '../repositories/movie_repository.dart';

class GetPopularMoviesParams {
  final int page;
  const GetPopularMoviesParams({this.page = 1});
}

class GetPopularMovies
    implements UseCase<Either<Failure, List<MovieEntity>>, GetPopularMoviesParams> {
  final MovieRepository repository;
  GetPopularMovies(this.repository);

  @override
  Future<Either<Failure, List<MovieEntity>>> call(
    GetPopularMoviesParams params,
  ) {
    return repository.getPopularMovies(params.page);
  }
}
