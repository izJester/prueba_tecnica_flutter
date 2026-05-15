# Movie Explorer 🎬

Una aplicación en Flutter que muestra películas populares usando [The Movie DB API](https://developers.themoviedb.org/), con búsqueda, vista de detalles y favoritos locales.

## Tecnologías Utilizadas (Tech Stack)

- **Flutter** 3.x | **Dart** 3.x
- **Gestión de Estado:** flutter_bloc (Patrón BLoC)
- **Arquitectura:** Clean Architecture (Domain / Data / Presentation)
- **Peticiones HTTP:** Dio con interceptores
- **Persistencia Local:** Hive
- **Navegación:** go_router
- **Inyección de Dependencias:** get_it

---

## Instalación y Ejecución

### 1. Prerrequisitos

- Flutter 3.17 o superior (`flutter --version`)
- Una [clave de API de TMDB](https://www.themoviedb.org/settings/api) (cuenta gratuita)

### 2. Clonar e instalar dependencias

```bash
git clone <repo-url>
cd movie_explorer
flutter pub get
```

### 3. Configurar tu clave de API

Copia el archivo env de ejemplo y añade tu clave:

```bash
cp .env.json.example .env.json
```

Luego abre `.env.json` y reemplaza el texto provisorio:

```json
{
  "TMDB_API_KEY": "tu_clave_de_api_real_aqui"
}
```

> ⚠️ `.env.json` está ignorado en git — tu clave nunca será subida al repositorio.

### 4. Ejecutar la aplicación

**Mediante VS Code:** Presiona `F5` (la configuración de inicio ya está preparada).

**Mediante terminal:**
```bash
flutter run --dart-define-from-file=.env.json
```

**Construir APK de lanzamiento (release):**
```bash
flutter build apk --dart-define-from-file=.env.json
```

---

## Estructura del Proyecto

```
lib/
├── core/
│   ├── constants/   # Endpoints de la API y URLs base
│   ├── error/       # Fallos y Excepciones
│   ├── network/     # Cliente Dio con interceptores
│   ├── router/      # Configuración de go_router
│   ├── theme/       # Temas Claro y Oscuro
│   └── usecase/     # Interfaz base de Casos de Uso (UseCase)
├── features/
│   └── movies/
│       ├── data/         # Modelos, fuentes de datos, impl. del repositorio
│       ├── domain/       # Entidades, interfaz del repositorio, casos de uso
│       └── presentation/ # BLoC, páginas, widgets
├── app.dart              # MaterialApp.router
├── injection_container.dart  # Configuración de dependencias (get_it)
└── main.dart             # Punto de entrada
```

---

## Pantallas Disponibles

| Pantalla | Ruta | Descripción |
|----------|------|-------------|
| Lista de Películas | `/` | Cuadrícula de películas populares con scroll infinito |
| Detalles de Película | `/movie/:id` | Detalle completo con imagen de fondo, géneros y puntuación |
| Favoritos | `/favorites` | Películas guardadas localmente (persiste sin conexión) |
