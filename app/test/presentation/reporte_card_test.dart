import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:recupera/domain/entities/reporte.dart';
import 'package:recupera/presentation/widgets/reporte_card.dart';

void main() {
  setUpAll(() => initializeDateFormatting('es_MX'));

  Reporte ejemplo({bool resuelto = false}) => Reporte(
    id: 1,
    tipo: TipoReporte.perdido,
    titulo: 'AirPods con estuche blanco',
    descripcion: '',
    categoriaId: 1,
    categoria: 'Electrónicos',
    categoriaIcono: 'electronicos',
    matricula: '00500001',
    autor: 'Valeria Cámara',
    fechaEvento: DateTime(2026, 11, 28),
    lugar: 'Biblioteca',
    latitud: null,
    longitud: null,
    ofreceRecompensa: true,
    recompensa: 300,
    entregadoOficina: false,
    fotoUrl: null,
    estado: resuelto ? EstadoReporte.resuelto : EstadoReporte.abierto,
    creadoEn: DateTime.now().subtract(const Duration(hours: 3)),
    resueltoEn: null,
    respuestas: 2,
  );

  testWidgets(
    'la tarjeta muestra tipo, título, lugar, recompensa y respuestas',
    (tester) async {
      var tocada = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: ReporteCard(reporte: ejemplo(), alTocar: () => tocada = true),
          ),
        ),
      );

      expect(find.text('Perdido'), findsOneWidget);
      expect(find.text('AirPods con estuche blanco'), findsOneWidget);
      expect(find.textContaining('Biblioteca'), findsOneWidget);
      expect(find.text(r'Recompensa $300'), findsOneWidget);
      expect(find.text('2 respuestas'), findsOneWidget);
      expect(find.text('Hace 3 h'), findsOneWidget);

      await tester.tap(find.byType(ReporteCard));
      expect(tocada, isTrue);
    },
  );

  testWidgets('un reporte resuelto muestra la etiqueta', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ReporteCard(reporte: ejemplo(resuelto: true), alTocar: () {}),
        ),
      ),
    );
    expect(find.text('Resuelto'), findsOneWidget);
  });
}
