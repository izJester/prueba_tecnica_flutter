# Slice 06 — UX Polish & Theming

## Objetivo
Pulir la experiencia de usuario completa: sistema de temas claro/oscuro con persistencia de preferencia, estados de carga con shimmer, widgets de error reutilizables, tipografía consistente, animaciones de transición entre pantallas y responsividad para tablets. Este slice convierte un MVP funcional en una app visualmente profesional.

---

## Arquitectura — Capas afectadas

```
core/
  └── theme/     AppTheme  (light + dark + colores + tipografía)
  └── router/    transiciones animadas
  └── widgets/   MovieLoadingGrid (shimmer), MovieErrorWidget

features/movies/presentation/
  └── providers/ ThemeNotifier (Riverpod) o ThemeCubit (BLoC)
  └── widgets/   ShimmerCard, ErrorWidget, EmptyWidget

Persistencia:
  └── SharedPreferences → guardar preferencia de tema
```

---

## Tema — `core/theme/app_theme.dart`

```dart
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AppTheme {
  // ── Paleta de colores ─────────────────────────────────────────────────────
  static const _primaryLight = Color(0xFF1A1A2E);   // azul oscuro profundo
  static const _accentLight  = Color(0xFFE94560);   // rojo/rosa vibrante
  static const _surfaceLight = Color(0xFFF5F5F5);

  static const _primaryDark  = Color(0xFF0F3460);
  static const _accentDark   = Color(0xFFE94560);
  static const _surfaceDark  = Color(0xFF16213E);
  static const _bgDark       = Color(0xFF0A0A1A);

  // ── Tipografía ────────────────────────────────────────────────────────────
  static TextTheme _textTheme(Color textColor) {
    final base = GoogleFonts.outfitTextTheme();
    return base.copyWith(
      displayLarge:  base.displayLarge?.copyWith(color: textColor),
      titleLarge:    base.titleLarge?.copyWith(color: textColor, fontWeight: FontWeight.w700),
      titleMedium:   base.titleMedium?.copyWith(color: textColor, fontWeight: FontWeight.w600),
      titleSmall:    base.titleSmall?.copyWith(color: textColor, fontWeight: FontWeight.w500),
      bodyMedium:    base.bodyMedium?.copyWith(color: textColor),
      bodySmall:     base.bodySmall?.copyWith(color: textColor.withOpacity(0.7)),
    );
  }

  // ── Tema Claro ────────────────────────────────────────────────────────────
  static ThemeData get light => ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    colorScheme: ColorScheme.light(
      primary:   _primaryLight,
      secondary: _accentLight,
      surface:   _surfaceLight,
    ),
    scaffoldBackgroundColor: Colors.white,
    textTheme: _textTheme(const Color(0xFF1A1A2E)),
    appBarTheme: const AppBarTheme(
      backgroundColor: _primaryLight,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardTheme(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: _primaryLight.withOpacity(0.1),
      labelStyle: const TextStyle(color: _primaryLight, fontSize: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: _primaryLight,
      indicatorColor: _accentLight,
      iconThemeData: IconThemeData(color: Colors.white),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
  );

  // ── Tema Oscuro ───────────────────────────────────────────────────────────
  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: ColorScheme.dark(
      primary:   _primaryDark,
      secondary: _accentDark,
      surface:   _surfaceDark,
    ),
    scaffoldBackgroundColor: _bgDark,
    textTheme: _textTheme(Colors.white),
    appBarTheme: const AppBarTheme(
      backgroundColor: _surfaceDark,
      foregroundColor: Colors.white,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardTheme(
      color: _surfaceDark,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: _primaryDark.withOpacity(0.4),
      labelStyle: const TextStyle(color: Colors.white, fontSize: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: _surfaceDark,
      indicatorColor: _accentDark,
      iconThemeData: IconThemeData(color: Colors.white70),
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
    ),
  );
}
```

> **Dependencia adicional:** `google_fonts: ^6.2.1` en `pubspec.yaml`.

---

## Theme Management — ThemeCubit

### `features/settings/presentation/cubit/theme_cubit.dart`
```dart
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  static const _key = 'theme_mode';

  ThemeCubit() : super(ThemeMode.system) {
    _loadSavedTheme();
  }

  Future<void> _loadSavedTheme() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_key);
    if (saved == 'light')  emit(ThemeMode.light);
    if (saved == 'dark')   emit(ThemeMode.dark);
    if (saved == 'system') emit(ThemeMode.system);
  }

  Future<void> setTheme(ThemeMode mode) async {
    emit(mode);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode.name);
  }

  void toggleDarkLight() {
    setTheme(state == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark);
  }
}
```

### Conectar en `app.dart`
```dart
class MovieExplorerApp extends StatelessWidget {
  const MovieExplorerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (context, themeMode) {
        return MaterialApp.router(
          title: 'Movie Explorer',
          theme:      AppTheme.light,
          darkTheme:  AppTheme.dark,
          themeMode:  themeMode,             // ← reactivo
          routerConfig: AppRouter.router,
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
```

### Botón de toggle en la AppBar
```dart
// En MovieListPage AppBar → actions:
BlocBuilder<ThemeCubit, ThemeMode>(
  builder: (context, mode) => IconButton(
    icon: Icon(mode == ThemeMode.dark ? Icons.light_mode : Icons.dark_mode),
    onPressed: () => context.read<ThemeCubit>().toggleDarkLight(),
  ),
),
```

---

## Widgets Reutilizables — Shimmer Loading

### `core/widgets/movie_loading_grid.dart`
```dart
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

class MovieLoadingGrid extends StatelessWidget {
  const MovieLoadingGrid({super.key});

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 0.65,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemCount: 8,
      itemBuilder: (_, __) => const _ShimmerCard(),
    );
  }
}

class _ShimmerCard extends StatelessWidget {
  const _ShimmerCard();

  @override
  Widget build(BuildContext context) {
    final baseColor   = Theme.of(context).brightness == Brightness.dark
        ? Colors.grey[800]!
        : Colors.grey[300]!;
    final highlighted = Theme.of(context).brightness == Brightness.dark
        ? Colors.grey[700]!
        : Colors.grey[100]!;

    return Shimmer.fromColors(
      baseColor: baseColor,
      highlightColor: highlighted,
      child: Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                children: [
                  Container(height: 14, width: double.infinity, color: Colors.white),
                  const SizedBox(height: 6),
                  Container(height: 12, width: 80, color: Colors.white),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
```

---

## Widgets Reutilizables — Error Widget

### `core/widgets/movie_error_widget.dart`
```dart
import 'package:flutter/material.dart';

class MovieErrorWidget extends StatelessWidget {
  final String message;
  final VoidCallback? onRetry;

  const MovieErrorWidget({
    super.key,
    required this.message,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.wifi_off_rounded, size: 72, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              'Algo salió mal',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
```

---

## Animaciones de Transición (go_router)

```dart
// En AppRouter — usar CustomTransitionPage para fade+slide
GoRoute(
  path: '/movie/:id',
  pageBuilder: (context, state) {
    final id = int.parse(state.pathParameters['id']!);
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
              curve: Curves.easeOut,
            )),
            child: child,
          ),
        );
      },
    );
  },
),
```

---

## Responsividad — Adaptación a Tablet

```dart
// Usar LayoutBuilder para cambiar crossAxisCount según ancho
GridView.builder(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
    crossAxisCount: _crossAxisCount(context),
    childAspectRatio: 0.65,
    crossAxisSpacing: 12,
    mainAxisSpacing: 12,
  ),
  ...
)

int _crossAxisCount(BuildContext context) {
  final width = MediaQuery.of(context).size.width;
  if (width >= 900) return 4;  // tablet landscape
  if (width >= 600) return 3;  // tablet portrait
  return 2;                     // mobile
}
```

---

## Bonus — Hero Animation (poster)

```dart
// En MovieCard:
Hero(
  tag: 'movie_poster_${movie.id}',
  child: CachedNetworkImage(...),
)

// En MovieDetailPage (SliverAppBar → background):
Hero(
  tag: 'movie_poster_${movie.id}',
  child: CachedNetworkImage(imageUrl: movie.fullBackdropUrl, fit: BoxFit.cover),
)
```

---

## Dependencias adicionales

```yaml
# Agregar a pubspec.yaml
google_fonts: ^6.2.1
shimmer: ^3.0.0
shared_preferences: ^2.3.2
```

---

## Criterios de Completitud

- [ ] Paleta de colores personalizada aplicada (sin colores por defecto de Flutter)
- [ ] Fuente `Outfit` de Google Fonts cargando correctamente
- [ ] Tema oscuro completamente funcional y visualmente distinto
- [ ] Tema claro completamente funcional
- [ ] Toggle de tema persiste entre sesiones (SharedPreferences)
- [ ] Shimmer visible durante carga de lista (8 cards skeleton)
- [ ] Widget de error con icono + mensaje + botón retry
- [ ] Transición fade+slide al navegar al detalle
- [ ] Hero animation del poster al entrar al detalle
- [ ] Grid adapta columnas en pantalla > 600px (3 columnas)
- [ ] `flutter analyze` sin errores
- [ ] La app se ve premium en modo claro Y oscuro
