import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/util/formatos.dart';
import '../../../domain/entities/nuevo_reporte.dart';
import '../../../domain/entities/otras_entidades.dart';
import '../../../domain/entities/reporte.dart';
import '../../navigation/rutas.dart';
import '../../widgets/comunes.dart';
import '../../widgets/reporte_card.dart';

/// "Mis reportes" con 3 pestañas:
/// - Publicados: los míos, desde el servidor.
/// - Siguiendo: favoritos guardados en SQLite.
/// - Borradores: reportes sin enviar guardados en SQLite.
class TabMisReportes extends StatefulWidget {
  const TabMisReportes({super.key, this.subpestana = 0});

  final int subpestana;

  @override
  State<TabMisReportes> createState() => _TabMisReportesState();
}

class _TabMisReportesState extends State<TabMisReportes>
    with SingleTickerProviderStateMixin {
  late final TabController _pestanas = TabController(
    length: 3,
    vsync: this,
    initialIndex: widget.subpestana,
  );

  @override
  void didUpdateWidget(TabMisReportes anterior) {
    super.didUpdateWidget(anterior);
    // Si desde otra pantalla nos piden ir a "Borradores", cambiamos de pestaña.
    if (anterior.subpestana != widget.subpestana) {
      _pestanas.animateTo(widget.subpestana);
    }
  }

  @override
  void dispose() {
    _pestanas.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mis reportes'),
        bottom: TabBar(
          controller: _pestanas,
          tabs: const [
            Tab(text: 'Publicados'),
            Tab(text: 'Siguiendo'),
            Tab(text: 'Borradores'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _pestanas,
        children: const [_Publicados(), _Siguiendo(), _Borradores()],
      ),
    );
  }
}

/// Mezcla para que cada lista se recargue cuando algo cambia en la app.
mixin _RecargaConCambios<T extends StatefulWidget> on State<T> {
  late final AppDependencies dependencias;

  Future<void> cargar();

  @override
  void initState() {
    super.initState();
    dependencias = AppScope.of(context);
    dependencias.cambios.addListener(cargar);
    dependencias.perfil.addListener(cargar);
    cargar();
  }

  @override
  void dispose() {
    dependencias.cambios.removeListener(cargar);
    dependencias.perfil.removeListener(cargar);
    super.dispose();
  }
}

// ------------------------------------------------------------- Publicados

class _Publicados extends StatefulWidget {
  const _Publicados();

  @override
  State<_Publicados> createState() => _PublicadosState();
}

class _PublicadosState extends State<_Publicados> with _RecargaConCambios {
  List<Reporte>? _reportes;
  String? _error;

  @override
  Future<void> cargar() async {
    final perfil = dependencias.perfil.value;
    if (!perfil.completo) return;
    try {
      final reportes = await dependencias.reportes.listar(
        FiltroReportes(matricula: perfil.matricula, incluirResueltos: true),
      );
      if (!mounted) return;
      setState(() {
        _reportes = reportes;
        _error = null;
      });
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error.mensaje);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!dependencias.perfil.value.completo) {
      return const Center(
        child: EstadoVista(
          titulo: 'Completa tu perfil',
          mensaje: 'Con tu matrícula verás aquí lo que publiques.',
        ),
      );
    }
    if (_error != null && _reportes == null) {
      return Center(
        child: EstadoVista(
          esError: true,
          titulo: 'Sin conexión',
          mensaje: _error!,
          textoBoton: 'Reintentar',
          alPresionar: cargar,
        ),
      );
    }
    final reportes = _reportes;
    if (reportes == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (reportes.isEmpty) {
      return const Center(
        child: EstadoVista(
          titulo: 'Aún no publicas nada',
          mensaje: 'Usa el botón "Reportar" de la pantalla de inicio.',
        ),
      );
    }
    return RefreshIndicator(
      onRefresh: cargar,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: reportes.length,
        separatorBuilder: (_, _) => const SizedBox(height: 10),
        itemBuilder: (_, i) => ReporteCard(
          reporte: reportes[i],
          alTocar: () => Navigator.pushNamed(
            context,
            Rutas.detalle,
            arguments: reportes[i],
          ),
        ),
      ),
    );
  }
}

// -------------------------------------------------------------- Siguiendo

class _Siguiendo extends StatefulWidget {
  const _Siguiendo();

  @override
  State<_Siguiendo> createState() => _SiguiendoState();
}

class _SiguiendoState extends State<_Siguiendo> with _RecargaConCambios {
  List<Favorito>? _favoritos;

  /// Lee SQLite y, si hay conexión, actualiza los estados con el servidor.
  @override
  Future<void> cargar() async {
    final locales = await dependencias.favoritos.todos();
    if (mounted) setState(() => _favoritos = locales);
    if (locales.isEmpty) return;
    try {
      final actuales = await dependencias.reportes.listar(
        FiltroReportes(
          ids: [for (final f in locales) f.reporteId],
          incluirResueltos: true,
        ),
      );
      await dependencias.favoritos.actualizarDesde(actuales);
      final refrescados = await dependencias.favoritos.todos();
      if (mounted) setState(() => _favoritos = refrescados);
    } on AppException {
      // Sin conexión se muestran tal como estaban guardados.
    }
  }

  Future<void> _abrir(Favorito favorito) async {
    try {
      final reporte = await dependencias.reportes.obtener(favorito.reporteId);
      if (mounted) {
        await Navigator.pushNamed(context, Rutas.detalle, arguments: reporte);
      }
    } on AppException catch (error) {
      if (mounted) mostrarMensaje(context, error.mensaje);
    }
  }

  @override
  Widget build(BuildContext context) {
    final favoritos = _favoritos;
    if (favoritos == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (favoritos.isEmpty) {
      return const Center(
        child: EstadoVista(
          titulo: 'No sigues ningún reporte',
          mensaje:
              'Toca el marcador en un reporte para guardarlo aquí, aunque no tengas conexión.',
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _Nota(
          Icons.sd_storage_outlined,
          'Guardados en el teléfono (SQLite). Desliza para quitar.',
        ),
        for (final f in favoritos)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Dismissible(
              key: ValueKey(f.reporteId),
              direction: DismissDirection.endToStart,
              background: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                decoration: BoxDecoration(
                  color: Colores.perdidoSuave,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: Colores.perdido,
                ),
              ),
              onDismissed: (_) async {
                await dependencias.favoritos.quitar(f.reporteId);
                setState(() => favoritos.remove(f));
              },
              child: Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  onTap: () => _abrir(f),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  leading: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: SizedBox(
                      width: 52,
                      height: 52,
                      child: FotoReporte(
                        url: f.fotoUrl,
                        icono: 'otros',
                        tipo: f.tipo,
                        tamanoIcono: 24,
                      ),
                    ),
                  ),
                  title: Text(
                    f.titulo,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    '${f.tipo.etiqueta} · ${f.lugar} · ${Formatos.fecha(f.fechaEvento)}',
                  ),
                  trailing: f.estado == EstadoReporte.resuelto
                      ? const EtiquetaResuelto()
                      : const Icon(Icons.chevron_right_rounded),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

// ------------------------------------------------------------- Borradores

class _Borradores extends StatefulWidget {
  const _Borradores();

  @override
  State<_Borradores> createState() => _BorradoresState();
}

class _BorradoresState extends State<_Borradores> with _RecargaConCambios {
  List<Borrador>? _borradores;
  int? _enviando;

  @override
  Future<void> cargar() async {
    final borradores = await dependencias.borradores.todos();
    if (mounted) setState(() => _borradores = borradores);
  }

  Future<void> _enviar(Borrador borrador) async {
    setState(() => _enviando = borrador.id);
    try {
      await dependencias.enviarBorrador(borrador, dependencias.perfil.value);
      if (!mounted) return;
      mostrarMensaje(context, '"${borrador.datos.titulo}" se publicó.');
      dependencias.avisarCambio();
    } on AppException catch (error) {
      if (mounted) mostrarMensaje(context, error.mensaje);
      await cargar();
    } finally {
      if (mounted) setState(() => _enviando = null);
    }
  }

  Future<void> _borrar(Borrador borrador) async {
    await dependencias.borradores.borrar(borrador.id);
    await cargar();
  }

  @override
  Widget build(BuildContext context) {
    final borradores = _borradores;
    if (borradores == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (borradores.isEmpty) {
      return const Center(
        child: EstadoVista(
          titulo: 'Sin borradores',
          mensaje:
              'Si publicas sin conexión, tu reporte se guarda aquí para enviarlo después.',
        ),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const _Nota(
          Icons.cloud_upload_outlined,
          'No se pudieron enviar por falta de conexión. Guardados en SQLite.',
        ),
        for (final b in borradores)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        EtiquetaTipo(b.datos.tipo, compacta: true),
                        const Spacer(),
                        Text(
                          'Guardado ${Formatos.haceCuanto(b.guardadoEn).toLowerCase()}',
                          style: const TextStyle(
                            color: Colores.gris,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      b.datos.titulo,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '${b.datos.categoria} · ${b.datos.lugar}',
                      style: const TextStyle(color: Colores.gris),
                    ),
                    if (b.ultimoError != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        b.ultimoError!,
                        style: const TextStyle(
                          color: Colores.perdido,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: _enviando == null
                              ? () => _borrar(b)
                              : null,
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: const Text('Borrar'),
                        ),
                        const Spacer(),
                        FilledButton.icon(
                          onPressed: _enviando == null
                              ? () => _enviar(b)
                              : null,
                          icon: _enviando == b.id
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.send_rounded),
                          label: const Text('Enviar ahora'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _Nota extends StatelessWidget {
  const _Nota(this.icono, this.texto);

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icono, size: 18, color: Colores.gris),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(color: Colores.gris, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
