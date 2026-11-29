/// ¿El objeto se perdió o se encontró?
enum TipoReporte {
  perdido('Perdido'),
  encontrado('Encontrado');

  const TipoReporte(this.etiqueta);

  /// Texto para mostrar en pantalla.
  final String etiqueta;

  /// Convierte el texto que manda el servidor ("perdido"/"encontrado").
  static TipoReporte desdeTexto(String texto) =>
      texto == 'encontrado' ? TipoReporte.encontrado : TipoReporte.perdido;
}

/// Abierto mientras se busca al dueño; resuelto cuando el objeto ya regresó.
enum EstadoReporte {
  abierto,
  resuelto;

  static EstadoReporte desdeTexto(String texto) =>
      texto == 'resuelto' ? EstadoReporte.resuelto : EstadoReporte.abierto;
}

/// Un objeto perdido o encontrado publicado en el servidor.
class Reporte {
  const Reporte({
    required this.id,
    required this.tipo,
    required this.titulo,
    required this.descripcion,
    required this.categoriaId,
    required this.categoria,
    required this.categoriaIcono,
    required this.matricula,
    required this.autor,
    required this.fechaEvento,
    required this.lugar,
    required this.latitud,
    required this.longitud,
    required this.ofreceRecompensa,
    required this.recompensa,
    required this.entregadoOficina,
    required this.fotoUrl,
    required this.estado,
    required this.creadoEn,
    required this.resueltoEn,
    required this.respuestas,
  });

  final int id;
  final TipoReporte tipo;
  final String titulo;
  final String descripcion;
  final int categoriaId;
  final String categoria;
  final String categoriaIcono;

  /// Matrícula de quien lo publicó.
  final String matricula;
  final String autor;

  /// Día en que se perdió o encontró el objeto.
  final DateTime fechaEvento;
  final String lugar;
  final double? latitud;
  final double? longitud;
  final bool ofreceRecompensa;
  final double recompensa;
  final bool entregadoOficina;

  /// Dirección completa de la foto en el servidor, o null si no tiene.
  final String? fotoUrl;
  final EstadoReporte estado;
  final DateTime creadoEn;
  final DateTime? resueltoEn;

  /// Cuántas respuestas ha recibido.
  final int respuestas;

  bool get tieneUbicacion => latitud != null && longitud != null;
  bool get abierto => estado == EstadoReporte.abierto;

  /// true si el reporte lo publicó el alumno con esa matrícula.
  bool esDe(String? matricula) =>
      matricula != null && matricula == this.matricula;
}
