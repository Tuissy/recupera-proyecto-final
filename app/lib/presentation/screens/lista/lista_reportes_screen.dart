import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/app_exception.dart';
import '../../../domain/entities/otras_entidades.dart';
import '../../../domain/entities/reporte.dart';
import '../../navigation/rutas.dart';
import '../../widgets/comunes.dart';
import '../../widgets/reporte_card.dart';

/// Lista de reportes con buscador y filtro por tipo. Recibe la categoría
/// (si viene de la cuadrícula) a través de [ArgsLista].
class ListaReportesScreen extends StatefulWidget {
  const ListaReportesScreen({super.key, required this.args});

  final ArgsLista args;

  @override
  State<ListaReportesScreen> createState() => _ListaReportesScreenState();
}

class _ListaReportesScreenState extends State<ListaReportesScreen> {
  late TipoReporte? _tipo = widget.args.tipo;
  String _texto = '';
  Timer? _espera;
  late Future<List<Reporte>> _futuro;

  @override
  void initState() {
    super.initState();
    _futuro = _pedir();
  }

  @override
  void dispose() {
    _espera?.cancel();
    super.dispose();
  }

  Future<List<Reporte>> _pedir() => AppScope.of(context).reportes.listar(
    FiltroReportes(
      tipo: _tipo,
      categoriaId: widget.args.categoria?.id,
      texto: _texto,
    ),
  );

  Future<void> _recargar() async {
    final futuro = _pedir();
    setState(() => _futuro = futuro);
    await futuro.catchError((_) => <Reporte>[]);
  }

  /// Espera a que el alumno deje de escribir 400 ms antes de buscar.
  void _alEscribir(String texto) {
    _espera?.cancel();
    _espera = Timer(const Duration(milliseconds: 400), () {
      _texto = texto;
      _recargar();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.args.categoria?.nombre ?? 'Todos los reportes'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              onChanged: _alEscribir,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Buscar por nombre, lugar o seña…',
                prefixIcon: Icon(Icons.search_rounded),
              ),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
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
                      selected: _tipo == tipo,
                      onSelected: (_) {
                        _tipo = tipo;
                        _recargar();
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: FutureBuilder<List<Reporte>>(
              future: _futuro,
              builder: (context, estado) {
                if (estado.connectionState != ConnectionState.done) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (estado.hasError) {
                  final error = estado.error;
                  return Center(
                    child: EstadoVista(
                      esError: true,
                      titulo: 'No se pudo cargar',
                      mensaje: error is AppException
                          ? error.mensaje
                          : 'Ocurrió un error inesperado.',
                      textoBoton: 'Reintentar',
                      alPresionar: _recargar,
                    ),
                  );
                }
                final reportes = estado.data!;
                if (reportes.isEmpty) {
                  return const Center(
                    child: EstadoVista(
                      titulo: 'Nada por aquí',
                      mensaje: 'No hay reportes abiertos con esos filtros.',
                    ),
                  );
                }
                // Lista con desplazamiento: solo construye las tarjetas visibles.
                return RefreshIndicator(
                  onRefresh: _recargar,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    itemCount: reportes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => ReporteCard(
                      reporte: reportes[i],
                      alTocar: () async {
                        await Navigator.pushNamed(
                          context,
                          Rutas.detalle,
                          arguments: reportes[i],
                        );
                        _recargar();
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
