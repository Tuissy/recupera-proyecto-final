// Contratos (interfaces) de los repositorios. El dominio solo conoce estas
// interfaces; las clases reales viven en la capa "data" y se crean en
// AppDependencies. Así se pueden cambiar por versiones falsas en las pruebas.

import '../entities/categoria.dart';
import '../entities/nuevo_reporte.dart';
import '../entities/otras_entidades.dart';
import '../entities/perfil.dart';
import '../entities/reporte.dart';

/// Comunicación web: todo lo que se guarda o consulta en PostgreSQL
/// a través del servicio web.
abstract interface class ReportesRepository {
  Future<Estadisticas> estadisticas();
  Future<List<Categoria>> categorias();
  Future<List<Reporte>> listar(FiltroReportes filtro);
  Future<Reporte> obtener(int id);
  Future<Reporte> publicar(NuevoReporte nuevo, {required String matricula});
  Future<Reporte> resolver(int id, {required String matricula});
  Future<List<Respuesta>> respuestas(int id, {required String matricula});
  Future<void> responder(
    int id, {
    required String matricula,
    required String mensaje,
  });
  Future<void> registrarUsuario(Perfil perfil);

  /// true si en esa dirección responde el servicio web de Recupera.
  Future<bool> probarConexion(String urlServidor);
}

/// Categorías: se piden al servidor y se guardan en SQLite para usarlas sin conexión.
abstract interface class CategoriasRepository {
  /// Regresa las categorías y si vienen de la copia local (sin conexión).
  Future<({List<Categoria> categorias, bool desdeCopiaLocal})> obtener();
}

/// Almacenamiento en el teléfono: tabla "categorias" de SQLite.
abstract interface class CategoriasLocalRepository {
  Future<List<Categoria>> leer();
  Future<void> reemplazar(List<Categoria> categorias);
}

/// Almacenamiento en el teléfono: tabla "favoritos" de SQLite.
abstract interface class FavoritosRepository {
  Future<List<Favorito>> todos();
  Future<bool> existe(int reporteId);
  Future<void> guardar(Favorito favorito);
  Future<void> quitar(int reporteId);

  /// Actualiza título, foto y estado con lo que diga el servidor.
  Future<void> actualizarDesde(List<Reporte> reportes);
}

/// Almacenamiento en el teléfono: tabla "borradores" de SQLite.
abstract interface class BorradoresRepository {
  Future<List<Borrador>> todos();
  Future<int> guardar(NuevoReporte datos, {String? error});
  Future<void> marcarError(int id, String error);
  Future<void> borrar(int id);
}

/// Almacenamiento en el teléfono: archivo plano perfil.json.
abstract interface class PerfilRepository {
  Future<Perfil> leer();
  Future<void> guardar(Perfil perfil);
}
