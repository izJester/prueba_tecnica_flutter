import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../bloc/movie_detail_bloc.dart';
import '../widgets/genre_chip.dart';
import '../widgets/rating_bar_widget.dart';

class MovieDetailPage extends StatefulWidget {
  final int movieId;
  const MovieDetailPage({super.key, required this.movieId});

  @override
  State<MovieDetailPage> createState() => _MovieDetailPageState();
}

class _MovieDetailPageState extends State<MovieDetailPage> {
  @override
  void initState() {
    super.initState();
    context.read<MovieDetailBloc>().add(FetchMovieDetail(widget.movieId));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: BlocBuilder<MovieDetailBloc, MovieDetailState>(
        builder: (context, state) {
          if (state is MovieDetailLoading || state is MovieDetailInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is MovieDetailError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(state.message),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => context
                        .read<MovieDetailBloc>()
                        .add(FetchMovieDetail(widget.movieId)),
                    child: const Text('Reintentar'),
                  ),
                ],
              ),
            );
          }
          if (state is MovieDetailLoaded) {
            final movie = state.movie;
            return CustomScrollView(
              slivers: [
                // --- SliverAppBar con backdrop ---
                SliverAppBar(
                  expandedHeight: 280,
                  pinned: true,
                  flexibleSpace: FlexibleSpaceBar(
                    title: Text(
                      movie.title,
                      style: const TextStyle(fontSize: 14),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    background: Hero(
                      tag: 'movie_poster_${movie.id}',
                      child: CachedNetworkImage(
                        imageUrl: movie.fullBackdropUrl,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) =>
                            Container(color: Colors.grey[900]),
                      ),
                    ),
                  ),
                  actions: [
                    // Botón favoritos (conectado en slice 05)
                    IconButton(
                      icon: Icon(
                        state.isFavorite
                            ? Icons.favorite
                            : Icons.favorite_border,
                        color: state.isFavorite ? Colors.red : null,
                      ),
                      onPressed: () {
                        context
                            .read<MovieDetailBloc>()
                            .add(ToggleMovieDetailFavorite());
                      },
                    ),
                  ],
                ),

                // --- Contenido ---
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Tagline
                        if (movie.tagline != null && movie.tagline!.isNotEmpty)
                          Text(
                            '"${movie.tagline}"',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontStyle: FontStyle.italic),
                          ),
                        if (movie.tagline != null && movie.tagline!.isNotEmpty)
                          const SizedBox(height: 12),

                        // Meta info
                        _MetaRow(movie: movie),
                        const SizedBox(height: 16),

                        // Géneros
                        Wrap(
                          spacing: 8,
                          children: movie.genres
                              .map((g) => GenreChip(label: g.name))
                              .toList(),
                        ),
                        const SizedBox(height: 16),

                        // Sinopsis
                        Text('Sinopsis',
                            style: Theme.of(context).textTheme.titleLarge),
                        const SizedBox(height: 8),
                        Text(movie.overview),

                        const SizedBox(height: 24),

                        // Rating visual
                        RatingBarWidget(voteAverage: movie.voteAverage),
                      ],
                    ),
                  ),
                ),
              ],
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final dynamic movie;
  const _MetaRow({required this.movie});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Icon(Icons.star, color: Colors.amber, size: 16),
        const SizedBox(width: 4),
        Text('${movie.voteAverage.toStringAsFixed(1)} (${movie.voteCount})'),
        const SizedBox(width: 16),
        const Icon(Icons.schedule, size: 16),
        const SizedBox(width: 4),
        Text(movie.runtimeFormatted),
        const SizedBox(width: 16),
        const Icon(Icons.calendar_today, size: 16),
        const SizedBox(width: 4),
        Text(movie.releaseDate),
      ],
    );
  }
}
