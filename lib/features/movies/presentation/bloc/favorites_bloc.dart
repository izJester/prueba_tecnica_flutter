import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/usecase/usecase.dart';
import '../../domain/entities/movie_entity.dart';
import '../../domain/usecases/get_favorites.dart';
import '../../domain/usecases/toggle_favorite.dart';

// Events
abstract class FavoritesEvent {}

class LoadFavorites extends FavoritesEvent {}

class ToggleFavoriteEvent extends FavoritesEvent {
  final MovieEntity movie;
  ToggleFavoriteEvent(this.movie);
}

// States
abstract class FavoritesState {}

class FavoritesLoading extends FavoritesState {}

class FavoritesLoaded extends FavoritesState {
  final List<MovieEntity> favorites;
  FavoritesLoaded(this.favorites);
}

class FavoritesError extends FavoritesState {
  final String message;
  FavoritesError(this.message);
}

// Bloc
class FavoritesBloc extends Bloc<FavoritesEvent, FavoritesState> {
  final GetFavorites getFavorites;
  final ToggleFavorite toggleFavorite;

  FavoritesBloc({required this.getFavorites, required this.toggleFavorite})
      : super(FavoritesLoading()) {
    on<LoadFavorites>(_onLoad);
    on<ToggleFavoriteEvent>(_onToggle);
  }

  Future<void> _onLoad(LoadFavorites _, Emitter<FavoritesState> emit) async {
    emit(FavoritesLoading());
    final result = await getFavorites(NoParams());
    result.fold(
      (f) => emit(FavoritesError(f.message)),
      (list) => emit(FavoritesLoaded(list)),
    );
  }

  Future<void> _onToggle(
    ToggleFavoriteEvent event,
    Emitter<FavoritesState> emit,
  ) async {
    await toggleFavorite(ToggleFavoriteParams(movie: event.movie));
    add(LoadFavorites()); // recargar la lista
  }
}
