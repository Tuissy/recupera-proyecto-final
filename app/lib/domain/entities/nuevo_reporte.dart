import 'reporte.dart';

/// Lo que el alumno llenó en el formulario "Reportar".
/// Se envía al servidor o, si no hay conexión, se guarda como borrador.
class NuevoReporte {
  const NuevoReporte({
    required this.tipo,
    required this.titulo,
    required this.descripcion,
    required this.categoriaId,
    required this.categoria,
    required this.fechaEvento,
    required this.lugar,
    this.latitud,
    this.longitud,
    this.ofreceRecompensa = false,
    this.recompensa = 0,
    this.entregadoOficina = false,
    this.rutaFoto,
  });

  final TipoReporte tipo;
  final String titulo;
  final String descripcion;
  final int? categoriaId;

  /// Nombre de la categoría (para mostrar el borrador sin conexión).
  final String categoria;
  final DateTime fechaEvento;
  final String? lugar;
  final double? latitud;
  final double? longitud;
  final bool ofreceRecompensa;
  final double recompensa;
  final bool entregadoOficina;

  /// Ruta de la foto en el teléfono.
  final String? rutaFoto;

  NuevoReporte copyWith({String? rutaFoto}) => NuevoReporte(
    tipo: tipo,
    titulo: titulo,
    descripcion: descripcion,
    categoriaId: categoriaId,
    categoria: categoria,
    fechaEvento: fechaEvento,
    lugar: lugar,
    latitud: latitud,
    longitud: longitud,
    ofreceRecompensa: ofreceRecompensa,
    recompensa: recompensa,
    entregadoOficina: entregadoOficina,
    rutaFoto: rutaFoto ?? this.rutaFoto,
  );
}

/// Un reporte que no se pudo enviar y quedó guardado en SQLite (tabla borradores).
class Borrador {
  const Borrador({
    required this.id,
    required this.datos,
    required this.guardadoEn,
    this.ultimoError,
  });

  final int id;
  final NuevoReporte datos;
  final DateTime guardadoEn;

  /// Por qué falló el último intento de envío.
  final String? ultimoError;
}
