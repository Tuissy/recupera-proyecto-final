import 'package:flutter/material.dart';

import '../../../core/di/app_dependencies.dart';
import '../../../domain/entities/reporte.dart';
import '../../navigation/rutas.dart';
import '../../widgets/comunes.dart';
import '../mapa/tab_mapa.dart';
import '../mis_reportes/tab_mis_reportes.dart';
import '../perfil/tab_perfil.dart';
import 'tab_inicio.dart';

/// Pantalla principal con 4 pestañas: Inicio, Mapa, Mis reportes y Perfil.
class InicioScreen extends StatefulWidget {
  const InicioScreen({super.key});

  @override
  State<InicioScreen> createState() => _InicioScreenState();
}

class _InicioScreenState extends State<InicioScreen> {
  int _pestana = 0;

  /// Sub-pestaña de "Mis reportes" (0 publicados, 1 siguiendo, 2 borradores).
  int _subpestanaMis = 0;

  void _irA(int pestana, {int subpestana = 0}) {
    setState(() {
      _pestana = pestana;
      _subpestanaMis = subpestana;
    });
  }

  /// Abre el formulario. Al volver recibe el reporte publicado o "borrador".
  Future<void> _reportar([TipoReporte tipo = TipoReporte.perdido]) async {
    final dependencias = AppScope.of(context);
    if (!dependencias.perfil.value.completo) {
      mostrarMensaje(
        context,
        'Primero escribe tu nombre y matrícula en tu perfil.',
      );
      _irA(3);
      return;
    }
    final resultado = await Navigator.pushNamed(
      context,
      Rutas.nuevo,
      arguments: tipo,
    );
    if (!mounted) return;
    if (resultado is Reporte) {
      mostrarMensaje(context, '¡Listo! Tu reporte ya está publicado.');
      await Navigator.pushNamed(context, Rutas.detalle, arguments: resultado);
    } else if (resultado == 'borrador') {
      mostrarMensaje(
        context,
        'Sin conexión: tu reporte se guardó como borrador.',
        accion: SnackBarAction(
          label: 'Ver',
          onPressed: () => _irA(2, subpestana: 2),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // IndexedStack conserva el estado de cada pestaña al cambiar entre ellas.
      body: IndexedStack(
        index: _pestana,
        children: [
          TabInicio(alReportar: _reportar),
          const TabMapa(),
          TabMisReportes(subpestana: _subpestanaMis),
          const TabPerfil(),
        ],
      ),
      floatingActionButton: _pestana < 2
          ? FloatingActionButton.extended(
              onPressed: _reportar,
              icon: const Icon(Icons.add_rounded),
              label: const Text(
                'Reportar',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _pestana,
        onDestinationSelected: _irA,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Inicio',
          ),
          NavigationDestination(
            icon: Icon(Icons.map_outlined),
            selectedIcon: Icon(Icons.map_rounded),
            label: 'Mapa',
          ),
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2_rounded),
            label: 'Mis reportes',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Perfil',
          ),
        ],
      ),
    );
  }
}
