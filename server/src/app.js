// Arma la aplicación de Express: middlewares, rutas y manejo de errores.
// Recibe el pool de PostgreSQL desde fuera para que las pruebas puedan usar
// otra base de datos (inyección de dependencias).
import cors from 'cors';
import express from 'express';
import { config } from './config.js';
import { manejarErrores } from './errores.js';
import { rutasCategorias } from './rutas/categorias.js';
import { rutasEstadisticas } from './rutas/estadisticas.js';
import { rutasReportes } from './rutas/reportes.js';
import { rutasUsuarios } from './rutas/usuarios.js';
import { crearSubidaDeFotos } from './subidas.js';

/** Escribe en la consola cada petición: método, ruta, código y tiempo. */
function registroDePeticiones(req, res, next) {
  const inicio = performance.now();
  res.on('finish', () => {
    const ms = Math.round(performance.now() - inicio);
    const hora = new Date().toLocaleTimeString('es-MX');
    console.log(`${hora}  ${req.method.padEnd(5)} ${req.originalUrl} -> ${res.statusCode} (${ms} ms)`);
  });
  next();
}

export function crearApp({
  pool,
  carpetaFotos = config.carpetaFotos,
  tamanoMaximoFoto = config.tamanoMaximoFoto,
  registrar = true,
}) {
  const app = express();
  app.disable('x-powered-by');

  app.use(cors());
  app.use(express.json({ limit: '100kb' }));
  if (registrar) app.use(registroDePeticiones);

  // Las fotos subidas se sirven como archivos: GET /fotos/foto_123.jpg
  app.use('/fotos', express.static(carpetaFotos, { maxAge: '7d' }));

  const subida = crearSubidaDeFotos({ carpetaFotos, tamanoMaximo: tamanoMaximoFoto });

  // Página de bienvenida con la lista de servicios (útil para probar en el navegador).
  app.get('/', (_req, res) => {
    res.json({
      servicio: 'Recupera · objetos perdidos Anáhuac Mayab',
      servicios: [
        'GET   /api/salud',
        'GET   /api/categorias',
        'GET   /api/estadisticas',
        'POST  /api/usuarios',
        'GET   /api/usuarios/:matricula',
        'GET   /api/reportes?tipo=&categoria=&estado=&q=&matricula=&ids=',
        'GET   /api/reportes/:id',
        'POST  /api/reportes (multipart, foto opcional)',
        'PATCH /api/reportes/:id/resolver',
        'GET   /api/reportes/:id/respuestas',
        'POST  /api/reportes/:id/respuestas',
      ],
    });
  });

  // La app la usa para saber si el servidor está encendido.
  app.get('/api/salud', async (_req, res) => {
    await pool.query('SELECT 1');
    res.json({ ok: true, hora: new Date().toISOString() });
  });

  app.use('/api/categorias', rutasCategorias({ pool }));
  app.use('/api/estadisticas', rutasEstadisticas({ pool }));
  app.use('/api/usuarios', rutasUsuarios({ pool }));
  app.use('/api/reportes', rutasReportes({ pool, subida }));

  app.use((_req, res) => res.status(404).json({ error: 'Ruta no encontrada.' }));
  app.use(manejarErrores);
  return app;
}
