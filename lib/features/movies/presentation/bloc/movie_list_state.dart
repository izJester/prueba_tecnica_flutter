part of 'movie_list_bloc.dart';

abstract class MovieListState {}

class MovieListInitial extends MovieListState {}

class MovieListLoading extends MovieListState {}

class MovieListError extends MovieListState {
  final String message;
  MovieListError(this.message);
}

class MovieListLoaded extends MovieListState {
  final List<MovieEntity> movies;
  final int currentPage;
  final bool hasReachedMax;

  MovieListLoaded({
    required this.movies,
    required this.currentPage,
    this.hasReachedMax = false,
  });
}
