#!/usr/bin/env bash
# Compila la app para web en Vercel ("buildCommand" en frontend/vercel.json).
# El .env no se sube a git, así que los valores vienen de las variables de
# entorno del proyecto en Vercel (Settings → Environment Variables).
set -euo pipefail

export PATH="$PWD/.flutter/bin:$PATH"

if [ -z "${API_BASE_URL:-}" ]; then
  echo "✗ Falta la variable API_BASE_URL en Vercel."
  echo "  Agrégala en Settings → Environment Variables, por ejemplo:"
  echo "  API_BASE_URL=https://tu-backend.up.railway.app/api"
  exit 1
fi

echo "→ Compilando para web con API_BASE_URL=$API_BASE_URL"
flutter build web --release \
  --dart-define=API_BASE_URL="$API_BASE_URL" \
  --dart-define=SUPABASE_URL="${SUPABASE_URL:-}" \
  --dart-define=SUPABASE_ANON_KEY="${SUPABASE_ANON_KEY:-}"
