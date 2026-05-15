import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/widgets/movie_error_widget.dart';
import '../../../../core/widgets/movie_loading_grid.dart';
import '../../../../features/settings/presentation/cubit/theme_cubit.dart';
import '../bloc/movie_list_bloc.dart';
import '../bloc/search_bloc.dart';
import '../widgets/movie_card.dart';
import '../../domain/entities/movie_entity.dart';

class MovieListPage extends StatefulWidget {
  const MovieListPage({super.key});

  @override
  State<MovieListPage> createState() => _MovieListPageState();
}

class _MovieListPageState extends State<MovieListPage> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  int _currentPage = 1;
  Timer? _debounce;
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    context.read<MovieListBloc>().add(FetchPopularMovies(page: 1));
    _scrollController.addListener(_onScroll);
  }

  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      if (query.trim().isEmpty) {
        setState(() => _isSearching = false);
        context.read<SearchBloc>().add(ClearSearchEvent());
      } else {
        setState(() => _isSearching = true);
        context.read<SearchBloc>().add(SearchMoviesEvent(query: query));
      }
    });
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _isSearching = false);
    context.read<SearchBloc>().add(ClearSearchEvent());
    FocusScope.of(context).unfocus();
  }

  void _onScroll() {
    if (_isSearching) return; // Don't paginate search results for now
    
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentScroll = _scrollController.position.pixels;

    if (currentScroll >= maxScroll - 300) {
      final state = context.read<MovieListBloc>().state;
      if (state is MovieListLoaded && !state.hasReachedMax) {
        _currentPage++;
        context.read<MovieListBloc>().add(
              FetchPopularMovies(page: _currentPage),
            );
      }
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  int _crossAxisCount(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    if (width >= 900) return 4;
    if (width >= 600) return 3;
    return 2;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Movie Explorer'),
        actions: [
          BlocBuilder<ThemeCubit, ThemeMode>(
            builder: (context, mode) => IconButton(
              icon: Icon(mode == ThemeMode.dark
                  ? Icons.light_mode
                  : Icons.dark_mode),
              onPressed: () => context.read<ThemeCubit>().toggleDarkLight(),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── Dynamic Island Search Bar ─────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
            child: Material(
              elevation: 4,
              shadowColor: Colors.black26,
              borderRadius: BorderRadius.circular(30),
              color: Theme.of(context).colorScheme.surfaceContainerHighest,
              child: TextField(
                controller: _searchController,
                onChanged: _onSearchChanged,
                decoration: InputDecoration(
                  hintText: 'Buscar películas...',
                  prefixIcon: const Icon(Icons.search_rounded),
                  suffixIcon: _searchController.text.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.clear_rounded),
                          onPressed: _clearSearch,
                        )
                      : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                ),
              ),
            ),
          ),

          // ── Movie Grid ───────────────────────────────────────────────────
          Expanded(
            child: _isSearching ? _buildSearchResults() : _buildPopularList(),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchResults() {
    return BlocBuilder<SearchBloc, SearchState>(
      builder: (context, state) {
        if (state is SearchLoading) {
          return const MovieLoadingGrid();
        }
        if (state is SearchError) {
          return MovieErrorWidget(
            message: state.message,
            onRetry: () => context
                .read<SearchBloc>()
                .add(SearchMoviesEvent(query: _searchController.text)),
          );
        }
        if (state is SearchLoaded) {
          if (state.movies.isEmpty) {
            return const Center(
              child: Text('No se encontraron resultados 🎬'),
            );
          }
          return _buildGrid(state.movies, false);
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildPopularList() {
    return BlocBuilder<MovieListBloc, MovieListState>(
      builder: (context, state) {
        if ((state is MovieListLoading || state is MovieListInitial) &&
            _currentPage == 1) {
          return const MovieLoadingGrid();
        }

        if (state is MovieListError && _currentPage == 1) {
          return MovieErrorWidget(
            message: state.message,
            onRetry: () {
              _currentPage = 1;
              context.read<MovieListBloc>().add(FetchPopularMovies(page: 1));
            },
          );
        }

        if (state is MovieListLoaded) {
          return RefreshIndicator(
            onRefresh: () async {
              _currentPage = 1;
              context.read<MovieListBloc>().add(FetchPopularMovies(page: 1));
            },
            child: _buildGrid(state.movies, !state.hasReachedMax),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildGrid(List<MovieEntity> movies, bool isLoadingMore) {
    return GridView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: _crossAxisCount(context),
        childAspectRatio: 0.65,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: movies.length + (isLoadingMore ? 1 : 0),
      itemBuilder: (context, index) {
        if (index >= movies.length) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: CircularProgressIndicator(),
            ),
          );
        }
        return MovieCard(movie: movies[index]);
      },
    );
  }
}
