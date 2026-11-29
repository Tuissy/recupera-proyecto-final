import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';

import '../../core/errors/app_exception.dart';

/// Cliente HTTP del servicio web de Recupera.
///
/// - Arma las direcciones con la URL del servidor que eligió el alumno.
/// - Manda la matrícula en el encabezado "X-Matricula".
/// - Convierte cualquier falla en [AppException] con un mensaje en español.
class ApiClient {
  ApiClient({required this.urlBase, http.Client? cliente})
    : _cliente = cliente ?? http.Client();

  /// Función que da la URL actual del servidor (puede cambiar en Perfil).
  final String Function() urlBase;
  final http.Client _cliente;

  /// Tiempo máximo de espera por respuesta.
  static const espera = Duration(seconds: 12);

  /// Convierte una ruta relativa del servidor ("/fotos/x.jpg") en dirección completa.
  String? urlCompleta(String? ruta) => ruta == null ? null : '${_base()}$ruta';

  String _base() => urlBase().trim().replaceAll(RegExp(r'/+$'), '');

  Uri _uri(String ruta, [Map<String, String>? consulta]) {
    final uri = Uri.parse('${_base()}$ruta');
    return consulta == null || consulta.isEmpty
        ? uri
        : uri.replace(queryParameters: consulta);
  }

  Map<String, String> _encabezados(String? matricula, {bool json = false}) => {
    'Accept': 'application/json',
    if (json) 'Content-Type': 'application/json; charset=utf-8',
    'X-Matricula': ?matricula,
  };

  /// GET y regresa el JSON ya decodificado.
  Future<dynamic> get(
    String ruta, {
    Map<String, String>? consulta,
    String? matricula,
  }) {
    return _proteger(
      () =>
          _cliente.get(_uri(ruta, consulta), headers: _encabezados(matricula)),
    );
  }

  /// POST, PATCH, etc. con cuerpo JSON.
  Future<dynamic> enviarJson(
    String metodo,
    String ruta, {
    Object? cuerpo,
    String? matricula,
  }) {
    return _proteger(() async {
      final peticion = http.Request(metodo, _uri(ruta))
        ..headers.addAll(_encabezados(matricula, json: true));
      if (cuerpo != null) peticion.body = jsonEncode(cuerpo);
      return http.Response.fromStream(await _cliente.send(peticion));
    });
  }

  /// POST multipart: campos de texto y, opcionalmente, un archivo de imagen.
  Future<dynamic> enviarFormulario(
    String ruta,
    Map<String, String> campos, {
    String? rutaArchivo,
    String nombreCampoArchivo = 'foto',
  }) {
    return _proteger(() async {
      final peticion = http.MultipartRequest('POST', _uri(ruta))
        ..headers.addAll(_encabezados(null))
        ..fields.addAll(campos);
      if (rutaArchivo != null) {
        peticion.files.add(
          await http.MultipartFile.fromPath(
            nombreCampoArchivo,
            rutaArchivo,
            contentType: _tipoDeImagen(rutaArchivo),
          ),
        );
      }
      return http.Response.fromStream(await _cliente.send(peticion));
    });
  }

  /// El servidor solo acepta imágenes, así que hay que decir de qué tipo es.
  static MediaType _tipoDeImagen(String ruta) {
    final extension = ruta.split('.').last.toLowerCase();
    return switch (extension) {
      'png' => MediaType('image', 'png'),
      'webp' => MediaType('image', 'webp'),
      'heic' => MediaType('image', 'heic'),
      _ => MediaType('image', 'jpeg'),
    };
  }

  /// Ejecuta la petición, revisa el código HTTP y traduce los errores.
  Future<dynamic> _proteger(Future<http.Response> Function() peticion) async {
    final http.Response respuesta;
    try {
      respuesta = await peticion().timeout(espera);
    } on SocketException {
      throw _sinConexion;
    } on TimeoutException {
      throw _sinConexion;
    } on http.ClientException {
      throw _sinConexion;
    } on FormatException {
      throw const AppException(
        'La dirección del servidor no es válida. Revísala en Perfil.',
      );
    }

    dynamic cuerpo;
    try {
      cuerpo = respuesta.body.isEmpty
          ? null
          : jsonDecode(utf8.decode(respuesta.bodyBytes));
    } on FormatException {
      throw AppException(
        'El servidor respondió algo inesperado (${respuesta.statusCode}).',
        codigo: respuesta.statusCode,
      );
    }

    if (respuesta.statusCode >= 200 && respuesta.statusCode < 300) {
      return cuerpo;
    }

    // Error del servidor: { "error": "...", "detalles": { "campo": "..." } }
    final mapa = cuerpo is Map<String, dynamic>
        ? cuerpo
        : const <String, dynamic>{};
    final detalles =
        (mapa['detalles'] as Map?)?.map((k, v) => MapEntry('$k', '$v')) ?? {};
    throw AppException(
      mapa['error'] as String? ??
          'El servidor respondió con error ${respuesta.statusCode}.',
      detalles: detalles,
      codigo: respuesta.statusCode,
    );
  }

  static const _sinConexion = AppException(
    'No se pudo conectar con el servidor. Revisa tu conexión o la dirección en Perfil.',
    sinConexion: true,
  );
}
