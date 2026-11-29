// GET /api/estadisticas -> números del resumen de la pantalla de inicio.
import { Router } from 'express';

export function rutasEstadisticas({ pool }) {
  const router = Router();

  router.get('/', async (_req, res) => {
    const { rows } = await pool.query(`
      SELECT count(*) FILTER (WHERE estado = 'abierto' AND tipo = 'perdido')    AS perdidos,
             count(*) FILTER (WHERE estado = 'abierto' AND tipo = 'encontrado') AS encontrados,
             count(*) FILTER (WHERE estado = 'resuelto')                        AS resueltos
      FROM reportes`);
    const fila = rows[0];
    res.json({
      perdidos: Number(fila.perdidos),
      encontrados: Number(fila.encontrados),
      resueltos: Number(fila.resueltos),
    });
  });

  return router;
}
