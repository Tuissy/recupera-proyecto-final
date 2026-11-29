// Reportes de objetos perdidos y encontrados, y sus respuestas.
//   GET   /api/reportes                    -> lista con filtros (tipo, categoria, estado, q, matricula, ids)
//   GET   /api/reportes/:id                -> un reporte
//   POST  /api/reportes                    -> publica un reporte (multipart, con foto opcional)
//   PATCH /api/reportes/:id/resolver       -> el autor lo marca como resuelto
//   GET   /api/reportes/:id/respuestas     -> respuestas (solo las ve el autor)
//   POST  /api/reportes/:id/respuestas     -> responder "¡Es mío!" o "Yo lo tengo"
//
// Quien hace la petición se identifica con el encabezado "X-Matricula".
import { Router } from 'express';
import { ErrorHttp } from '../errores.js';
import { aReporte } from '../formato.js';
import { hayErrores, TIPOS, validarReporte, validarRespuesta } from '../reglas.js';
import { borrarFoto } from '../subidas.js';

const ESTADOS = ['abierto', 'resuelto'];

/** Lee el id de la URL; si no es un entero positivo, el reporte no existe. */
function idDe(req) {
  const id = Number(req.params.id);
  if (!Number.isInteger(id) || id <= 0) throw new ErrorHttp(404, 'El reporte no existe.');
  return id;
}

/** Matrícula de quien hace la petición (encabezado X-Matricula o campo del cuerpo). */
function matriculaDe(req) {
  const matricula = String(req.get('x-matricula') ?? req.body?.matricula ?? '').trim();
  if (!/^\d{8}$/.test(matricula)) throw new ErrorHttp(401, 'Falta tu matrícula. Guarda tu perfil primero.');
  return matricula;
}

/** Busca un reporte en la vista; lanza 404 si no existe. */
async function buscarReporte(pool, id) {
  const { rows } = await pool.query('SELECT * FROM v_reportes WHERE id = $1', [id]);
  if (rows.length === 0) throw new ErrorHttp(404, 'El reporte no existe.');
  return rows[0];
}

export function rutasReportes({ pool, subida }) {
  const router = Router();

  // ---------------------------------------------------------------- lista
  router.get('/', async (req, res) => {
    const condiciones = [];
    const valores = [];
    // Agrega una condición "columna = $n" con su valor.
    const filtrar = (sql, valor) => {
      valores.push(valor);
      condiciones.push(sql.replaceAll('?', `$${valores.length}`));
    };

    // RN-13: por defecto solo se ven los reportes abiertos.
    const estado = String(req.query.estado ?? 'abierto');
    if (estado !== 'todos') {
      if (!ESTADOS.includes(estado)) throw new ErrorHttp(400, 'El estado debe ser abierto, resuelto o todos.');
      filtrar('estado = ?', estado);
    }
    if (req.query.tipo) {
      if (!TIPOS.includes(req.query.tipo)) throw new ErrorHttp(400, 'El tipo debe ser perdido o encontrado.');
      filtrar('tipo = ?', req.query.tipo);
    }
    if (req.query.categoria) filtrar('categoria_id = ?', Number(req.query.categoria) || 0);
    if (req.query.matricula) filtrar('matricula = ?', String(req.query.matricula));
    if (req.query.ids) {
      const ids = String(req.query.ids).split(',').map(Number).filter(Number.isInteger);
      filtrar('id = ANY(?::int[])', ids);
    }
    if (req.query.q) {
      // Busca el texto en título, descripción y lugar sin importar mayúsculas.
      const texto = String(req.query.q).trim().replace(/[\\%_]/g, '\\$&');
      filtrar('(titulo ILIKE ? OR descripcion ILIKE ? OR lugar ILIKE ?)', `%${texto}%`);
    }

    const donde = condiciones.length ? `WHERE ${condiciones.join(' AND ')}` : '';
    const { rows } = await pool.query(
      `SELECT * FROM v_reportes ${donde} ORDER BY creado_en DESC LIMIT 100`,
      valores,
    );
    res.json(rows.map(aReporte));
  });

  // --------------------------------------------------------- un reporte
  router.get('/:id', async (req, res) => {
    res.json(aReporte(await buscarReporte(pool, idDe(req))));
  });

  // ----------------------------------------------------- publicar reporte
  // subida.single('foto') guarda la foto (si viene) antes de llegar aquí.
  router.post('/', subida.single('foto'), async (req, res) => {
    try {
      const { datos, errores } = validarReporte(req.body, { tieneFoto: Boolean(req.file) });
      if (hayErrores(errores)) throw new ErrorHttp(400, 'Revisa los datos del reporte.', errores);

      // RN-02: para publicar hay que tener perfil registrado.
      const usuario = await pool.query('SELECT 1 FROM usuarios WHERE matricula = $1', [datos.matricula]);
      if (usuario.rowCount === 0) {
        throw new ErrorHttp(400, 'Primero guarda tu perfil para poder publicar.', {
          matricula: 'No hay un perfil con esa matrícula.',
        });
      }
      const categoria = await pool.query('SELECT 1 FROM categorias WHERE id = $1', [datos.categoriaId]);
      if (categoria.rowCount === 0) {
        throw new ErrorHttp(400, 'Revisa los datos del reporte.', { categoriaId: 'La categoría no existe.' });
      }

      const { rows } = await pool.query(
        `INSERT INTO reportes
           (tipo, titulo, descripcion, categoria_id, matricula, fecha_evento, lugar,
            latitud, longitud, ofrece_recompensa, recompensa, entregado_oficina, foto)
         VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13)
         RETURNING id`,
        [
          datos.tipo, datos.titulo, datos.descripcion, datos.categoriaId, datos.matricula,
          datos.fechaEvento, datos.lugar, datos.latitud, datos.longitud,
          datos.ofreceRecompensa, datos.recompensa, datos.entregadoOficina, req.file?.filename ?? null,
        ],
      );
      const reporte = aReporte(await buscarReporte(pool, rows[0].id));
      res.status(201).location(`/api/reportes/${reporte.id}`).json(reporte);
    } catch (error) {
      // Si algo falló, no dejamos la foto huérfana en el disco.
      borrarFoto(req.file);
      throw error;
    }
  });

  // ------------------------------------------------------ marcar resuelto
  router.patch('/:id/resolver', async (req, res) => {
    const id = idDe(req);
    const matricula = matriculaDe(req);
    const reporte = await buscarReporte(pool, id);

    // RN-11: solo el autor puede cerrar su reporte.
    if (reporte.matricula !== matricula) {
      throw new ErrorHttp(403, 'Solo quien publicó el reporte puede marcarlo como resuelto.');
    }
    if (reporte.estado === 'resuelto') throw new ErrorHttp(409, 'El reporte ya estaba resuelto.');

    await pool.query(`UPDATE reportes SET estado = 'resuelto', resuelto_en = now() WHERE id = $1`, [id]);
    res.json(aReporte(await buscarReporte(pool, id)));
  });

  // -------------------------------------------------- ver las respuestas
  router.get('/:id/respuestas', async (req, res) => {
    const id = idDe(req);
    const matricula = matriculaDe(req);
    const reporte = await buscarReporte(pool, id);

    // RN-11: los datos de contacto de quienes respondieron solo los ve el autor.
    if (reporte.matricula !== matricula) {
      throw new ErrorHttp(403, 'Solo quien publicó el reporte puede ver las respuestas.');
    }
    const { rows } = await pool.query(
      `SELECT x.id, x.mensaje, x.creado_en, u.matricula, u.nombre, u.telefono, u.correo
       FROM respuestas x
       JOIN usuarios u ON u.matricula = x.matricula
       WHERE x.reporte_id = $1
       ORDER BY x.creado_en`,
      [id],
    );
    res.json(
      rows.map((r) => ({
        id: r.id,
        mensaje: r.mensaje,
        creadoEn: r.creado_en,
        matricula: r.matricula,
        nombre: r.nombre,
        telefono: r.telefono,
        correo: r.correo,
      })),
    );
  });

  // ------------------------------------------------------------ responder
  router.post('/:id/respuestas', async (req, res) => {
    const id = idDe(req);
    const { datos, errores } = validarRespuesta(req.body);
    if (hayErrores(errores)) throw new ErrorHttp(400, 'Revisa tu respuesta.', errores);

    const reporte = await buscarReporte(pool, id);
    // RN-10: un reporte resuelto ya no recibe respuestas.
    if (reporte.estado === 'resuelto') throw new ErrorHttp(409, 'Este reporte ya se resolvió.');
    // RN-09: no se responde al propio reporte.
    if (reporte.matricula === datos.matricula) {
      throw new ErrorHttp(400, 'No puedes responder a tu propio reporte.');
    }
    const usuario = await pool.query('SELECT 1 FROM usuarios WHERE matricula = $1', [datos.matricula]);
    if (usuario.rowCount === 0) throw new ErrorHttp(400, 'Primero guarda tu perfil para poder responder.');

    try {
      const { rows } = await pool.query(
        `INSERT INTO respuestas (reporte_id, matricula, mensaje)
         VALUES ($1, $2, $3)
         RETURNING id, mensaje, creado_en`,
        [id, datos.matricula, datos.mensaje],
      );
      res.status(201).json({ id: rows[0].id, mensaje: rows[0].mensaje, creadoEn: rows[0].creado_en });
    } catch (error) {
      // RN-09: una sola respuesta por persona (la base de datos lo garantiza con UNIQUE).
      if (error.code === '23505') throw new ErrorHttp(409, 'Ya respondiste a este reporte.');
      throw error;
    }
  });

  return router;
}
