import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'app.dart';
import 'injection_container.dart' as di;
import 'features/movies/data/local/hive/movie_hive_model.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializar Hive
  await Hive.initFlutter();

  // Registrar adapters
  Hive.registerAdapter(MovieHiveModelAdapter());

  // Abrir boxes
  await Hive.openBox<MovieHiveModel>('favorites');
  await Hive.openBox<MovieHiveModel>('popular_cache');

  await di.initDependencies();
  
  runApp(const MovieExplorerApp());
}
