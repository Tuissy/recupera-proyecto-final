import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/config/servidor.dart';
import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/app_exception.dart';
import '../../../domain/entities/otras_entidades.dart';
import '../../../domain/entities/reporte.dart';
import '../../navigation/rutas.dart';
import '../../widgets/comunes.dart';
import '../../widgets/reporte_card.dart';

/// Mapa del campus con un punto por cada reporte abierto que tiene GPS.
class TabMapa extends StatefulWidget {
  const TabMapa({super.key});

  @override
  State<TabMapa> createState() => _TabMapaState();
}

class _TabMapaState extends State<TabMapa> {
  late final AppDependencies _dependencias;
  List<Reporte> _reportes = [];
  TipoReporte? _filtro;
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _dependencias = AppScope.of(context);
    _dependencias.cambios.addListener(_cargar);
    _cargar();
  }

  @override
  void dispose() {
    _dependencias.cambios.removeListener(_cargar);
    super.dispose();
  }

  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      final reportes = await _dependencias.reportes.listar(
        FiltroReportes(tipo: _filtro),
      );
      if (mounted) {
        setState(
          () => _reportes = reportes.where((r) => r.tieneUbicacion).toList(),
        );
      }
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error.mensaje);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  void _vistaPrevia(Reporte reporte) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (hoja) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ReporteCard(
                reporte: reporte,
                alTocar: () => _abrir(hoja, reporte),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => _abrir(hoja, reporte),
                icon: const Icon(Icons.open_in_new_rounded),
                label: const Text('Ver reporte'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _abrir(BuildContext hoja, Reporte reporte) {
    Navigator.pop(hoja);
    Navigator.pushNamed(context, Rutas.detalle, arguments: reporte);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mapa del campus')),
      body: Stack(
        children: [
          FlutterMap(
            options: const MapOptions(
              initialCenter: Campus.centro,
              initialZoom: 17,
              minZoom: 14,
              maxZoom: 19,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'mx.anahuacmayab.recupera',
              ),
              MarkerLayer(
                markers: [
                  for (final r in _reportes)
                    Marker(
                      point: LatLng(r.latitud!, r.longitud!),
                      width: 46,
                      height: 46,
                      child: GestureDetector(
                        onTap: () => _vistaPrevia(r),
                        child: _Punto(reporte: r),
                      ),
                    ),
                ],
              ),
              const RichAttributionWidget(
                attributions: [TextSourceAttribution('OpenStreetMap')],
              ),
            ],
          ),
          Positioned(
            top: 8,
            left: 12,
            right: 12,
            child: Row(
              children: [
                for (final (tipo, texto) in [
                  (null, 'Todos'),
                  (TipoReporte.perdido, 'Perdidos'),
                  (TipoReporte.encontrado, 'Encontrados'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(texto),
                      selected: _filtro == tipo,
                      backgroundColor: Colors.white,
                      onSelected: (_) {
                        _filtro = tipo;
                        _cargar();
                      },
                    ),
                  ),
              ],
            ),
          ),
          if (_cargando)
            const Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: LinearProgressIndicator(),
            ),
          if (_error != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: 16,
              child: Card(
                child: ListTile(
                  leading: const Icon(Icons.cloud_off_rounded),
                  title: Text(_error!),
                  trailing: TextButton(
                    onPressed: _cargar,
                    child: const Text('Reintentar'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Punto redondo con el ícono de la categoría, rojo (perdido) o verde (encontrado).
class _Punto extends StatelessWidget {
  const _Punto({required this.reporte});

  final Reporte reporte;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: reporte.tipo.color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: const [
          BoxShadow(color: Colors.black26, blurRadius: 6, offset: Offset(0, 2)),
        ],
      ),
      child: Icon(
        IconosCategoria.de(reporte.categoriaIcono),
        color: Colors.white,
        size: 22,
      ),
    );
  }
}
