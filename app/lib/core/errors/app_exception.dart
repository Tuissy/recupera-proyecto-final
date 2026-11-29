/// Error que la app sabe explicar al usuario en español.
///
/// Las capas de datos convierten los errores técnicos (sin internet, código
/// HTTP 400, JSON inválido...) en un [AppException] con un mensaje claro.
class AppException implements Exception {
  const AppException(
    this.mensaje, {
    this.detalles = const {},
    this.sinConexion = false,
    this.codigo,
  });

  /// Mensaje que se muestra en pantalla.
  final String mensaje;

  /// Errores por campo que manda el servidor, por ejemplo {'foto': '...'}.
  final Map<String, String> detalles;

  /// true si no se pudo hablar con el servidor (sin internet o apagado).
  final bool sinConexion;

  /// Código HTTP de la respuesta, si lo hubo.
  final int? codigo;

  @override
  String toString() => mensaje;
}
