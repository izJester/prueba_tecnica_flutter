# Slice 01 — Fundación & Arquitectura

## Objetivo
Establecer la base del proyecto: estructura de carpetas, Clean Architecture en 3 capas, inyección de dependencias, cliente HTTP configurado y variables de entorno seguras. Todo lo demás se construye sobre este slice.

---

## Arquitectura

### Capas (Clean Architecture)

```
lib/
├── core/                       # Transversal a toda la app
│   ├── constants/
│   │   └── api_constants.dart  # Base URL, endpoints, image base
│   ├── error/
│   │   ├── exceptions.dart     # ServerException, CacheException
│   │   └── failures.dart       # ServerFailure, CacheFailure (para Either)
│   ├── network/
│   │   └── dio_client.dart     # Instancia Dio + interceptors
│   └── usecase/
│       └── usecase.dart        # Interface base: call(Params)
│
├── features/                   # Cada feature = un slice
│   └── movies/                 # Expandido en slices 02-05
│
└── main.dart                   # Entry point + setup de providers/DI
```

### Patrón de cada feature (slices 02-05)

```
features/<feature>/
├── data/
│   ├── datasources/
│   │   ├── remote/  <movie>_remote_datasource.dart
│   │   └── local/   <movie>_local_datasource.dart
│   ├── models/      <movie>_model.dart  (extiende Entity + fromJson/toJson)
│   └── repositories/<movie>_repository_impl.dart
│
├── domain/
│   ├── entities/    <movie>_entity.dart  (POJO puro, sin Flutter)
│   ├── repositories/<movie>_repository.dart  (interface)
│   └── usecases/    get_<action>.dart
│
└── presentation/
    ├── bloc/        <movie>_bloc.dart / _event.dart / _state.dart
    │   ─ o bien ─
    │   provider/    <movie>_notifier.dart (si se usa Riverpod)
    ├── pages/       <movie>_page.dart
    └── widgets/     (widgets propios de este feature)
```

---

## Capa de Datos — Core

### `core/constants/api_constants.dart`
```dart
class ApiConstants {
  static const String baseUrl    = 'https://api.themoviedb.org/3';
  static const String imageBase  = 'https://image.tmdb.org/t/p/w500';
  static const String apiKeyEnv  = String.fromEnvironment('TMDB_API_KEY');

  // Endpoints
  static const String popularMovies = '/movie/popular';
  static const String searchMovies  = '/search/movie';
  static String movieDetail(int id) => '/movie/$id';
}
```

> **Seguridad:** La API key se inyecta en tiempo de compilación con `--dart-define=TMDB_API_KEY=<key>` y **nunca** se sube al repositorio.

### `core/network/dio_client.dart`
```dart
import 'package:dio/dio.dart';
import '../constants/api_constants.dart';

class DioClient {
  static Dio get instance {
    final dio = Dio(BaseOptions(
      baseUrl: ApiConstants.baseUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ));

    // Interceptor: adjunta api_key en cada request
    dio.interceptors.add(InterceptorsWrapper(
      onRequest: (options, handler) {
        options.queryParameters['api_key'] = ApiConstants.apiKeyEnv;
        options.queryParameters['language'] = 'es-MX'; // o 'en-US'
        handler.next(options);
      },
    ));

    return dio;
  }
}
```

### `core/error/exceptions.dart`
```dart
class ServerException implements Exception {
  final String message;
  const ServerException(this.message);
}

class CacheException implements Exception {
  final String message;
  const CacheException(this.message);
}
```

### `core/error/failures.dart`
```dart
abstract class Failure {
  final String message;
  const Failure(this.message);
}

class ServerFailure extends Failure {
  const ServerFailure(super.message);
}

class CacheFailure extends Failure {
  const CacheFailure(super.message);
}
```

### `core/usecase/usecase.dart`
```dart
abstract class UseCase<Type, Params> {
  Future<Type> call(Params params);
}

class NoParams {}
```

---

## Inyección de Dependencias

Usar **`get_it`** como service locator. Inicializar antes de `runApp`.

### `injection_container.dart` (en `lib/`)
```dart
import 'package:get_it/get_it.dart';
import 'core/network/dio_client.dart';
// Importar datasources, repos y usecases de cada feature

final sl = GetIt.instance;

Future<void> initDependencies() async {
  // Core
  sl.registerLazySingleton(() => DioClient.instance);

  // Features — registrar en cada slice
}
```

### `main.dart`
```dart
import 'package:flutter/material.dart';
import 'injection_container.dart' as di;
import 'app.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await di.initDependencies();
  runApp(const MovieExplorerApp());
}
```

---

## Dependencias (`pubspec.yaml`)

```yaml
dependencies:
  flutter:
    sdk: flutter

  # Networking
  dio: ^5.4.3+1

  # State Management (elegir uno)
  flutter_bloc: ^8.1.5         # si se usa BLoC
  # flutter_riverpod: ^2.5.1   # alternativa con Riverpod

  # DI
  get_it: ^7.7.0

  # Functional programming (Either / Option)
  dartz: ^0.10.1

  # Local Persistence (slice 05)
  hive_flutter: ^1.1.0

  # UI helpers
  cached_network_image: ^3.3.1
  shimmer: ^3.0.0
  go_router: ^13.2.0

dev_dependencies:
  flutter_test:
    sdk: flutter
  hive_generator: ^2.0.1
  build_runner: ^2.4.9
  bloc_test: ^9.1.7
  mocktail: ^1.0.4
```

---

## Capa de Presentación — App Shell

### `app.dart`
```dart
import 'package:flutter/material.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';

class MovieExplorerApp extends StatelessWidget {
  const MovieExplorerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Movie Explorer',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system, // expandido en slice 06
      routerConfig: AppRouter.router,
    );
  }
}
```

---

## Criterios de Completitud

- [ ] `flutter create movie_explorer` ejecutado y proyecto limpio
- [ ] Estructura de carpetas creada
- [ ] `pubspec.yaml` con todas las dependencias del proyecto
- [ ] `DioClient` con interceptor de api_key funcionando
- [ ] `Failure` / `Exception` definidos
- [ ] `get_it` inicializado y corriendo sin errores
- [ ] `flutter run --dart-define=TMDB_API_KEY=<key>` levanta la app (pantalla en blanco es OK aquí)
- [ ] Linting con `flutter analyze` sin errores críticos
