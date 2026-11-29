import '../../core/util/formatos.dart';
import '../../domain/entities/nuevo_reporte.dart';
import '../../domain/entities/reporte.dart';
import '../../domain/repositories/repositorios.dart';
import 'base_datos_local.dart';

/// Entidad 3 de SQLite: reportes que no se pudieron enviar (RN-12).
class BorradoresSqliteRepository implements BorradoresRepository {
  BorradoresSqliteRepository(this._base);

  final BaseDatosLocal _base;

  @override
  Future<List<Borrador>> todos() async {
    final db = await _base.db;
    final filas = await db.query('borradores', orderBy: 'guardado_en DESC');
    return filas
        .map(
          (f) => Borrador(
            id: f['id'] as int,
            guardadoEn: DateTime.parse(f['guardado_en'] as String),
            ultimoError: f['ultimo_error'] as String?,
            datos: NuevoReporte(
              tipo: TipoReporte.desdeTexto(f['tipo'] as String),
              titulo: f['titulo'] as String,
              descripcion: f['descripcion'] as String,
              categoriaId: f['categoria_id'] as int,
              categoria: f['categoria'] as String,
              fechaEvento: DateTime.parse(f['fecha_evento'] as String),
              lugar: f['lugar'] as String,
              latitud: f['latitud'] as double?,
              longitud: f['longitud'] as double?,
              // SQLite no tiene booleanos: se guardan como 0 o 1.
              ofreceRecompensa: f['ofrece_recompensa'] == 1,
              recompensa: (f['recompensa'] as num).toDouble(),
              entregadoOficina: f['entregado_oficina'] == 1,
              rutaFoto: f['ruta_foto'] as String?,
            ),
          ),
        )
        .toList();
  }

  /// INSERT del borrador; regresa el id que asignó SQLite.
  @override
  Future<int> guardar(NuevoReporte d, {String? error}) async {
    final db = await _base.db;
    return db.insert('borradores', {
      'tipo': d.tipo.name,
      'titulo': d.titulo.trim(),
      'descripcion': d.descripcion.trim(),
      'categoria_id': d.categoriaId,
      'categoria': d.categoria,
      'fecha_evento': Formatos.fechaIso(d.fechaEvento),
      'lugar': d.lugar,
      'latitud': d.latitud,
      'longitud': d.longitud,
      'ofrece_recompensa': d.ofreceRecompensa ? 1 : 0,
      'recompensa': d.recompensa,
      'entregado_oficina': d.entregadoOficina ? 1 : 0,
      'ruta_foto': d.rutaFoto,
      'guardado_en': DateTime.now().toIso8601String(),
      'ultimo_error': error,
    });
  }

  @override
  Future<void> marcarError(int id, String error) async {
    final db = await _base.db;
    await db.update(
      'borradores',
      {'ultimo_error': error},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  @override
  Future<void> borrar(int id) async {
    final db = await _base.db;
    await db.delete('borradores', where: 'id = ?', whereArgs: [id]);
  }
}
