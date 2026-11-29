import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import '../core/theme/app_theme.dart';
import 'navigation/rutas.dart';

/// Widget raíz: tema, idioma español y rutas con nombre.
class RecuperaApp extends StatelessWidget {
  const RecuperaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Recupera',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.claro(),
      // Calendarios, botones y textos del sistema en español.
      locale: const Locale('es', 'MX'),
      supportedLocales: const [Locale('es', 'MX'), Locale('es')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      // Sin el efecto de "estirar" la pantalla al llegar al final de una lista.
      scrollBehavior: const MaterialScrollBehavior().copyWith(
        overscroll: false,
      ),
      initialRoute: Rutas.inicio,
      onGenerateRoute: Rutas.generar,
    );
  }
}
