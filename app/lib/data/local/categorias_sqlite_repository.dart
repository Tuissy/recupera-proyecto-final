import 'package:sqflite/sqflite.dart';

import '../../domain/entities/categoria.dart';
import '../../domain/repositories/repositorios.dart';
import 'base_datos_local.dart';

/// Entidad 1 de SQLite: copia local de las categorías del servidor.
class CategoriasSqliteRepository implements CategoriasLocalRepository {
  CategoriasSqliteRepository(this._base);

  final BaseDatosLocal _base;

  @override
  Future<List<Categoria>> leer() async {
    final db = await _base.db;
    final filas = await db.query('categorias', orderBy: 'id');
    return filas
        .map(
          (f) => Categoria(
            id: f['id'] as int,
            nombre: f['nombre'] as String,
            icono: f['icono'] as String,
            abiertos: f['abiertos'] as int,
          ),
        )
        .toList();
  }

  /// Borra la copia anterior y guarda la nueva dentro de una transacción,
  /// para que nunca quede la tabla a medias.
  @override
  Future<void> reemplazar(List<Categoria> categorias) async {
    final db = await _base.db;
    final ahora = DateTime.now().toIso8601String();
    await db.transaction((txn) async {
      await txn.delete('categorias');
      for (final c in categorias) {
        await txn.insert('categorias', {
          'id': c.id,
          'nombre': c.nombre,
          'icono': c.icono,
          'abiertos': c.abiertos,
          'actualizado_en': ahora,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
    });
  }
}
