import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/config/servidor.dart';
import '../../domain/entities/perfil.dart';
import '../../domain/repositories/repositorios.dart';

/// Archivo plano: guarda el perfil del alumno en "perfil.json" dentro de la
/// carpeta de documentos de la app. Ejemplo del contenido:
///
/// {
///   "nombre": "Valeria Cámara",
///   "matricula": "00500001",
///   "telefono": "9991234501",
///   "correo": "valeria.camara@anahuac.mx",
///   "servidor": "http://10.0.2.2:3000",
///   "registradoEnServidor": true,
///   "actualizadoEn": "2026-11-29T10:15:00.000"
/// }
class PerfilArchivoRepository implements PerfilRepository {
  /// [carpeta] se puede cambiar en las pruebas por una carpeta temporal.
  PerfilArchivoRepository({Future<Directory> Function()? carpeta})
    : _carpeta = carpeta ?? getApplicationDocumentsDirectory;

  static const nombreArchivo = 'perfil.json';
  final Future<Directory> Function() _carpeta;

  Future<File> _archivo() async =>
      File(p.join((await _carpeta()).path, nombreArchivo));

  @override
  Future<Perfil> leer() async {
    final archivo = await _archivo();
    final vacio = Perfil.vacio(servidor: urlServidorPorDefecto());
    if (!await archivo.exists()) return vacio;
    try {
      final j =
          jsonDecode(await archivo.readAsString()) as Map<String, dynamic>;
      return Perfil(
        nombre: j['nombre'] as String? ?? '',
        matricula: j['matricula'] as String? ?? '',
        telefono: j['telefono'] as String? ?? '',
        correo: j['correo'] as String? ?? '',
        servidor: j['servidor'] as String? ?? vacio.servidor,
        registradoEnServidor: j['registradoEnServidor'] as bool? ?? false,
      );
    } on FormatException {
      // Si el archivo se dañó, se empieza con un perfil vacío.
      return vacio;
    }
  }

  @override
  Future<void> guardar(Perfil perfil) async {
    final archivo = await _archivo();
    final contenido = const JsonEncoder.withIndent('  ').convert({
      'nombre': perfil.nombre.trim(),
      'matricula': perfil.matricula.trim(),
      'telefono': perfil.telefono.trim(),
      'correo': perfil.correo.trim(),
      'servidor': perfil.servidor.trim(),
      'registradoEnServidor': perfil.registradoEnServidor,
      'actualizadoEn': DateTime.now().toIso8601String(),
    });
    // flush: true asegura que el archivo quede escrito en disco.
    await archivo.writeAsString(contenido, flush: true);
  }
}
