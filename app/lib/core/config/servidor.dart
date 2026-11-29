import 'dart:io' show Platform;

import 'package:latlong2/latlong.dart';

/// Dirección del servicio web cuando el alumno todavía no la cambia.
///
/// El emulador de Android ve a la computadora como 10.0.2.2 y el simulador de
/// iOS como localhost. En un teléfono real se escribe la IP de la computadora
/// en la pantalla de Perfil (por ejemplo http://192.168.1.20:3000).
String urlServidorPorDefecto() {
  if (Platform.isAndroid) return 'http://10.0.2.2:3000';
  return 'http://localhost:3000';
}

/// Datos fijos del campus de la Universidad Anáhuac Mayab (Mérida).
abstract final class Campus {
  /// Centro del campus, para centrar el mapa.
  static const centro = LatLng(21.11135, -89.6126);

  /// Lugares que el alumno puede elegir en el formulario (RN-08).
  static const lugares = [
    'Biblioteca',
    'Cafetería',
    'Gimnasio',
    'Canchas deportivas',
    'Estacionamiento',
    'Auditorio',
    'Edificio de Ingeniería',
    'Edificio de Negocios',
    'Edificio de Salud',
    'Capilla',
    'Explanada central',
    'Otro lugar',
  ];
}
