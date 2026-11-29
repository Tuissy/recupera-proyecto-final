import 'package:flutter/widgets.dart';

import '../../data/files/almacen_fotos_archivos.dart';
import '../../data/files/perfil_archivo_repository.dart';
import '../../data/local/base_datos_local.dart';
import '../../data/local/borradores_sqlite_repository.dart';
import '../../data/local/categorias_sqlite_repository.dart';
import '../../data/local/favoritos_sqlite_repository.dart';
import '../../data/remote/api_client.dart';
import '../../data/remote/reportes_api_repository.dart';
import '../../data/repositories/categorias_repository_impl.dart';
import '../../data/services/camara_image_picker_service.dart';
import '../../data/services/ubicacion_geolocator_service.dart';
import '../../domain/entities/perfil.dart';
import '../../domain/repositories/repositorios.dart';
import '../../domain/services/servicios.dart';
import '../../domain/usecases/publicar_reporte.dart';
import '../errors/app_exception.dart';

/// Único lugar donde se crean las clases reales (inyección de dependencias).
/// Las pantallas reciben interfaces del dominio y no saben si detrás hay
/// SQLite, un archivo o el servicio web.
class AppDependencies {
  AppDependencies({
    required this.perfil,
    required this.perfilRepository,
    required this.reportes,
    required this.categorias,
    required this.favoritos,
    required this.borradores,
    required this.camara,
    required this.ubicacion,
    required this.publicarReporte,
    required this.enviarBorrador,
  });

  /// Perfil actual; las pantallas lo escuchan para actualizarse.
  final ValueNotifier<Perfil> perfil;
  final PerfilRepository perfilRepository;
  final ReportesRepository reportes;
  final CategoriasRepository categorias;
  final FavoritosRepository favoritos;
  final BorradoresRepository borradores;
  final CamaraService camara;
  final UbicacionService ubicacion;
  final PublicarReporte publicarReporte;
  final EnviarBorrador enviarBorrador;

  /// Cambia cada vez que se publica, resuelve o envía algo, para que las
  /// pestañas recarguen sus listas.
  final ValueNotifier<int> cambios = ValueNotifier(0);

  void avisarCambio() => cambios.value++;

  static Future<AppDependencies> crear() async {
    // Archivo plano con el perfil (y la dirección del servidor).
    final perfilRepository = PerfilArchivoRepository();
    final perfil = ValueNotifier(await perfilRepository.leer());

    // Comunicación web.
    final api = ApiClient(urlBase: () => perfil.value.servidor);
    final reportes = ReportesApiRepository(api);

    // SQLite con sus 3 entidades.
    final base = BaseDatosLocal();
    final borradores = BorradoresSqliteRepository(base);
    final fotos = AlmacenFotosArchivos();

    return AppDependencies(
      perfil: perfil,
      perfilRepository: perfilRepository,
      reportes: reportes,
      categorias: CategoriasRepositoryImpl(
        remoto: reportes,
        local: CategoriasSqliteRepository(base),
      ),
      favoritos: FavoritosSqliteRepository(base),
      borradores: borradores,
      camara: CamaraImagePickerService(),
      ubicacion: UbicacionGeolocatorService(),
      publicarReporte: PublicarReporte(
        remoto: reportes,
        borradores: borradores,
        fotos: fotos,
      ),
      enviarBorrador: EnviarBorrador(
        remoto: reportes,
        borradores: borradores,
        fotos: fotos,
      ),
    );
  }

  /// Guarda el perfil en perfil.json y trata de registrarlo en el servidor.
  /// Regresa true si el servidor también lo guardó.
  Future<bool> guardarPerfil(Perfil nuevo) async {
    var registrado = false;
    perfil.value = nuevo.copyWith(registradoEnServidor: false);
    try {
      await reportes.registrarUsuario(nuevo);
      registrado = true;
    } on AppException {
      // Sin conexión: se registrará al publicar el primer reporte.
    }
    final guardado = nuevo.copyWith(registradoEnServidor: registrado);
    await perfilRepository.guardar(guardado);
    perfil.value = guardado;
    avisarCambio();
    return registrado;
  }
}

/// Pone las dependencias al alcance de cualquier pantalla con AppScope.of(context).
class AppScope extends InheritedWidget {
  const AppScope({super.key, required this.dependencias, required super.child});

  final AppDependencies dependencias;

  static AppDependencies of(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'Falta AppScope arriba en el árbol de widgets.');
    return scope!.dependencias;
  }

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      dependencias != oldWidget.dependencias;
}
