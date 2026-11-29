// Conexión con PostgreSQL usando el paquete "pg".
import pg from 'pg';

// PostgreSQL manda las columnas DATE como texto "AAAA-MM-DD". Por defecto "pg"
// las convierte a Date de JavaScript (y la zona horaria puede mover el día),
// así que pedimos que se queden como texto tal cual.
const TIPO_DATE = 1082;
pg.types.setTypeParser(TIPO_DATE, (valor) => valor);

/**
 * Crea un "pool": un grupo de conexiones que se reutilizan entre peticiones.
 * Con Postgres.app basta el nombre de la base; el usuario es el de la Mac.
 */
export function crearPool(baseDatos) {
  return new pg.Pool({
    host: process.env.PGHOST ?? 'localhost',
    port: Number(process.env.PGPORT ?? 5432),
    user: process.env.PGUSER,
    password: process.env.PGPASSWORD,
    database: baseDatos,
    max: 10,
  });
}
