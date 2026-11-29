/**
 * Servidor HTTP: desarrollo local (`npm run dev`) y producción en Railway
 * (`npm run build` → `npm start` = `node dist/server.js`).
 * Railway inyecta PORT. (Alternativa en Vercel: la entrada es api/index.ts.)
 */
import path from "node:path";
import express from "express";
import app from "./app";
import { env, isTmdbConfigured } from "./config/env";

const server = express();
server.use(express.static(path.join(__dirname, "..", "public")));
server.use(app);

// 0.0.0.0 para que un celular en la misma red Wi-Fi pueda conectarse.
server.listen(env.port, "0.0.0.0", () => {
  console.log(`SunPlus API en http://localhost:${env.port}/api`);
  console.log(`  · Emulador Android: http://10.0.2.2:${env.port}/api`);
  if (!isTmdbConfigured()) {
    console.warn("  ⚠ Falta TMDB_ACCESS_TOKEN en backend/.env: los endpoints de películas responderán 503.");
  }
});
