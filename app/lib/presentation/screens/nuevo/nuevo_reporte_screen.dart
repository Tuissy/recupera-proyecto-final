import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../../core/config/servidor.dart';
import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/util/formatos.dart';
import '../../../domain/entities/categoria.dart';
import '../../../domain/entities/nuevo_reporte.dart';
import '../../../domain/entities/otras_entidades.dart';
import '../../../domain/entities/reporte.dart';
import '../../../domain/rules/reglas_negocio.dart';
import '../../../domain/services/servicios.dart';
import '../../../domain/usecases/publicar_reporte.dart';
import '../../widgets/comunes.dart';

/// Formulario "Reportar un objeto". Usa todos los tipos de campo:
/// texto (título y descripción), numérico (recompensa), lógicos (interruptores),
/// selector de fecha, listas desplegables, cámara y GPS.
class NuevoReporteScreen extends StatefulWidget {
  const NuevoReporteScreen({super.key, required this.tipoInicial});

  final TipoReporte tipoInicial;

  @override
  State<NuevoReporteScreen> createState() => _NuevoReporteScreenState();
}

class _NuevoReporteScreenState extends State<NuevoReporteScreen> {
  final _formulario = GlobalKey<FormState>();
  final _titulo = TextEditingController();
  final _descripcion = TextEditingController();
  final _recompensa = TextEditingController();

  late final AppDependencies _dependencias;
  late TipoReporte _tipo = widget.tipoInicial;
  List<Categoria> _categorias = [];
  bool _categoriasDeCopiaLocal = false;
  Categoria? _categoria;
  DateTime _fecha = Formatos.soloDia(DateTime.now());
  String? _lugar;
  Coordenadas? _coordenadas;
  bool _buscandoGps = false;
  bool _ofreceRecompensa = false;
  bool _entregadoOficina = false;
  String? _rutaFoto;
  Map<String, String> _errores = {};
  bool _enviando = false;

  /// Después del primer intento, los errores se actualizan mientras se escribe.
  bool _intentoPublicar = false;

  @override
  void initState() {
    super.initState();
    _dependencias = AppScope.of(context);
    _cargarCategorias();
  }

  @override
  void dispose() {
    _titulo.dispose();
    _descripcion.dispose();
    _recompensa.dispose();
    super.dispose();
  }

  /// Categorías del servidor o, sin conexión, de la copia en SQLite.
  Future<void> _cargarCategorias() async {
    try {
      final resultado = await _dependencias.categorias.obtener();
      if (!mounted) return;
      setState(() {
        _categorias = resultado.categorias;
        _categoriasDeCopiaLocal = resultado.desdeCopiaLocal;
      });
    } on AppException catch (error) {
      if (mounted) mostrarMensaje(context, error.mensaje);
    }
  }

  // ------------------------------------------------------------ gadgets

  /// Gadget 1: cámara o galería.
  Future<void> _elegirFoto(OrigenFoto origen) async {
    try {
      final ruta = await _dependencias.camara.tomarFoto(origen);
      if (ruta == null || !mounted) return;
      setState(() {
        _rutaFoto = ruta;
        _errores.remove('foto');
      });
    } on AppException catch (error) {
      if (mounted) mostrarMensaje(context, error.mensaje);
    }
  }

  /// Gadget 2: GPS.
  Future<void> _obtenerUbicacion() async {
    setState(() => _buscandoGps = true);
    try {
      final coordenadas = await _dependencias.ubicacion.obtenerUbicacion();
      if (mounted) setState(() => _coordenadas = coordenadas);
    } on UbicacionException catch (error) {
      if (mounted) await _explicarErrorGps(error);
    } finally {
      if (mounted) setState(() => _buscandoGps = false);
    }
  }

  Future<void> _explicarErrorGps(UbicacionException error) {
    return showDialog<void>(
      context: context,
      builder: (contexto) => AlertDialog(
        icon: const Icon(Icons.location_off_rounded),
        title: const Text('No se obtuvo la ubicación'),
        content: Text(
          '${error.mensaje}\n\nPuedes publicar sin GPS: el lugar del campus es suficiente.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(contexto),
            child: const Text('Entendido'),
          ),
          if (error.accion != AccionUbicacion.ninguna)
            FilledButton(
              onPressed: () {
                Navigator.pop(contexto);
                _dependencias.ubicacion.abrirAjustes(error.accion);
              },
              child: Text(
                error.accion == AccionUbicacion.encenderGps
                    ? 'Encender GPS'
                    : 'Abrir ajustes',
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _elegirFecha() async {
    // Cierra el teclado para que no vuelva a abrirse al cerrar el calendario.
    FocusScope.of(context).unfocus();
    final hoy = DateTime.now();
    final fecha = await showDatePicker(
      context: context,
      initialDate: _fecha,
      // RN-04: solo los últimos 90 días y nunca una fecha futura.
      firstDate: ReglasNegocio.primerDiaPermitido(hoy),
      lastDate: hoy,
      helpText: '¿Qué día fue?',
    );
    if (fecha != null) setState(() => _fecha = fecha);
  }

  // ------------------------------------------------------------ publicar

  NuevoReporte _armarReporte() => NuevoReporte(
    tipo: _tipo,
    titulo: _titulo.text,
    descripcion: _descripcion.text,
    categoriaId: _categoria?.id,
    categoria: _categoria?.nombre ?? '',
    fechaEvento: _fecha,
    lugar: _lugar,
    latitud: _coordenadas?.latitud,
    longitud: _coordenadas?.longitud,
    ofreceRecompensa: _tipo == TipoReporte.perdido && _ofreceRecompensa,
    recompensa: double.tryParse(_recompensa.text) ?? 0,
    entregadoOficina: _tipo == TipoReporte.encontrado && _entregadoOficina,
    rutaFoto: _rutaFoto,
  );

  Future<void> _publicar() async {
    FocusScope.of(context).unfocus();
    setState(() => _intentoPublicar = true);
    final camposValidos = _formulario.currentState!.validate();
    final nuevo = _armarReporte();
    final errores = ReglasNegocio.validarReporte(nuevo);
    if (!camposValidos || errores.isNotEmpty) {
      setState(() => _errores = errores);
      mostrarMensaje(context, 'Revisa los campos marcados en rojo.');
      return;
    }

    setState(() => _enviando = true);
    final resultado = await _dependencias.publicarReporte(
      nuevo,
      _dependencias.perfil.value,
    );
    if (!mounted) return;
    setState(() => _enviando = false);

    switch (resultado) {
      case Publicado(:final reporte):
        _dependencias.avisarCambio();
        Navigator.pop(context, reporte);
      case GuardadoComoBorrador():
        _dependencias.avisarCambio();
        Navigator.pop(context, 'borrador');
      case DatosInvalidos(:final errores):
        setState(() => _errores = errores);
        mostrarMensaje(
          context,
          errores['perfil'] ?? 'Revisa los campos marcados en rojo.',
        );
      case ErrorAlPublicar(:final error):
        mostrarMensaje(context, error.mensaje);
    }
  }

  @override
  Widget build(BuildContext context) {
    final esPerdido = _tipo == TipoReporte.perdido;
    return Scaffold(
      appBar: AppBar(title: const Text('Reportar un objeto')),
      body: Stack(
        children: [
          Form(
            key: _formulario,
            autovalidateMode: _intentoPublicar
                ? AutovalidateMode.onUserInteraction
                : AutovalidateMode.disabled,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
              children: [
                SegmentedButton<TipoReporte>(
                  segments: const [
                    ButtonSegment(
                      value: TipoReporte.perdido,
                      label: Text('Perdí algo'),
                      icon: Icon(Icons.search_rounded),
                    ),
                    ButtonSegment(
                      value: TipoReporte.encontrado,
                      label: Text('Encontré algo'),
                      icon: Icon(Icons.volunteer_activism_rounded),
                    ),
                  ],
                  selected: {_tipo},
                  onSelectionChanged: (seleccion) => setState(() {
                    _tipo = seleccion.first;
                    _errores = {};
                  }),
                ),
                _Seccion(
                  'Foto del objeto',
                  nota: esPerdido ? 'Opcional' : 'Obligatoria',
                ),
                _SelectorFoto(
                  ruta: _rutaFoto,
                  error: _errores['foto'],
                  alElegir: _elegirFoto,
                  alQuitar: () => setState(() => _rutaFoto = null),
                ),
                const _Seccion('Datos del objeto'),
                TextFormField(
                  controller: _titulo,
                  maxLength: ReglasNegocio.tituloMax,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: 'Título',
                    hintText: esPerdido
                        ? 'Ej. AirPods con estuche blanco'
                        : 'Ej. Llavero con tres llaves',
                    prefixIcon: const Icon(Icons.title_rounded),
                  ),
                  validator: ReglasNegocio.titulo,
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<Categoria>(
                  initialValue: _categoria,
                  isExpanded: true,
                  // En el campo cerrado solo se muestra el nombre (el ícono ya está a la izquierda).
                  selectedItemBuilder: (_) => [
                    for (final c in _categorias) Text(c.nombre),
                  ],
                  items: [
                    for (final c in _categorias)
                      DropdownMenuItem(
                        value: c,
                        child: Row(
                          children: [
                            Icon(
                              IconosCategoria.de(c.icono),
                              size: 20,
                              color: Colores.naranja,
                            ),
                            const SizedBox(width: 10),
                            Text(c.nombre),
                          ],
                        ),
                      ),
                  ],
                  onChanged: (c) => setState(() => _categoria = c),
                  decoration: InputDecoration(
                    labelText: 'Categoría',
                    prefixIcon: const Icon(Icons.category_outlined),
                    helperText: _categoriasDeCopiaLocal
                        ? 'Sin conexión: categorías guardadas en el teléfono.'
                        : null,
                  ),
                  validator: (c) => c == null ? 'Elige una categoría.' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _descripcion,
                  minLines: 3,
                  maxLines: 5,
                  maxLength: ReglasNegocio.descripcionMax,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Descripción (opcional)',
                    hintText: 'Color, marca, señas particulares…',
                    alignLabelWithHint: true,
                  ),
                  validator: ReglasNegocio.descripcion,
                ),
                const _Seccion('¿Cuándo y dónde?'),
                // Selector de fecha.
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _elegirFecha,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: esPerdido
                          ? 'Fecha en que lo perdiste'
                          : 'Fecha en que lo encontraste',
                      prefixIcon: const Icon(Icons.event_rounded),
                      suffixIcon: const Icon(Icons.edit_calendar_rounded),
                      errorText: _errores['fechaEvento'],
                    ),
                    child: Text(Formatos.fechaLarga(_fecha)),
                  ),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _lugar,
                  isExpanded: true,
                  items: [
                    for (final l in Campus.lugares)
                      DropdownMenuItem(value: l, child: Text(l)),
                  ],
                  onChanged: (l) => setState(() => _lugar = l),
                  decoration: const InputDecoration(
                    labelText: 'Lugar del campus',
                    prefixIcon: Icon(Icons.place_outlined),
                  ),
                  validator: (l) =>
                      l == null ? 'Elige el lugar del campus.' : null,
                ),
                const SizedBox(height: 14),
                _TarjetaGps(
                  coordenadas: _coordenadas,
                  buscando: _buscandoGps,
                  alObtener: _obtenerUbicacion,
                  alQuitar: () => setState(() => _coordenadas = null),
                ),
                const _Seccion('Detalles'),
                // Campos lógicos que cambian según el tipo (RN-06 y RN-07).
                if (esPerdido) ...[
                  SwitchListTile(
                    value: _ofreceRecompensa,
                    onChanged: (valor) =>
                        setState(() => _ofreceRecompensa = valor),
                    secondary: const Icon(
                      Icons.card_giftcard_rounded,
                      color: Colores.naranja,
                    ),
                    title: const Text('Ofrezco recompensa'),
                    subtitle: const Text(
                      'Para quien lo encuentre y te lo regrese.',
                    ),
                    contentPadding: EdgeInsets.zero,
                  ),
                  if (_ofreceRecompensa)
                    TextFormField(
                      controller: _recompensa,
                      // Entrada numérica: solo dígitos.
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(4),
                      ],
                      decoration: const InputDecoration(
                        labelText: 'Monto de la recompensa',
                        prefixText: r'$ ',
                        suffixText: 'MXN',
                        helperText: r'De $1 a $5,000.',
                      ),
                      validator: (texto) => ReglasNegocio.recompensa(
                        _tipo,
                        true,
                        double.tryParse(texto ?? ''),
                      ),
                    ),
                ] else
                  SwitchListTile(
                    value: _entregadoOficina,
                    onChanged: (valor) =>
                        setState(() => _entregadoOficina = valor),
                    secondary: const Icon(
                      Icons.storefront_rounded,
                      color: Colores.encontrado,
                    ),
                    title: const Text('Lo entregué en Objetos Perdidos'),
                    subtitle: const Text('Oficina de Servicios Escolares.'),
                    contentPadding: EdgeInsets.zero,
                  ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: _enviando ? null : _publicar,
                  icon: const Icon(Icons.send_rounded),
                  label: const Text('Publicar reporte'),
                ),
              ],
            ),
          ),
          if (_enviando) const CapaDeCarga(mensaje: 'Publicando…'),
        ],
      ),
    );
  }
}

class _Seccion extends StatelessWidget {
  const _Seccion(this.titulo, {this.nota});

  final String titulo;
  final String? nota;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Row(
        children: [
          Text(
            titulo,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Colores.marino,
            ),
          ),
          const Spacer(),
          if (nota != null)
            Text(
              nota!,
              style: const TextStyle(color: Colores.gris, fontSize: 13),
            ),
        ],
      ),
    );
  }
}

/// Vista previa de la foto con botones de cámara y galería.
class _SelectorFoto extends StatelessWidget {
  const _SelectorFoto({
    required this.ruta,
    required this.error,
    required this.alElegir,
    required this.alQuitar,
  });

  final String? ruta;
  final String? error;
  final ValueChanged<OrigenFoto> alElegir;
  final VoidCallback alQuitar;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (ruta != null)
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Image.file(
                  File(ruta!),
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconButton.filledTonal(
                  onPressed: alQuitar,
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          )
        else
          Container(
            height: 120,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: error == null
                    ? Colores.borde
                    : Theme.of(context).colorScheme.error,
              ),
            ),
            alignment: Alignment.center,
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_a_photo_outlined, size: 34, color: Colores.gris),
                SizedBox(height: 6),
                Text(
                  'Agrega una foto del objeto',
                  style: TextStyle(color: Colores.gris),
                ),
              ],
            ),
          ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 12),
            child: Text(
              error!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 12.5,
              ),
            ),
          ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => alElegir(OrigenFoto.camara),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Cámara'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => alElegir(OrigenFoto.galeria),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Galería'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Tarjeta del GPS: botón para obtener la ubicación y mapa con el punto.
class _TarjetaGps extends StatelessWidget {
  const _TarjetaGps({
    required this.coordenadas,
    required this.buscando,
    required this.alObtener,
    required this.alQuitar,
  });

  final Coordenadas? coordenadas;
  final bool buscando;
  final VoidCallback alObtener;
  final VoidCallback alQuitar;

  @override
  Widget build(BuildContext context) {
    final c = coordenadas;
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          if (c != null)
            SizedBox(
              height: 150,
              child: FlutterMap(
                options: MapOptions(
                  initialCenter: LatLng(c.latitud, c.longitud),
                  initialZoom: 17.5,
                  interactionOptions: const InteractionOptions(
                    flags: InteractiveFlag.none,
                  ),
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'mx.anahuacmayab.recupera',
                  ),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: LatLng(c.latitud, c.longitud),
                        width: 40,
                        height: 40,
                        alignment: Alignment.topCenter,
                        child: const Icon(
                          Icons.location_on_rounded,
                          size: 40,
                          color: Colores.naranja,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ListTile(
            leading: const Icon(
              Icons.my_location_rounded,
              color: Colores.naranja,
            ),
            title: Text(
              c == null ? 'Ubicación GPS (opcional)' : 'Ubicación guardada',
            ),
            subtitle: Text(
              c == null
                  ? 'Marca el punto exacto en el mapa.'
                  : '${c.latitud.toStringAsFixed(5)}, ${c.longitud.toStringAsFixed(5)}'
                        '${c.precision == null ? '' : '  (±${c.precision!.round()} m)'}',
            ),
            trailing: buscando
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : c == null
                ? FilledButton.tonal(
                    onPressed: alObtener,
                    child: const Text('Obtener'),
                  )
                : IconButton(
                    onPressed: alQuitar,
                    icon: const Icon(Icons.close_rounded),
                    tooltip: 'Quitar',
                  ),
          ),
        ],
      ),
    );
  }
}
