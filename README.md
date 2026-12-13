# SunPlus

App de películas en **Flutter** (Android, iOS y **navegador**) con un backend en **Node + Express (TypeScript)** y base de datos en **Supabase**.
Los datos de películas vienen de [TMDB](https://www.themoviedb.org/). El backend guarda el token de TMDB para que nunca quede dentro de la app.

```
sunplus/
├── backend/    API (proxy de TMDB + catálogo de streams) → Railway
├── frontend/   App Flutter (web + Android / iOS)        → Vercel (web) · APK con GitHub Actions
├── supabase/   schema.sql: tablas, RLS y funciones       → se pega en el SQL Editor de Supabase
└── .github/    workflow que compila la APK
```

## Funciones

| Función | Estado |
|---|---|
| Inicio: tendencias, populares, mejor valoradas, en cines, próximamente | ✅ |
| Búsqueda con scroll infinito y exploración por género | ✅ |
| Detalle: sinopsis, reparto, similares, calificación | ✅ |
| **Tráileres** (YouTube) para cualquier película | ✅ |
| **Películas completas** con reproductor propio (catálogo legal) | ✅ |
| **Historial** con progreso y "Continuar viendo" | ✅ en Supabase con sesión · en el dispositivo como invitado |
| **Login / registro** (correo y contraseña) | ✅ Supabase Auth |
| **Cartelera**: funciones por día, formato (2D/3D/IMAX) e idioma | ✅ |
| **Selección de asientos** en el mapa de la sala | ✅ asientos vendidos guardados en Supabase |
| **Dulcería** con carrito (combos, palomitas, bebidas, dulces) | ✅ |
| **Compra** con boleto digital y código QR | ✅ pago **simulado** |
| **Reseñas**: estrellas + comentario de usuarios, y reseñas de TMDB | ✅ |
| **Score del espectador** con niveles según lo que has visto | ✅ |

### ¿Qué películas se pueden ver completas?

TMDB **no aloja películas**: solo da información, pósters y tráileres. Por eso la app reproduce completas solo las películas con licencia libre del catálogo [`streams.catalog.ts`](backend/src/modules/streams/streams.catalog.ts): *Big Buck Bunny*, *Sintel*, *Tears of Steel* y *Elephants Dream* (Blender Foundation, Creative Commons). El resto muestra su tráiler.
Para agregar más, añade entradas con el id de TMDB y una URL `.m3u8` o `.mp4` de la que tengas derechos. Más adelante este catálogo vivirá en Supabase.

---

## Arquitectura

### Backend (`backend/`)

```
public/index.html       Landing en la raíz del dominio
src/
├── app.ts              Express: helmet, cors, rutas /api, 404 y errores
├── server.ts           Servidor HTTP (local y Railway)
├── config/env.ts       Variables de entorno tipadas
├── lib/tmdbClient.ts   fetch a TMDB + errores claros
├── middlewares/        caché CDN, requireTmdb (503 si falta token), errores
├── utils/              HttpError, validación de parámetros
└── modules/
    ├── movies/         routes → controller → service → mapper (TMDB → DTO)
    ├── genres/
    └── streams/        catálogo legal de películas completas
api/index.ts + vercel.json   (alternativa) backend como función serverless en Vercel
```

**Endpoints** (todos `GET`, ver `/api`):

| Ruta | Descripción |
|---|---|
| `/api/health` | Estado y si TMDB está configurado |
| `/api/movies/trending?window=day\|week&page=` | Tendencias |
| `/api/movies/popular` · `top-rated` · `now-playing` · `upcoming` `?page=` | Listas |
| `/api/movies/search?query=&page=` | Búsqueda |
| `/api/movies/discover?genre=&page=` | Por género |
| `/api/movies/:id` | Detalle + reparto + tráiler + similares + `stream` |
| `/api/movies/:id/reviews?page=` | Reseñas públicas de TMDB |
| `/api/genres` | Géneros |
| `/api/streams` · `/api/streams/:movieId` | Catálogo de películas completas |

Las respuestas llevan `Cache-Control` (1 h en listas, 5 min en búsqueda) para que el navegador o un CDN las reutilicen y haya menos llamadas a TMDB. Los errores nunca se cachean.

### Frontend (`frontend/lib/`): por *features*

```
core/        config (Env), red (Dio + ApiException), router (go_router),
             tema, almacenamiento, widgets compartidos
features/
├── movies/   domain (entidades + contrato) · data (HTTP) · presentation
├── player/   tráiler (youtube_player) y película (video_player + controles propios)
├── history/  domain · data (Local / SupabaseHistoryRepository) · presentation
├── auth/     domain · data (SupabaseAuthRepository; Pending sin llaves) · presentation
├── cinema/   cartelera, funciones, asientos, dulcería, carrito, compra y boletos
├── reviews/  reseñas de usuarios (Supabase) y de TMDB
└── profile/  perfil y score del espectador
web/         index.html, íconos y manifest de la versión web
scripts/     vercel_install.sh / vercel_build.sh (instalan Flutter y compilan en Vercel)
```

- **Estado:** Riverpod 3 (sin generación de código).
- **Navegación:** go_router con barra inferior (Inicio, Buscar, Historial, Perfil).
- **UI:** `package:material_ui`, el paquete Material separado de Flutter (≥ 3.47). No uses `package:flutter/material.dart`, que está deprecado.
- La UI depende de **interfaces** (`MoviesRepository`, `HistoryRepository`, `AuthRepository`), no de implementaciones.
- **En el navegador de una PC** la app se muestra con ancho de teléfono, centrada (`WebPhoneFrame`), porque está diseñada para móvil. El reproductor de películas usa toda la ventana.

---

## Requisitos

- Flutter **3.50+** / Dart 3.14+
- Node.js **24** y npm
- Google Chrome (para correr la app en el navegador)
- *Opcional:* Android Studio (Android SDK + emulador), solo para probar la app nativa de Android
- Cuentas gratis: TMDB, GitHub, Railway y Vercel

## Correr en local (en el navegador, sin Android Studio)

**1. Backend**

```bash
cd backend
npm install
# Pega tu token de TMDB en backend/.env → TMDB_ACCESS_TOKEN=
npm run dev            # http://localhost:3000/api
```

**2. App en Chrome** (en otra terminal)

```bash
cd frontend
flutter pub get
flutter run -d chrome --web-port 5000 --dart-define-from-file=.env
```

La app abre en `http://localhost:5000`. El puerto fijo importa porque esa es la URL que se registra en Supabase para el login.

Atajos del reproductor en la PC: **Espacio / K** para pausar o reanudar, **← / →** para ±10 s y **Esc** para salir.

**App nativa (opcional):** con un emulador o celular conectado, `flutter run --dart-define-from-file=.env`. En el emulador de Android, `localhost` se traduce solo a `10.0.2.2` (tu PC). En un celular físico pon la IP de tu PC en `API_BASE_URL` y conecta ambos a la misma red Wi-Fi.

## Variables de entorno

Los `.env` **no se suben a git**. Si clonas el repo, créalos con estas claves:

**`backend/.env`**

| Variable | Ejemplo / valor | Notas |
|---|---|---|
| `PORT` | `3000` | Solo local |
| `NODE_ENV` | `development` | |
| `TMDB_ACCESS_TOKEN` | `eyJhbGciOi...` | **API Read Access Token** de TMDB (recomendado) |
| `TMDB_API_KEY` | | Alternativa (v3). Solo si no hay token |
| `TMDB_LANGUAGE` | `es-MX` | Idioma de títulos y sinopsis |
| `TMDB_REGION` | `MX` | Región para estrenos |
| `CORS_ORIGINS` | `*` | O lista separada por comas |
| `SUPABASE_URL` / `SUPABASE_SERVICE_ROLE_KEY` | `https://<ref>.supabase.co` / `sb_secret_…` | Opcional, hoy no se usa. La llave **secreta** nunca va en la app |

**`frontend/.env`**: se compila dentro de la app, así que **solo valores públicos**.

| Variable | Valor |
|---|---|
| `API_BASE_URL` | `http://localhost:3000/api` (local) o `https://<servicio>.up.railway.app/api` |
| `SUPABASE_URL` / `SUPABASE_ANON_KEY` | `https://<ref>.supabase.co` / llave **publicable** `sb_publishable_…` |

En Vercel no existe ese `.env`: las mismas claves se configuran como **Environment Variables** del proyecto.

> **¿Por qué `--dart-define-from-file` y no `flutter_dotenv`?** Flutter 3.50.0 tiene un bug que deja fuera los archivos `.env` del APK de Android ([flutter#196444](https://github.com/flutter/flutter/issues/196444)). Además, así el `.env` no queda como un archivo legible dentro de la app.

---

## Deploy: backend en Railway + app web en Vercel

Los dos servicios se conectan al repo de GitHub y se vuelven a desplegar solos con cada `git push` a `main`. El backend arranca **sin token de TMDB**, así que puedes tener los enlaces antes de pedir la API key.

### 1. Backend → Railway

1. [railway.com](https://railway.com) → **New Project → Deploy from GitHub repo** → elige `sunplus`.
2. En el servicio, **Settings → Source → Root Directory = `backend`**.
   Railway detecta Node: ejecuta `npm run build` (`tsc` → `dist/`) y luego `npm start` (`node dist/server.js`). Railway pone `PORT` solo.
3. **Variables:**

   | Variable | Valor |
   |---|---|
   | `TMDB_ACCESS_TOKEN` | tu *API Read Access Token* (cuando lo tengas) |
   | `TMDB_LANGUAGE` | `es-MX` |
   | `TMDB_REGION` | `MX` |
   | `CORS_ORIGINS` | `*` (o tu dominio de Vercel, ej. `https://sunplus.vercel.app`) |

4. **Settings → Networking → Generate Domain** → obtienes algo como `https://sunplus-production.up.railway.app`.
   Comprueba `https://…up.railway.app/api/health`. *(Opcional: Healthcheck Path = `/api/health`.)*

### 2. App web → Vercel

1. [vercel.com](https://vercel.com) → **Add New → Project** → importa `sunplus` desde GitHub.
2. **Root Directory = `frontend`**. El *Framework Preset* puede quedarse en "Other": [`frontend/vercel.json`](frontend/vercel.json) ya define install, build y salida (`build/web`).
3. **Environment Variables:** `API_BASE_URL` = `https://<tu-servicio>.up.railway.app/api` (termina en `/api`), `SUPABASE_URL` y `SUPABASE_ANON_KEY` (llave publicable).
4. **Deploy.** El primer build tarda unos minutos porque [`scripts/vercel_install.sh`](frontend/scripts/vercel_install.sh) descarga Flutter 3.50.0. Para otra versión, define `FLUTTER_VERSION` en las variables.
   Si cambias `API_BASE_URL`, vuelve a desplegar: el valor se compila dentro de la app.

### 3. TMDB

1. Pide la API key en [themoviedb.org/settings/api](https://www.themoviedb.org/settings/api) y en "Application URL" pon **el enlace de Vercel** (la app).
2. Copia el **API Read Access Token** en la variable `TMDB_ACCESS_TOKEN` de Railway (se vuelve a desplegar sola) y en `backend/.env` para trabajar en local.

### Alternativa: subir la web a Vercel sin GitHub

```bash
cd frontend
flutter build web --release --dart-define=API_BASE_URL=https://<tu-servicio>.up.railway.app/api
npx vercel deploy build/web --prod
```

---

## Supabase (login, historial, reseñas y compras)

La base de datos vive **en Supabase**. Para crearla:

1. Supabase → **SQL Editor** → New query → pega todo [`supabase/schema.sql`](supabase/schema.sql) → **Run** (se puede repetir sin problema).
2. **Authentication → Sign In / Providers → Email**: desactiva **Confirm email** para la demo (si no, cada cuenta nueva debe confirmar su correo antes de entrar).
3. **Authentication → URL Configuration → Site URL**: tu dominio de Vercel.

| Tabla / función | Para qué |
|---|---|
| `profiles` | Nombre del usuario. Se crea sola al registrarse (trigger sobre `auth.users`) |
| `watch_history` | Historial por usuario. Clave `(user_id, movie_id, kind)`, igual que `HistoryEntry.id` |
| `reviews` | Reseñas (1–5 estrellas + comentario). Lectura pública, edición solo del autor |
| `orders` | Compras de boletos y/o dulcería (pago simulado) |
| `seat_reservations` | Asientos vendidos por función; su clave primaria impide vender dos veces el mismo asiento |
| `taken_seats()` / `place_order()` | RPC: asientos ocupados y compra atómica (falla con `SEATS_TAKEN` si alguien ganó el asiento) |

Todas las tablas tienen **RLS**: la app usa solo la llave publicable y cada usuario ve únicamente lo suyo.
Las **funciones de cine** no están en la base de datos: la app las genera de forma determinista por película y día (mismos horarios en todos los dispositivos) para el cine ficticio *SunPlus Cinema*.

Sin `SUPABASE_URL`/`SUPABASE_ANON_KEY` la app sigue funcionando como invitado (historial local; login, compras y reseñas propias deshabilitados).

## APK de Android (GitHub Actions)

No hace falta Android Studio: [`.github/workflows/android-apk.yml`](.github/workflows/android-apk.yml) compila la APK en la nube.

1. GitHub → **Settings → Secrets and variables → Actions → Variables** → crea `API_BASE_URL` (Railway, termina en `/api`), `SUPABASE_URL` y `SUPABASE_ANON_KEY` (publicable).
2. Haz push a `main` (o Actions → *APK de Android* → **Run workflow**). Al terminar, la APK está en la ejecución → **Artifacts → sunplus-apk**.
3. Para descargarla directo en el celular crea un tag: `git tag v1.1.0 && git push origin v1.1.0` → se publica un **Release** con `sunplus.apk`.
4. En el celular: abre el Release, descarga `sunplus.apk`, permite "Instalar apps desconocidas" e instálala. Para actualizar, desinstala la versión anterior primero (la firma cambia en cada compilación; tus datos están en Supabase).

---

## Calidad

```bash
cd backend  && npm run typecheck && npm run build
cd frontend && flutter analyze && flutter test
```

---

Este producto usa la API de TMDB, pero no está avalado ni certificado por TMDB.
Películas completas © Blender Foundation, con licencias Creative Commons (CC BY).
