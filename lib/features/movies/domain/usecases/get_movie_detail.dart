import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/movie_detail_entity.dart';
import '../repositories/movie_repository.dart';

class GetMovieDetailParams {
  final int id;
  const GetMovieDetailParams({required this.id});
}

class GetMovieDetail
    implements UseCase<Either<Failure, MovieDetailEntity>, GetMovieDetailParams> {
  final MovieRepository repository;
  GetMovieDetail(this.repository);

  @override
  Future<Either<Failure, MovieDetailEntity>> call(GetMovieDetailParams params) {
    return repository.getMovieDetail(params.id);
  }
}
