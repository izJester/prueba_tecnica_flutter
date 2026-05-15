import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/usecase/usecase.dart';
import '../entities/movie_entity.dart';
import '../repositories/favorites_repository.dart';

class ToggleFavoriteParams {
  final MovieEntity movie;
  const ToggleFavoriteParams({required this.movie});
}

class ToggleFavorite implements UseCase<void, ToggleFavoriteParams> {
  final FavoritesRepository repository;
  ToggleFavorite(this.repository);

  @override
  Future<Either<Failure, void>> call(ToggleFavoriteParams params) {
    return repository.toggleFavorite(params.movie);
  }
}
