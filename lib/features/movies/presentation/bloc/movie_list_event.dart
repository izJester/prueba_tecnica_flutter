part of 'movie_list_bloc.dart';

abstract class MovieListEvent {}

class FetchPopularMovies extends MovieListEvent {
  final int page;
  FetchPopularMovies({this.page = 1});
}
