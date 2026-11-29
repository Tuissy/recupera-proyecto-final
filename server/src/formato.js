// Convierte las filas de PostgreSQL (snake_case) en el JSON que recibe la app
// (camelCase). Así la app nunca depende de cómo se llaman las columnas.
import { urlDeFoto } from './subidas.js';

/** Fila de la vista v_reportes -> reporte en JSON. */
export function aReporte(fila) {
  return {
    id: fila.id,
    tipo: fila.tipo,
    titulo: fila.titulo,
    descripcion: fila.descripcion,
    categoriaId: fila.categoria_id,
    categoria: fila.categoria,
    categoriaIcono: fila.categoria_icono,
    matricula: fila.matricula,
    autor: fila.autor,
    fechaEvento: fila.fecha_evento,
    lugar: fila.lugar,
    latitud: fila.latitud,
    longitud: fila.longitud,
    ofreceRecompensa: fila.ofrece_recompensa,
    // NUMERIC llega como texto desde PostgreSQL; la app espera un número.
    recompensa: Number(fila.recompensa),
    entregadoOficina: fila.entregado_oficina,
    fotoUrl: urlDeFoto(fila.foto),
    estado: fila.estado,
    creadoEn: fila.creado_en,
    resueltoEn: fila.resuelto_en,
    respuestas: Number(fila.respuestas ?? 0),
  };
}

/** Fila de usuarios -> usuario en JSON. */
export function aUsuario(fila) {
  return {
    matricula: fila.matricula,
    nombre: fila.nombre,
    telefono: fila.telefono,
    correo: fila.correo,
  };
}
