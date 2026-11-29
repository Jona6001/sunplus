import { env } from "../config/env";
import { HttpError } from "../utils/httpError";

type QueryValue = string | number | boolean | undefined;

export type ImageSize = "w185" | "w342" | "w500" | "w780" | "w1280" | "original";

const REQUEST_TIMEOUT_MS = 10_000;

/**
 * GET a la API v3 de TMDB. Agrega idioma y credenciales, y traduce los
 * errores de TMDB a HttpError con mensajes claros para la app.
 */
export async function tmdbGet<T>(path: string, query: Record<string, QueryValue> = {}): Promise<T> {
  const url = new URL(env.tmdb.baseUrl + path);
  const params: Record<string, QueryValue> = { language: env.tmdb.language, ...query };
  for (const [key, value] of Object.entries(params)) {
    if (value !== undefined && value !== "") url.searchParams.set(key, String(value));
  }

  const headers: Record<string, string> = { accept: "application/json" };
  if (env.tmdb.accessToken) {
    headers.authorization = `Bearer ${env.tmdb.accessToken}`;
  } else if (env.tmdb.apiKey) {
    url.searchParams.set("api_key", env.tmdb.apiKey);
  }

  let response: Response;
  try {
    response = await fetch(url, { headers, signal: AbortSignal.timeout(REQUEST_TIMEOUT_MS) });
  } catch {
    throw new HttpError(502, "No se pudo conectar con TMDB");
  }

  if (!response.ok) {
    switch (response.status) {
      case 401:
        throw new HttpError(502, "TMDB rechazó las credenciales: revisa TMDB_ACCESS_TOKEN");
      case 404:
        throw new HttpError(404, "No se encontró el recurso en TMDB");
      case 429:
        throw new HttpError(503, "TMDB está limitando las peticiones, intenta de nuevo en unos segundos");
      default:
        throw new HttpError(502, `TMDB respondió con estado ${response.status}`);
    }
  }

  return (await response.json()) as T;
}

/** Convierte un path de TMDB (/abc.jpg) en URL completa, o null si no hay imagen. */
export function imageUrl(path: string | null | undefined, size: ImageSize): string | null {
  return path ? `${env.tmdb.imageBaseUrl}/${size}${path}` : null;
}
