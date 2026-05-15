import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:movie_explorer/injection_container.dart';

import 'package:movie_explorer/features/movies/presentation/bloc/movie_list_bloc.dart';
import 'package:movie_explorer/features/movies/presentation/bloc/search_bloc.dart';
import 'package:movie_explorer/features/movies/presentation/pages/movie_list_page.dart';

import 'package:movie_explorer/features/movies/presentation/bloc/movie_detail_bloc.dart';
import 'package:movie_explorer/features/movies/presentation/pages/movie_detail_page.dart';

import 'package:movie_explorer/features/movies/presentation/bloc/favorites_bloc.dart';
import 'package:movie_explorer/features/movies/presentation/pages/favorites_page.dart';

import 'package:movie_explorer/core/router/shell_page.dart';

class AppRouter {
  static final router = GoRouter(
    initialLocation: '/',
    routes: [
      ShellRoute(
        builder: (context, state, child) {
          return ShellPage(child: child);
        },
        routes: [
          // ── Slice 02: Movie List ─────────────────────────────────────────────
          GoRoute(
            path: '/',
            builder: (context, state) => MultiBlocProvider(
              providers: [
                BlocProvider(create: (_) => sl<MovieListBloc>()),
                BlocProvider(create: (_) => sl<SearchBloc>()),
              ],
              child: const MovieListPage(),
            ),
          ),

          // ── Slice 05: Favorites ────────────────────────────────
          GoRoute(
            path: '/favorites',
            builder: (context, state) => BlocProvider(
              create: (_) => sl<FavoritesBloc>(),
              child: const FavoritesPage(),
            ),
          ),
        ],
      ),

      // ── Slice 04: Movie Detail ───────────────────────────────────────────
      // Detail route is OUTSIDE the ShellRoute so it doesn't show the BottomNavigationBar
      GoRoute(
        path: '/movie/:id',
        pageBuilder: (context, state) {
          final id = int.tryParse(state.pathParameters['id'] ?? '0') ?? 0;
          return CustomTransitionPage(
            key: state.pageKey,
            child: BlocProvider(
              create: (_) => sl<MovieDetailBloc>(),
              child: MovieDetailPage(movieId: id),
            ),
            transitionsBuilder: (context, animation, secondaryAnimation, child) {
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: const Offset(0.05, 0),
                    end: Offset.zero,
                  ).animate(CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOutCubic,
                  )),
                  child: child,
                ),
              );
            },
          );
        },
      ),
    ],
  );
}
