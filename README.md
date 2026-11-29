# Recupera

App móvil para reportar **objetos perdidos y encontrados** en la Universidad Anáhuac Mayab.
Proyecto final de Programación de Dispositivos Móviles.

**Integrantes:** Hector Alejandro Figueredo Añez (00512365), Angel Omar Sanchez Perez (00537287) y
Johan Ariel Novelo Martinez (00496624).

- **App:** Flutter 3.44 (Android e iOS)
- **Servicio web:** Node.js 22 con Express 5
- **Base de datos:** PostgreSQL 17

Quien pierde algo publica qué perdió, cuándo y dónde. Quien encuentra algo sube una foto y marca el
lugar con el GPS. Todo se guarda en PostgreSQL a través del servicio web, y cualquier alumno lo puede
consultar, ver en el mapa del campus y responder "¡Es mío!".

## Estructura

```
Recupera/
├── app/        App Flutter (lib/ con el código, test/ con las pruebas)
├── server/     Servicio web REST en Node.js (src/, test/, scripts/)
├── database/   esquema.sql, datos_iniciales.sql y fotos de ejemplo
└── docs/       Documentación (Word y PDF)
```

## Cómo ejecutarlo

1. Abre **Postgres.app** (o cualquier PostgreSQL 14+ en `localhost:5432`).
2. Prepara la base de datos y enciende el servidor:

   ```bash
   cd server
   npm install
   npm run bd:preparar   # crea la base "recupera" con datos de ejemplo
   npm start             # http://localhost:3000
   ```

3. Corre la app:

   ```bash
   cd app
   flutter run
   ```

   - Emulador de Android: el servidor es `http://10.0.2.2:3000` (ya viene así).
   - Simulador de iOS: `http://localhost:3000`.
   - Teléfono real: en la pestaña **Perfil**, escribe la IP de la computadora
     (el servidor la muestra al encender, por ejemplo `http://192.168.1.20:3000`).

Para volver a dejar la base como al inicio: `npm run bd:preparar`.

## Lo que pide el proyecto y dónde está

| Lineamiento | Dónde |
| --- | --- |
| Imágenes | Foto del campus, logo, ilustración de pantallas vacías y fotos de los reportes |
| Listas y cuadrículas con desplazamiento | `ListView` en listas, `SliverGrid` con las categorías |
| Navegación y paso de datos | `presentation/navigation/rutas.dart` (rutas con nombre y argumentos) |
| Formularios (texto, número, lógico, fecha) | `presentation/screens/nuevo/nuevo_reporte_screen.dart`, `perfil/tab_perfil.dart` |
| Gadgets: cámara y GPS | `data/services/camara_image_picker_service.dart`, `ubicacion_geolocator_service.dart` |
| SQLite con 3 entidades | `data/local/` (categorias, favoritos, borradores) |
| Archivo plano | `data/files/perfil_archivo_repository.dart` (`perfil.json`) |
| Servicios web y base de datos | `server/src/rutas/`, `database/esquema.sql`, `app/lib/data/remote/` |

## Servicios web

| Método | Ruta | Qué hace |
| --- | --- | --- |
| GET | `/api/salud` | Comprueba el servidor y la base |
| GET | `/api/categorias` | Categorías con reportes abiertos |
| GET | `/api/estadisticas` | Perdidos, encontrados y resueltos |
| POST | `/api/usuarios` | Crea o actualiza el perfil |
| GET | `/api/usuarios/:matricula` | Consulta un perfil |
| GET | `/api/reportes` | Lista con filtros `tipo`, `categoria`, `estado`, `q`, `matricula`, `ids` |
| GET | `/api/reportes/:id` | Un reporte |
| POST | `/api/reportes` | Publica un reporte (multipart, foto opcional) |
| PATCH | `/api/reportes/:id/resolver` | El autor lo marca como resuelto |
| GET | `/api/reportes/:id/respuestas` | Respuestas (solo el autor) |
| POST | `/api/reportes/:id/respuestas` | Responder a un reporte |

## Pruebas

```bash
cd server && npm test     # 24 pruebas: reglas de negocio y servicio web con una base de prueba
cd app && flutter test    # 21 pruebas: reglas, caso de uso, SQLite, perfil.json, JSON y widgets
```
