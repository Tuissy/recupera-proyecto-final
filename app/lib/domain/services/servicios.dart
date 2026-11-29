// Contratos de los gadgets del teléfono (cámara y GPS) y del manejo de fotos.

import '../entities/otras_entidades.dart';

/// De dónde sale la foto.
enum OrigenFoto { camara, galeria }

/// Gadget 1: cámara (o galería) para la foto del objeto.
abstract interface class CamaraService {
  /// Ruta de la foto elegida, o null si el alumno canceló.
  Future<String?> tomarFoto(OrigenFoto origen);
}

/// Qué puede hacer el usuario para que el GPS funcione.
enum AccionUbicacion { ninguna, encenderGps, abrirAjustesDeLaApp }

/// Error del GPS con la acción sugerida para resolverlo.
class UbicacionException implements Exception {
  const UbicacionException(
    this.mensaje, {
    this.accion = AccionUbicacion.ninguna,
  });

  final String mensaje;
  final AccionUbicacion accion;

  @override
  String toString() => mensaje;
}

/// Gadget 2: GPS para saber dónde se perdió o encontró el objeto.
abstract interface class UbicacionService {
  /// Lanza [UbicacionException] si el GPS está apagado, sin permiso o tarda demasiado.
  Future<Coordenadas> obtenerUbicacion();

  /// Abre los ajustes del teléfono que corresponden a la acción.
  Future<void> abrirAjustes(AccionUbicacion accion);
}

/// Copia las fotos de los borradores a una carpeta propia de la app, porque
/// la foto que entrega la cámara vive en una carpeta temporal.
abstract interface class AlmacenFotos {
  Future<String> conservar(String rutaTemporal);
  Future<void> borrar(String ruta);
}
