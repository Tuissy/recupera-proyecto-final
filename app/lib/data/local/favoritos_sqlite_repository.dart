import 'package:sqflite/sqflite.dart';

import '../../core/util/formatos.dart';
import '../../domain/entities/otras_entidades.dart';
import '../../domain/entities/reporte.dart';
import '../../domain/repositories/repositorios.dart';
import 'base_datos_local.dart';

/// Entidad 2 de SQLite: reportes que el alumno sigue.
class FavoritosSqliteRepository implements FavoritosRepository {
  FavoritosSqliteRepository(this._base);

  final BaseDatosLocal _base;

  Favorito _desdeFila(Map<String, Object?> f) => Favorito(
    reporteId: f['reporte_id'] as int,
    titulo: f['titulo'] as String,
    tipo: TipoReporte.desdeTexto(f['tipo'] as String),
    categoria: f['categoria'] as String,
    lugar: f['lugar'] as String,
    fotoUrl: f['foto_url'] as String?,
    fechaEvento: DateTime.parse(f['fecha_evento'] as String),
    estado: EstadoReporte.desdeTexto(f['estado'] as String),
    guardadoEn: DateTime.parse(f['guardado_en'] as String),
  );

  @override
  Future<List<Favorito>> todos() async {
    final db = await _base.db;
    final filas = await db.query('favoritos', orderBy: 'guardado_en DESC');
    return filas.map(_desdeFila).toList();
  }

  @override
  Future<bool> existe(int reporteId) async {
    final db = await _base.db;
    final filas = await db.query(
      'favoritos',
      where: 'reporte_id = ?',
      whereArgs: [reporteId],
      limit: 1,
    );
    return filas.isNotEmpty;
  }

  @override
  Future<void> guardar(Favorito f) async {
    final db = await _base.db;
    await db.insert('favoritos', {
      'reporte_id': f.reporteId,
      'titulo': f.titulo,
      'tipo': f.tipo.name,
      'categoria': f.categoria,
      'lugar': f.lugar,
      'foto_url': f.fotoUrl,
      'fecha_evento': Formatos.fechaIso(f.fechaEvento),
      'estado': f.estado.name,
      'guardado_en': f.guardadoEn.toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> quitar(int reporteId) async {
    final db = await _base.db;
    await db.delete(
      'favoritos',
      where: 'reporte_id = ?',
      whereArgs: [reporteId],
    );
  }

  /// Si el dueño marcó el reporte como resuelto, el favorito también cambia.
  @override
  Future<void> actualizarDesde(List<Reporte> reportes) async {
    final db = await _base.db;
    final lote = db.batch();
    for (final r in reportes) {
      lote.update(
        'favoritos',
        {'titulo': r.titulo, 'foto_url': r.fotoUrl, 'estado': r.estado.name},
        where: 'reporte_id = ?',
        whereArgs: [r.id],
      );
    }
    await lote.commit(noResult: true);
  }
}
