class MovieEntity {
  final int id;
  final String title;
  final String overview;
  final String posterPath; // relative path, e.g. "/abc123.jpg"
  final double voteAverage;
  final String releaseDate;
  final List<int> genreIds;

  const MovieEntity({
    required this.id,
    required this.title,
    required this.overview,
    required this.posterPath,
    required this.voteAverage,
    required this.releaseDate,
    required this.genreIds,
  });

  String get fullPosterUrl => 'https://image.tmdb.org/t/p/w500$posterPath';

  String get releaseYear =>
      releaseDate.isNotEmpty ? releaseDate.substring(0, 4) : '—';
}
