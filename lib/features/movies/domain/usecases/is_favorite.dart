import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../repositories/favorites_repository.dart';

class IsFavoriteParams {
  final int movieId;
  const IsFavoriteParams({required this.movieId});
}

class IsFavorite implements UseCase<Either<Failure, bool>, IsFavoriteParams> {
  final FavoritesRepository repository;
  IsFavorite(this.repository);

  @override
  Future<Either<Failure, bool>> call(IsFavoriteParams params) {
    return repository.isFavorite(params.movieId);
  }
}
