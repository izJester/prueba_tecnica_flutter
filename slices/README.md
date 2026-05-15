# Movie Explorer — Slices Verticales

Este directorio contiene la descomposición del proyecto en **slices verticales**.
Cada slice cubre la solución de punta a punta: arquitectura, capa de datos (back/API/persistencia) y capa de presentación (UI/front).

| # | Slice | Descripción |
|---|-------|-------------|
| 01 | [Fundación & Arquitectura](./slice_01_foundation/slice.md) | Setup del proyecto, Clean Architecture, inyección de dependencias, variables de entorno |
| 02 | [Movie List](./slice_02_movie_list/slice.md) | Endpoint popular movies, repositorio, BLoC/Riverpod, pantalla de lista con cards |
| 03 | [Search](./slice_03_search/slice.md) | Endpoint search, debounce, estado de búsqueda, barra integrada en UI |
| 04 | [Movie Detail](./slice_04_movie_detail/slice.md) | Endpoint movie detail, pantalla dedicada, navegación tipada |
| 05 | [Local Persistence](./slice_05_persistence/slice.md) | Hive/SQLite, favoritos, cache offline |
| 06 | [UX Polish & Theming](./slice_06_ux_theming/slice.md) | Tema claro/oscuro, loading/error states, responsividad, widgets reutilizables |

> **Orden sugerido de ejecución:** 01 → 02 → 03 → 04 → 05 → 06
