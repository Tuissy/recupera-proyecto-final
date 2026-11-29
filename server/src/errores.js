// Manejo de errores del servicio web.
// Todas las respuestas de error tienen la misma forma:
//   { "error": "mensaje en español", "detalles": { "campo": "qué está mal" } }
import multer from 'multer';

/** Error con código HTTP que las rutas lanzan a propósito. */
export class ErrorHttp extends Error {
  constructor(estado, mensaje, detalles = undefined) {
    super(mensaje);
    this.estado = estado;
    this.detalles = detalles;
  }
}

// Códigos de error de PostgreSQL que traducimos a mensajes claros.
const PG_UNICO = '23505';
const PG_LLAVE_FORANEA = '23503';
const PG_CHECK = '23514';

/** Middleware final de Express: convierte cualquier error en una respuesta JSON. */
export function manejarErrores(err, _req, res, _next) {
  if (err instanceof ErrorHttp) {
    return res.status(err.estado).json({ error: err.message, detalles: err.detalles });
  }
  if (err instanceof multer.MulterError) {
    const mensaje =
      err.code === 'LIMIT_FILE_SIZE' ? 'La foto pesa más de 5 MB.' : 'No se pudo recibir la foto.';
    return res.status(400).json({ error: mensaje, detalles: { foto: mensaje } });
  }
  if (err.type === 'entity.parse.failed') {
    return res.status(400).json({ error: 'El cuerpo de la petición no es un JSON válido.' });
  }
  // Reglas que también cuida la base de datos (por si algo se escapó antes).
  if (err.code === PG_UNICO) {
    return res.status(409).json({ error: 'Ese registro ya existe.' });
  }
  if (err.code === PG_LLAVE_FORANEA) {
    return res.status(400).json({ error: 'La categoría, el usuario o el reporte no existe.' });
  }
  if (err.code === PG_CHECK) {
    return res.status(400).json({ error: 'Los datos no cumplen las reglas de negocio.' });
  }
  console.error(err);
  return res.status(500).json({ error: 'Error interno del servidor.' });
}
