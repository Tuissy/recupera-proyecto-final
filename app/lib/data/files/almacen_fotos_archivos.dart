import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../domain/services/servicios.dart';

/// Guarda las fotos de los borradores en la carpeta "fotos_borradores" de la app.
class AlmacenFotosArchivos implements AlmacenFotos {
  AlmacenFotosArchivos({Future<Directory> Function()? carpeta})
    : _carpeta = carpeta ?? getApplicationDocumentsDirectory;

  final Future<Directory> Function() _carpeta;

  @override
  Future<String> conservar(String rutaTemporal) async {
    final destino = Directory(
      p.join((await _carpeta()).path, 'fotos_borradores'),
    );
    await destino.create(recursive: true);
    final extension = p.extension(rutaTemporal).isEmpty
        ? '.jpg'
        : p.extension(rutaTemporal);
    final nueva = p.join(
      destino.path,
      'borrador_${DateTime.now().millisecondsSinceEpoch}$extension',
    );
    await File(rutaTemporal).copy(nueva);
    return nueva;
  }

  @override
  Future<void> borrar(String ruta) async {
    final archivo = File(ruta);
    if (await archivo.exists()) await archivo.delete();
  }
}
