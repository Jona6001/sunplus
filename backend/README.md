# SunPlus · API (backend)

API en **Node 24 + Express 5 + TypeScript** que hace de intermediaria con [TMDB](https://www.themoviedb.org/) y sirve el catálogo de películas completas (licencia libre). El token de TMDB solo vive aquí, nunca en la app.

Producción: **Railway**. Ver el [README principal](../README.md) para la arquitectura completa.

## Comandos

```bash
npm install
npm run dev        # desarrollo con recarga: http://localhost:3000/api
npm run typecheck  # revisión de tipos
npm run build      # compila src/ → dist/
npm start          # producción: node dist/server.js
```

## Variables (`backend/.env`, no se sube a git)

| Variable | Valor |
|---|---|
| `PORT` | `3000` (Railway lo asigna solo) |
| `NODE_ENV` | `development` |
| `TMDB_ACCESS_TOKEN` | *API Read Access Token* de TMDB |
| `TMDB_API_KEY` | alternativa v3, solo si no hay token |
| `TMDB_LANGUAGE` / `TMDB_REGION` | `es-MX` / `MX` |
| `CORS_ORIGINS` | `*` o dominios separados por comas |
| `SUPABASE_URL` / `SUPABASE_SERVICE_ROLE_KEY` | opcional, hoy no se usa (la app habla con Supabase directo, protegida por RLS) |

Sin token de TMDB el servidor arranca igual: `/api/health` y `/api/streams` funcionan y los endpoints de películas responden **503** con un mensaje claro.

## Endpoints (`GET`)

| Ruta | Descripción |
|---|---|
| `/api/health` | Estado y si TMDB está configurado |
| `/api/movies/trending?window=day\|week&page=` | Tendencias |
| `/api/movies/popular` · `top-rated` · `now-playing` · `upcoming` | Listas (`?page=`) |
| `/api/movies/search?query=&page=` | Búsqueda |
| `/api/movies/discover?genre=&page=` | Por género |
| `/api/movies/:id` | Detalle + reparto + tráiler + similares + `stream` |
| `/api/movies/:id/reviews?page=` | Reseñas públicas de TMDB (en es-MX o, si no hay, en inglés) |
| `/api/genres` | Géneros |
| `/api/streams` · `/api/streams/:movieId` | Películas que se pueden ver completas |

Los errores tienen siempre la forma `{ "error": { "status": 503, "message": "..." } }`.

## Estructura

```
src/
├── app.ts             Express: helmet, cors, rutas /api, 404 y errores
├── server.ts          servidor HTTP (local y Railway) + landing de public/
├── config/env.ts      variables de entorno
├── lib/tmdbClient.ts  llamadas a TMDB
├── middlewares/       caché, requireTmdb, errores
├── utils/             HttpError, validación de parámetros
└── modules/           movies · genres · streams (routes → controller → service → mapper)
public/index.html      landing del dominio
api/index.ts           (alternativa) entrada serverless para Vercel
```

## Deploy en Railway

New Project → Deploy from GitHub repo → **Root Directory = `backend`** → Variables → *Generate Domain*. Railway ejecuta `npm run build` y `npm start` automáticamente.
