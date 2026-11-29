// Configuración del servidor. Cada valor se puede cambiar con una variable de
// entorno, pero los valores por defecto sirven para correrlo en la Mac con
// Postgres.app sin configurar nada.
import path from 'node:path';
import { fileURLToPath } from 'node:url';

// Carpeta "server/" (este archivo vive en server/src/).
const raiz = path.resolve(path.dirname(fileURLToPath(import.meta.url)), '..');

export const config = {
  // Puerto donde escucha el servicio web.
  puerto: Number(process.env.PORT ?? 3000),
  // Nombre de la base de datos en PostgreSQL.
  baseDatos: process.env.PGDATABASE ?? 'recupera',
  // Carpeta donde se guardan las fotos que suben los alumnos.
  carpetaFotos: process.env.CARPETA_FOTOS ?? path.join(raiz, 'uploads'),
  // Tamaño máximo de cada foto: 5 MB.
  tamanoMaximoFoto: 5 * 1024 * 1024,
  // Carpeta del proyecto con los scripts SQL.
  carpetaBaseDatos: path.resolve(raiz, '..', 'database'),
};
