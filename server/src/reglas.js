// Reglas de negocio de Recupera (RN-01 a RN-13 del documento).
// Son funciones puras: reciben los datos de la petición y regresan
//   { datos: valores ya limpios, errores: { campo: 'mensaje' } }
// Si "errores" está vacío, los datos se pueden guardar.

export const LIMITES = {
  tituloMin: 3,
  tituloMax: 60,
  descripcionMax: 500,
  lugarMax: 60,
  recompensaMin: 1,
  recompensaMax: 5000,
  diasAtras: 90,
  mensajeMin: 10,
  mensajeMax: 500,
};

export const TIPOS = ['perdido', 'encontrado'];

/** Quita espacios de los extremos y convierte null/undefined en texto vacío. */
const texto = (valor) => (valor === undefined || valor === null ? '' : String(valor).trim());

/** En un formulario multipart todo llega como texto, así que "true" cuenta como verdadero. */
export function aBooleano(valor) {
  return valor === true || valor === 1 || ['true', '1', 'on', 'si', 'sí'].includes(texto(valor).toLowerCase());
}

/** Número o null si el campo viene vacío; NaN si no es un número. */
export function aNumero(valor) {
  if (valor === undefined || valor === null || texto(valor) === '') return null;
  const numero = Number(valor);
  return Number.isFinite(numero) ? numero : Number.NaN;
}

/** Fecha de hoy en la zona horaria del servidor, como "AAAA-MM-DD". */
export function hoyLocal(fecha = new Date()) {
  const mm = String(fecha.getMonth() + 1).padStart(2, '0');
  const dd = String(fecha.getDate()).padStart(2, '0');
  return `${fecha.getFullYear()}-${mm}-${dd}`;
}

/** Convierte "AAAA-MM-DD" en milisegundos (UTC) o null si la fecha no existe (ej. 31 de febrero). */
function aMilisegundos(fecha) {
  const partes = /^(\d{4})-(\d{2})-(\d{2})$/.exec(fecha);
  if (!partes) return null;
  const [anio, mes, dia] = partes.slice(1).map(Number);
  const ms = Date.UTC(anio, mes - 1, dia);
  const d = new Date(ms);
  if (d.getUTCFullYear() !== anio || d.getUTCMonth() !== mes - 1 || d.getUTCDate() !== dia) return null;
  return ms;
}

/** Días que pasaron de "desde" a "hasta" (negativo si "desde" es posterior). */
export function diasEntre(desde, hasta) {
  return Math.round((aMilisegundos(hasta) - aMilisegundos(desde)) / 86_400_000);
}

const esMatricula = (valor) => /^\d{8}$/.test(valor);

/** RN-01: datos del perfil del alumno. */
export function validarUsuario(cuerpo = {}) {
  const errores = {};
  const matricula = texto(cuerpo.matricula);
  const nombre = texto(cuerpo.nombre);
  const telefono = texto(cuerpo.telefono);
  const correo = texto(cuerpo.correo);

  if (!esMatricula(matricula)) errores.matricula = 'La matrícula debe tener 8 dígitos.';
  if (nombre.length < 3 || nombre.length > 80) errores.nombre = 'Escribe tu nombre (de 3 a 80 letras).';
  if (telefono && !/^\d{10}$/.test(telefono)) errores.telefono = 'El teléfono debe tener 10 dígitos.';
  if (correo && !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(correo)) errores.correo = 'El correo no es válido.';

  return {
    datos: { matricula, nombre, telefono: telefono || null, correo: correo || null },
    errores,
  };
}

/**
 * Reglas para publicar un reporte (RN-03 a RN-08).
 * @param cuerpo     campos que mandó la app
 * @param tieneFoto  si la petición trae una foto
 * @param hoy        fecha de referencia (se puede cambiar en las pruebas)
 */
export function validarReporte(cuerpo = {}, { tieneFoto = false, hoy = hoyLocal() } = {}) {
  const errores = {};

  const tipo = texto(cuerpo.tipo);
  if (!TIPOS.includes(tipo)) errores.tipo = 'Elige si el objeto se perdió o se encontró.';

  // RN-03: título y descripción.
  const titulo = texto(cuerpo.titulo);
  if (titulo.length < LIMITES.tituloMin || titulo.length > LIMITES.tituloMax) {
    errores.titulo = `El título debe tener de ${LIMITES.tituloMin} a ${LIMITES.tituloMax} caracteres.`;
  }
  const descripcion = texto(cuerpo.descripcion);
  if (descripcion.length > LIMITES.descripcionMax) {
    errores.descripcion = `La descripción admite hasta ${LIMITES.descripcionMax} caracteres.`;
  }

  const categoriaId = aNumero(cuerpo.categoriaId);
  if (!Number.isInteger(categoriaId) || categoriaId <= 0) errores.categoriaId = 'Elige una categoría.';

  const matricula = texto(cuerpo.matricula);
  if (!esMatricula(matricula)) errores.matricula = 'Registra tu matrícula en tu perfil antes de publicar.';

  // RN-04: la fecha no es futura ni de hace más de 90 días.
  const fechaEvento = texto(cuerpo.fechaEvento);
  if (aMilisegundos(fechaEvento) === null) {
    errores.fechaEvento = 'Elige la fecha en que se perdió o encontró el objeto.';
  } else {
    const dias = diasEntre(fechaEvento, hoy);
    if (dias < 0) errores.fechaEvento = 'La fecha no puede ser futura.';
    else if (dias > LIMITES.diasAtras) {
      errores.fechaEvento = `Solo se aceptan objetos de los últimos ${LIMITES.diasAtras} días.`;
    }
  }

  // RN-08: el lugar del campus es obligatorio; el GPS es opcional pero completo.
  const lugar = texto(cuerpo.lugar);
  if (lugar.length < 2 || lugar.length > LIMITES.lugarMax) errores.lugar = 'Elige el lugar del campus.';
  const latitud = aNumero(cuerpo.latitud);
  const longitud = aNumero(cuerpo.longitud);
  if ((latitud === null) !== (longitud === null)) {
    errores.ubicacion = 'La ubicación GPS debe tener latitud y longitud.';
  } else if (latitud !== null && !(Math.abs(latitud) <= 90 && Math.abs(longitud) <= 180)) {
    errores.ubicacion = 'La ubicación GPS no es válida.';
  }

  // RN-06: recompensa solo para objetos perdidos, de $1 a $5,000.
  const ofreceRecompensa = aBooleano(cuerpo.ofreceRecompensa);
  let recompensa = 0;
  if (ofreceRecompensa) {
    recompensa = aNumero(cuerpo.recompensa);
    if (tipo !== 'perdido') {
      errores.ofreceRecompensa = 'Solo un objeto perdido puede ofrecer recompensa.';
    } else if (
      recompensa === null ||
      Number.isNaN(recompensa) ||
      recompensa < LIMITES.recompensaMin ||
      recompensa > LIMITES.recompensaMax
    ) {
      errores.recompensa = 'La recompensa debe ser de $1 a $5,000.';
    }
  }

  // RN-07: "lo entregué en Objetos Perdidos" solo para objetos encontrados.
  const entregadoOficina = aBooleano(cuerpo.entregadoOficina);
  if (entregadoOficina && tipo !== 'encontrado') {
    errores.entregadoOficina = 'Solo puedes entregar en la oficina un objeto que encontraste.';
  }

  // RN-05: un objeto encontrado necesita foto.
  if (tipo === 'encontrado' && !tieneFoto) {
    errores.foto = 'Un objeto encontrado necesita una foto como evidencia.';
  }

  return {
    datos: {
      tipo,
      titulo,
      descripcion,
      categoriaId,
      matricula,
      fechaEvento,
      lugar,
      latitud,
      longitud,
      ofreceRecompensa,
      recompensa: ofreceRecompensa ? recompensa : 0,
      entregadoOficina,
    },
    errores,
  };
}

/** RN-09: una respuesta debe describir algo del objeto (mínimo 10 caracteres). */
export function validarRespuesta(cuerpo = {}) {
  const errores = {};
  const matricula = texto(cuerpo.matricula);
  const mensaje = texto(cuerpo.mensaje);
  if (!esMatricula(matricula)) errores.matricula = 'Registra tu matrícula en tu perfil antes de responder.';
  if (mensaje.length < LIMITES.mensajeMin || mensaje.length > LIMITES.mensajeMax) {
    errores.mensaje = `Describe el objeto en ${LIMITES.mensajeMin} a ${LIMITES.mensajeMax} caracteres.`;
  }
  return { datos: { matricula, mensaje }, errores };
}

/** true si el objeto de errores tiene al menos un campo. */
export const hayErrores = (errores) => Object.keys(errores).length > 0;
