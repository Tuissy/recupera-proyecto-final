import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/util/formatos.dart';
import '../../../domain/entities/otras_entidades.dart';
import '../../../domain/entities/reporte.dart';
import '../../navigation/rutas.dart';
import '../../widgets/comunes.dart';

/// Detalle de un reporte. Recibe el reporte de la pantalla anterior para
/// mostrarlo al instante y luego lo vuelve a pedir al servidor.
class DetalleReporteScreen extends StatefulWidget {
  const DetalleReporteScreen({super.key, required this.reporteInicial});

  final Reporte reporteInicial;

  @override
  State<DetalleReporteScreen> createState() => _DetalleReporteScreenState();
}

class _DetalleReporteScreenState extends State<DetalleReporteScreen> {
  late final AppDependencies _dependencias;
  late Reporte _reporte = widget.reporteInicial;
  bool _siguiendo = false;
  bool _trabajando = false;

  @override
  void initState() {
    super.initState();
    _dependencias = AppScope.of(context);
    _refrescar();
    _dependencias.favoritos.existe(_reporte.id).then((si) {
      if (mounted) setState(() => _siguiendo = si);
    });
  }

  Future<void> _refrescar() async {
    try {
      final actualizado = await _dependencias.reportes.obtener(_reporte.id);
      if (mounted) setState(() => _reporte = actualizado);
    } on AppException {
      // Sin conexión se queda con los datos que ya teníamos.
    }
  }

  /// Guarda o quita el reporte de "Siguiendo" (tabla favoritos de SQLite).
  Future<void> _alternarSeguir() async {
    if (_siguiendo) {
      await _dependencias.favoritos.quitar(_reporte.id);
    } else {
      await _dependencias.favoritos.guardar(Favorito.deReporte(_reporte));
    }
    if (!mounted) return;
    setState(() => _siguiendo = !_siguiendo);
    _dependencias.avisarCambio();
    mostrarMensaje(
      context,
      _siguiendo ? 'Guardado en "Siguiendo".' : 'Ya no lo sigues.',
    );
  }

  Future<void> _resolver() async {
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (contexto) => AlertDialog(
        title: const Text('¿Marcar como resuelto?'),
        content: const Text(
          'Hazlo cuando el objeto ya regresó a su dueño. Ya no recibirá respuestas.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(contexto, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(contexto, true),
            child: const Text('Sí, resuelto'),
          ),
        ],
      ),
    );
    if (confirmar != true || !mounted) return;
    setState(() => _trabajando = true);
    try {
      final actualizado = await _dependencias.reportes.resolver(
        _reporte.id,
        matricula: _dependencias.perfil.value.matricula,
      );
      if (!mounted) return;
      setState(() => _reporte = actualizado);
      _dependencias.avisarCambio();
      mostrarMensaje(context, '¡Qué bien! El reporte quedó como resuelto.');
    } on AppException catch (error) {
      if (mounted) mostrarMensaje(context, error.mensaje);
    } finally {
      if (mounted) setState(() => _trabajando = false);
    }
  }

  Future<void> _responder() async {
    if (!_dependencias.perfil.value.completo) {
      mostrarMensaje(context, 'Completa tu perfil para poder responder.');
      return;
    }
    // Pasa el reporte a la pantalla de respuesta y espera si se envió.
    final enviada = await Navigator.pushNamed(
      context,
      Rutas.responder,
      arguments: _reporte,
    );
    if (enviada == true && mounted) {
      mostrarMensaje(
        context,
        'Respuesta enviada. ${_reporte.autor.split(' ').first} podrá contactarte.',
      );
      _refrescar();
    }
  }

  Future<void> _abrirEnMapas() async {
    final url = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${_reporte.latitud},${_reporte.longitud}',
    );
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final esMio = _reporte.esDe(_dependencias.perfil.value.matricula);
    return Scaffold(
      body: Stack(
        children: [
          CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 300,
                pinned: true,
                leading: const _BotonRedondo(
                  child: BackButton(color: Colores.marino),
                ),
                actions: [
                  _BotonRedondo(
                    child: IconButton(
                      tooltip: _siguiendo ? 'Dejar de seguir' : 'Seguir',
                      onPressed: _alternarSeguir,
                      icon: Icon(
                        _siguiendo
                            ? Icons.bookmark_rounded
                            : Icons.bookmark_border_rounded,
                        color: _siguiendo ? Colores.naranja : Colores.marino,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  background: Hero(
                    tag: 'foto-${_reporte.id}',
                    child: FotoReporte(
                      url: _reporte.fotoUrl,
                      icono: _reporte.categoriaIcono,
                      tipo: _reporte.tipo,
                      tamanoIcono: 96,
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          EtiquetaTipo(_reporte.tipo),
                          if (!_reporte.abierto) const EtiquetaResuelto(),
                          Chip(
                            avatar: Icon(
                              IconosCategoria.de(_reporte.categoriaIcono),
                              size: 18,
                            ),
                            label: Text(_reporte.categoria),
                            visualDensity: VisualDensity.compact,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _reporte.titulo,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                          color: Colores.marino,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${esMio ? 'Lo publicaste tú' : 'Publicado por ${_reporte.autor}'} · '
                        '${Formatos.haceCuanto(_reporte.creadoEn)}',
                        style: const TextStyle(color: Colores.gris),
                      ),
                      if (_reporte.ofreceRecompensa)
                        _Aviso(
                          icono: Icons.card_giftcard_rounded,
                          texto:
                              'Ofrece una recompensa de ${Formatos.dinero(_reporte.recompensa)}',
                          color: Colores.naranja,
                          fondo: Colores.naranjaSuave,
                        ),
                      if (_reporte.entregadoOficina)
                        const _Aviso(
                          icono: Icons.storefront_rounded,
                          texto:
                              'Se entregó en Objetos Perdidos (Servicios Escolares).',
                          color: Colores.encontrado,
                          fondo: Colores.encontradoSuave,
                        ),
                      if (!_reporte.abierto)
                        const _Aviso(
                          icono: Icons.celebration_rounded,
                          texto: 'Este objeto ya regresó a su dueño.',
                          color: Colores.gris,
                          fondo: Color(0xFFE8EAEE),
                        ),
                      if (_reporte.descripcion.isNotEmpty) ...[
                        const SizedBox(height: 20),
                        Text(
                          _reporte.descripcion,
                          style: const TextStyle(fontSize: 16, height: 1.45),
                        ),
                      ],
                      const SizedBox(height: 20),
                      _Dato(
                        icono: Icons.event_rounded,
                        titulo: '¿Cuándo?',
                        valor: Formatos.fechaLarga(_reporte.fechaEvento),
                      ),
                      _Dato(
                        icono: Icons.place_rounded,
                        titulo: '¿Dónde?',
                        valor: _reporte.lugar,
                      ),
                      if (_reporte.tieneUbicacion) ...[
                        const SizedBox(height: 12),
                        _MapaPequeno(
                          punto: LatLng(_reporte.latitud!, _reporte.longitud!),
                          tipo: _reporte.tipo,
                        ),
                        TextButton.icon(
                          onPressed: _abrirEnMapas,
                          icon: const Icon(Icons.directions_rounded),
                          label: const Text('Abrir en Google Maps'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (_trabajando) const CapaDeCarga(mensaje: 'Guardando…'),
        ],
      ),
      bottomNavigationBar: _barraDeAcciones(esMio),
    );
  }

  /// Botones de abajo: el autor ve "Respuestas" y "Resuelto"; los demás, "¡Es mío!".
  Widget? _barraDeAcciones(bool esMio) {
    Widget barra(List<Widget> botones) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
        child: Row(children: botones),
      ),
    );

    if (esMio) {
      return barra([
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () async {
              await Navigator.pushNamed(
                context,
                Rutas.respuestas,
                arguments: _reporte,
              );
              // Al volver se actualiza el contador de respuestas.
              _refrescar();
            },
            icon: const Icon(Icons.forum_outlined),
            label: Text('Respuestas (${_reporte.respuestas})'),
          ),
        ),
        if (_reporte.abierto) ...[
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton.icon(
              onPressed: _resolver,
              icon: const Icon(Icons.check_rounded),
              label: const Text('Resuelto'),
            ),
          ),
        ],
      ]);
    }
    if (!_reporte.abierto) return null;
    return barra([
      Expanded(
        child: FilledButton.icon(
          onPressed: _responder,
          icon: Icon(
            _reporte.tipo == TipoReporte.encontrado
                ? Icons.front_hand_rounded
                : Icons.volunteer_activism_rounded,
          ),
          label: Text(
            _reporte.tipo == TipoReporte.encontrado
                ? '¡Es mío!'
                : 'Yo lo encontré',
          ),
        ),
      ),
    ]);
  }
}

/// Botón con fondo blanco para que se vea encima de la foto.
class _BotonRedondo extends StatelessWidget {
  const _BotonRedondo({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(6),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          shape: BoxShape.circle,
        ),
        child: child,
      ),
    );
  }
}

class _Aviso extends StatelessWidget {
  const _Aviso({
    required this.icono,
    required this.texto,
    required this.color,
    required this.fondo,
  });

  final IconData icono;
  final String texto;
  final Color color;
  final Color fondo;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: fondo,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(icono, color: color),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              texto,
              style: TextStyle(color: color, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato({required this.icono, required this.titulo, required this.valor});

  final IconData icono;
  final String titulo;
  final String valor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colores.naranjaSuave,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icono, color: Colores.naranja),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                titulo,
                style: const TextStyle(fontSize: 12.5, color: Colores.gris),
              ),
              Text(
                valor,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  color: Colores.marino,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Mapa fijo (sin gestos) con el punto donde se perdió o encontró el objeto.
class _MapaPequeno extends StatelessWidget {
  const _MapaPequeno({required this.punto, required this.tipo});

  final LatLng punto;
  final TipoReporte tipo;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: SizedBox(
        height: 190,
        child: FlutterMap(
          options: MapOptions(
            initialCenter: punto,
            initialZoom: 17.5,
            interactionOptions: const InteractionOptions(
              flags: InteractiveFlag.none,
            ),
          ),
          children: [
            TileLayer(
              urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
              userAgentPackageName: 'mx.anahuacmayab.recupera',
            ),
            MarkerLayer(
              markers: [
                Marker(
                  point: punto,
                  width: 44,
                  height: 44,
                  alignment: Alignment.topCenter,
                  child: Icon(
                    Icons.location_on_rounded,
                    size: 44,
                    color: tipo.color,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
