import 'package:flutter_test/flutter_test.dart';
import 'package:recupera/data/remote/mapeo_json.dart';
import 'package:recupera/domain/entities/reporte.dart';

void main() {
  test('convierte el JSON del servicio web en un Reporte', () {
    final json = {
      'id': 2,
      'tipo': 'encontrado',
      'titulo': 'Llavero con tres llaves',
      'descripcion': 'Tiene un llavero rojo.',
      'categoriaId': 2,
      'categoria': 'Llaves',
      'categoriaIcono': 'llaves',
      'matricula': '00500002',
      'autor': 'Diego Herrera',
      'fechaEvento': '2026-11-29',
      'lugar': 'Estacionamiento',
      'latitud': 21.11052,
      'longitud': -89.61301,
      'ofreceRecompensa': false,
      'recompensa': 0,
      'entregadoOficina': true,
      'fotoUrl': '/fotos/semilla_llaves.jpg',
      'estado': 'abierto',
      'creadoEn': '2026-11-29T04:24:00.000Z',
      'resueltoEn': null,
      'respuestas': 1,
    };

    final reporte = MapeoJson.reporte(
      json,
      (ruta) => ruta == null ? null : 'http://10.0.2.2:3000$ruta',
    );

    expect(reporte.tipo, TipoReporte.encontrado);
    expect(reporte.fechaEvento, DateTime(2026, 11, 29));
    expect(reporte.fotoUrl, 'http://10.0.2.2:3000/fotos/semilla_llaves.jpg');
    expect(reporte.tieneUbicacion, isTrue);
    expect(reporte.abierto, isTrue);
    expect(reporte.esDe('00500002'), isTrue);
    expect(reporte.esDe('00500001'), isFalse);
  });

  test('las estadísticas y categorías también se convierten', () {
    final e = MapeoJson.estadisticas({
      'perdidos': 3,
      'encontrados': 2,
      'resueltos': 1,
    });
    expect(e.perdidos + e.encontrados + e.resueltos, 6);
    final c = MapeoJson.categoria({
      'id': 1,
      'nombre': 'Electrónicos',
      'icono': 'electronicos',
      'abiertos': 4,
    });
    expect(c.abiertos, 4);
  });
}
