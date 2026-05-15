import 'package:dartz/dartz.dart';
import '../../../../core/error/exceptions.dart';
import '../../../../core/error/failures.dart';
import '../../domain/entities/movie_entity.dart';
import '../../domain/entities/movie_detail_entity.dart';
import '../../domain/repositories/movie_repository.dart';
import '../datasources/remote/movie_remote_datasource.dart';
import '../datasources/local/movie_local_datasource.dart';

class MovieRepositoryImpl implements MovieRepository {
  final MovieRemoteDatasource remoteDatasource;
  final MovieLocalDatasource localDatasource;

  MovieRepositoryImpl(this.remoteDatasource, this.localDatasource);

  @override
  Future<Either<Failure, List<MovieEntity>>> getPopularMovies(int page) async {
    try {
      final movies = await remoteDatasource.getPopularMovies(page);
      // Guardar en cache tras petición exitosa
      await localDatasource.cachePopularMovies(movies, page);
      return Right(movies);
    } on ServerException catch (e) {
      // Fallback: intentar cache local
      try {
        final cached = await localDatasource.getCachedPopularMovies(page);
        if (cached.isNotEmpty) return Right(cached);
      } catch (_) {}
      return Left(ServerFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, List<MovieEntity>>> searchMovies(
    String query, {
    int page = 1,
  }) async {
    try {
      final movies = await remoteDatasource.searchMovies(query, page);
      return Right(movies);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    }
  }

  @override
  Future<Either<Failure, MovieDetailEntity>> getMovieDetail(int id) async {
    try {
      final detail = await remoteDatasource.getMovieDetail(id);
      return Right(detail);
    } on ServerException catch (e) {
      return Left(ServerFailure(e.message));
    }
  }
}
