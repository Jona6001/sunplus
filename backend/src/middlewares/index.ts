import type { ErrorRequestHandler, RequestHandler } from "express";
import { isTmdbConfigured } from "../config/env";
import { HttpError } from "../utils/httpError";

/** Duraciones de caché HTTP (segundos). */
export const CACHE = {
  long: { maxAge: 3600, swr: 86_400 },
  short: { maxAge: 300, swr: 3600 },
} as const;

/**
 * Cache-Control: el navegador guarda la respuesta 60 s y un CDN delante del
 * backend (si lo hay) `maxAge` segundos, sirviendo la versión vieja mientras
 * revalida (`swr`). Reduce llamadas a TMDB.
 */
export function cacheControl({ maxAge, swr }: { maxAge: number; swr: number }): RequestHandler {
  return (_req, res, next) => {
    res.set("Cache-Control", `public, max-age=60, s-maxage=${maxAge}, stale-while-revalidate=${swr}`);
    next();
  };
}

export const requireTmdb: RequestHandler = (_req, _res, next) => {
  if (!isTmdbConfigured()) {
    next(
      new HttpError(
        503,
        "TMDB no está configurado: agrega TMDB_ACCESS_TOKEN en backend/.env (local) o en las variables del servicio en Railway",
      ),
    );
    return;
  }
  next();
};

export const notFound: RequestHandler = (req, _res, next) => {
  next(new HttpError(404, `Ruta no encontrada: ${req.method} ${req.path}`));
};

export const errorHandler: ErrorRequestHandler = (err, _req, res, _next) => {
  // Los errores nunca se deben quedar en la caché del CDN.
  res.set("Cache-Control", "no-store");

  if (err instanceof HttpError) {
    res.status(err.status).json({ error: { status: err.status, message: err.message } });
    return;
  }

  console.error(err);
  res.status(500).json({ error: { status: 500, message: "Error interno del servidor" } });
};
