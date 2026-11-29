import 'package:http/http.dart' as http;

import '../../core/util/formatos.dart';
import '../../domain/entities/categoria.dart';
import '../../domain/entities/nuevo_reporte.dart';
import '../../domain/entities/otras_entidades.dart';
import '../../domain/entities/perfil.dart';
import '../../domain/entities/reporte.dart';
import '../../domain/repositories/repositorios.dart';
import 'api_client.dart';
import 'mapeo_json.dart';

/// Comunicación web: implementa [ReportesRepository] consumiendo el servicio
/// web de Node.js, que guarda y consulta la información en PostgreSQL.
class ReportesApiRepository implements ReportesRepository {
  ReportesApiRepository(this._api);

  final ApiClient _api;

  List<Map<String, dynamic>> _lista(dynamic json) =>
      (json as List).cast<Map<String, dynamic>>();

  Reporte _reporte(dynamic json) =>
      MapeoJson.reporte(json as Map<String, dynamic>, _api.urlCompleta);

  @override
  Future<Estadisticas> estadisticas() async => MapeoJson.estadisticas(
    await _api.get('/api/estadisticas') as Map<String, dynamic>,
  );

  @override
  Future<List<Categoria>> categorias() async => _lista(
    await _api.get('/api/categorias'),
  ).map(MapeoJson.categoria).toList();

  /// GET /api/reportes con los filtros como parámetros de la URL.
  @override
  Future<List<Reporte>> listar(FiltroReportes filtro) async {
    final consulta = <String, String>{
      if (filtro.tipo != null) 'tipo': filtro.tipo!.name,
      if (filtro.categoriaId != null) 'categoria': '${filtro.categoriaId}',
      if (filtro.texto != null && filtro.texto!.trim().isNotEmpty)
        'q': filtro.texto!.trim(),
      if (filtro.matricula != null) 'matricula': filtro.matricula!,
      if (filtro.incluirResueltos) 'estado': 'todos',
      if (filtro.ids != null) 'ids': filtro.ids!.join(','),
    };
    final json = await _api.get('/api/reportes', consulta: consulta);
    return _lista(json).map(_reporte).toList();
  }

  @override
  Future<Reporte> obtener(int id) async =>
      _reporte(await _api.get('/api/reportes/$id'));

  /// POST /api/reportes como formulario multipart, con la foto si la hay.
  @override
  Future<Reporte> publicar(
    NuevoReporte nuevo, {
    required String matricula,
  }) async {
    final campos = <String, String>{
      'tipo': nuevo.tipo.name,
      'titulo': nuevo.titulo.trim(),
      'descripcion': nuevo.descripcion.trim(),
      'categoriaId': '${nuevo.categoriaId}',
      'matricula': matricula,
      'fechaEvento': Formatos.fechaIso(nuevo.fechaEvento),
      'lugar': nuevo.lugar ?? '',
      if (nuevo.latitud != null) 'latitud': '${nuevo.latitud}',
      if (nuevo.longitud != null) 'longitud': '${nuevo.longitud}',
      'ofreceRecompensa': '${nuevo.ofreceRecompensa}',
      'recompensa': nuevo.recompensa.toStringAsFixed(0),
      'entregadoOficina': '${nuevo.entregadoOficina}',
    };
    final json = await _api.enviarFormulario(
      '/api/reportes',
      campos,
      rutaArchivo: nuevo.rutaFoto,
    );
    return _reporte(json);
  }

  @override
  Future<Reporte> resolver(int id, {required String matricula}) async =>
      _reporte(
        await _api.enviarJson(
          'PATCH',
          '/api/reportes/$id/resolver',
          matricula: matricula,
        ),
      );

  @override
  Future<List<Respuesta>> respuestas(
    int id, {
    required String matricula,
  }) async {
    final json = await _api.get(
      '/api/reportes/$id/respuestas',
      matricula: matricula,
    );
    return _lista(json).map(MapeoJson.respuesta).toList();
  }

  @override
  Future<void> responder(
    int id, {
    required String matricula,
    required String mensaje,
  }) async {
    await _api.enviarJson(
      'POST',
      '/api/reportes/$id/respuestas',
      cuerpo: {'matricula': matricula, 'mensaje': mensaje.trim()},
    );
  }

  /// POST /api/usuarios: el servidor crea o actualiza el perfil (upsert).
  @override
  Future<void> registrarUsuario(Perfil perfil) async {
    await _api.enviarJson(
      'POST',
      '/api/usuarios',
      cuerpo: {
        'matricula': perfil.matricula,
        'nombre': perfil.nombre.trim(),
        'telefono': perfil.telefono.trim(),
        'correo': perfil.correo.trim(),
      },
    );
  }

  /// Prueba otra dirección sin cambiar la actual (pantalla de Perfil).
  @override
  Future<bool> probarConexion(String urlServidor) async {
    try {
      final base = urlServidor.trim().replaceAll(RegExp(r'/+$'), '');
      final respuesta = await http
          .get(Uri.parse('$base/api/salud'))
          .timeout(const Duration(seconds: 5));
      return respuesta.statusCode == 200;
    } catch (_) {
      return false;
    }
  }
}
