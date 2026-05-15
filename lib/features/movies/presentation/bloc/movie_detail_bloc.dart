import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/movie_detail_entity.dart';
import '../../domain/usecases/get_movie_detail.dart';
import '../../domain/usecases/is_favorite.dart';
import '../../domain/usecases/toggle_favorite.dart';
import '../../domain/entities/movie_entity.dart';

part 'movie_detail_event.dart';
part 'movie_detail_state.dart';

class MovieDetailBloc extends Bloc<MovieDetailEvent, MovieDetailState> {
  final GetMovieDetail getMovieDetail;
  final IsFavorite isFavorite;
  final ToggleFavorite toggleFavorite;

  MovieDetailBloc({
    required this.getMovieDetail,
    required this.isFavorite,
    required this.toggleFavorite,
  }) : super(MovieDetailInitial()) {
    on<FetchMovieDetail>(_onFetch);
    on<ToggleMovieDetailFavorite>(_onToggleFavorite);
  }

  Future<void> _onFetch(
    FetchMovieDetail event,
    Emitter<MovieDetailState> emit,
  ) async {
    emit(MovieDetailLoading());
    
    final detailResult = await getMovieDetail(
      GetMovieDetailParams(id: event.movieId),
    );
    
    final isFavResult = await isFavorite(
      IsFavoriteParams(movieId: event.movieId),
    );

    // Si isFavResult falla, asumimos false por defecto
    final bool isFav = isFavResult.getOrElse(() => false);

    detailResult.fold(
      (failure) => emit(MovieDetailError(failure.message)),
      (movie) => emit(MovieDetailLoaded(movie: movie, isFavorite: isFav)),
    );
  }

  Future<void> _onToggleFavorite(
    ToggleMovieDetailFavorite event,
    Emitter<MovieDetailState> emit,
  ) async {
    if (state is MovieDetailLoaded) {
      final currentState = state as MovieDetailLoaded;
      final movieDetail = currentState.movie;
      
      // Creamos una entidad básica para el repositorio de favoritos
      final movieEntity = MovieEntity(
        id: movieDetail.id,
        title: movieDetail.title,
        overview: movieDetail.overview,
        posterPath: movieDetail.posterPath,
        voteAverage: movieDetail.voteAverage,
        releaseDate: movieDetail.releaseDate,
        genreIds: movieDetail.genres.map((g) => g.id).toList(),
      );

      await toggleFavorite(ToggleFavoriteParams(movie: movieEntity));
      
      // Emitimos el nuevo estado cambiando el valor booleano
      emit(MovieDetailLoaded(
        movie: currentState.movie,
        isFavorite: !currentState.isFavorite,
      ));
    }
  }
}
