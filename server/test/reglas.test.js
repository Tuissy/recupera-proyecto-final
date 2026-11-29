// Pruebas de las reglas de negocio (funciones puras, no necesitan base de datos).
//   npm test
import assert from 'node:assert/strict';
import { describe, test } from 'node:test';
import { diasEntre, validarReporte, validarRespuesta, validarUsuario } from '../src/reglas.js';

const HOY = '2026-11-20';

// Un reporte válido de objeto perdido; cada prueba cambia solo lo que necesita.
const perdido = (cambios = {}) => ({
  tipo: 'perdido',
  titulo: 'Audífonos negros',
  descripcion: 'Con estuche',
  categoriaId: '1',
  matricula: '00512365',
  fechaEvento: '2026-11-19',
  lugar: 'Biblioteca',
  ...cambios,
});

describe('validarUsuario (RN-01)', () => {
  test('acepta un perfil completo', () => {
    const { errores, datos } = validarUsuario({ matricula: '00512365', nombre: ' Ana López ', telefono: '9991234567' });
    assert.deepEqual(errores, {});
    assert.equal(datos.nombre, 'Ana López');
  });

  test('rechaza matrícula sin 8 dígitos y teléfono corto', () => {
    const { errores } = validarUsuario({ matricula: '1234', nombre: 'Ana', telefono: '999' });
    assert.ok(errores.matricula);
    assert.ok(errores.telefono);
  });
});

describe('validarReporte', () => {
  test('un objeto perdido sin foto es válido', () => {
    const { errores, datos } = validarReporte(perdido(), { hoy: HOY });
    assert.deepEqual(errores, {});
    assert.equal(datos.categoriaId, 1);
    assert.equal(datos.recompensa, 0);
  });

  test('RN-03: título demasiado corto', () => {
    const { errores } = validarReporte(perdido({ titulo: 'ab' }), { hoy: HOY });
    assert.ok(errores.titulo);
  });

  test('RN-04: no acepta fechas futuras ni de hace más de 90 días', () => {
    assert.ok(validarReporte(perdido({ fechaEvento: '2026-11-21' }), { hoy: HOY }).errores.fechaEvento);
    assert.ok(validarReporte(perdido({ fechaEvento: '2026-08-01' }), { hoy: HOY }).errores.fechaEvento);
    assert.ok(validarReporte(perdido({ fechaEvento: '2026-02-31' }), { hoy: HOY }).errores.fechaEvento);
    assert.equal(validarReporte(perdido({ fechaEvento: '2026-08-22' }), { hoy: HOY }).errores.fechaEvento, undefined);
  });

  test('RN-05: un objeto encontrado necesita foto', () => {
    const sinFoto = validarReporte(perdido({ tipo: 'encontrado' }), { hoy: HOY, tieneFoto: false });
    const conFoto = validarReporte(perdido({ tipo: 'encontrado' }), { hoy: HOY, tieneFoto: true });
    assert.ok(sinFoto.errores.foto);
    assert.equal(conFoto.errores.foto, undefined);
  });

  test('RN-06: recompensa solo en perdidos y de $1 a $5,000', () => {
    const ok = validarReporte(perdido({ ofreceRecompensa: 'true', recompensa: '250' }), { hoy: HOY });
    assert.deepEqual(ok.errores, {});
    assert.equal(ok.datos.recompensa, 250);

    const muyAlta = validarReporte(perdido({ ofreceRecompensa: 'true', recompensa: '9000' }), { hoy: HOY });
    assert.ok(muyAlta.errores.recompensa);

    const enEncontrado = validarReporte(
      perdido({ tipo: 'encontrado', ofreceRecompensa: true, recompensa: 100 }),
      { hoy: HOY, tieneFoto: true },
    );
    assert.ok(enEncontrado.errores.ofreceRecompensa);
  });

  test('RN-07: entregar en la oficina solo aplica a objetos encontrados', () => {
    const { errores } = validarReporte(perdido({ entregadoOficina: 'true' }), { hoy: HOY });
    assert.ok(errores.entregadoOficina);
  });

  test('RN-08: el GPS es opcional pero necesita latitud y longitud', () => {
    assert.ok(validarReporte(perdido({ latitud: '21.11' }), { hoy: HOY }).errores.ubicacion);
    assert.deepEqual(validarReporte(perdido({ latitud: '21.11', longitud: '-89.61' }), { hoy: HOY }).errores, {});
    assert.ok(validarReporte(perdido({ lugar: '' }), { hoy: HOY }).errores.lugar);
  });
});

describe('validarRespuesta (RN-09)', () => {
  test('pide un mensaje de al menos 10 caracteres', () => {
    assert.ok(validarRespuesta({ matricula: '00512365', mensaje: 'es mío' }).errores.mensaje);
    assert.deepEqual(validarRespuesta({ matricula: '00512365', mensaje: 'Tiene una calcomanía azul' }).errores, {});
  });
});

test('diasEntre cuenta días completos', () => {
  assert.equal(diasEntre('2026-11-01', '2026-11-20'), 19);
  assert.equal(diasEntre('2026-11-21', '2026-11-20'), -1);
});
