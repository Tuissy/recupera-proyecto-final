import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Base de datos SQLite del teléfono (recupera.db) con 3 entidades:
///
/// - categorias: copia de las categorías del servidor para usar sin conexión.
/// - favoritos:  reportes que el alumno sigue ("Siguiendo").
/// - borradores: reportes que no se pudieron enviar por falta de conexión.
class BaseDatosLocal {
  /// [fabrica] y [_ruta] permiten usar una base en memoria en las pruebas.
  BaseDatosLocal({DatabaseFactory? fabrica, this._ruta})
    : _fabrica = fabrica ?? databaseFactory;

  static const nombreArchivo = 'recupera.db';
  static const version = 1;

  final DatabaseFactory _fabrica;
  final String? _ruta;
  Database? _db;

  /// Abre la base la primera vez que se necesita y la reutiliza después.
  Future<Database> get db async => _db ??= await _abrir();

  Future<Database> _abrir() async {
    final ruta =
        _ruta ?? p.join(await _fabrica.getDatabasesPath(), nombreArchivo);
    return _fabrica.openDatabase(
      ruta,
      options: OpenDatabaseOptions(version: version, onCreate: _crearTablas),
    );
  }

  /// Se ejecuta solo cuando la base se crea por primera vez.
  static Future<void> _crearTablas(Database db, int version) async {
    final lote = db.batch()
      ..execute('''
        CREATE TABLE categorias (
          id              INTEGER PRIMARY KEY,
          nombre          TEXT NOT NULL,
          icono           TEXT NOT NULL,
          abiertos        INTEGER NOT NULL DEFAULT 0,
          actualizado_en  TEXT NOT NULL
        )''')
      ..execute('''
        CREATE TABLE favoritos (
          reporte_id    INTEGER PRIMARY KEY,
          titulo        TEXT NOT NULL,
          tipo          TEXT NOT NULL,
          categoria     TEXT NOT NULL,
          lugar         TEXT NOT NULL,
          foto_url      TEXT,
          fecha_evento  TEXT NOT NULL,
          estado        TEXT NOT NULL,
          guardado_en   TEXT NOT NULL
        )''')
      ..execute('''
        CREATE TABLE borradores (
          id                 INTEGER PRIMARY KEY AUTOINCREMENT,
          tipo               TEXT NOT NULL,
          titulo             TEXT NOT NULL,
          descripcion        TEXT NOT NULL,
          categoria_id       INTEGER NOT NULL,
          categoria          TEXT NOT NULL,
          fecha_evento       TEXT NOT NULL,
          lugar              TEXT NOT NULL,
          latitud            REAL,
          longitud           REAL,
          ofrece_recompensa  INTEGER NOT NULL,
          recompensa         REAL NOT NULL,
          entregado_oficina  INTEGER NOT NULL,
          ruta_foto          TEXT,
          guardado_en        TEXT NOT NULL,
          ultimo_error       TEXT
        )''');
    await lote.commit(noResult: true);
  }

  Future<void> cerrar() async {
    await _db?.close();
    _db = null;
  }
}
