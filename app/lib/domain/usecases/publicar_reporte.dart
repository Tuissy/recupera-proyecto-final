import '../../core/errors/app_exception.dart';
import '../entities/nuevo_reporte.dart';
import '../entities/perfil.dart';
import '../entities/reporte.dart';
import '../repositories/repositorios.dart';
import '../rules/reglas_negocio.dart';
import '../services/servicios.dart';

/// Resultado de intentar publicar: publicado, guardado como borrador,
/// datos inválidos o error del servidor.
sealed class ResultadoPublicacion {
  const ResultadoPublicacion();
}

class Publicado extends ResultadoPublicacion {
  const Publicado(this.reporte);
  final Reporte reporte;
}

class GuardadoComoBorrador extends ResultadoPublicacion {
  const GuardadoComoBorrador(this.borradorId);
  final int borradorId;
}

class DatosInvalidos extends ResultadoPublicacion {
  const DatosInvalidos(this.errores);
  final Map<String, String> errores;
}

class ErrorAlPublicar extends ResultadoPublicacion {
  const ErrorAlPublicar(this.error);
  final AppException error;
}

/// Caso de uso "Publicar un reporte".
///
/// 1. Revisa las reglas de negocio.
/// 2. Registra (o actualiza) al alumno en el servidor (RN-02).
/// 3. Manda el reporte con su foto al servicio web.
/// 4. Si no hay conexión, lo guarda como borrador en SQLite (RN-12).
class PublicarReporte {
  PublicarReporte({
    required this.remoto,
    required this.borradores,
    required this.fotos,
  });

  final ReportesRepository remoto;
  final BorradoresRepository borradores;
  final AlmacenFotos fotos;

  Future<ResultadoPublicacion> call(
    NuevoReporte nuevo,
    Perfil perfil, {
    DateTime? hoy,
  }) async {
    if (!perfil.completo) {
      return const DatosInvalidos({
        'perfil': 'Completa tu nombre y matrícula en Perfil.',
      });
    }
    final errores = ReglasNegocio.validarReporte(nuevo, hoy: hoy);
    if (errores.isNotEmpty) return DatosInvalidos(errores);

    try {
      await remoto.registrarUsuario(perfil);
      return Publicado(
        await remoto.publicar(nuevo, matricula: perfil.matricula),
      );
    } on AppException catch (error) {
      if (!error.sinConexion) {
        // El servidor respondió con un error de validación por campo.
        if (error.detalles.isNotEmpty) return DatosInvalidos(error.detalles);
        return ErrorAlPublicar(error);
      }
      // Sin conexión: la foto se copia a una carpeta propia y se guarda el borrador.
      final rutaFoto = nuevo.rutaFoto == null
          ? null
          : await fotos.conservar(nuevo.rutaFoto!);
      final id = await borradores.guardar(
        nuevo.copyWith(rutaFoto: rutaFoto),
        error: error.mensaje,
      );
      return GuardadoComoBorrador(id);
    }
  }
}

/// Caso de uso "Enviar un borrador": lo intenta publicar y, si sale bien,
/// lo borra del teléfono junto con su foto.
class EnviarBorrador {
  EnviarBorrador({
    required this.remoto,
    required this.borradores,
    required this.fotos,
  });

  final ReportesRepository remoto;
  final BorradoresRepository borradores;
  final AlmacenFotos fotos;

  Future<Reporte> call(Borrador borrador, Perfil perfil) async {
    try {
      await remoto.registrarUsuario(perfil);
      final reporte = await remoto.publicar(
        borrador.datos,
        matricula: perfil.matricula,
      );
      await borradores.borrar(borrador.id);
      if (borrador.datos.rutaFoto != null) {
        await fotos.borrar(borrador.datos.rutaFoto!);
      }
      return reporte;
    } on AppException catch (error) {
      await borradores.marcarError(borrador.id, error.mensaje);
      rethrow;
    }
  }
}
