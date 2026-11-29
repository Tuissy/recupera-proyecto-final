import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../core/util/formatos.dart';
import '../../domain/entities/reporte.dart';
import 'comunes.dart';

/// Tarjeta de un reporte en las listas: foto, tipo, título, lugar y fecha.
class ReporteCard extends StatelessWidget {
  const ReporteCard({super.key, required this.reporte, required this.alTocar});

  final Reporte reporte;
  final VoidCallback alTocar;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Hero: la foto "viaja" de la lista al detalle.
              Hero(
                tag: 'foto-${reporte.id}',
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 84,
                    height: 84,
                    child: FotoReporte(
                      url: reporte.fotoUrl,
                      icono: reporte.categoriaIcono,
                      tipo: reporte.tipo,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        EtiquetaTipo(reporte.tipo, compacta: true),
                        if (!reporte.abierto) ...[
                          const SizedBox(width: 6),
                          const EtiquetaResuelto(),
                        ],
                        const Spacer(),
                        Text(
                          Formatos.haceCuanto(reporte.creadoEn),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colores.gris,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      reporte.titulo,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Colores.marino,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(
                          Icons.place_outlined,
                          size: 15,
                          color: Colores.gris,
                        ),
                        const SizedBox(width: 3),
                        Expanded(
                          child: Text(
                            '${reporte.lugar} · ${Formatos.fecha(reporte.fechaEvento)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colores.gris,
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (reporte.ofreceRecompensa || reporte.respuestas > 0) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        children: [
                          if (reporte.ofreceRecompensa)
                            _Dato(
                              Icons.card_giftcard_rounded,
                              'Recompensa ${Formatos.dinero(reporte.recompensa)}',
                            ),
                          if (reporte.respuestas > 0)
                            _Dato(
                              Icons.forum_outlined,
                              reporte.respuestas == 1
                                  ? '1 respuesta'
                                  : '${reporte.respuestas} respuestas',
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Dato extends StatelessWidget {
  const _Dato(this.icono, this.texto);

  final IconData icono;
  final String texto;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Colores.naranjaSuave,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icono, size: 13, color: Colores.naranja),
          const SizedBox(width: 4),
          Text(
            texto,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF9A3F0E),
            ),
          ),
        ],
      ),
    );
  }
}
