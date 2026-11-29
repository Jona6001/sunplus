import { config } from "dotenv";

// En local carga backend/.env. En Railway no existe el archivo: las variables
// vienen del panel del servicio (pestaña Variables).
config({ quiet: true });

function read(name: string, fallback = ""): string {
  return (process.env[name] ?? fallback).trim();
}

export const env = {
  nodeEnv: read("NODE_ENV", "development"),
  port: Number.parseInt(read("PORT", "3000"), 10) || 3000,
  corsOrigins: read("CORS_ORIGINS", "*"),
  tmdb: {
    accessToken: read("TMDB_ACCESS_TOKEN"),
    apiKey: read("TMDB_API_KEY"),
    baseUrl: "https://api.themoviedb.org/3",
    imageBaseUrl: "https://image.tmdb.org/t/p",
    language: read("TMDB_LANGUAGE", "es-MX"),
    region: read("TMDB_REGION", "MX"),
  },
  supabase: {
    url: read("SUPABASE_URL"),
    serviceRoleKey: read("SUPABASE_SERVICE_ROLE_KEY"),
  },
} as const;

/** El servidor arranca sin credenciales de TMDB (útil para el primer deploy). */
export function isTmdbConfigured(): boolean {
  return env.tmdb.accessToken.length > 0 || env.tmdb.apiKey.length > 0;
}
