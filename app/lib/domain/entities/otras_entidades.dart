import 'reporte.dart';

/// Números del resumen de la pantalla de inicio.
class Estadisticas {
  const Estadisticas({
    required this.perdidos,
    required this.encontrados,
    required this.resueltos,
  });

  final int perdidos;
  final int encontrados;
  final int resueltos;
}

/// Mensaje de alguien que cree que el objeto es suyo o que lo encontró.
/// Incluye los datos de contacto porque solo lo ve el autor del reporte (RN-11).
class Respuesta {
  const Respuesta({
    required this.id,
    required this.mensaje,
    required this.creadoEn,
    required this.matricula,
    required this.nombre,
    required this.telefono,
    required this.correo,
  });

  final int id;
  final String mensaje;
  final DateTime creadoEn;
  final String matricula;
  final String nombre;
  final String? telefono;
  final String? correo;
}

/// Coordenadas que entrega el GPS.
class Coordenadas {
  const Coordenadas(this.latitud, this.longitud, {this.precision});

  final double latitud;
  final double longitud;

  /// Margen de error en metros.
  final double? precision;
}

/// Un reporte que el alumno sigue. Se guarda en SQLite (tabla favoritos)
/// para verlo aunque no haya conexión.
class Favorito {
  const Favorito({
    required this.reporteId,
    required this.titulo,
    required this.tipo,
    required this.categoria,
    required this.lugar,
    required this.fotoUrl,
    required this.fechaEvento,
    required this.estado,
    required this.guardadoEn,
  });

  /// Crea el favorito a partir del reporte que se está viendo.
  factory Favorito.deReporte(Reporte reporte, {DateTime? ahora}) => Favorito(
    reporteId: reporte.id,
    titulo: reporte.titulo,
    tipo: reporte.tipo,
    categoria: reporte.categoria,
    lugar: reporte.lugar,
    fotoUrl: reporte.fotoUrl,
    fechaEvento: reporte.fechaEvento,
    estado: reporte.estado,
    guardadoEn: ahora ?? DateTime.now(),
  );

  final int reporteId;
  final String titulo;
  final TipoReporte tipo;
  final String categoria;
  final String lugar;
  final String? fotoUrl;
  final DateTime fechaEvento;
  final EstadoReporte estado;
  final DateTime guardadoEn;
}

/// Filtros para pedir la lista de reportes al servidor.
class FiltroReportes {
  const FiltroReportes({
    this.tipo,
    this.categoriaId,
    this.texto,
    this.matricula,
    this.incluirResueltos = false,
    this.ids,
  });

  final TipoReporte? tipo;
  final int? categoriaId;
  final String? texto;

  /// Solo los reportes de este alumno.
  final String? matricula;
  final bool incluirResueltos;

  /// Solo estos reportes (para refrescar los favoritos).
  final List<int>? ids;
}
