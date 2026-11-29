import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/reporte.dart';
import '../../../domain/rules/reglas_negocio.dart';
import '../../widgets/comunes.dart';

/// Formulario para responder a un reporte: "¡Es mío!" o "Yo lo encontré".
/// Recibe el reporte desde la pantalla de detalle.
class ResponderScreen extends StatefulWidget {
  const ResponderScreen({super.key, required this.reporte});

  final Reporte reporte;

  @override
  State<ResponderScreen> createState() => _ResponderScreenState();
}

class _ResponderScreenState extends State<ResponderScreen> {
  final _formulario = GlobalKey<FormState>();
  final _mensaje = TextEditingController();

  /// Campo lógico: el alumno acepta compartir su teléfono y correo.
  bool _comparteContacto = false;
  bool _enviando = false;
  String? _errorContacto;

  bool get _esEncontrado => widget.reporte.tipo == TipoReporte.encontrado;

  @override
  void dispose() {
    _mensaje.dispose();
    super.dispose();
  }

  Future<void> _enviar() async {
    final valido = _formulario.currentState!.validate();
    setState(
      () => _errorContacto = _comparteContacto
          ? null
          : 'Acepta compartir tus datos para que te contacten.',
    );
    if (!valido || !_comparteContacto) return;

    final dependencias = AppScope.of(context);
    final perfil = dependencias.perfil.value;
    setState(() => _enviando = true);
    try {
      await dependencias.reportes.registrarUsuario(perfil);
      await dependencias.reportes.responder(
        widget.reporte.id,
        matricula: perfil.matricula,
        mensaje: _mensaje.text,
      );
      if (!mounted) return;
      dependencias.avisarCambio();
      Navigator.pop(context, true);
    } on AppException catch (error) {
      if (mounted) mostrarMensaje(context, error.mensaje);
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final reporte = widget.reporte;
    return Scaffold(
      appBar: AppBar(
        title: Text(_esEncontrado ? '¡Es mío!' : 'Yo lo encontré'),
      ),
      body: Stack(
        children: [
          Form(
            key: _formulario,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: SizedBox(
                            width: 60,
                            height: 60,
                            child: FotoReporte(
                              url: reporte.fotoUrl,
                              icono: reporte.categoriaIcono,
                              tipo: reporte.tipo,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                reporte.titulo,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                              Text(
                                '${reporte.lugar} · de ${reporte.autor}',
                                style: const TextStyle(color: Colores.gris),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  _esEncontrado
                      ? 'Para comprobar que es tuyo, describe una seña que no se vea en la foto: '
                            'una calcomanía, lo que había dentro, una marca…'
                      : 'Cuéntale dónde y cuándo lo encontraste y dónde lo tienes ahora.',
                  style: const TextStyle(
                    fontSize: 15,
                    height: 1.4,
                    color: Colores.marino,
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _mensaje,
                  minLines: 4,
                  maxLines: 6,
                  maxLength: ReglasNegocio.mensajeMax,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Tu mensaje',
                    alignLabelWithHint: true,
                  ),
                  validator: ReglasNegocio.mensajeRespuesta,
                ),
                CheckboxListTile(
                  value: _comparteContacto,
                  onChanged: (valor) => setState(() {
                    _comparteContacto = valor ?? false;
                    if (_comparteContacto) _errorContacto = null;
                  }),
                  controlAffinity: ListTileControlAffinity.leading,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'Comparto mi teléfono y correo con ${reporte.autor.split(' ').first}',
                  ),
                  subtitle: const Text(
                    'Solo quien publicó el reporte podrá verlos.',
                  ),
                ),
                if (_errorContacto != null)
                  Text(
                    _errorContacto!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _enviando ? null : _enviar,
                  icon: const Icon(Icons.send_rounded),
                  label: const Text('Enviar respuesta'),
                ),
              ],
            ),
          ),
          if (_enviando) const CapaDeCarga(mensaje: 'Enviando…'),
        ],
      ),
    );
  }
}
