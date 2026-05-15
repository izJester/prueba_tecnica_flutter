import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/movie_entity.dart';
import '../repositories/favorites_repository.dart';

class GetFavorites
    implements UseCase<Either<Failure, List<MovieEntity>>, NoParams> {
  final FavoritesRepository repository;
  GetFavorites(this.repository);

  @override
  Future<Either<Failure, List<MovieEntity>>> call(NoParams params) {
    return repository.getFavorites();
  }
}
