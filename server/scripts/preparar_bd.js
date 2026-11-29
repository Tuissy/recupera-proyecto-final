// Crea (o vuelve a crear) la base de datos y carga los datos de ejemplo.
//   npm run bd:preparar                 -> base "recupera" con datos de ejemplo
//   npm run bd:preparar -- otra_base    -> otro nombre de base
//   npm run bd:preparar -- --sin-datos  -> solo las tablas, sin datos
import fs from 'node:fs';
import path from 'node:path';
import { pathToFileURL } from 'node:url';
import { config } from '../src/config.js';
import { crearPool } from '../src/db.js';

export async function prepararBaseDatos({
  nombre = config.baseDatos,
  conDatos = true,
  carpetaFotos = config.carpetaFotos,
} = {}) {
  // El nombre va dentro del SQL, así que solo aceptamos letras, números y "_".
  if (!/^[a-z_][a-z0-9_]*$/.test(nombre)) throw new Error(`Nombre de base no válido: ${nombre}`);

  // 1) Desde la base "postgres" creamos la nuestra si todavía no existe.
  const administrador = crearPool('postgres');
  try {
    const existe = await administrador.query('SELECT 1 FROM pg_database WHERE datname = $1', [nombre]);
    if (existe.rowCount === 0) await administrador.query(`CREATE DATABASE "${nombre}"`);
  } finally {
    await administrador.end();
  }

  // 2) Corremos los scripts SQL (pueden tener varias instrucciones).
  const pool = crearPool(nombre);
  try {
    const leer = (archivo) => fs.readFileSync(path.join(config.carpetaBaseDatos, archivo), 'utf8');
    await pool.query(leer('esquema.sql'));
    if (conDatos) {
      await pool.query(leer('datos_iniciales.sql'));
      // 3) Copiamos las fotos de ejemplo a la carpeta que sirve el servidor.
      fs.mkdirSync(carpetaFotos, { recursive: true });
      const carpetaSemillas = path.join(config.carpetaBaseDatos, 'fotos');
      for (const foto of fs.readdirSync(carpetaSemillas)) {
        fs.copyFileSync(path.join(carpetaSemillas, foto), path.join(carpetaFotos, foto));
      }
    }
    const { rows } = await pool.query(`
      SELECT (SELECT count(*) FROM categorias) AS categorias,
             (SELECT count(*) FROM usuarios)   AS usuarios,
             (SELECT count(*) FROM reportes)   AS reportes,
             (SELECT count(*) FROM respuestas) AS respuestas`);
    return rows[0];
  } finally {
    await pool.end();
  }
}

// Si se ejecuta directo desde la terminal (no desde las pruebas).
if (import.meta.url === pathToFileURL(process.argv[1]).href) {
  const argumentos = process.argv.slice(2);
  const nombre = argumentos.find((a) => !a.startsWith('--')) ?? config.baseDatos;
  const conDatos = !argumentos.includes('--sin-datos');
  prepararBaseDatos({ nombre, conDatos })
    .then((totales) => {
      console.log(`Base "${nombre}" lista:`, totales);
    })
    .catch((error) => {
      console.error('No se pudo preparar la base de datos:', error.message);
      process.exit(1);
    });
}
