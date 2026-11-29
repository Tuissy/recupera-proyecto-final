import '../entities/nuevo_reporte.dart';
import '../entities/reporte.dart';

/// Reglas de negocio que la app revisa antes de mandar algo al servidor.
/// Son las mismas que valida el servicio web (server/src/reglas.js), así el
/// alumno ve el error al instante y sin gastar datos.
///
/// Cada función regresa null si el valor es válido, o el mensaje de error.
abstract final class ReglasNegocio {
  static const tituloMin = 3;
  static const tituloMax = 60;
  static const descripcionMax = 500;
  static const recompensaMin = 1;
  static const recompensaMax = 5000;
  static const diasAtras = 90;
  static const mensajeMin = 10;
  static const mensajeMax = 500;

  // ------------------------------------------------------- RN-01: perfil
  static String? matricula(String? valor) =>
      RegExp(r'^\d{8}$').hasMatch(valor?.trim() ?? '')
      ? null
      : 'La matrícula debe tener 8 dígitos.';

  static String? nombre(String? valor) {
    final largo = valor?.trim().length ?? 0;
    return largo >= 3 && largo <= 80
        ? null
        : 'Escribe tu nombre (de 3 a 80 letras).';
  }

  static String? telefono(String? valor) {
    final texto = valor?.trim() ?? '';
    return texto.isEmpty || RegExp(r'^\d{10}$').hasMatch(texto)
        ? null
        : 'El teléfono debe tener 10 dígitos.';
  }

  static String? correo(String? valor) {
    final texto = valor?.trim() ?? '';
    return texto.isEmpty ||
            RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(texto)
        ? null
        : 'El correo no es válido.';
  }

  // --------------------------------------------------- RN-03 a RN-08: reporte
  static String? titulo(String? valor) {
    final largo = valor?.trim().length ?? 0;
    return largo >= tituloMin && largo <= tituloMax
        ? null
        : 'El título debe tener de $tituloMin a $tituloMax caracteres.';
  }

  static String? descripcion(String? valor) =>
      (valor?.trim().length ?? 0) <= descripcionMax
      ? null
      : 'Máximo $descripcionMax caracteres.';

  /// Primer día que se puede elegir en el calendario (hace 90 días).
  static DateTime primerDiaPermitido(DateTime hoy) => DateTime(
    hoy.year,
    hoy.month,
    hoy.day,
  ).subtract(const Duration(days: diasAtras));

  /// RN-04: ni futura ni de hace más de 90 días.
  static String? fecha(DateTime fecha, {DateTime? hoy}) {
    final ahora = hoy ?? DateTime.now();
    final dia = DateTime(fecha.year, fecha.month, fecha.day);
    final hoyDia = DateTime(ahora.year, ahora.month, ahora.day);
    if (dia.isAfter(hoyDia)) return 'La fecha no puede ser futura.';
    if (dia.isBefore(primerDiaPermitido(ahora))) {
      return 'Solo se aceptan objetos de los últimos $diasAtras días.';
    }
    return null;
  }

  /// RN-06: solo un objeto perdido ofrece recompensa, de $1 a $5,000.
  static String? recompensa(TipoReporte tipo, bool ofrece, double? monto) {
    if (!ofrece) return null;
    if (tipo != TipoReporte.perdido) {
      return 'Solo un objeto perdido puede ofrecer recompensa.';
    }
    if (monto == null || monto < recompensaMin || monto > recompensaMax) {
      return 'La recompensa debe ser de \$1 a \$5,000.';
    }
    return null;
  }

  /// Revisa todo el formulario. Regresa {campo: error}; vacío si todo está bien.
  static Map<String, String> validarReporte(NuevoReporte r, {DateTime? hoy}) {
    final errores = <String, String>{};
    void revisar(String campo, String? error) {
      if (error != null) errores[campo] = error;
    }

    revisar('titulo', titulo(r.titulo));
    revisar('descripcion', descripcion(r.descripcion));
    revisar(
      'categoriaId',
      r.categoriaId == null ? 'Elige una categoría.' : null,
    );
    revisar('fechaEvento', fecha(r.fechaEvento, hoy: hoy));
    // RN-08: el lugar es obligatorio; el GPS no.
    revisar(
      'lugar',
      (r.lugar ?? '').trim().isEmpty ? 'Elige el lugar del campus.' : null,
    );
    revisar('recompensa', recompensa(r.tipo, r.ofreceRecompensa, r.recompensa));
    // RN-07: la oficina de Objetos Perdidos solo aplica a lo que encontraste.
    revisar(
      'entregadoOficina',
      r.entregadoOficina && r.tipo != TipoReporte.encontrado
          ? 'Solo puedes entregar en la oficina un objeto que encontraste.'
          : null,
    );
    // RN-05: lo encontrado necesita foto como evidencia.
    revisar(
      'foto',
      r.tipo == TipoReporte.encontrado && r.rutaFoto == null
          ? 'Un objeto encontrado necesita una foto como evidencia.'
          : null,
    );
    return errores;
  }

  // ------------------------------------------------------- RN-09: respuestas
  static String? mensajeRespuesta(String? valor) {
    final largo = valor?.trim().length ?? 0;
    return largo >= mensajeMin && largo <= mensajeMax
        ? null
        : 'Describe una seña del objeto (mínimo $mensajeMin caracteres).';
  }
}
