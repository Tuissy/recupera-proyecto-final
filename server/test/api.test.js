// Pruebas del servicio web completo contra una base de prueba ("recupera_prueba").
// Cada corrida vuelve a crear la base con los datos de ejemplo.
//   npm test   (Postgres.app debe estar abierto)
import assert from 'node:assert/strict';
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { after, before, describe, test } from 'node:test';
import { prepararBaseDatos } from '../scripts/preparar_bd.js';
import { crearApp } from '../src/app.js';
import { crearPool } from '../src/db.js';
import { hoyLocal } from '../src/reglas.js';

const BASE = 'recupera_prueba';
const VALERIA = '00500001'; // autora de "AirPods con estuche blanco"
const DIEGO = '00500002';

let pool;
let servidor;
let url;
let carpetaFotos;

before(async () => {
  carpetaFotos = fs.mkdtempSync(path.join(os.tmpdir(), 'recupera-fotos-'));
  await prepararBaseDatos({ nombre: BASE, conDatos: true, carpetaFotos });
  pool = crearPool(BASE);
  const app = crearApp({ pool, carpetaFotos, registrar: false });
  await new Promise((listo) => {
    servidor = app.listen(0, () => listo());
  });
  url = `http://localhost:${servidor.address().port}`;
});

after(async () => {
  await new Promise((listo) => servidor.close(listo));
  await pool.end();
  fs.rmSync(carpetaFotos, { recursive: true, force: true });
});

/** Hace una petición y regresa { estado, cuerpo }. */
async function pedir(ruta, opciones = {}) {
  const respuesta = await fetch(url + ruta, opciones);
  return { estado: respuesta.status, cuerpo: await respuesta.json() };
}

const json = (metodo, cuerpo, matricula) => ({
  method: metodo,
  headers: { 'Content-Type': 'application/json', ...(matricula ? { 'X-Matricula': matricula } : {}) },
  body: cuerpo ? JSON.stringify(cuerpo) : undefined,
});

/** Formulario multipart como el que manda la app al publicar. */
function formulario(campos, conFoto = false) {
  const form = new FormData();
  for (const [campo, valor] of Object.entries(campos)) form.append(campo, String(valor));
  if (conFoto) {
    const bytes = fs.readFileSync(new URL('../../database/fotos/semilla_termo.jpg', import.meta.url));
    form.append('foto', new Blob([bytes], { type: 'image/jpeg' }), 'termo.jpg');
  }
  return { method: 'POST', body: form };
}

const reporteBase = {
  titulo: 'Lentes de sol',
  descripcion: 'Armazón negro',
  categoriaId: 5,
  matricula: DIEGO,
  fechaEvento: hoyLocal(),
  lugar: 'Cafetería',
  latitud: 21.111,
  longitud: -89.612,
};

describe('consultas', () => {
  test('GET /api/categorias trae las 9 categorías', async () => {
    const { estado, cuerpo } = await pedir('/api/categorias');
    assert.equal(estado, 200);
    assert.equal(cuerpo.length, 9);
  });

  test('GET /api/reportes muestra solo los abiertos, del más nuevo al más viejo (RN-13)', async () => {
    const { cuerpo } = await pedir('/api/reportes');
    assert.equal(cuerpo.length, 6);
    assert.ok(cuerpo.every((r) => r.estado === 'abierto'));
    const fechas = cuerpo.map((r) => Date.parse(r.creadoEn));
    assert.deepEqual(fechas, [...fechas].sort((a, b) => b - a));
  });

  test('filtra por tipo y busca por texto', async () => {
    const encontrados = await pedir('/api/reportes?tipo=encontrado');
    assert.ok(encontrados.cuerpo.every((r) => r.tipo === 'encontrado'));
    const busqueda = await pedir('/api/reportes?q=termo');
    assert.deepEqual(busqueda.cuerpo.map((r) => r.titulo), ['Termo azul de acero']);
  });

  test('un reporte que no existe responde 404', async () => {
    const { estado } = await pedir('/api/reportes/9999');
    assert.equal(estado, 404);
  });
});

describe('publicar reportes', () => {
  test('publica un objeto perdido con recompensa', async () => {
    const { estado, cuerpo } = await pedir(
      '/api/reportes',
      formulario({ ...reporteBase, tipo: 'perdido', ofreceRecompensa: true, recompensa: 200 }),
    );
    assert.equal(estado, 201);
    assert.equal(cuerpo.recompensa, 200);
    assert.equal(cuerpo.autor, 'Diego Herrera');
  });

  test('publica un objeto encontrado con foto y la foto se puede descargar', async () => {
    const { estado, cuerpo } = await pedir('/api/reportes', formulario({ ...reporteBase, tipo: 'encontrado' }, true));
    assert.equal(estado, 201);
    assert.match(cuerpo.fotoUrl, /^\/fotos\/foto_.+\.jpg$/);
    const foto = await fetch(url + cuerpo.fotoUrl);
    assert.equal(foto.status, 200);
  });

  test('RN-05: rechaza un objeto encontrado sin foto', async () => {
    const { estado, cuerpo } = await pedir('/api/reportes', formulario({ ...reporteBase, tipo: 'encontrado' }));
    assert.equal(estado, 400);
    assert.ok(cuerpo.detalles.foto);
  });

  test('RN-02: rechaza a un alumno sin perfil', async () => {
    const { estado, cuerpo } = await pedir(
      '/api/reportes',
      formulario({ ...reporteBase, tipo: 'perdido', matricula: '00999999' }),
    );
    assert.equal(estado, 400);
    assert.ok(cuerpo.detalles.matricula);
  });
});

describe('respuestas y resolución', () => {
  let airpods;

  before(async () => {
    const { cuerpo } = await pedir('/api/reportes?q=AirPods');
    airpods = cuerpo[0];
  });

  test('RN-09: nadie responde a su propio reporte', async () => {
    const { estado } = await pedir(
      `/api/reportes/${airpods.id}/respuestas`,
      json('POST', { matricula: VALERIA, mensaje: 'Son míos, los perdí yo misma' }),
    );
    assert.equal(estado, 400);
  });

  test('RN-09: una sola respuesta por persona', async () => {
    // Diego ya respondió en los datos de ejemplo.
    const { estado } = await pedir(
      `/api/reportes/${airpods.id}/respuestas`,
      json('POST', { matricula: DIEGO, mensaje: 'Los vi otra vez en la biblioteca' }),
    );
    assert.equal(estado, 409);
  });

  test('RN-11: solo la autora ve las respuestas con datos de contacto', async () => {
    const ajeno = await pedir(`/api/reportes/${airpods.id}/respuestas`, json('GET', null, DIEGO));
    assert.equal(ajeno.estado, 403);
    const autora = await pedir(`/api/reportes/${airpods.id}/respuestas`, json('GET', null, VALERIA));
    assert.equal(autora.estado, 200);
    assert.equal(autora.cuerpo[0].telefono, '9991234502');
  });

  test('RN-11 y RN-10: solo la autora lo resuelve y después ya no acepta respuestas', async () => {
    const ajeno = await pedir(`/api/reportes/${airpods.id}/resolver`, json('PATCH', null, DIEGO));
    assert.equal(ajeno.estado, 403);

    const autora = await pedir(`/api/reportes/${airpods.id}/resolver`, json('PATCH', null, VALERIA));
    assert.equal(autora.estado, 200);
    assert.equal(autora.cuerpo.estado, 'resuelto');

    const tarde = await pedir(
      `/api/reportes/${airpods.id}/respuestas`,
      json('POST', { matricula: '00500003', mensaje: 'Creo que los vi en la cafetería' }),
    );
    assert.equal(tarde.estado, 409);
  });
});

describe('usuarios', () => {
  test('crea y luego actualiza el mismo perfil (upsert)', async () => {
    const nuevo = await pedir('/api/usuarios', json('POST', { matricula: '00512365', nombre: 'Prueba Uno' }));
    assert.equal(nuevo.estado, 200);
    const cambio = await pedir(
      '/api/usuarios',
      json('POST', { matricula: '00512365', nombre: 'Prueba Dos', telefono: '9990000000' }),
    );
    assert.equal(cambio.cuerpo.nombre, 'Prueba Dos');
    const consulta = await pedir('/api/usuarios/00512365');
    assert.equal(consulta.cuerpo.telefono, '9990000000');
  });
});
