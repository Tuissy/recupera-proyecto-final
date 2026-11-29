import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/entities/reporte.dart';

/// Ícono de cada categoría (el servidor manda un nombre corto como "llaves").
abstract final class IconosCategoria {
  static IconData de(String icono) => switch (icono) {
    'electronicos' => Icons.headphones_rounded,
    'llaves' => Icons.key_rounded,
    'credenciales' => Icons.badge_rounded,
    'carteras' => Icons.account_balance_wallet_rounded,
    'ropa' => Icons.checkroom_rounded,
    'mochilas' => Icons.backpack_rounded,
    'termos' => Icons.local_drink_rounded,
    'utiles' => Icons.menu_book_rounded,
    _ => Icons.category_rounded,
  };
}

/// Colores según el tipo de reporte.
extension ColoresTipo on TipoReporte {
  Color get color =>
      this == TipoReporte.perdido ? Colores.perdido : Colores.encontrado;
  Color get fondo => this == TipoReporte.perdido
      ? Colores.perdidoSuave
      : Colores.encontradoSuave;
  IconData get icono => this == TipoReporte.perdido
      ? Icons.search_rounded
      : Icons.volunteer_activism_rounded;
}

/// Pastilla "Perdido" (roja) o "Encontrado" (verde).
class EtiquetaTipo extends StatelessWidget {
  const EtiquetaTipo(this.tipo, {super.key, this.compacta = false});

  final TipoReporte tipo;
  final bool compacta;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compacta ? 8 : 12,
        vertical: compacta ? 3 : 6,
      ),
      decoration: BoxDecoration(
        color: tipo.fondo,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(tipo.icono, size: compacta ? 13 : 16, color: tipo.color),
          const SizedBox(width: 4),
          Text(
            tipo.etiqueta,
            style: TextStyle(
              color: tipo.color,
              fontWeight: FontWeight.w700,
              fontSize: compacta ? 12 : 13,
            ),
          ),
        ],
      ),
    );
  }
}

/// Pastilla gris de "Resuelto".
class EtiquetaResuelto extends StatelessWidget {
  const EtiquetaResuelto({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFE8EAEE),
        borderRadius: BorderRadius.circular(99),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_rounded, size: 13, color: Colores.gris),
          SizedBox(width: 4),
          Text(
            'Resuelto',
            style: TextStyle(
              color: Colores.gris,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

/// Foto de un reporte desde el servidor. Mientras carga, o si no hay foto,
/// muestra el ícono de la categoría sobre un fondo de color.
class FotoReporte extends StatelessWidget {
  const FotoReporte({
    super.key,
    required this.url,
    required this.icono,
    required this.tipo,
    this.tamanoIcono = 36,
  });

  final String? url;
  final String icono;
  final TipoReporte tipo;
  final double tamanoIcono;

  @override
  Widget build(BuildContext context) {
    final respaldo = Container(
      color: tipo.fondo,
      alignment: Alignment.center,
      child: Icon(
        IconosCategoria.de(icono),
        size: tamanoIcono,
        color: tipo.color,
      ),
    );
    if (url == null) return respaldo;
    return Image.network(
      url!,
      fit: BoxFit.cover,
      loadingBuilder: (_, hijo, progreso) => progreso == null ? hijo : respaldo,
      errorBuilder: (_, _, _) => respaldo,
    );
  }
}

/// Título de sección con un botón opcional a la derecha.
class TituloSeccion extends StatelessWidget {
  const TituloSeccion(this.texto, {super.key, this.accion, this.alPresionar});

  final String texto;
  final String? accion;
  final VoidCallback? alPresionar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 12, 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w800,
                color: Colores.marino,
              ),
            ),
          ),
          if (accion != null)
            TextButton(onPressed: alPresionar, child: Text(accion!)),
        ],
      ),
    );
  }
}

/// Mensaje centrado con la ilustración de Recupera: lista vacía o error.
class EstadoVista extends StatelessWidget {
  const EstadoVista({
    super.key,
    required this.titulo,
    required this.mensaje,
    this.textoBoton,
    this.alPresionar,
    this.esError = false,
  });

  final String titulo;
  final String mensaje;
  final String? textoBoton;
  final VoidCallback? alPresionar;
  final bool esError;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (esError)
            const Icon(
              Icons.cloud_off_rounded,
              size: 72,
              color: Colores.naranja,
            )
          else
            Image.asset('assets/images/vacio.png', width: 150, height: 150),
          const SizedBox(height: 16),
          Text(
            titulo,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: Colores.marino,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            mensaje,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colores.gris, height: 1.4),
          ),
          if (textoBoton != null) ...[
            const SizedBox(height: 16),
            OutlinedButton(onPressed: alPresionar, child: Text(textoBoton!)),
          ],
        ],
      ),
    );
  }
}

/// Muestra un mensaje corto abajo de la pantalla.
void mostrarMensaje(
  BuildContext context,
  String texto, {
  SnackBarAction? accion,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(texto), action: accion));
}

/// Capa semitransparente con un indicador, mientras se envía algo.
class CapaDeCarga extends StatelessWidget {
  const CapaDeCarga({super.key, required this.mensaje});

  final String mensaje;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Colors.black38,
      child: Center(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CircularProgressIndicator(),
                const SizedBox(height: 16),
                Text(
                  mensaje,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
