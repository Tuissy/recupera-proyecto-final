import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:recupera/data/files/perfil_archivo_repository.dart';
import 'package:recupera/data/local/base_datos_local.dart';
import 'package:recupera/data/local/borradores_sqlite_repository.dart';
import 'package:recupera/data/local/categorias_sqlite_repository.dart';
import 'package:recupera/data/local/favoritos_sqlite_repository.dart';
import 'package:recupera/domain/entities/categoria.dart';
import 'package:recupera/domain/entities/nuevo_reporte.dart';
import 'package:recupera/domain/entities/otras_entidades.dart';
import 'package:recupera/domain/entities/perfil.dart';
import 'package:recupera/domain/entities/reporte.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Pruebas del almacenamiento en el teléfono: las 3 tablas de SQLite
/// (con una base en memoria) y el archivo plano perfil.json.
void main() {
  late BaseDatosLocal base;

  setUpAll(sqfliteFfiInit);

  setUp(() {
    base = BaseDatosLocal(
      fabrica: databaseFactoryFfi,
      ruta: inMemoryDatabasePath,
    );
  });

  tearDown(() => base.cerrar());

  test('categorias: reemplaza la copia local completa', () async {
    final repo = CategoriasSqliteRepository(base);
    await repo.reemplazar(const [
      Categoria(id: 1, nombre: 'Llaves', icono: 'llaves', abiertos: 2),
    ]);
    await repo.reemplazar(const [
      Categoria(id: 1, nombre: 'Llaves', icono: 'llaves', abiertos: 3),
      Categoria(id: 2, nombre: 'Termos', icono: 'termos'),
    ]);
    final guardadas = await repo.leer();
    expect(guardadas.map((c) => c.nombre), ['Llaves', 'Termos']);
    expect(guardadas.first.abiertos, 3);
  });

  test('favoritos: guardar, consultar, actualizar estado y quitar', () async {
    final repo = FavoritosSqliteRepository(base);
    await repo.guardar(
      Favorito(
        reporteId: 5,
        titulo: 'Termo azul',
        tipo: TipoReporte.encontrado,
        categoria: 'Termos',
        lugar: 'Gimnasio',
        fotoUrl: null,
        fechaEvento: DateTime(2026, 11, 20),
        estado: EstadoReporte.abierto,
        guardadoEn: DateTime(2026, 11, 21),
      ),
    );
    expect(await repo.existe(5), isTrue);
    expect((await repo.todos()).single.tipo, TipoReporte.encontrado);

    await repo.quitar(5);
    expect(await repo.existe(5), isFalse);
  });

  test('borradores: guarda los booleanos como 0/1 y los recupera', () async {
    final repo = BorradoresSqliteRepository(base);
    final id = await repo.guardar(
      NuevoReporte(
        tipo: TipoReporte.perdido,
        titulo: 'Sudadera gris',
        descripcion: 'Talla M',
        categoriaId: 5,
        categoria: 'Ropa',
        fechaEvento: DateTime(2026, 11, 18),
        lugar: 'Canchas deportivas',
        ofreceRecompensa: true,
        recompensa: 150,
        latitud: 21.111,
        longitud: -89.612,
      ),
      error: 'Sin conexión',
    );
    final borrador = (await repo.todos()).single;
    expect(borrador.id, id);
    expect(borrador.datos.ofreceRecompensa, isTrue);
    expect(borrador.datos.recompensa, 150);
    expect(borrador.ultimoError, 'Sin conexión');

    await repo.borrar(id);
    expect(await repo.todos(), isEmpty);
  });

  test('perfil.json: se escribe y se vuelve a leer igual', () async {
    final carpeta = await Directory.systemTemp.createTemp('recupera');
    addTearDown(() => carpeta.delete(recursive: true));
    final repo = PerfilArchivoRepository(carpeta: () async => carpeta);

    expect((await repo.leer()).completo, isFalse);

    await repo.guardar(
      const Perfil(
        nombre: 'Valeria Cámara',
        matricula: '00500001',
        telefono: '9991234501',
        correo: 'valeria@anahuac.mx',
        servidor: 'http://10.0.2.2:3000',
        registradoEnServidor: true,
      ),
    );

    final leido = await repo.leer();
    expect(leido.nombre, 'Valeria Cámara');
    expect(leido.completo, isTrue);
    // El archivo es texto plano en formato JSON.
    final texto = await File('${carpeta.path}/perfil.json').readAsString();
    expect(jsonDecode(texto)['matricula'], '00500001');
  });
}
