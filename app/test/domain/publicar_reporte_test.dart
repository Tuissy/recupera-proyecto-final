import 'package:flutter_test/flutter_test.dart';
import 'package:recupera/core/errors/app_exception.dart';
import 'package:recupera/domain/entities/categoria.dart';
import 'package:recupera/domain/entities/nuevo_reporte.dart';
import 'package:recupera/domain/entities/perfil.dart';
import 'package:recupera/domain/entities/reporte.dart';
import 'package:recupera/domain/repositories/repositorios.dart';
import 'package:recupera/domain/services/servicios.dart';
import 'package:recupera/domain/usecases/publicar_reporte.dart';

/// Servidor falso: publica, o falla como si no hubiera conexión.
class ServidorFalso implements ReportesRepository {
  bool sinConexion = false;
  int publicados = 0;

  @override
  Future<void> registrarUsuario(Perfil perfil) async {
    if (sinConexion) {
      throw const AppException('Sin conexión', sinConexion: true);
    }
  }

  @override
  Future<Reporte> publicar(
    NuevoReporte nuevo, {
    required String matricula,
  }) async {
    if (sinConexion) {
      throw const AppException('Sin conexión', sinConexion: true);
    }
    publicados++;
    return Reporte(
      id: 99,
      tipo: nuevo.tipo,
      titulo: nuevo.titulo,
      descripcion: nuevo.descripcion,
      categoriaId: nuevo.categoriaId!,
      categoria: nuevo.categoria,
      categoriaIcono: 'otros',
      matricula: matricula,
      autor: 'Prueba',
      fechaEvento: nuevo.fechaEvento,
      lugar: nuevo.lugar!,
      latitud: null,
      longitud: null,
      ofreceRecompensa: false,
      recompensa: 0,
      entregadoOficina: false,
      fotoUrl: null,
      estado: EstadoReporte.abierto,
      creadoEn: DateTime.now(),
      resueltoEn: null,
      respuestas: 0,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnimplementedError();
}

/// Borradores en memoria.
class BorradoresEnMemoria implements BorradoresRepository {
  final guardados = <int, NuevoReporte>{};

  @override
  Future<int> guardar(NuevoReporte datos, {String? error}) async {
    final id = guardados.length + 1;
    guardados[id] = datos;
    return id;
  }

  @override
  Future<void> borrar(int id) async => guardados.remove(id);

  @override
  Future<void> marcarError(int id, String error) async {}

  @override
  Future<List<Borrador>> todos() async => [
    for (final e in guardados.entries)
      Borrador(id: e.key, datos: e.value, guardadoEn: DateTime.now()),
  ];
}

class FotosFalsas implements AlmacenFotos {
  @override
  Future<String> conservar(String rutaTemporal) async =>
      '/conservadas/foto.jpg';

  @override
  Future<void> borrar(String ruta) async {}
}

void main() {
  const perfil = Perfil(
    nombre: 'Valeria Cámara',
    matricula: '00500001',
    telefono: '',
    correo: '',
    servidor: 'http://localhost:3000',
    registradoEnServidor: true,
  );
  final nuevo = NuevoReporte(
    tipo: TipoReporte.encontrado,
    titulo: 'Termo azul',
    descripcion: '',
    categoriaId: 7,
    categoria: 'Termos y botellas',
    fechaEvento: DateTime.now(),
    lugar: 'Gimnasio',
    rutaFoto: '/tmp/cache/termo.jpg',
  );

  late ServidorFalso servidor;
  late BorradoresEnMemoria borradores;
  late PublicarReporte publicar;

  setUp(() {
    servidor = ServidorFalso();
    borradores = BorradoresEnMemoria();
    publicar = PublicarReporte(
      remoto: servidor,
      borradores: borradores,
      fotos: FotosFalsas(),
    );
  });

  test('con conexión publica el reporte en el servidor', () async {
    final resultado = await publicar(nuevo, perfil);
    expect(resultado, isA<Publicado>());
    expect(servidor.publicados, 1);
    expect(borradores.guardados, isEmpty);
  });

  test(
    'RN-12: sin conexión lo guarda como borrador con la foto conservada',
    () async {
      servidor.sinConexion = true;
      final resultado = await publicar(nuevo, perfil);
      expect(resultado, isA<GuardadoComoBorrador>());
      expect(
        borradores.guardados.values.single.rutaFoto,
        '/conservadas/foto.jpg',
      );
    },
  );

  test('con datos inválidos no llama al servidor ni guarda borrador', () async {
    final sinFoto = NuevoReporte(
      tipo: TipoReporte.encontrado,
      titulo: 'Termo azul',
      descripcion: '',
      categoriaId: 7,
      categoria: 'Termos y botellas',
      fechaEvento: DateTime.now(),
      lugar: 'Gimnasio',
    );
    final resultado = await publicar(sinFoto, perfil);
    expect(resultado, isA<DatosInvalidos>());
    expect((resultado as DatosInvalidos).errores, contains('foto'));
    expect(servidor.publicados, 0);
    expect(borradores.guardados, isEmpty);
  });

  test('RN-02: sin perfil completo no se puede publicar', () async {
    final resultado = await publicar(
      nuevo,
      const Perfil.vacio(servidor: 'http://localhost:3000'),
    );
    expect(resultado, isA<DatosInvalidos>());
    expect((resultado as DatosInvalidos).errores, contains('perfil'));
  });

  test('las categorías se comparan por id', () {
    expect(
      const Categoria(id: 1, nombre: 'A', icono: 'a'),
      const Categoria(id: 1, nombre: 'B', icono: 'b'),
    );
  });
}
