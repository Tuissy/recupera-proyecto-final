import 'package:flutter_test/flutter_test.dart';
import 'package:recupera/domain/entities/nuevo_reporte.dart';
import 'package:recupera/domain/entities/reporte.dart';
import 'package:recupera/domain/rules/reglas_negocio.dart';

/// Reporte válido de ejemplo; cada prueba cambia solo lo que necesita.
NuevoReporte reporte({
  TipoReporte tipo = TipoReporte.perdido,
  String titulo = 'Audífonos negros',
  DateTime? fecha,
  String? lugar = 'Biblioteca',
  bool ofrece = false,
  double recompensa = 0,
  bool oficina = false,
  String? foto,
}) {
  return NuevoReporte(
    tipo: tipo,
    titulo: titulo,
    descripcion: '',
    categoriaId: 1,
    categoria: 'Electrónicos',
    fechaEvento: fecha ?? DateTime(2026, 11, 19),
    lugar: lugar,
    ofreceRecompensa: ofrece,
    recompensa: recompensa,
    entregadoOficina: oficina,
    rutaFoto: foto,
  );
}

void main() {
  final hoy = DateTime(2026, 11, 20, 15);

  test('un objeto perdido sin foto es válido', () {
    expect(ReglasNegocio.validarReporte(reporte(), hoy: hoy), isEmpty);
  });

  test('RN-01: matrícula de 8 dígitos y teléfono de 10', () {
    expect(ReglasNegocio.matricula('00512365'), isNull);
    expect(ReglasNegocio.matricula('512365'), isNotNull);
    expect(ReglasNegocio.telefono(''), isNull);
    expect(ReglasNegocio.telefono('99912'), isNotNull);
  });

  test('RN-03: el título necesita de 3 a 60 caracteres', () {
    expect(
      ReglasNegocio.validarReporte(reporte(titulo: 'ab'), hoy: hoy),
      contains('titulo'),
    );
  });

  test('RN-04: la fecha no es futura ni de hace más de 90 días', () {
    expect(ReglasNegocio.fecha(DateTime(2026, 11, 21), hoy: hoy), isNotNull);
    expect(ReglasNegocio.fecha(DateTime(2026, 8, 1), hoy: hoy), isNotNull);
    expect(ReglasNegocio.fecha(DateTime(2026, 11, 20), hoy: hoy), isNull);
  });

  test('RN-05: lo encontrado necesita foto', () {
    final sinFoto = ReglasNegocio.validarReporte(
      reporte(tipo: TipoReporte.encontrado),
      hoy: hoy,
    );
    final conFoto = ReglasNegocio.validarReporte(
      reporte(tipo: TipoReporte.encontrado, foto: '/tmp/a.jpg'),
      hoy: hoy,
    );
    expect(sinFoto, contains('foto'));
    expect(conFoto, isEmpty);
  });

  test(r'RN-06: recompensa solo en perdidos y de $1 a $5,000', () {
    expect(
      ReglasNegocio.validarReporte(
        reporte(ofrece: true, recompensa: 300),
        hoy: hoy,
      ),
      isEmpty,
    );
    expect(
      ReglasNegocio.validarReporte(
        reporte(ofrece: true, recompensa: 9000),
        hoy: hoy,
      ),
      contains('recompensa'),
    );
    expect(
      ReglasNegocio.recompensa(TipoReporte.encontrado, true, 100),
      isNotNull,
    );
  });

  test('RN-07 y RN-08: oficina solo para encontrados y lugar obligatorio', () {
    expect(
      ReglasNegocio.validarReporte(reporte(oficina: true), hoy: hoy),
      contains('entregadoOficina'),
    );
    expect(
      ReglasNegocio.validarReporte(reporte(lugar: null), hoy: hoy),
      contains('lugar'),
    );
  });

  test('RN-09: la respuesta describe el objeto con al menos 10 caracteres', () {
    expect(ReglasNegocio.mensajeRespuesta('es mío'), isNotNull);
    expect(ReglasNegocio.mensajeRespuesta('Tiene una calcomanía azul'), isNull);
  });
}
