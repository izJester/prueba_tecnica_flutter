part of 'movie_detail_bloc.dart';

abstract class MovieDetailState {}

class MovieDetailInitial extends MovieDetailState {}

class MovieDetailLoading extends MovieDetailState {}

class MovieDetailError extends MovieDetailState {
  final String message;
  MovieDetailError(this.message);
}

class MovieDetailLoaded extends MovieDetailState {
  final MovieDetailEntity movie;
  final bool isFavorite; // se gestiona en slice 05
  MovieDetailLoaded({required this.movie, this.isFavorite = false});
}
