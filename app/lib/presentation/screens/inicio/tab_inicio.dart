import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../core/errors/app_exception.dart';
import '../../../core/theme/app_theme.dart';
import '../../../domain/entities/categoria.dart';
import '../../../domain/entities/otras_entidades.dart';
import '../../../domain/entities/reporte.dart';
import '../../navigation/rutas.dart';
import '../../widgets/comunes.dart';
import '../../widgets/reporte_card.dart';

/// Pestaña de inicio: encabezado con la foto del campus, accesos rápidos,
/// cuadrícula de categorías y los reportes más recientes.
class TabInicio extends StatefulWidget {
  const TabInicio({super.key, required this.alReportar});

  final Future<void> Function([TipoReporte tipo]) alReportar;

  @override
  State<TabInicio> createState() => _TabInicioState();
}

class _TabInicioState extends State<TabInicio> {
  late final AppDependencies _dependencias;
  Estadisticas? _estadisticas;
  List<Categoria> _categorias = [];
  List<Reporte> _recientes = [];
  bool _cargando = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _dependencias = AppScope.of(context);
    // Si se publica o resuelve algo en otra pantalla, se recarga.
    _dependencias.cambios.addListener(_cargar);
    _dependencias.perfil.addListener(_alCambiarPerfil);
    _cargar();
  }

  @override
  void dispose() {
    _dependencias.cambios.removeListener(_cargar);
    _dependencias.perfil.removeListener(_alCambiarPerfil);
    super.dispose();
  }

  void _alCambiarPerfil() => setState(() {});

  /// Pide al servidor las estadísticas, las categorías y lo más reciente.
  Future<void> _cargar() async {
    setState(() {
      _cargando = true;
      _error = null;
    });
    try {
      // Las categorías van primero porque tienen copia local en SQLite.
      final categorias = await _dependencias.categorias.obtener();
      if (mounted) setState(() => _categorias = categorias.categorias);
      final resultados = await Future.wait([
        _dependencias.reportes.estadisticas(),
        _dependencias.reportes.listar(const FiltroReportes()),
      ]);
      if (!mounted) return;
      setState(() {
        _estadisticas = resultados[0] as Estadisticas;
        _recientes = resultados[1] as List<Reporte>;
      });
    } on AppException catch (error) {
      if (mounted) setState(() => _error = error.mensaje);
    } finally {
      if (mounted) setState(() => _cargando = false);
    }
  }

  Future<void> _abrir(Reporte reporte) =>
      Navigator.pushNamed(context, Rutas.detalle, arguments: reporte);

  @override
  Widget build(BuildContext context) {
    final perfil = _dependencias.perfil.value;
    return RefreshIndicator(
      onRefresh: _cargar,
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          // Encabezado que se encoge al desplazar; deja una franja azul bajo
          // la barra de estado para que el contenido no se encime con la hora.
          SliverAppBar(
            pinned: true,
            toolbarHeight: 0,
            expandedHeight: 240,
            backgroundColor: Colores.marino,
            surfaceTintColor: Colors.transparent,
            flexibleSpace: FlexibleSpaceBar(
              background: _Encabezado(
                nombre: perfil.nombre,
                estadisticas: _estadisticas,
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: _AccionesRapidas(alReportar: widget.alReportar),
          ),
          if (_error != null)
            SliverToBoxAdapter(
              child: _AvisoSinConexion(mensaje: _error!, alReintentar: _cargar),
            ),
          if (_categorias.isNotEmpty) ...[
            const SliverToBoxAdapter(child: TituloSeccion('Categorías')),
            // Cuadrícula de 3 columnas con las categorías.
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 1.02,
                ),
                itemCount: _categorias.length,
                itemBuilder: (_, i) => _CategoriaTile(
                  categoria: _categorias[i],
                  // Pasa la categoría elegida a la pantalla de lista.
                  alTocar: () => Navigator.pushNamed(
                    context,
                    Rutas.lista,
                    arguments: ArgsLista(categoria: _categorias[i]),
                  ),
                ),
              ),
            ),
          ],
          SliverToBoxAdapter(
            child: TituloSeccion(
              'Lo más reciente',
              accion: 'Ver todo',
              alPresionar: () => Navigator.pushNamed(
                context,
                Rutas.lista,
                arguments: const ArgsLista(),
              ),
            ),
          ),
          if (_cargando && _recientes.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            )
          else if (_recientes.isEmpty && _error == null)
            const SliverToBoxAdapter(
              child: EstadoVista(
                titulo: 'Todo en orden',
                mensaje: 'Nadie ha reportado objetos todavía.',
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList.separated(
                itemCount: _recientes.length.clamp(0, 5),
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemBuilder: (_, i) => ReporteCard(
                  reporte: _recientes[i],
                  alTocar: () => _abrir(_recientes[i]),
                ),
              ),
            ),
          const SliverToBoxAdapter(child: SizedBox(height: 100)),
        ],
      ),
    );
  }
}

/// "1 perdido", "3 perdidos" o "– perdidos" mientras carga.
String _cantidad(int? n, String palabra) =>
    n == 1 ? '1 $palabra' : '${n ?? '–'} ${palabra}s';

/// Encabezado con la foto del campus de fondo, el saludo y los números.
class _Encabezado extends StatelessWidget {
  const _Encabezado({required this.nombre, required this.estadisticas});

  final String nombre;
  final Estadisticas? estadisticas;

  @override
  Widget build(BuildContext context) {
    final primerNombre = nombre.trim().split(' ').first;
    return SizedBox.expand(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset('assets/images/campus.jpg', fit: BoxFit.cover),
          // Degradado oscuro para que el texto blanco se lea sobre la foto.
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0x33000000), Color(0xE614213D)],
              ),
            ),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.asset(
                          'assets/images/logo.png',
                          width: 36,
                          height: 36,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Recupera',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  Text(
                    primerNombre.isEmpty ? '¡Hola!' : '¡Hola, $primerNombre!',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    '¿Perdiste o encontraste algo en el campus?',
                    style: TextStyle(color: Colors.white70, fontSize: 15),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Pastilla(
                        Icons.search_rounded,
                        _cantidad(estadisticas?.perdidos, 'perdido'),
                      ),
                      _Pastilla(
                        Icons.volunteer_activism_rounded,
                        _cantidad(estadisticas?.encontrados, 'encontrado'),
                      ),
                      _Pastilla(
                        Icons.check_circle_outline_rounded,
                        _cantidad(estadisticas?.resueltos, 'resuelto'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Pastilla extends StatelessWidget {
  const _Pastilla(this.icono, this.texto);

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 15, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            texto,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

/// Dos botones grandes: "Perdí algo" y "Encontré algo".
class _AccionesRapidas extends StatelessWidget {
  const _AccionesRapidas({required this.alReportar});

  final Future<void> Function([TipoReporte tipo]) alReportar;

  @override
  Widget build(BuildContext context) {
    Widget boton(TipoReporte tipo, String titulo, String subtitulo) {
      return Expanded(
        child: Material(
          color: tipo.fondo,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => alReportar(tipo),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(tipo.icono, color: tipo.color, size: 28),
                  const SizedBox(height: 8),
                  Text(
                    titulo,
                    style: TextStyle(
                      color: tipo.color,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    subtitulo,
                    style: const TextStyle(color: Colores.gris, fontSize: 12.5),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          boton(TipoReporte.perdido, 'Perdí algo', 'Avisa a la comunidad'),
          const SizedBox(width: 12),
          boton(TipoReporte.encontrado, 'Encontré algo', 'Ayuda a su dueño'),
        ],
      ),
    );
  }
}

/// Una categoría dentro de la cuadrícula.
class _CategoriaTile extends StatelessWidget {
  const _CategoriaTile({required this.categoria, required this.alTocar});

  final Categoria categoria;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: const BoxDecoration(
                  color: Colores.naranjaSuave,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  IconosCategoria.de(categoria.icono),
                  color: Colores.naranja,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                categoria.nombre,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Colores.marino,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                categoria.abiertos == 1
                    ? '1 abierto'
                    : '${categoria.abiertos} abiertos',
                style: const TextStyle(fontSize: 11.5, color: Colores.gris),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Aviso cuando no se pudo hablar con el servidor.
class _AvisoSinConexion extends StatelessWidget {
  const _AvisoSinConexion({required this.mensaje, required this.alReintentar});

  final String mensaje;
  final VoidCallback alReintentar;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colores.perdidoSuave,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(Icons.cloud_off_rounded, color: Colores.perdido),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                mensaje,
                style: const TextStyle(
                  color: Colores.perdido,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            TextButton(
              onPressed: alReintentar,
              child: const Text('Reintentar'),
            ),
          ],
        ),
      ),
    );
  }
}
