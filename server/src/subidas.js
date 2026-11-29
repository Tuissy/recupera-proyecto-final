// Recepción de fotos con "multer": guarda el archivo en la carpeta de fotos
// con un nombre aleatorio y solo acepta imágenes de hasta 5 MB.
import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import multer from 'multer';
import { ErrorHttp } from './errores.js';

const EXTENSIONES = { 'image/jpeg': '.jpg', 'image/png': '.png', 'image/webp': '.webp', 'image/heic': '.heic' };

export function crearSubidaDeFotos({ carpetaFotos, tamanoMaximo }) {
  fs.mkdirSync(carpetaFotos, { recursive: true });

  const almacenamiento = multer.diskStorage({
    destination: carpetaFotos,
    // Nombre único: fecha + 6 bytes aleatorios, para que dos fotos nunca choquen.
    filename: (_req, archivo, listo) => {
      const extension = EXTENSIONES[archivo.mimetype] ?? '.jpg';
      listo(null, `foto_${Date.now()}_${crypto.randomBytes(6).toString('hex')}${extension}`);
    },
  });

  return multer({
    storage: almacenamiento,
    limits: { fileSize: tamanoMaximo, files: 1 },
    fileFilter: (_req, archivo, listo) => {
      if (EXTENSIONES[archivo.mimetype]) return listo(null, true);
      listo(new ErrorHttp(400, 'La foto debe ser JPG, PNG, WEBP o HEIC.', { foto: 'Formato no válido.' }));
    },
  });
}

/** Borra una foto que se subió pero no se usó (por ejemplo, si el reporte era inválido). */
export function borrarFoto(archivo) {
  if (archivo?.path) fs.rm(archivo.path, { force: true }, () => {});
}

/** Ruta pública de una foto guardada, o null si no hay. */
export const urlDeFoto = (nombre) => (nombre ? `/fotos/${path.basename(nombre)}` : null);
