/// Datos del alumno que usa la app. Se guardan en el archivo plano
/// perfil.json del teléfono (ver PerfilArchivoRepository).
class Perfil {
  const Perfil({
    required this.nombre,
    required this.matricula,
    required this.telefono,
    required this.correo,
    required this.servidor,
    required this.registradoEnServidor,
  });

  /// Perfil sin datos, con la dirección del servidor por defecto.
  const Perfil.vacio({required this.servidor})
    : nombre = '',
      matricula = '',
      telefono = '',
      correo = '',
      registradoEnServidor = false;

  final String nombre;
  final String matricula;
  final String telefono;
  final String correo;

  /// Dirección del servicio web, por ejemplo http://10.0.2.2:3000.
  final String servidor;

  /// true si el servidor ya conoce este perfil.
  final bool registradoEnServidor;

  /// RN-02: para publicar o responder se necesita nombre y matrícula.
  bool get completo =>
      nombre.trim().length >= 3 && RegExp(r'^\d{8}$').hasMatch(matricula);

  /// Iniciales para el avatar, por ejemplo "VC".
  String get iniciales {
    final partes = nombre
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (partes.isEmpty) return '?';
    return partes.take(2).map((p) => p[0].toUpperCase()).join();
  }

  Perfil copyWith({
    String? nombre,
    String? matricula,
    String? telefono,
    String? correo,
    String? servidor,
    bool? registradoEnServidor,
  }) {
    return Perfil(
      nombre: nombre ?? this.nombre,
      matricula: matricula ?? this.matricula,
      telefono: telefono ?? this.telefono,
      correo: correo ?? this.correo,
      servidor: servidor ?? this.servidor,
      registradoEnServidor: registradoEnServidor ?? this.registradoEnServidor,
    );
  }
}
