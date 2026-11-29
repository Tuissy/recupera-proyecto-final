-- =====================================================================
-- Recupera · Datos iniciales de ejemplo.
-- Se cargan después de esquema.sql. Las fechas se calculan a partir de
-- hoy para que los reportes siempre cumplan la regla de los 90 días.
-- Las coordenadas están dentro del campus de la Anáhuac Mayab (Mérida).
-- =====================================================================

INSERT INTO categorias (nombre, icono) VALUES
  ('Electrónicos',              'electronicos'),
  ('Llaves',                    'llaves'),
  ('Credenciales y documentos', 'credenciales'),
  ('Carteras y dinero',         'carteras'),
  ('Ropa y accesorios',         'ropa'),
  ('Mochilas y bolsas',         'mochilas'),
  ('Termos y botellas',         'termos'),
  ('Libros y útiles',           'utiles'),
  ('Otros',                     'otros');

-- Alumnos de ejemplo (nombres y matrículas ficticios).
INSERT INTO usuarios (matricula, nombre, telefono, correo) VALUES
  ('00500001', 'Valeria Cámara', '9991234501', 'valeria.camara@anahuac.mx'),
  ('00500002', 'Diego Herrera',  '9991234502', 'diego.herrera@anahuac.mx'),
  ('00500003', 'Luis Pech',      '9991234503', 'luis.pech@anahuac.mx'),
  ('00500004', 'Mariana Canché', NULL,         'mariana.canche@anahuac.mx');

INSERT INTO reportes
  (tipo, titulo, descripcion, categoria_id, matricula, fecha_evento, lugar,
   latitud, longitud, ofrece_recompensa, recompensa, entregado_oficina, foto,
   estado, creado_en, resuelto_en)
VALUES
  ('perdido', 'AirPods con estuche blanco',
   'Los dejé en una mesa del segundo piso. El estuche tiene una calcomanía de un ajolote.',
   (SELECT id FROM categorias WHERE icono = 'electronicos'), '00500001',
   CURRENT_DATE - 1, 'Biblioteca', 21.11131, -89.61205, true, 300, false, NULL,
   'abierto', now() - interval '20 hours', NULL),

  ('encontrado', 'Llavero con tres llaves',
   'Estaba junto a la caseta del estacionamiento de alumnos. Tiene un llavero rojo.',
   (SELECT id FROM categorias WHERE icono = 'llaves'), '00500002',
   CURRENT_DATE, 'Estacionamiento', 21.11052, -89.61301, false, 0, true, 'semilla_llaves.jpg',
   'abierto', now() - interval '3 hours', NULL),

  ('encontrado', 'Termo azul de acero',
   'Lo vi en las gradas de la cancha de básquetbol al terminar el entrenamiento.',
   (SELECT id FROM categorias WHERE icono = 'termos'), '00500003',
   CURRENT_DATE - 2, 'Canchas deportivas', 21.11178, -89.61377, false, 0, false, 'semilla_termo.jpg',
   'abierto', now() - interval '2 days', NULL),

  ('perdido', 'Credencial de estudiante',
   'Credencial a nombre de Mariana Canché. Creo que se me cayó en la fila de la cafetería.',
   (SELECT id FROM categorias WHERE icono = 'credenciales'), '00500004',
   CURRENT_DATE - 3, 'Cafetería', 21.11098, -89.61168, false, 0, false, NULL,
   'abierto', now() - interval '3 days', NULL),

  ('encontrado', 'Calculadora científica',
   'Calculadora gris que se quedó en el salón 204 después del examen de Cálculo.',
   (SELECT id FROM categorias WHERE icono = 'utiles'), '00500001',
   CURRENT_DATE - 4, 'Edificio de Ingeniería', 21.11155, -89.61262, false, 0, false, 'semilla_calculadora.jpg',
   'abierto', now() - interval '4 days', NULL),

  ('perdido', 'Sudadera gris de la Anáhuac',
   'Talla M, con el escudo naranja. La dejé colgada en una banca de las canchas.',
   (SELECT id FROM categorias WHERE icono = 'ropa'), '00500003',
   CURRENT_DATE - 6, 'Canchas deportivas', 21.11190, -89.61350, true, 150, false, NULL,
   'abierto', now() - interval '6 days', NULL),

  ('encontrado', 'Cartera café',
   'Cartera de piel con una credencial del INE. Ya se entregó a su dueño.',
   (SELECT id FROM categorias WHERE icono = 'carteras'), '00500004',
   CURRENT_DATE - 10, 'Auditorio', 21.11120, -89.61060, false, 0, false, 'semilla_cartera.jpg',
   'resuelto', now() - interval '10 days', now() - interval '9 days');

-- Respuestas de ejemplo.
INSERT INTO respuestas (reporte_id, matricula, mensaje, creado_en) VALUES
  ((SELECT id FROM reportes WHERE titulo = 'AirPods con estuche blanco'), '00500002',
   'Vi unos AirPods en el mostrador de la biblioteca, el estuche tenía una calcomanía verde.',
   now() - interval '10 hours'),
  ((SELECT id FROM reportes WHERE titulo = 'Llavero con tres llaves'), '00500001',
   'Creo que son mías: el llavero rojo dice Mérida por un lado y una llave es de candado.',
   now() - interval '1 hour'),
  ((SELECT id FROM reportes WHERE titulo = 'Cartera café'), '00500003',
   'Es mía, tiene mi INE y una tarjeta del gimnasio. ¡Muchas gracias!',
   now() - interval '9 days 2 hours');
