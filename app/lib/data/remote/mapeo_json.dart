import '../../domain/entities/categoria.dart';
import '../../domain/entities/otras_entidades.dart';
import '../../domain/entities/reporte.dart';

/// Convierte el JSON del servicio web en entidades del dominio.
/// Si el servidor cambia un nombre de campo, solo se ajusta este archivo.
abstract final class MapeoJson {
  /// [urlCompleta] convierte "/fotos/x.jpg" en la dirección completa.
  static Reporte reporte(
    Map<String, dynamic> j,
    String? Function(String?) urlCompleta,
  ) {
    return Reporte(
      id: j['id'] as int,
      tipo: TipoReporte.desdeTexto(j['tipo'] as String),
      titulo: j['titulo'] as String,
      descripcion: j['descripcion'] as String? ?? '',
      categoriaId: j['categoriaId'] as int,
      categoria: j['categoria'] as String,
      categoriaIcono: j['categoriaIcono'] as String? ?? 'otros',
      matricula: j['matricula'] as String,
      autor: j['autor'] as String,
      fechaEvento: DateTime.parse(j['fechaEvento'] as String),
      lugar: j['lugar'] as String,
      latitud: (j['latitud'] as num?)?.toDouble(),
      longitud: (j['longitud'] as num?)?.toDouble(),
      ofreceRecompensa: j['ofreceRecompensa'] as bool? ?? false,
      recompensa: (j['recompensa'] as num? ?? 0).toDouble(),
      entregadoOficina: j['entregadoOficina'] as bool? ?? false,
      fotoUrl: urlCompleta(j['fotoUrl'] as String?),
      estado: EstadoReporte.desdeTexto(j['estado'] as String),
      creadoEn: DateTime.parse(j['creadoEn'] as String).toLocal(),
      resueltoEn: j['resueltoEn'] == null
          ? null
          : DateTime.parse(j['resueltoEn'] as String).toLocal(),
      respuestas: j['respuestas'] as int? ?? 0,
    );
  }

  static Categoria categoria(Map<String, dynamic> j) => Categoria(
    id: j['id'] as int,
    nombre: j['nombre'] as String,
    icono: j['icono'] as String,
    abiertos: j['abiertos'] as int? ?? 0,
  );

  static Respuesta respuesta(Map<String, dynamic> j) => Respuesta(
    id: j['id'] as int,
    mensaje: j['mensaje'] as String,
    creadoEn: DateTime.parse(j['creadoEn'] as String).toLocal(),
    matricula: j['matricula'] as String,
    nombre: j['nombre'] as String,
    telefono: j['telefono'] as String?,
    correo: j['correo'] as String?,
  );

  static Estadisticas estadisticas(Map<String, dynamic> j) => Estadisticas(
    perdidos: j['perdidos'] as int,
    encontrados: j['encontrados'] as int,
    resueltos: j['resueltos'] as int,
  );
}
