part of 'search_bloc.dart';

abstract class SearchEvent {}

class SearchMoviesEvent extends SearchEvent {
  final String query;
  final int page;
  SearchMoviesEvent({required this.query, this.page = 1});
}

class ClearSearchEvent extends SearchEvent {}
