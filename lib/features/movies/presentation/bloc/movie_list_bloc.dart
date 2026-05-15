import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/movie_entity.dart';
import '../../domain/usecases/get_popular_movies.dart';

part 'movie_list_event.dart';
part 'movie_list_state.dart';

class MovieListBloc extends Bloc<MovieListEvent, MovieListState> {
  final GetPopularMovies getPopularMovies;

  MovieListBloc(this.getPopularMovies) : super(MovieListInitial()) {
    on<FetchPopularMovies>(_onFetch);
  }

  bool _isFetching = false;

  Future<void> _onFetch(
    FetchPopularMovies event,
    Emitter<MovieListState> emit,
  ) async {
    // Prevent double-fetching while already loading
    if (_isFetching) return;
    _isFetching = true;

    // Keep existing movies when fetching next page
    final currentMovies = state is MovieListLoaded
        ? List<MovieEntity>.from((state as MovieListLoaded).movies)
        : <MovieEntity>[];

    if (currentMovies.isEmpty) {
      emit(MovieListLoading());
    }

    final result = await getPopularMovies(
      GetPopularMoviesParams(page: event.page),
    );

    result.fold(
      (failure) {
        _isFetching = false;
        emit(MovieListError(failure.message));
      },
      (movies) {
        _isFetching = false;
        emit(
          MovieListLoaded(
            movies: [...currentMovies, ...movies],
            currentPage: event.page,
            // TMDB returns 500 pages max; treat empty response as end
            hasReachedMax: movies.isEmpty,
          ),
        );
      },
    );
  }
}
