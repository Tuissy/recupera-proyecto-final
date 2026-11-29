import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/perfil.dart';
import '../../../domain/rules/reglas_negocio.dart';
import '../../widgets/comunes.dart';

/// Perfil del alumno y dirección del servidor. Se guarda en el archivo
/// plano perfil.json y se registra en el servidor (POST /api/usuarios).
class TabPerfil extends StatefulWidget {
  const TabPerfil({super.key});

  @override
  State<TabPerfil> createState() => _TabPerfilState();
}

class _TabPerfilState extends State<TabPerfil> {
  final _formulario = GlobalKey<FormState>();
  late final AppDependencies _dependencias;
  late final TextEditingController _nombre,
      _matricula,
      _telefono,
      _correo,
      _servidor;
  bool _guardando = false;
  bool _probando = false;
  bool? _conexionOk;

  @override
  void initState() {
    super.initState();
    _dependencias = AppScope.of(context);
    final p = _dependencias.perfil.value;
    _nombre = TextEditingController(text: p.nombre);
    _matricula = TextEditingController(text: p.matricula);
    _telefono = TextEditingController(text: p.telefono);
    _correo = TextEditingController(text: p.correo);
    _servidor = TextEditingController(text: p.servidor);
  }

  @override
  void dispose() {
    for (final c in [_nombre, _matricula, _telefono, _correo, _servidor]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _probarConexion() async {
    setState(() {
      _probando = true;
      _conexionOk = null;
    });
    final ok = await _dependencias.reportes.probarConexion(_servidor.text);
    if (mounted) {
      setState(() {
        _probando = false;
        _conexionOk = ok;
      });
    }
  }

  Future<void> _guardar() async {
    FocusScope.of(context).unfocus();
    if (!_formulario.currentState!.validate()) return;
    setState(() => _guardando = true);
    final registrado = await _dependencias.guardarPerfil(
      Perfil(
        nombre: _nombre.text.trim(),
        matricula: _matricula.text.trim(),
        telefono: _telefono.text.trim(),
        correo: _correo.text.trim(),
        servidor: _servidor.text.trim(),
        registradoEnServidor: false,
      ),
    );
    if (!mounted) return;
    setState(() => _guardando = false);
    mostrarMensaje(
      context,
      registrado
          ? 'Perfil guardado en el teléfono y en el servidor.'
          : 'Perfil guardado en el teléfono. Se registrará en el servidor cuando haya conexión.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mi perfil')),
      body: Stack(
        children: [
          Form(
            key: _formulario,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
              children: [
                ValueListenableBuilder<Perfil>(
                  valueListenable: _dependencias.perfil,
                  builder: (_, perfil, _) => Column(
                    children: [
                      CircleAvatar(
                        radius: 40,
                        backgroundColor: Colores.naranjaSuave,
                        child: Text(
                          perfil.iniciales,
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            color: Colores.naranja,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Chip(
                        avatar: Icon(
                          perfil.registradoEnServidor
                              ? Icons.cloud_done_rounded
                              : Icons.phone_iphone_rounded,
                          size: 18,
                          color: perfil.registradoEnServidor
                              ? Colores.encontrado
                              : Colores.gris,
                        ),
                        label: Text(
                          perfil.registradoEnServidor
                              ? 'Registrado en el servidor'
                              : 'Guardado solo en este teléfono',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nombre,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Nombre completo',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: ReglasNegocio.nombre,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _matricula,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 8,
                  decoration: const InputDecoration(
                    labelText: 'Matrícula',
                    prefixIcon: Icon(Icons.badge_outlined),
                  ),
                  validator: ReglasNegocio.matricula,
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _telefono,
                  keyboardType: TextInputType.phone,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength: 10,
                  decoration: const InputDecoration(
                    labelText: 'Teléfono (opcional)',
                    prefixIcon: Icon(Icons.phone_outlined),
                    helperText:
                        'Solo lo verá quien publique un objeto que reclames.',
                  ),
                  validator: ReglasNegocio.telefono,
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _correo,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Correo (opcional)',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                  validator: ReglasNegocio.correo,
                ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(4, 24, 0, 12),
                  child: Text(
                    'Conexión con el servidor',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Colores.marino,
                    ),
                  ),
                ),
                TextFormField(
                  controller: _servidor,
                  keyboardType: TextInputType.url,
                  decoration: const InputDecoration(
                    labelText: 'Dirección del servicio web',
                    prefixIcon: Icon(Icons.dns_outlined),
                    helperText:
                        'Emulador Android: http://10.0.2.2:3000 · Teléfono: la IP de la computadora',
                    helperMaxLines: 2,
                  ),
                  validator: (texto) =>
                      (texto ?? '').trim().startsWith(RegExp(r'https?://'))
                      ? null
                      : 'Debe empezar con http:// o https://',
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: _probando ? null : _probarConexion,
                      icon: _probando
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.wifi_find_rounded),
                      label: const Text('Probar conexión'),
                    ),
                    const SizedBox(width: 12),
                    if (_conexionOk != null)
                      Expanded(
                        child: Text(
                          _conexionOk! ? 'Conectado' : 'No responde',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _conexionOk!
                                ? Colores.encontrado
                                : Colores.perdido,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _guardando ? null : _guardar,
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Guardar perfil'),
                ),
                const SizedBox(height: 16),
                const Row(
                  children: [
                    Icon(
                      Icons.description_outlined,
                      size: 18,
                      color: Colores.gris,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Tu perfil se guarda en el archivo perfil.json del teléfono.',
                        style: TextStyle(color: Colores.gris, fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (_guardando) const CapaDeCarga(mensaje: 'Guardando…'),
        ],
      ),
    );
  }
}
