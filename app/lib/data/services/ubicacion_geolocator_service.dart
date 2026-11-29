import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../../domain/entities/otras_entidades.dart';
import '../../domain/services/servicios.dart';

/// Gadget 2: GPS con el plugin geolocator.
class UbicacionGeolocatorService implements UbicacionService {
  static const _espera = Duration(seconds: 15);

  @override
  Future<Coordenadas> obtenerUbicacion() async {
    // 1) ¿El GPS del teléfono está encendido?
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw const UbicacionException(
        'El GPS está apagado.',
        accion: AccionUbicacion.encenderGps,
      );
    }

    // 2) ¿Tenemos permiso? Si no, se pide.
    var permiso = await Geolocator.checkPermission();
    if (permiso == LocationPermission.denied) {
      permiso = await Geolocator.requestPermission();
    }
    if (permiso == LocationPermission.denied) {
      throw const UbicacionException(
        'Sin permiso de ubicación no se puede guardar el lugar exacto.',
      );
    }
    if (permiso == LocationPermission.deniedForever) {
      throw const UbicacionException(
        'El permiso de ubicación está bloqueado.',
        accion: AccionUbicacion.abrirAjustesDeLaApp,
      );
    }

    // 3) Se pide la posición con un límite de 15 segundos.
    try {
      final posicion = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: _espera,
        ),
      );
      return Coordenadas(
        posicion.latitude,
        posicion.longitude,
        precision: posicion.accuracy,
      );
    } on TimeoutException {
      // Si tarda demasiado (por ejemplo dentro de un edificio), se usa la última conocida.
      final ultima = await Geolocator.getLastKnownPosition();
      if (ultima != null) {
        return Coordenadas(
          ultima.latitude,
          ultima.longitude,
          precision: ultima.accuracy,
        );
      }
      throw const UbicacionException(
        'El GPS tardó demasiado. Intenta otra vez cerca de una ventana.',
      );
    }
  }

  @override
  Future<void> abrirAjustes(AccionUbicacion accion) async {
    switch (accion) {
      case AccionUbicacion.encenderGps:
        await Geolocator.openLocationSettings();
      case AccionUbicacion.abrirAjustesDeLaApp:
        await Geolocator.openAppSettings();
      case AccionUbicacion.ninguna:
        break;
    }
  }
}
