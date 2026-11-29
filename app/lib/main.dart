import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';

import 'core/di/app_dependencies.dart';
import 'presentation/app.dart';

/// Punto de entrada: prepara el español de México, crea las dependencias
/// (archivo de perfil, SQLite, servicio web, cámara y GPS) y abre la app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es_MX');
  Intl.defaultLocale = 'es_MX';

  final dependencias = await AppDependencies.crear();
  runApp(AppScope(dependencias: dependencias, child: const RecuperaApp()));
}
