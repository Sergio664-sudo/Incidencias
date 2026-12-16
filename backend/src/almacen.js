// Almacén de incidencias en PostgreSQL.
//
// MISMA interfaz que la versión en memoria: el resto de la API (rutas.js y
// server.js) no cambia. Todas las funciones son async y devuelven lo mismo
// que antes: las fechas se guardan como texto ISO para que las respuestas
// JSON sean idénticas.
//
// Seguridad: todas las consultas usan parámetros ($1, $2, ...); nunca se
// concatena texto del usuario en el SQL (evita la inyección SQL).

import pg from "pg";

export const TIPO = "postgresql";

// Campos que PATCH puede cambiar (lista cerrada: nunca se usa un nombre de
// columna que venga del usuario).
const CAMPOS = ["titulo", "descripcion", "estado", "prioridad"];

const pool = new pg.Pool({
  // pg lee la conexión de las variables de entorno: PGHOST, PGPORT, PGUSER,
  // PGPASSWORD y PGDATABASE (definidas en docker-compose.yml; la contraseña
  // viene del fichero .env).
  max: 5,
  connectionTimeoutMillis: 5000,
});

// Errores de conexiones ociosas del pool: registrarlos, no matar el proceso.
pool.on("error", (err) => {
  console.error("Error inesperado en una conexión ociosa de PostgreSQL:", err.message);
});

// Se llama una vez al arrancar, antes de aceptar peticiones: crea las tablas
// si no existen y carga los datos de ejemplo (idempotente: si ya están, no
// duplica nada). Si la base de datos no responde, el error se propaga y el
// arranque falla visiblemente.
export async function iniciar() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS incidencias (
      id          SERIAL PRIMARY KEY,
      titulo      TEXT NOT NULL,
      descripcion TEXT NOT NULL DEFAULT '',
      estado      TEXT NOT NULL DEFAULT 'abierta',
      prioridad   TEXT NOT NULL DEFAULT 'baja',
      creada      TEXT NOT NULL
    );
    CREATE TABLE IF NOT EXISTS comentarios (
      id         SERIAL PRIMARY KEY,
      incidencia INTEGER NOT NULL REFERENCES incidencias(id) ON DELETE CASCADE,
      autor      TEXT NOT NULL,
      texto      TEXT NOT NULL,
      fecha      TEXT NOT NULL
    );
  `);

  // Datos de ejemplo (los mismos de la versión en memoria). ON CONFLICT
  // DO NOTHING: si ya existen, no se duplican en reinicios posteriores.
  await pool.query(
    `INSERT INTO incidencias (id, titulo, descripcion, estado, prioridad, creada) VALUES
       (1, $1, $2, $3, $4, $5),
       (2, $6, $7, $8, $9, $10),
       (3, $11, $12, $13, $14, $15)
     ON CONFLICT (id) DO NOTHING`,
    [
      "El proyector del aula 12 no enciende", "Parpadea el piloto naranja y no da imagen.", "abierta", "alta", "2026-12-01T08:15:00.000Z",
      "Sin conexión a la wifi en la biblioteca", "Los portátiles ven la red pero no obtienen IP.", "en curso", "media", "2026-12-02T10:40:00.000Z",
      "Cambiar el tóner de la impresora de secretaría", "", "resuelta", "baja", "2026-12-03T12:05:00.000Z",
    ]
  );
  await pool.query(
    `INSERT INTO comentarios (id, incidencia, autor, texto, fecha) VALUES
       (1, 1, $1, $2, $3),
       (2, 2, $4, $5, $6)
     ON CONFLICT (id) DO NOTHING`,
    [
      "tecnico", "Pedida lámpara de repuesto.", "2026-12-01T09:00:00.000Z",
      "tecnico", "El servidor DHCP se ha quedado sin direcciones.", "2026-12-02T11:10:00.000Z",
    ]
  );

  // Los SERIALES siguen la secuencia; al insertar ids fijos hay que avisar a
  // PostgreSQL para que el próximo id no choque con los de ejemplo.
  await pool.query(`SELECT setval(pg_get_serial_sequence('incidencias', 'id'),
                    GREATEST((SELECT MAX(id) FROM incidencias), 1))`);
  await pool.query(`SELECT setval(pg_get_serial_sequence('comentarios', 'id'),
                    GREATEST((SELECT MAX(id) FROM comentarios), 1))`);
}

// Lista con filtros opcionales. Los filtros viajan como parámetros: si no
// vienen ($x IS NULL), no se aplica esa condición.
export async function listar(filtro = {}) {
  const { rows } = await pool.query(
    `SELECT id, titulo, descripcion, estado, prioridad, creada
       FROM incidencias
      WHERE ($1::text IS NULL OR estado = $1)
        AND ($2::text IS NULL OR prioridad = $2)
      ORDER BY id`,
    [filtro.estado ?? null, filtro.prioridad ?? null]
  );
  return rows;
}

export async function obtener(id) {
  const { rows } = await pool.query(
    `SELECT id, titulo, descripcion, estado, prioridad, creada
       FROM incidencias WHERE id = $1`,
    [id]
  );
  return rows[0] ?? null;
}

export async function crear(datos) {
  const { rows } = await pool.query(
    `INSERT INTO incidencias (titulo, descripcion, estado, prioridad, creada)
     VALUES ($1, $2, $3, $4, $5)
     RETURNING id, titulo, descripcion, estado, prioridad, creada`,
    [datos.titulo, datos.descripcion, datos.estado, datos.prioridad, new Date().toISOString()]
  );
  return rows[0];
}

// Sustituye la incidencia completa (PUT). Conserva la fecha creada.
// Devuelve null si no existe.
export async function reemplazar(id, datos) {
  const { rows } = await pool.query(
    `UPDATE incidencias
        SET titulo = $2, descripcion = $3, estado = $4, prioridad = $5
      WHERE id = $1
      RETURNING id, titulo, descripcion, estado, prioridad, creada`,
    [id, datos.titulo, datos.descripcion, datos.estado, datos.prioridad]
  );
  return rows[0] ?? null;
}

// Cambia solo los campos recibidos (PATCH). Devuelve null si no existe.
// Los nombres de columna salen de la lista cerrada CAMPOS, nunca del usuario.
export async function actualizar(id, cambios) {
  const actuales = await obtener(id);
  if (!actuales) return null;
  const campos = CAMPOS.filter((c) => cambios[c] !== undefined);
  if (campos.length === 0) return actuales;
  const sets = campos.map((c, i) => `${c} = $${i + 2}`).join(", ");
  const { rows } = await pool.query(
    `UPDATE incidencias SET ${sets} WHERE id = $1
     RETURNING id, titulo, descripcion, estado, prioridad, creada`,
    [id, ...campos.map((c) => cambios[c])]
  );
  return rows[0];
}

// Borra la incidencia. Los comentarios se borran solos por la clave foránea
// ... ON DELETE CASCADE. Devuelve false si no existía.
export async function borrar(id) {
  const { rowCount } = await pool.query(`DELETE FROM incidencias WHERE id = $1`, [id]);
  return rowCount > 0;
}

export async function listarComentarios(id) {
  const { rows } = await pool.query(
    `SELECT id, incidencia, autor, texto, fecha
       FROM comentarios WHERE incidencia = $1 ORDER BY id`,
    [id]
  );
  return rows;
}

export async function crearComentario(id, autor, texto) {
  const { rows } = await pool.query(
    `INSERT INTO comentarios (incidencia, autor, texto, fecha)
     VALUES ($1, $2, $3, $4)
     RETURNING id, incidencia, autor, texto, fecha`,
    [id, autor, texto, new Date().toISOString()]
  );
  return rows[0];
}

// ::int para que el JSON traiga un número (igual que la versión en memoria).
export async function contar() {
  const { rows } = await pool.query(`SELECT count(*)::int AS n FROM incidencias`);
  return rows[0].n;
}