-- =====================================================================
-- Recupera · Objetos perdidos y encontrados de la Universidad Anáhuac Mayab
-- Script de la base de datos (PostgreSQL 14 o más nuevo).
--
-- Crea las 4 tablas que usa el servicio web:
--   categorias  -> tipos de objeto (Electrónicos, Llaves, ...)
--   usuarios    -> alumnos identificados por su matrícula
--   reportes    -> cada objeto perdido o encontrado
--   respuestas  -> mensajes de quien cree que el objeto es suyo o que lo encontró
--
-- Las reglas de negocio más importantes también se protegen aquí con
-- CHECK, para que ni un error del servidor pueda guardar datos inválidos.
-- =====================================================================

DROP VIEW IF EXISTS v_reportes;
DROP TABLE IF EXISTS respuestas, reportes, usuarios, categorias CASCADE;
DROP TYPE IF EXISTS tipo_reporte, estado_reporte;

-- Un reporte es de un objeto que alguien perdió o de uno que alguien encontró.
CREATE TYPE tipo_reporte AS ENUM ('perdido', 'encontrado');
-- Abierto mientras se busca al dueño; resuelto cuando el objeto ya se devolvió.
CREATE TYPE estado_reporte AS ENUM ('abierto', 'resuelto');

-- ---------------------------------------------------------------------
-- Categorías de objetos. "icono" es el nombre que la app traduce a un ícono.
-- ---------------------------------------------------------------------
CREATE TABLE categorias (
  id      SERIAL PRIMARY KEY,
  nombre  VARCHAR(40) NOT NULL UNIQUE,
  icono   VARCHAR(30) NOT NULL
);

-- ---------------------------------------------------------------------
-- Usuarios. No hay contraseñas: el alumno se identifica con su matrícula.
-- RN-01: la matrícula tiene 8 dígitos y el teléfono, si se da, 10 dígitos.
-- ---------------------------------------------------------------------
CREATE TABLE usuarios (
  matricula  CHAR(8) PRIMARY KEY CHECK (matricula ~ '^[0-9]{8}$'),
  nombre     VARCHAR(80) NOT NULL CHECK (char_length(trim(nombre)) >= 3),
  telefono   VARCHAR(10) CHECK (telefono ~ '^[0-9]{10}$'),
  correo     VARCHAR(120),
  creado_en  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------
-- Reportes de objetos perdidos o encontrados.
-- ---------------------------------------------------------------------
CREATE TABLE reportes (
  id                 SERIAL PRIMARY KEY,
  tipo               tipo_reporte NOT NULL,
  -- RN-03: título de 3 a 60 caracteres y descripción de hasta 500.
  titulo             VARCHAR(60) NOT NULL CHECK (char_length(trim(titulo)) >= 3),
  descripcion        VARCHAR(500) NOT NULL DEFAULT '',
  categoria_id       INT NOT NULL REFERENCES categorias(id),
  matricula          CHAR(8) NOT NULL REFERENCES usuarios(matricula),
  fecha_evento       DATE NOT NULL,
  -- RN-08: el lugar del campus es obligatorio; las coordenadas GPS, opcionales.
  lugar              VARCHAR(60) NOT NULL,
  latitud            DOUBLE PRECISION CHECK (latitud BETWEEN -90 AND 90),
  longitud           DOUBLE PRECISION CHECK (longitud BETWEEN -180 AND 180),
  ofrece_recompensa  BOOLEAN NOT NULL DEFAULT false,
  recompensa         NUMERIC(8,2) NOT NULL DEFAULT 0,
  entregado_oficina  BOOLEAN NOT NULL DEFAULT false,
  foto               VARCHAR(200),
  estado             estado_reporte NOT NULL DEFAULT 'abierto',
  creado_en          TIMESTAMPTZ NOT NULL DEFAULT now(),
  resuelto_en        TIMESTAMPTZ,

  -- Si hay latitud también debe haber longitud (y al revés).
  CONSTRAINT coordenadas_completas CHECK ((latitud IS NULL) = (longitud IS NULL)),
  -- RN-06: solo un objeto perdido ofrece recompensa, de $1 a $5,000.
  CONSTRAINT recompensa_valida CHECK (
    (ofrece_recompensa AND tipo = 'perdido' AND recompensa BETWEEN 1 AND 5000)
    OR (NOT ofrece_recompensa AND recompensa = 0)
  ),
  -- RN-07: "lo entregué en Objetos Perdidos" solo tiene sentido si lo encontraste.
  CONSTRAINT oficina_solo_encontrados CHECK (tipo = 'encontrado' OR NOT entregado_oficina),
  -- RN-05: un objeto encontrado lleva foto como evidencia.
  CONSTRAINT encontrado_con_foto CHECK (tipo = 'perdido' OR foto IS NOT NULL),
  -- La fecha de resolución existe solo cuando el reporte está resuelto.
  CONSTRAINT resolucion_coherente CHECK ((estado = 'resuelto') = (resuelto_en IS NOT NULL))
);

-- La lista principal filtra por estado y tipo y ordena por fecha (RN-13).
CREATE INDEX reportes_listado_idx ON reportes (estado, tipo, creado_en DESC);
CREATE INDEX reportes_matricula_idx ON reportes (matricula);

-- ---------------------------------------------------------------------
-- Respuestas a un reporte ("¡Es mío!" o "Yo lo encontré").
-- RN-09: una sola respuesta por persona en cada reporte, de al menos 10 letras.
-- ---------------------------------------------------------------------
CREATE TABLE respuestas (
  id          SERIAL PRIMARY KEY,
  reporte_id  INT NOT NULL REFERENCES reportes(id) ON DELETE CASCADE,
  matricula   CHAR(8) NOT NULL REFERENCES usuarios(matricula),
  mensaje     VARCHAR(500) NOT NULL CHECK (char_length(trim(mensaje)) >= 10),
  creado_en   TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT una_respuesta_por_persona UNIQUE (reporte_id, matricula)
);

-- ---------------------------------------------------------------------
-- Vista que junta cada reporte con su categoría, su autor y cuántas
-- respuestas tiene. El servicio web la usa para las consultas.
-- ---------------------------------------------------------------------
CREATE VIEW v_reportes AS
SELECT r.id,
       r.tipo,
       r.titulo,
       r.descripcion,
       r.categoria_id,
       c.nombre  AS categoria,
       c.icono   AS categoria_icono,
       r.matricula,
       u.nombre  AS autor,
       r.fecha_evento,
       r.lugar,
       r.latitud,
       r.longitud,
       r.ofrece_recompensa,
       r.recompensa,
       r.entregado_oficina,
       r.foto,
       r.estado,
       r.creado_en,
       r.resuelto_en,
       (SELECT count(*) FROM respuestas x WHERE x.reporte_id = r.id) AS respuestas
FROM reportes r
JOIN categorias c ON c.id = r.categoria_id
JOIN usuarios   u ON u.matricula = r.matricula;
