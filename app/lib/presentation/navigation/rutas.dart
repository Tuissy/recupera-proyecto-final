import 'package:flutter/material.dart';

import '../../domain/entities/categoria.dart';
import '../../domain/entities/reporte.dart';
import '../screens/detalle/detalle_reporte_screen.dart';
import '../screens/inicio/inicio_screen.dart';
import '../screens/lista/lista_reportes_screen.dart';
import '../screens/nuevo/nuevo_reporte_screen.dart';
import '../screens/responder/responder_screen.dart';
import '../screens/respuestas/respuestas_screen.dart';

/// Datos que recibe la pantalla de lista (vienen de la cuadrícula de categorías
/// o del botón "Ver todo").
class ArgsLista {
  const ArgsLista({this.categoria, this.tipo});

  final Categoria? categoria;
  final TipoReporte? tipo;
}

/// Rutas con nombre de la app y la información que pasa entre pantallas.
abstract final class Rutas {
  static const inicio = '/';
  static const lista = '/reportes';
  static const detalle = '/reporte';
  static const nuevo = '/reportar';
  static const responder = '/responder';
  static const respuestas = '/respuestas';

  static Route<dynamic> generar(RouteSettings ajustes) {
    final args = ajustes.arguments;
    final Widget pantalla = switch (ajustes.name) {
      lista => ListaReportesScreen(
        args: args as ArgsLista? ?? const ArgsLista(),
      ),
      // El detalle recibe el reporte completo para mostrarlo al instante.
      detalle => DetalleReporteScreen(reporteInicial: args! as Reporte),
      // El formulario puede abrir ya con "Perdí algo" o "Encontré algo" elegido.
      nuevo => NuevoReporteScreen(
        tipoInicial: args as TipoReporte? ?? TipoReporte.perdido,
      ),
      responder => ResponderScreen(reporte: args! as Reporte),
      respuestas => RespuestasScreen(reporte: args! as Reporte),
      _ => const InicioScreen(),
    };
    return MaterialPageRoute(builder: (_) => pantalla, settings: ajustes);
  }
}
