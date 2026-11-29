// Usuarios (alumnos). No hay contraseña: se identifican con su matrícula.
//   POST /api/usuarios             -> crea o actualiza el perfil
//   GET  /api/usuarios/:matricula  -> consulta un perfil
import { Router } from 'express';
import { ErrorHttp } from '../errores.js';
import { aUsuario } from '../formato.js';
import { hayErrores, validarUsuario } from '../reglas.js';

export function rutasUsuarios({ pool }) {
  const router = Router();

  router.post('/', async (req, res) => {
    const { datos, errores } = validarUsuario(req.body);
    if (hayErrores(errores)) throw new ErrorHttp(400, 'Revisa los datos de tu perfil.', errores);

    // "ON CONFLICT" convierte el INSERT en UPDATE si la matrícula ya existe (upsert).
    const { rows } = await pool.query(
      `INSERT INTO usuarios (matricula, nombre, telefono, correo)
       VALUES ($1, $2, $3, $4)
       ON CONFLICT (matricula) DO UPDATE
         SET nombre = EXCLUDED.nombre, telefono = EXCLUDED.telefono, correo = EXCLUDED.correo
       RETURNING matricula, nombre, telefono, correo`,
      [datos.matricula, datos.nombre, datos.telefono, datos.correo],
    );
    res.json(aUsuario(rows[0]));
  });

  router.get('/:matricula', async (req, res) => {
    const { rows } = await pool.query(
      'SELECT matricula, nombre, telefono, correo FROM usuarios WHERE matricula = $1',
      [req.params.matricula],
    );
    if (rows.length === 0) throw new ErrorHttp(404, 'No hay un perfil con esa matrícula.');
    res.json(aUsuario(rows[0]));
  });

  return router;
}
