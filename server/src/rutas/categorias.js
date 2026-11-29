// GET /api/categorias -> categorías con cuántos reportes abiertos tiene cada una.
import { Router } from 'express';

export function rutasCategorias({ pool }) {
  const router = Router();

  router.get('/', async (_req, res) => {
    const { rows } = await pool.query(`
      SELECT c.id, c.nombre, c.icono,
             count(r.id) FILTER (WHERE r.estado = 'abierto') AS abiertos
      FROM categorias c
      LEFT JOIN reportes r ON r.categoria_id = c.id
      GROUP BY c.id
      ORDER BY c.id`);
    res.json(rows.map((c) => ({ id: c.id, nombre: c.nombre, icono: c.icono, abiertos: Number(c.abiertos) })));
  });

  return router;
}
