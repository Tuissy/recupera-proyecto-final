import '../../core/errors/app_exception.dart';
import '../../domain/entities/categoria.dart';
import '../../domain/repositories/repositorios.dart';

/// Junta el servidor y SQLite: pide las categorías al servicio web, guarda
/// una copia en el teléfono y, si no hay conexión, usa esa copia.
class CategoriasRepositoryImpl implements CategoriasRepository {
  CategoriasRepositoryImpl({required this.remoto, required this.local});

  final ReportesRepository remoto;
  final CategoriasLocalRepository local;

  @override
  Future<({List<Categoria> categorias, bool desdeCopiaLocal})> obtener() async {
    try {
      final categorias = await remoto.categorias();
      await local.reemplazar(categorias);
      return (categorias: categorias, desdeCopiaLocal: false);
    } on AppException catch (error) {
      if (!error.sinConexion) rethrow;
      final copia = await local.leer();
      if (copia.isEmpty) rethrow;
      return (categorias: copia, desdeCopiaLocal: true);
    }
  }
}
