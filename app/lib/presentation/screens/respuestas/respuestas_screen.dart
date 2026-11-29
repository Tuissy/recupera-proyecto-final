import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/util/formatos.dart';
import '../../../domain/entities/otras_entidades.dart';
import '../../../domain/entities/reporte.dart';
import '../../widgets/comunes.dart';

/// Respuestas que recibió un reporte. Solo la ve su autor (RN-11), por eso
/// incluye el teléfono y el correo de cada persona.
class RespuestasScreen extends StatefulWidget {
  const RespuestasScreen({super.key, required this.reporte});

  final Reporte reporte;

  @override
  State<RespuestasScreen> createState() => _RespuestasScreenState();
}

class _RespuestasScreenState extends State<RespuestasScreen> {
  late Future<List<Respuesta>> _futuro;

  @override
  void initState() {
    super.initState();
    _futuro = _pedir();
  }

  Future<List<Respuesta>> _pedir() {
    final dependencias = AppScope.of(context);
    return dependencias.reportes.respuestas(
      widget.reporte.id,
      matricula: dependencias.perfil.value.matricula,
    );
  }

  Future<void> _abrir(Uri uri) async {
    if (!await launchUrl(uri) && mounted) {
      mostrarMensaje(context, 'No hay una app para abrir esto.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Respuestas')),
      body: FutureBuilder<List<Respuesta>>(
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
                titulo: 'No se pudieron cargar',
                mensaje: error is AppException
                    ? error.mensaje
                    : 'Ocurrió un error inesperado.',
                textoBoton: 'Reintentar',
                alPresionar: () => setState(() => _futuro = _pedir()),
              ),
            );
          }
          final respuestas = estado.data!;
          if (respuestas.isEmpty) {
            return const Center(
              child: EstadoVista(
                titulo: 'Aún no hay respuestas',
                mensaje:
                    'Cuando alguien responda a tu reporte aparecerá aquí con sus datos de contacto.',
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: respuestas.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) {
              final r = respuestas[i];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: Colores.naranjaSuave,
                            child: Text(
                              r.nombre[0],
                              style: const TextStyle(
                                color: Colores.naranja,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.nombre,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 16,
                                  ),
                                ),
                                Text(
                                  Formatos.haceCuanto(r.creadoEn),
                                  style: const TextStyle(
                                    color: Colores.gris,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        r.mensaje,
                        style: const TextStyle(fontSize: 15, height: 1.4),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        children: [
                          if (r.telefono != null)
                            TextButton.icon(
                              onPressed: () =>
                                  _abrir(Uri(scheme: 'tel', path: r.telefono)),
                              icon: const Icon(Icons.call_rounded),
                              label: Text(r.telefono!),
                            ),
                          if (r.correo != null)
                            TextButton.icon(
                              onPressed: () => _abrir(
                                Uri(
                                  scheme: 'mailto',
                                  path: r.correo,
                                  query:
                                      'subject=${Uri.encodeComponent('Recupera: ${widget.reporte.titulo}')}',
                                ),
                              ),
                              icon: const Icon(Icons.mail_outline_rounded),
                              label: const Text('Correo'),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
