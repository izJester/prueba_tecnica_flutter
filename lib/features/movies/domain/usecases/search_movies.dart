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

class SearchMovies
    implements UseCase<Either<Failure, List<MovieEntity>>, SearchMoviesParams> {
  final MovieRepository repository;
  SearchMovies(this.repository);

  @override
  Future<Either<Failure, List<MovieEntity>>> call(SearchMoviesParams params) {
    return repository.searchMovies(params.query, page: params.page);
  }
}
