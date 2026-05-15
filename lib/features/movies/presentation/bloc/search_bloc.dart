import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/movie_entity.dart';
import '../../domain/usecases/search_movies.dart';

part 'search_event.dart';
part 'search_state.dart';

class SearchBloc extends Bloc<SearchEvent, SearchState> {
  final SearchMovies searchMovies;

  SearchBloc(this.searchMovies) : super(SearchInitial()) {
    on<SearchMoviesEvent>(_onSearch);
    on<ClearSearchEvent>((_, emit) => emit(SearchInitial()));
  }

  Future<void> _onSearch(
    SearchMoviesEvent event,
    Emitter<SearchState> emit,
  ) async {
    if (event.query.trim().isEmpty) {
      emit(SearchInitial());
      return;
    }

    emit(SearchLoading());

    final result = await searchMovies(
      SearchMoviesParams(query: event.query, page: event.page),
    );

    result.fold(
      (failure) => emit(SearchError(failure.message)),
      (movies) => movies.isEmpty
          ? emit(SearchEmpty())
          : emit(SearchLoaded(movies: movies, query: event.query)),
    );
  }
}
