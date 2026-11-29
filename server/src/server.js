// Punto de entrada: conecta con PostgreSQL y enciende el servicio web.
//   npm start
import os from 'node:os';
import { crearApp } from './app.js';
import { config } from './config.js';
import { crearPool } from './db.js';

const pool = crearPool(config.baseDatos);

try {
  await pool.query('SELECT 1');
} catch (error) {
  console.error(`No se pudo conectar a la base "${config.baseDatos}" en PostgreSQL.`);
  console.error('¿Está abierto Postgres.app? ¿Ya corriste "npm run bd:preparar"?');
  console.error(error.message);
  process.exit(1);
}

const app = crearApp({ pool });

// "0.0.0.0" acepta conexiones de otros dispositivos de la red (el teléfono).
const servidor = app.listen(config.puerto, '0.0.0.0', () => {
  console.log(`Recupera escuchando en el puerto ${config.puerto}`);
  console.log(`  En esta Mac:          http://localhost:${config.puerto}`);
  console.log(`  Emulador de Android:  http://10.0.2.2:${config.puerto}`);
  // Direcciones de la Mac en la red Wi-Fi, para usar desde un teléfono real.
  for (const interfaz of Object.values(os.networkInterfaces()).flat()) {
    if (interfaz?.family === 'IPv4' && !interfaz.internal) {
      console.log(`  Teléfono en la red:   http://${interfaz.address}:${config.puerto}`);
    }
  }
});

// Ctrl+C: cierra el servidor y las conexiones a la base de datos con calma.
process.on('SIGINT', () => {
  servidor.close(() => pool.end().then(() => process.exit(0)));
});
