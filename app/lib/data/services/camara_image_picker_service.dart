import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/errors/app_exception.dart';
import '../../domain/services/servicios.dart';

/// Gadget 1: cámara y galería con el plugin image_picker.
class CamaraImagePickerService implements CamaraService {
  CamaraImagePickerService({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  @override
  Future<String?> tomarFoto(OrigenFoto origen) async {
    try {
      final foto = await _picker.pickImage(
        source: origen == OrigenFoto.camara
            ? ImageSource.camera
            : ImageSource.gallery,
        // Se reduce el tamaño para que suba rápido (y quede bajo el límite de 5 MB).
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 82,
      );
      return foto?.path;
    } on PlatformException catch (error) {
      if (error.code.contains('access_denied')) {
        throw const AppException(
          'Recupera no tiene permiso. Actívalo en los Ajustes del teléfono.',
        );
      }
      throw const AppException('No se pudo abrir la cámara o la galería.');
    }
  }
}
