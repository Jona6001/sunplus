# SunPlus · App (Flutter)

App de películas para **web**, Android e iOS. Consume la API del [backend](../backend/README.md). Ver el [README principal](../README.md) para la arquitectura completa.

Producción (web): **Vercel**.

## Comandos

```bash
flutter pub get

# Navegador (puerto fijo 5000, la URL que se registra en Supabase)
flutter run -d chrome --web-port 5000 --dart-define-from-file=.env

# Emulador o celular
flutter run --dart-define-from-file=.env

# Calidad
flutter analyze
flutter test

# Build web de producción
flutter build web --release --dart-define=API_BASE_URL=https://<tu-servicio>.up.railway.app/api
```

## Variables (`frontend/.env`, no se sube a git)

Se compilan **dentro** de la app (`--dart-define-from-file=.env`), así que solo van valores públicos:

| Variable | Valor |
|---|---|
| `API_BASE_URL` | `http://localhost:3000/api` en local (en el emulador de Android se traduce a `10.0.2.2`) |
| `SUPABASE_URL` | `https://<ref>.supabase.co` (pendiente) |
| `SUPABASE_ANON_KEY` | llave publicable `sb_publishable_…` (pendiente) |

En Vercel no hay `.env`: las mismas claves van en **Settings → Environment Variables**.

## Estructura de `lib/`

```
core/        config (Env), red (Dio), router (go_router), tema, widgets compartidos
features/
├── movies/   inicio, búsqueda, detalle, "ver todo"
├── player/   tráiler (YouTube) y película completa (video_player)
├── history/  historial y "Continuar viendo" (hoy local; luego Supabase)
├── auth/     login y registro (pantallas listas; falta conectar Supabase)
└── profile/  perfil y atribuciones
```

Cada feature tiene `domain/` (entidades e interfaces), `data/` (implementaciones) y `presentation/` (pantallas y providers de Riverpod).

## Deploy en Vercel

Add New → Project → importa el repo → **Root Directory = `frontend`** → variable `API_BASE_URL` → Deploy.
[`vercel.json`](vercel.json) y [`scripts/`](scripts/) se encargan de descargar Flutter y compilar `build/web`.
