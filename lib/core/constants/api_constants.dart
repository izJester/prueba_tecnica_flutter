class ApiConstants {
  static const String baseUrl = 'https://api.themoviedb.org/3';
  static const String imageBase = 'https://image.tmdb.org/t/p/w500';
  static const String apiKeyEnv = String.fromEnvironment('TMDB_API_KEY');

  // Endpoints
  static const String popularMovies = '/movie/popular';
  static const String searchMovies = '/search/movie';
  static String movieDetail(int id) => '/movie/$id';
}
