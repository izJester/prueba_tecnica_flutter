import 'package:dio/dio.dart';
import '../../../../../core/constants/api_constants.dart';
import '../../../../../core/error/exceptions.dart';
import '../../models/movie_model.dart';
import '../../models/movie_detail_model.dart';

abstract class MovieRemoteDatasource {
  Future<List<MovieModel>> getPopularMovies(int page);
  Future<List<MovieModel>> searchMovies(String query, int page);
  Future<MovieDetailModel> getMovieDetail(int id);
}

class MovieRemoteDatasourceImpl implements MovieRemoteDatasource {
  final Dio dio;
  MovieRemoteDatasourceImpl(this.dio);

  @override
  Future<MovieDetailModel> getMovieDetail(int id) async {
    try {
      final response = await dio.get('${ApiConstants.baseUrl}/movie/$id');
      return MovieDetailModel.fromJson(
        response.data as Map<String, dynamic>,
      );
    } on DioException catch (e) {
      throw ServerException(
        e.response?.data?['status_message'] as String? ??
            e.message ??
            'Error al cargar detalle',
      );
    }
  }

  @override
  Future<List<MovieModel>> getPopularMovies(int page) async {
    try {
      final response = await dio.get(
        ApiConstants.popularMovies,
        queryParameters: {'page': page},
      );
      final results = response.data['results'] as List;
      return results
          .map((e) => MovieModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ServerException(
        e.response?.data?['status_message'] as String? ??
            e.message ??
            'Error de red',
      );
    }
  }

  @override
  Future<List<MovieModel>> searchMovies(String query, int page) async {
    try {
      final response = await dio.get(
        ApiConstants.searchMovies,
        queryParameters: {
          'query': query,
          'page': page,
          'include_adult': false,
        },
      );
      final results = response.data['results'] as List;
      return results
          .map((e) => MovieModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw ServerException(
        e.response?.data?['status_message'] as String? ??
            e.message ??
            'Error al buscar',
      );
    }
  }
}
