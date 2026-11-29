import 'package:flutter/material.dart';

/// Paleta de Recupera: el naranja de la Anáhuac, azul marino y un fondo crema.
/// Los objetos perdidos usan rojo terracota y los encontrados, verde.
abstract final class Colores {
  static const naranja = Color(0xFFE5601A);
  static const naranjaSuave = Color(0xFFFDE6D6);
  static const marino = Color(0xFF14213D);
  static const gris = Color(0xFF5B6475);
  static const crema = Color(0xFFFFF9F3);
  static const borde = Color(0xFFEADFD5);

  static const perdido = Color(0xFFC0392B);
  static const perdidoSuave = Color(0xFFFBE3DE);
  static const encontrado = Color(0xFF1E7D4F);
  static const encontradoSuave = Color(0xFFDDF2E6);
}

/// Tema visual de toda la app (Material 3).
abstract final class AppTheme {
  static ThemeData claro() {
    final esquema = ColorScheme.fromSeed(
      seedColor: Colores.naranja,
      primary: Colores.naranja,
      secondary: Colores.marino,
      surface: Colores.crema,
    );
    final bordeCampo = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: const BorderSide(color: Colores.borde),
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: esquema,
      scaffoldBackgroundColor: Colores.crema,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colores.crema,
        foregroundColor: Colores.marino,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w800,
          color: Colores.marino,
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: Colores.borde),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: bordeCampo,
        enabledBorder: bordeCampo,
        focusedBorder: bordeCampo.copyWith(
          borderSide: const BorderSide(color: Colores.naranja, width: 2),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 52),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: const StadiumBorder(),
          side: const BorderSide(color: Colores.borde),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: Colores.naranja,
        foregroundColor: Colors.white,
        shape: StadiumBorder(),
      ),
      navigationBarTheme: const NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: Colores.naranjaSuave,
      ),
      chipTheme: const ChipThemeData(
        side: BorderSide(color: Colores.borde),
        shape: StadiumBorder(),
      ),
      snackBarTheme: const SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}
